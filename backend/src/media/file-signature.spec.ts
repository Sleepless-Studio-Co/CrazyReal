import { detectMedia } from './file-signature';

const bytes = (...parts: (string | number[])[]) =>
  Buffer.concat(
    parts.map((p) =>
      typeof p === 'string' ? Buffer.from(p, 'latin1') : Buffer.from(p),
    ),
    16,
  );

describe('detectMedia (S9)', () => {
  it.each([
    ['jpeg', bytes([0xff, 0xd8, 0xff, 0xe0]), 'image'],
    ['png', bytes('\x89PNG\r\n\x1a\n'), 'image'],
    ['webp', bytes('RIFF\0\0\0\0WEBP'), 'image'],
    ['gif', bytes('GIF89a'), 'image'],
    ['heic', bytes('\0\0\0\x18ftypheic'), 'image'],
    ['mp4', bytes('\0\0\0\x18ftypisom'), 'video'],
    ['mov', bytes('\0\0\0\x14ftypqt  '), 'video'],
    ['webm', bytes([0x1a, 0x45, 0xdf, 0xa3]), 'video'],
    ['html renamed x.jpg', bytes('<!DOCTYPE html>'), null],
  ])('%s → %p', (_name, head, expected) => {
    expect(detectMedia(head)).toBe(expected);
  });
});
