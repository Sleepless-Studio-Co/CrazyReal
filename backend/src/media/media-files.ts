import 'dotenv/config';
import { promises as fs } from 'fs';
import { basename, join } from 'path';

// Configurable so production can point it at a dedicated volume.
export const UPLOADS_DIR =
  process.env.UPLOADS_DIR ?? join(process.cwd(), 'uploads');

export type MediaKind = 'image' | 'video';

const IMAGE_FTYP_BRANDS = new Set([
  'heic',
  'heix',
  'hevc',
  'hevx',
  'heim',
  'heis',
  'mif1',
  'msf1',
  'avif',
]);
const MOV_ATOMS = new Set(['moov', 'mdat', 'wide', 'free', 'skip', 'pnot']);

/**
 * Detects what a file really is from its first bytes, regardless of the
 * client-provided name and MIME type (a `x.jpg` containing HTML used to be
 * accepted and served).
 */
export function detectMediaKind(head: Buffer): MediaKind | null {
  const ascii = (start: number, end: number) =>
    head.subarray(start, end).toString('latin1');

  if (
    head.length >= 3 &&
    head[0] === 0xff &&
    head[1] === 0xd8 &&
    head[2] === 0xff
  ) {
    return 'image'; // JPEG
  }
  if (
    head.length >= 8 &&
    head
      .subarray(0, 8)
      .equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))
  ) {
    return 'image'; // PNG
  }
  if (ascii(0, 4) === 'GIF8') return 'image';
  if (ascii(0, 4) === 'RIFF' && ascii(8, 12) === 'WEBP') return 'image';
  if (head.length >= 4 && head.readUInt32BE(0) === 0x1a45dfa3) {
    return 'video'; // WebM / Matroska
  }
  if (ascii(4, 8) === 'ftyp') {
    return IMAGE_FTYP_BRANDS.has(ascii(8, 12)) ? 'image' : 'video'; // HEIF / MP4, MOV, 3GP
  }
  if (MOV_ATOMS.has(ascii(4, 8))) return 'video'; // old QuickTime
  return null;
}

export async function readMediaKind(path: string): Promise<MediaKind | null> {
  const handle = await fs.open(path, 'r');
  try {
    const head = Buffer.alloc(32);
    const { bytesRead } = await handle.read(head, 0, head.length, 0);
    return detectMediaKind(head.subarray(0, bytesRead));
  } finally {
    await handle.close();
  }
}

/** Deletes `/uploads/<file>` URLs from disk; missing files are ignored. */
export async function deleteUploadedFiles(
  urls: (string | null | undefined)[],
): Promise<void> {
  await Promise.all(
    urls.map(async (url) => {
      if (!url || !url.startsWith('/uploads/')) return;
      const fileName = basename(url.split('?')[0]);
      try {
        await fs.unlink(join(UPLOADS_DIR, fileName));
      } catch (error) {
        if ((error as NodeJS.ErrnoException)?.code !== 'ENOENT') {
          console.warn(`[media] could not delete ${fileName}`);
        }
      }
    }),
  );
}
