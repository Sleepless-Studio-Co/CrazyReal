import {
  BadRequestException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { UsersService } from '../users/users.service';
import { PrismaService } from '../prisma/prisma.service';
import * as bcrypt from 'bcrypt';
import { createHash, randomBytes } from 'crypto';
import { JwtPayload } from './interfaces/jwt-payload.interface';
import {
  AuthUser,
  AuthUserWithPassword,
} from './interfaces/auth-user.interface';
import { EmailVerificationService } from './email-verification.service';
import { GoogleAuthService } from './google-auth.service';

// Two refreshes racing with the same token (app resuming, several requests)
// must not be mistaken for a stolen token being replayed.
const REFRESH_REUSE_GRACE_MS = 60_000;

export function hashRefreshToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

@Injectable()
export class AuthService {
  constructor(
    private usersService: UsersService,
    private jwtService: JwtService,
    private configService: ConfigService,
    private prisma: PrismaService,
    private emailVerificationService: EmailVerificationService,
    private googleAuthService: GoogleAuthService,
  ) {}

  async validateUser(
    email: string,
    password: string,
  ): Promise<AuthUser | null> {
    const user: AuthUserWithPassword | null =
      await this.usersService.findByEmailWithPassword(email);
    if (!user || !user.password) {
      // Unknown account or a password-less account (e.g. Google-only).
      return null;
    }

    const isPasswordValid = await bcrypt.compare(password, user.password);
    if (!isPasswordValid) {
      return null;
    }

    const { password: _password, ...result } = user;
    return result;
  }

  private async generateRefreshToken(userId: number): Promise<string> {
    const token = randomBytes(64).toString('hex');
    const expirationDays = parseInt(
      this.configService.get<string>('JWT_REFRESH_EXPIRATION') || '30',
      10,
    );
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + expirationDays);

    // Only the hash is stored: a database leak no longer hands out sessions.
    await this.prisma.refreshToken.create({
      data: {
        token: hashRefreshToken(token),
        userId,
        expiresAt,
      },
    });

    return token;
  }

  private generateAccessToken(
    user: Pick<AuthUser, 'id' | 'email' | 'username'>,
  ): string {
    const payload: JwtPayload = {
      email: user.email,
      sub: user.id,
      username: user.username,
    };
    return this.jwtService.sign(payload);
  }

  async register(email: string, password: string, username: string) {
    // UsersService.create maps P2002 → ConflictException (single source of truth).
    const newUser = await this.usersService.create(email, password, username);

    // Failures are handled inside the service so a mail outage never blocks account creation.
    await this.emailVerificationService.createAndSend({
      id: newUser.id,
      email: newUser.email,
      username: newUser.username,
    });

    const accessToken = this.generateAccessToken(newUser);
    const refreshToken = await this.generateRefreshToken(newUser.id);

    return {
      access_token: accessToken,
      refresh_token: refreshToken,
      user: {
        id: newUser.id,
        email: newUser.email,
        username: newUser.username,
        avatarUrl: newUser.avatarUrl,
        avatarKey: newUser.avatarKey,
        isPrivate: newUser.isPrivate,
        emailVerified: newUser.emailVerified,
      },
    };
  }

  async login(email: string, password: string) {
    const user = await this.validateUser(email, password);

    if (!user) {
      throw new UnauthorizedException('Email ou mot de passe incorrect');
    }

    const accessToken = this.generateAccessToken(user);
    const refreshToken = await this.generateRefreshToken(user.id);

    return {
      access_token: accessToken,
      refresh_token: refreshToken,
      user: {
        id: user.id,
        email: user.email,
        username: user.username,
        avatarUrl: user.avatarUrl,
        avatarKey: user.avatarKey,
        isPrivate: user.isPrivate,
        isBanned: user.isBanned,
        banReason: user.banReason,
        bannedAt: user.bannedAt,
        emailVerified: user.emailVerified,
      },
    };
  }

  /**
   * Signs in (or signs up) a user from a Google ID token. Existing accounts
   * sharing the same email are linked to the Google identity.
   */
  async googleLogin(idToken: string) {
    const profile = await this.googleAuthService.verify(idToken);

    if (!profile.emailVerified) {
      throw new UnauthorizedException('Google account email is not verified');
    }

    let user: AuthUser | null = await this.usersService.findByGoogleId(
      profile.googleId,
    );

    if (!user) {
      const existing = await this.usersService.findByEmail(profile.email);
      if (existing) {
        user = await this.usersService.linkGoogleAccount(existing.id, {
          googleId: profile.googleId,
          avatarUrl: profile.picture ?? null,
        });
      } else {
        user = await this.usersService.createGoogleUser({
          email: profile.email,
          username: profile.name || profile.email.split('@')[0],
          googleId: profile.googleId,
          avatarUrl: profile.picture ?? null,
        });
      }
    }

    if (!user) {
      throw new UnauthorizedException('Unable to sign in with Google');
    }

    const accessToken = this.generateAccessToken(user);
    const refreshToken = await this.generateRefreshToken(user.id);

    return {
      access_token: accessToken,
      refresh_token: refreshToken,
      user: {
        id: user.id,
        email: user.email,
        username: user.username,
        avatarUrl: user.avatarUrl,
        avatarKey: user.avatarKey,
        isPrivate: user.isPrivate,
        emailVerified: user.emailVerified,
      },
    };
  }

  async getMe(userId: number) {
    const user = await this.usersService.findById(userId);
    if (!user) {
      throw new UnauthorizedException('User not found');
    }
    return {
      id: user.id,
      email: user.email,
      username: user.username,
      avatarUrl: user.avatarUrl,
      avatarKey: user.avatarKey,
      isPrivate: user.isPrivate,
      notifyGroupMessages: user.notifyGroupMessages,
      notifyChallengeReminders: user.notifyChallengeReminders,
      notifyFriendRequests: user.notifyFriendRequests,
      notifyNewChallenges: user.notifyNewChallenges,
      isBanned: user.isBanned,
      banReason: user.banReason,
      bannedAt: user.bannedAt,
      emailVerified: user.emailVerified,
      createdAt: user.createdAt,
      role: user.role,
    };
  }

  async verifyEmail(token: string) {
    return this.emailVerificationService.verify(token);
  }

  async resendVerificationEmail(userId: number) {
    await this.emailVerificationService.resendForUser(userId);
    return { message: 'Verification email sent' };
  }

  private isValidEmail(email: string): boolean {
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
  }

  /**
   * Exchanges a refresh token for a new access token and, unless
   * REFRESH_TOKEN_ROTATION=false, a new refresh token (the old one is revoked).
   * Presenting an already-rotated token again means it leaked: every session
   * of the account is revoked.
   */
  async refresh(refreshToken: string) {
    const now = new Date();
    const tokenRecord = await this.prisma.refreshToken.findFirst({
      // Rows created before hashing still hold the raw token.
      where: { token: { in: [hashRefreshToken(refreshToken), refreshToken] } },
      include: {
        user: { select: { id: true, email: true, username: true } },
      },
    });

    if (!tokenRecord) {
      throw new UnauthorizedException('Invalid refresh token');
    }

    if (tokenRecord.isRevoked) {
      const revokedAt = tokenRecord.revokedAt?.getTime() ?? 0;
      if (now.getTime() - revokedAt > REFRESH_REUSE_GRACE_MS) {
        await this.revokeAllRefreshTokens(tokenRecord.userId);
      }
      throw new UnauthorizedException('Invalid refresh token');
    }

    if (now > tokenRecord.expiresAt) {
      throw new UnauthorizedException('Refresh token expired');
    }

    const accessToken = this.generateAccessToken(tokenRecord.user);
    if (this.configService.get<string>('REFRESH_TOKEN_ROTATION') === 'false') {
      return { access_token: accessToken };
    }

    // Conditional update: of two concurrent refreshes, only one rotates.
    const { count } = await this.prisma.refreshToken.updateMany({
      where: { id: tokenRecord.id, isRevoked: false },
      data: { isRevoked: true, revokedAt: now },
    });
    if (count === 0) {
      throw new UnauthorizedException('Invalid refresh token');
    }

    const newRefreshToken = await this.generateRefreshToken(tokenRecord.userId);
    // Housekeeping: expired rows are useless, even for reuse detection.
    await this.prisma.refreshToken.deleteMany({
      where: { userId: tokenRecord.userId, expiresAt: { lt: now } },
    });

    return {
      access_token: accessToken,
      refresh_token: newRefreshToken,
    };
  }

  private async revokeAllRefreshTokens(userId: number) {
    await this.prisma.refreshToken.updateMany({
      where: { userId, isRevoked: false },
      data: { isRevoked: true, revokedAt: new Date() },
    });
  }

  /** Revokes one of the user's own refresh tokens (logout). */
  async revokeRefreshToken(token: string, userId?: number) {
    await this.prisma.refreshToken.updateMany({
      where: {
        token: { in: [hashRefreshToken(token), token] },
        ...(userId !== undefined ? { userId } : {}),
      },
      data: { isRevoked: true, revokedAt: new Date() },
    });
  }

  async updateProfile(
    userId: number,
    updates: { email?: string; username?: string },
  ) {
    const normalizedEmail =
      typeof updates.email === 'string' ? updates.email.trim() : undefined;
    const normalizedUsername =
      typeof updates.username === 'string'
        ? updates.username.trim()
        : undefined;

    const payload: {
      email?: string;
      username?: string;
      emailVerified?: boolean;
      emailVerifiedAt?: Date | null;
    } = {};

    let emailChanged = false;

    if (normalizedEmail) {
      if (!this.isValidEmail(normalizedEmail)) {
        throw new BadRequestException('Invalid email');
      }
      const current = await this.usersService.findById(userId);
      if (current && current.email !== normalizedEmail) {
        payload.email = normalizedEmail;
        // A new address has to be re-verified.
        payload.emailVerified = false;
        payload.emailVerifiedAt = null;
        emailChanged = true;
      }
    }

    if (normalizedUsername) {
      payload.username = normalizedUsername;
    }

    if (Object.keys(payload).length === 0) {
      throw new BadRequestException('No changes provided');
    }

    const updatedUser = await this.usersService.updateProfile(userId, payload);

    if (emailChanged) {
      await this.emailVerificationService.createAndSend({
        id: updatedUser.id,
        email: updatedUser.email,
        username: updatedUser.username,
      });
    }

    const accessToken = this.generateAccessToken(updatedUser);

    return {
      access_token: accessToken,
      user: {
        id: updatedUser.id,
        email: updatedUser.email,
        username: updatedUser.username,
        avatarUrl: updatedUser.avatarUrl,
        avatarKey: updatedUser.avatarKey,
        emailVerified: updatedUser.emailVerified,
      },
    };
  }
}
