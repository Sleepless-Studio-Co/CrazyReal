import { ConflictException, UnauthorizedException } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { AuthService, hashRefreshToken } from './auth.service';
import { UsersService } from '../users/users.service';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../prisma/prisma.service';
import { EmailVerificationService } from './email-verification.service';
import { GoogleAuthService } from './google-auth.service';
import * as bcrypt from 'bcrypt';

describe('AuthService', () => {
  let service: AuthService;

  const usersServiceMock = {
    findByEmail: jest.fn(),
    create: jest.fn(),
    findByEmailWithPassword: jest.fn(),
    findById: jest.fn(),
    findByGoogleId: jest.fn(),
    linkGoogleAccount: jest.fn(),
    createGoogleUser: jest.fn(),
  };

  const jwtServiceMock = {
    sign: jest.fn(),
  };

  const configServiceMock = {
    get: jest.fn(),
  };

  const prismaServiceMock = {
    refreshToken: {
      create: jest.fn(),
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      updateMany: jest.fn(),
      deleteMany: jest.fn(),
    },
  };

  const emailVerificationServiceMock = {
    createAndSend: jest.fn(),
    verify: jest.fn(),
    resendForUser: jest.fn(),
  };

  const googleAuthServiceMock = {
    verify: jest.fn(),
  };

  beforeEach(async () => {
    jest.clearAllMocks();

    configServiceMock.get.mockImplementation((key: string) => {
      if (key === 'JWT_REFRESH_EXPIRATION') {
        return '30';
      }
      return undefined;
    });

    jwtServiceMock.sign.mockReturnValue('access-token');
    prismaServiceMock.refreshToken.create.mockResolvedValue({});
    emailVerificationServiceMock.createAndSend.mockResolvedValue(undefined);

    const module: TestingModule = await Test.createTestingModule({
      providers: [
        AuthService,
        {
          provide: UsersService,
          useValue: usersServiceMock,
        },
        {
          provide: JwtService,
          useValue: jwtServiceMock,
        },
        {
          provide: ConfigService,
          useValue: configServiceMock,
        },
        {
          provide: PrismaService,
          useValue: prismaServiceMock,
        },
        {
          provide: EmailVerificationService,
          useValue: emailVerificationServiceMock,
        },
        {
          provide: GoogleAuthService,
          useValue: googleAuthServiceMock,
        },
      ],
    }).compile();

    service = module.get<AuthService>(AuthService);
  });

  describe('register', () => {
    it('should register a user successfully', async () => {
      usersServiceMock.create.mockResolvedValue({
        id: 1,
        email: 'john@example.com',
        username: 'john',
        isPrivate: false,
      });

      const result = await service.register(
        'john@example.com',
        'StrongPassword123!',
        'john',
      );

      expect(result).toEqual({
        access_token: 'access-token',
        refresh_token: expect.any(String),
        user: {
          id: 1,
          email: 'john@example.com',
          username: 'john',
          isPrivate: false,
        },
      });
      expect(usersServiceMock.create).toHaveBeenCalledWith(
        'john@example.com',
        'StrongPassword123!',
        'john',
      );
      expect(jwtServiceMock.sign).toHaveBeenCalledWith({
        email: 'john@example.com',
        sub: 1,
        username: 'john',
      });
      expect(prismaServiceMock.refreshToken.create).toHaveBeenCalledWith({
        data: {
          token: expect.any(String),
          userId: 1,
          expiresAt: expect.any(Date),
        },
      });
    });

    it('should throw ConflictException when email is already used', async () => {
      // UsersService.create is the single source of truth for the P2002 → 409 mapping.
      usersServiceMock.create.mockRejectedValue(
        new ConflictException('mail already in use'),
      );

      await expect(
        service.register('john@example.com', 'StrongPassword123!', 'john'),
      ).rejects.toThrow(ConflictException);

      expect(jwtServiceMock.sign).not.toHaveBeenCalled();
      expect(prismaServiceMock.refreshToken.create).not.toHaveBeenCalled();
    });
  });

  describe('login', () => {
    it('should login successfully with valid credentials', async () => {
      const hashedPassword = await bcrypt.hash('StrongPassword123!', 10);
      usersServiceMock.findByEmailWithPassword.mockResolvedValue({
        id: 2,
        email: 'jane@example.com',
        username: 'jane',
        password: hashedPassword,
        isPrivate: false,
      });

      const result = await service.login(
        'jane@example.com',
        'StrongPassword123!',
      );

      expect(result).toEqual({
        access_token: 'access-token',
        refresh_token: expect.any(String),
        user: {
          id: 2,
          email: 'jane@example.com',
          username: 'jane',
          isPrivate: false,
        },
      });
      expect(jwtServiceMock.sign).toHaveBeenCalledWith({
        email: 'jane@example.com',
        sub: 2,
        username: 'jane',
      });
    });

    it('should throw UnauthorizedException with invalid credentials', async () => {
      const hashedPassword = await bcrypt.hash('StrongPassword123!', 10);
      usersServiceMock.findByEmailWithPassword.mockResolvedValue({
        id: 2,
        email: 'jane@example.com',
        username: 'jane',
        password: hashedPassword,
      });

      await expect(
        service.login('jane@example.com', 'wrong-password'),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('includes the privacy setting in the current profile', async () => {
      usersServiceMock.findById.mockResolvedValue({
        id: 3,
        email: 'private@example.com',
        username: 'private-user',
        isPrivate: true,
        emailVerified: true,
        createdAt: new Date('2026-01-01'),
      });

      await expect(service.getMe(3)).resolves.toEqual(
        expect.objectContaining({
          id: 3,
          isPrivate: true,
        }),
      );
    });
  });

  describe('googleLogin', () => {
    const profile = {
      googleId: 'google-123',
      email: 'new@example.com',
      emailVerified: true,
      name: 'New User',
      picture: 'https://example.com/pic.png',
    };

    it('creates a new account when no account matches', async () => {
      googleAuthServiceMock.verify.mockResolvedValue(profile);
      usersServiceMock.findByGoogleId.mockResolvedValue(null);
      usersServiceMock.findByEmail.mockResolvedValue(null);
      usersServiceMock.createGoogleUser.mockResolvedValue({
        id: 5,
        email: 'new@example.com',
        username: 'newuser',
        avatarUrl: 'https://example.com/pic.png',
        avatarKey: null,
        isPrivate: false,
        emailVerified: true,
      });

      const result = await service.googleLogin('id-token');

      expect(result.access_token).toBe('access-token');
      expect(result.refresh_token).toEqual(expect.any(String));
      expect(result.user).toEqual({
        id: 5,
        email: 'new@example.com',
        username: 'newuser',
        avatarUrl: 'https://example.com/pic.png',
        avatarKey: null,
        isPrivate: false,
        emailVerified: true,
      });
      expect(usersServiceMock.createGoogleUser).toHaveBeenCalledWith({
        email: 'new@example.com',
        username: 'New User',
        googleId: 'google-123',
        avatarUrl: 'https://example.com/pic.png',
      });
    });

    it('links an existing email account to the Google identity', async () => {
      googleAuthServiceMock.verify.mockResolvedValue(profile);
      usersServiceMock.findByGoogleId.mockResolvedValue(null);
      usersServiceMock.findByEmail.mockResolvedValue({
        id: 7,
        email: 'new@example.com',
      });
      usersServiceMock.linkGoogleAccount.mockResolvedValue({
        id: 7,
        email: 'new@example.com',
        username: 'existing',
        avatarUrl: null,
        avatarKey: null,
        isPrivate: false,
        emailVerified: true,
      });

      const result = await service.googleLogin('id-token');

      expect(result.user.id).toBe(7);
      expect(result.user.isPrivate).toBe(false);
      expect(usersServiceMock.linkGoogleAccount).toHaveBeenCalledWith(7, {
        googleId: 'google-123',
        avatarUrl: 'https://example.com/pic.png',
      });
      expect(usersServiceMock.createGoogleUser).not.toHaveBeenCalled();
    });

    it('signs in directly when the Google id is already linked', async () => {
      googleAuthServiceMock.verify.mockResolvedValue(profile);
      usersServiceMock.findByGoogleId.mockResolvedValue({
        id: 9,
        email: 'new@example.com',
        username: 'linked',
        avatarUrl: null,
        avatarKey: null,
        isPrivate: true,
        emailVerified: true,
      });

      const result = await service.googleLogin('id-token');

      expect(result.user.id).toBe(9);
      expect(result.user.isPrivate).toBe(true);
      expect(usersServiceMock.findByEmail).not.toHaveBeenCalled();
    });

    it('rejects when the Google token is invalid', async () => {
      googleAuthServiceMock.verify.mockRejectedValue(
        new UnauthorizedException('Invalid Google token'),
      );

      await expect(service.googleLogin('bad-token')).rejects.toThrow(
        UnauthorizedException,
      );
      expect(jwtServiceMock.sign).not.toHaveBeenCalled();
    });

    it('rejects unverified Google emails', async () => {
      googleAuthServiceMock.verify.mockResolvedValue({
        ...profile,
        emailVerified: false,
      });

      await expect(service.googleLogin('id-token')).rejects.toThrow(
        UnauthorizedException,
      );
      expect(usersServiceMock.findByGoogleId).not.toHaveBeenCalled();
    });
  });

  describe('refresh tokens', () => {
    const user = { id: 1, email: 'a@b.fr', username: 'alice' };
    const record = (fields: Record<string, unknown> = {}) => ({
      id: 5,
      userId: 1,
      user,
      isRevoked: false,
      revokedAt: null,
      expiresAt: new Date(Date.now() + 86_400_000),
      ...fields,
    });

    it('stores only the SHA-256 of the token handed to the client', async () => {
      usersServiceMock.create.mockResolvedValue({ ...user, isPrivate: false });
      const { refresh_token } = await service.register(
        'a@b.fr',
        'password123',
        'alice',
      );

      const stored =
        prismaServiceMock.refreshToken.create.mock.calls[0][0].data.token;
      expect(stored).not.toBe(refresh_token);
      expect(stored).toBe(hashRefreshToken(refresh_token));
    });

    it('rotates: revokes the presented token and returns a new one', async () => {
      prismaServiceMock.refreshToken.findFirst.mockResolvedValue(record());
      prismaServiceMock.refreshToken.updateMany.mockResolvedValue({ count: 1 });

      const result = await service.refresh('raw-token');

      expect(prismaServiceMock.refreshToken.findFirst).toHaveBeenCalledWith(
        expect.objectContaining({
          where: {
            token: { in: [hashRefreshToken('raw-token'), 'raw-token'] },
          },
        }),
      );
      expect(prismaServiceMock.refreshToken.updateMany).toHaveBeenCalledWith({
        where: { id: 5, isRevoked: false },
        data: { isRevoked: true, revokedAt: expect.any(Date) },
      });
      expect(result).toEqual({
        access_token: 'access-token',
        refresh_token: expect.any(String),
      });
      expect(result.refresh_token).not.toBe('raw-token');
    });

    it('revokes every session when an old rotated token is replayed', async () => {
      prismaServiceMock.refreshToken.findFirst.mockResolvedValue(
        record({
          isRevoked: true,
          revokedAt: new Date(Date.now() - 10 * 60_000),
        }),
      );

      await expect(service.refresh('stolen')).rejects.toThrow(
        'Invalid refresh token',
      );
      expect(prismaServiceMock.refreshToken.updateMany).toHaveBeenCalledWith({
        where: { userId: 1, isRevoked: false },
        data: { isRevoked: true, revokedAt: expect.any(Date) },
      });
    });

    it('does not punish two refreshes racing within the grace period', async () => {
      prismaServiceMock.refreshToken.findFirst.mockResolvedValue(
        record({ isRevoked: true, revokedAt: new Date(Date.now() - 5_000) }),
      );

      await expect(service.refresh('raced')).rejects.toThrow(
        'Invalid refresh token',
      );
      expect(prismaServiceMock.refreshToken.updateMany).not.toHaveBeenCalled();
    });

    it('can keep the old non-rotating behaviour (REFRESH_TOKEN_ROTATION=false)', async () => {
      configServiceMock.get.mockImplementation((key: string) =>
        key === 'REFRESH_TOKEN_ROTATION' ? 'false' : undefined,
      );
      prismaServiceMock.refreshToken.findFirst.mockResolvedValue(record());

      await expect(service.refresh('raw')).resolves.toEqual({
        access_token: 'access-token',
      });
      expect(prismaServiceMock.refreshToken.updateMany).not.toHaveBeenCalled();
    });

    it('logout only revokes a token belonging to the caller', async () => {
      await service.revokeRefreshToken('raw', 1);
      expect(prismaServiceMock.refreshToken.updateMany).toHaveBeenCalledWith({
        where: { token: { in: [hashRefreshToken('raw'), 'raw'] }, userId: 1 },
        data: { isRevoked: true, revokedAt: expect.any(Date) },
      });
    });
  });
});
