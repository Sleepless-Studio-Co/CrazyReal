import { MediaUrlSigner } from './media-url.signer';
import { detectMediaKind } from './media-files';

describe('MediaUrlSigner', () => {
  const signer = new MediaUrlSigner({
    get: () => undefined,
    getOrThrow: () => 'jwt-secret',
  } as any);
  const now = Date.UTC(2026, 11, 15, 10);

  const parse = (url: string) => {
    const [path, query] = url.split('?');
    const params = new URLSearchParams(query);
    return { path, exp: params.get('exp')!, sig: params.get('sig')! };
  };

  it('signs post media and verifies the signature', () => {
    const { path, exp, sig } = parse(signer.sign('/uploads/image-1.jpg', now));
    expect(path).toBe('/uploads/image-1.jpg');
    expect(signer.verify('image-1.jpg', exp, sig, now)).toBe(true);
  });

  it('rejects a missing, forged, expired or reused-on-another-file signature', () => {
    const { exp, sig } = parse(signer.sign('/uploads/image-1.jpg', now));
    expect(signer.verify('image-1.jpg', undefined, undefined, now)).toBe(false);
    expect(signer.verify('image-1.jpg', exp, 'x'.repeat(sig.length), now)).toBe(
      false,
    );
    expect(signer.verify('image-2.jpg', exp, sig, now)).toBe(false);
    expect(signer.verify('image-1.jpg', exp, sig, Number(exp) + 1)).toBe(false);
  });

  it('keeps the same URL within a 12 h window and lets it live 12 to 24 h', () => {
    const first = signer.sign('/uploads/v.mp4', now);
    expect(signer.sign('/uploads/v.mp4', now + 60_000)).toBe(first);
    const exp = Number(parse(first).exp);
    expect(exp - now).toBeGreaterThan(12 * 3600 * 1000);
    expect(exp - now).toBeLessThanOrEqual(24 * 3600 * 1000);
  });

  it('leaves avatars, external URLs and other strings alone', () => {
    expect(signer.sign('/uploads/avatar-1.png')).toBe('/uploads/avatar-1.png');
    expect(signer.verify('avatar-1.png', undefined, undefined)).toBe(true);
    expect(signer.sign('https://lh3.googleusercontent.com/a.png')).toBe(
      'https://lh3.googleusercontent.com/a.png',
    );
    expect(signer.sign('hello')).toBe('hello');
  });

  it('signs nested response bodies without touching dates', () => {
    const createdAt = new Date();
    const body = [
      { photoUrl: '/uploads/a.jpg', createdAt, user: { avatarUrl: null } },
    ];
    const signed = signer.signDeep(body);
    expect(signed[0].photoUrl).toMatch(/\?exp=/);
    expect(signed[0].createdAt).toBe(createdAt);
    expect(body[0].photoUrl).toBe('/uploads/a.jpg'); // input untouched
  });
});

describe('detectMediaKind', () => {
  const bytes = (...values: number[]) => Buffer.from(values);
  const ascii = (prefix: number[], text: string) =>
    Buffer.concat([Buffer.from(prefix), Buffer.from(text, 'latin1')]);

  it.each([
    ['JPEG', bytes(0xff, 0xd8, 0xff, 0xe0), 'image'],
    ['PNG', bytes(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a), 'image'],
    ['GIF', Buffer.from('GIF89a'), 'image'],
    ['WebP', Buffer.from('RIFF\0\0\0\0WEBPVP8 '), 'image'],
    ['HEIC', ascii([0, 0, 0, 0x18], 'ftypheic'), 'image'],
    ['MP4', ascii([0, 0, 0, 0x18], 'ftypisom'), 'video'],
    ['MOV', ascii([0, 0, 0, 0x14], 'ftypqt  '), 'video'],
    ['WebM', bytes(0x1a, 0x45, 0xdf, 0xa3), 'video'],
    ['HTML', Buffer.from('<html><script>'), null],
    ['empty', Buffer.alloc(0), null],
  ])('%s → %s', (_name, head, expected) => {
    expect(detectMediaKind(head)).toBe(expected);
  });
});
