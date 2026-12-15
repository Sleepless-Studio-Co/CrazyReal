import { promises as fs } from 'fs';

/**
 * S9 : type réel d'un fichier d'après ses premiers octets, sans se fier à
 * l'extension ni au Content-Type envoyés par le client (un HTML nommé x.jpg
 * renvoie null).
 */
export type DetectedMedia = 'image' | 'video' | null;

// Marques ISO-BMFF (« ftyp ») qui désignent une image HEIF/HEIC, pas une vidéo.
const HEIF_BRANDS = [
  'heic',
  'heix',
  'heim',
  'heis',
  'hevc',
  'hevx',
  'mif1',
  'msf1',
];

export function detectMedia(head: Buffer): DetectedMedia {
  const ascii = (start: number, end: number) =>
    head.subarray(start, end).toString('latin1');

  if (head[0] === 0xff && head[1] === 0xd8 && head[2] === 0xff) return 'image'; // JPEG
  if (ascii(0, 8) === '\x89PNG\r\n\x1a\n') return 'image';
  if (ascii(0, 4) === 'RIFF' && ascii(8, 12) === 'WEBP') return 'image';
  if (ascii(0, 4) === 'GIF8') return 'image';
  if (ascii(4, 8) === 'ftyp') {
    return HEIF_BRANDS.includes(ascii(8, 12)) ? 'image' : 'video'; // MP4, MOV, 3GP
  }
  if (head.readUInt32BE(0) === 0x1a45dfa3) return 'video'; // WebM (EBML)
  return null;
}

export async function detectMediaFile(path: string): Promise<DetectedMedia> {
  const handle = await fs.open(path, 'r');
  try {
    const head = Buffer.alloc(16);
    await handle.read(head, 0, 16, 0);
    return detectMedia(head);
  } finally {
    await handle.close();
  }
}
