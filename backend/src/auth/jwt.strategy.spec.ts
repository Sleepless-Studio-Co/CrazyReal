import { ForbiddenException, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtStrategy } from './jwt.strategy';

describe('JwtStrategy', () => {
  const configService = {
    getOrThrow: jest.fn().mockReturnValue('test-secret'),
  } as unknown as ConfigService;
  const findUnique = jest.fn();
  const strategy = new JwtStrategy(configService, {
    user: { findUnique },
  } as any);
  const payload = { sub: 7, email: 'a@b.com', username: 'alice' };
  const req = (method: string, path: string) => ({ method, path }) as any;

  it('builds a ValidatedUser from the JWT payload', async () => {
    findUnique.mockResolvedValue({ isBanned: false });
    await expect(
      strategy.validate(req('GET', '/posts'), payload),
    ).resolves.toEqual({ userId: 7, email: 'a@b.com', username: 'alice' });
  });

  it('rejects a deleted user', async () => {
    findUnique.mockResolvedValue(null);
    await expect(
      strategy.validate(req('GET', '/posts'), payload),
    ).rejects.toBeInstanceOf(UnauthorizedException);
  });

  it('rejects a banned user on regular routes', async () => {
    findUnique.mockResolvedValue({ isBanned: true });
    await expect(
      strategy.validate(req('POST', '/posts'), payload),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('lets a banned user read /auth/me and log out', async () => {
    findUnique.mockResolvedValue({ isBanned: true });
    await expect(
      strategy.validate(req('GET', '/auth/me'), payload),
    ).resolves.toMatchObject({ userId: 7 });
    await expect(
      strategy.validate(req('POST', '/auth/logout'), payload),
    ).resolves.toMatchObject({ userId: 7 });
  });
});
