import { createHmac, timingSafeEqual } from 'crypto';
import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import type { NextFunction, Request, Response } from 'express';
import { map } from 'rxjs';

/**
 * S2 : /uploads n'est plus public. L'API signe chaque URL "/uploads/..." qu'elle
 * renvoie, et seules les URLs signées sont servies. Celui qui n'a pas reçu l'URL
 * d'une route qui vérifie les droits (feed, profil, partage…) ne peut pas ouvrir
 * le fichier.
 *
 * L'expiration est arrondie à la semaine : l'URL reste identique 7 jours (le
 * cache d'images de l'app reste valable) et vit entre 7 et 14 jours.
 * ponytail: une URL déjà reçue reste valable jusqu'à son expiration, même après
 * un retrait d'ami ; passer à du stockage objet + URLs courtes si ça compte.
 */
const PREFIX = '/uploads/';
const WEEK_S = 7 * 24 * 3600;

function secret(): string {
  const value = process.env.MEDIA_URL_SECRET || process.env.JWT_SECRET;
  if (!value) throw new Error('MEDIA_URL_SECRET or JWT_SECRET must be set');
  return value;
}

function sign(path: string, exp: number): string {
  return createHmac('sha256', secret())
    .update(`${path}:${exp}`)
    .digest('base64url');
}

export function signMediaUrl(url: string, now = Date.now()): string {
  if (!url.startsWith(PREFIX) || url.includes('?')) return url;
  const exp = (Math.floor(now / 1000 / WEEK_S) + 2) * WEEK_S;
  return `${url}?exp=${exp}&sig=${sign(url, exp)}`;
}

/** Copie de `value` où chaque chaîne "/uploads/..." est signée. */
export function signMediaUrls<T>(value: T): T {
  if (typeof value === 'string') return signMediaUrl(value) as T;
  if (Array.isArray(value)) return value.map(signMediaUrls) as T;
  if (value && typeof value === 'object' && value.constructor === Object) {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value)) out[k] = signMediaUrls(v);
    return out as T;
  }
  return value;
}

export function isValidMediaSignature(
  path: string,
  exp: unknown,
  sig: unknown,
  now = Date.now(),
): boolean {
  if (typeof exp !== 'string' || typeof sig !== 'string') return false;
  const expNum = Number(exp);
  if (!Number.isInteger(expNum) || expNum * 1000 < now) return false;
  const expected = Buffer.from(sign(path, expNum));
  const given = Buffer.from(sig);
  return expected.length === given.length && timingSafeEqual(expected, given);
}

/** Middleware placé devant le static /uploads. */
export function requireSignedMedia(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  const path = PREFIX + req.path.replace(/^\//, '');
  if (isValidMediaSignature(path, req.query.exp, req.query.sig)) return next();
  res.status(403).json({ statusCode: 403, message: 'Forbidden' });
}

@Injectable()
export class SignMediaInterceptor implements NestInterceptor {
  intercept(_context: ExecutionContext, next: CallHandler) {
    return next.handle().pipe(map((body: unknown) => signMediaUrls(body)));
  }
}
