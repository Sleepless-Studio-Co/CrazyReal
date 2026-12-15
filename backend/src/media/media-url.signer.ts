import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createHmac, timingSafeEqual } from 'crypto';
import { basename } from 'path';

const UPLOADS_PREFIX = '/uploads/';
// URLs stay identical for WINDOW_MS (so the app's image cache keeps working)
// and remain valid between WINDOW_MS and 2 × WINDOW_MS.
const WINDOW_MS = 12 * 60 * 60 * 1000;
const MAX_DEPTH = 32;

/**
 * Signs `/uploads/...` media URLs so post photos and videos can only be opened
 * through a URL the API handed out to someone allowed to see the post, and only
 * for a limited time. Before, any `/uploads/<file>` URL was readable forever by
 * anyone (private accounts and group posts included).
 *
 * Avatars (`avatar-*`) stay public: they are shown to everyone (search,
 * profiles) and the app caches them in the stored user.
 */
@Injectable()
export class MediaUrlSigner {
  private readonly secret: Buffer;

  constructor(configService: ConfigService) {
    const explicit = configService.get<string>('MEDIA_URL_SECRET');
    const jwtSecret = configService.getOrThrow<string>('JWT_SECRET');
    // Derived key: never reuse the JWT secret as-is for another purpose.
    this.secret = explicit
      ? Buffer.from(explicit)
      : createHmac('sha256', jwtSecret).update('crazyreal-media-urls').digest();
  }

  static isPublicFile(fileName: string): boolean {
    return fileName.startsWith('avatar-');
  }

  sign(url: string, now = Date.now()): string {
    if (!url.startsWith(UPLOADS_PREFIX) || url.includes('?')) return url;
    const fileName = basename(url);
    if (MediaUrlSigner.isPublicFile(fileName)) return url;

    const exp = (Math.floor(now / WINDOW_MS) + 2) * WINDOW_MS;
    return `${url}?exp=${exp}&sig=${this.signature(fileName, exp)}`;
  }

  verify(fileName: string, exp: unknown, sig: unknown, now = Date.now()) {
    if (MediaUrlSigner.isPublicFile(fileName)) return true;
    if (typeof exp !== 'string' || typeof sig !== 'string') return false;

    const expMs = Number(exp);
    if (!Number.isSafeInteger(expMs) || expMs <= now) return false;

    const expected = Buffer.from(this.signature(fileName, expMs));
    const given = Buffer.from(sig);
    return expected.length === given.length && timingSafeEqual(expected, given);
  }

  /** Copy of `value` with every `/uploads/...` string signed. */
  signDeep<T>(value: T, now = Date.now()): T {
    return this.walk(value, now, 0) as T;
  }

  private walk(value: unknown, now: number, depth: number): unknown {
    if (typeof value === 'string') return this.sign(value, now);
    if (depth > MAX_DEPTH || value === null || typeof value !== 'object') {
      return value;
    }
    if (Array.isArray(value)) {
      return value.map((item) => this.walk(item, now, depth + 1));
    }

    const proto = Object.getPrototypeOf(value) as unknown;
    if (proto !== Object.prototype && proto !== null) return value; // Date, Buffer…

    const copy: Record<string, unknown> = {};
    for (const [key, item] of Object.entries(value)) {
      copy[key] = this.walk(item, now, depth + 1);
    }
    return copy;
  }

  private signature(fileName: string, exp: number): string {
    return createHmac('sha256', this.secret)
      .update(`${fileName}:${exp}`)
      .digest('base64url')
      .slice(0, 32);
  }
}
