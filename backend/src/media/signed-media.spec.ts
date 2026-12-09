import {
  isValidMediaSignature,
  signMediaUrl,
  signMediaUrls,
} from './signed-media';

describe('signed media URLs (S2)', () => {
  beforeAll(() => (process.env.JWT_SECRET = 'test-secret'));

  const parse = (url: string) => {
    const u = new URL(url, 'http://x');
    return [
      u.pathname,
      u.searchParams.get('exp'),
      u.searchParams.get('sig'),
    ] as const;
  };

  it('accepts a URL signed by the API', () => {
    const [path, exp, sig] = parse(signMediaUrl('/uploads/a.jpg'));
    expect(isValidMediaSignature(path, exp, sig)).toBe(true);
  });

  it('rejects an unsigned, tampered or expired URL', () => {
    const [path, exp, sig] = parse(signMediaUrl('/uploads/a.jpg'));
    expect(isValidMediaSignature(path, undefined, undefined)).toBe(false);
    expect(isValidMediaSignature('/uploads/b.jpg', exp, sig)).toBe(false);
    expect(isValidMediaSignature(path, String(Number(exp) + 1), sig)).toBe(
      false,
    );
    expect(isValidMediaSignature(path, exp, sig, Number(exp) * 1000 + 1)).toBe(
      false,
    );
  });

  it('keeps the same URL during the week so image caches still work', () => {
    const monday = Date.UTC(2026, 0, 5, 1);
    expect(signMediaUrl('/uploads/a.jpg', monday)).toBe(
      signMediaUrl('/uploads/a.jpg', monday + 3600_000),
    );
  });

  it('signs nested response fields and leaves the rest untouched', () => {
    const date = new Date();
    const out = signMediaUrls({
      posts: [{ photoUrl: '/uploads/a.jpg', user: { avatarUrl: null } }],
      title: 'hello',
      createdAt: date,
    });
    expect(out.posts[0].photoUrl).toMatch(/^\/uploads\/a\.jpg\?exp=\d+&sig=/);
    expect(out.posts[0].user.avatarUrl).toBeNull();
    expect(out.title).toBe('hello');
    expect(out.createdAt).toBe(date);
  });
});
