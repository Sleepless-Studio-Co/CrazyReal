import {
  ConflictException,
  HttpException,
  Injectable,
  InternalServerErrorException,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { StreakService } from '../streak/streak.service';
import * as bcrypt from 'bcrypt';
import {
  formatPostWithUpvotes,
  postIncludeWithUpvotes,
} from '../posts/post.utils';
import type { DeviceTokenDto } from './dto/device-token.dto';
import {
  getViewerRelations,
  visiblePostWhere,
} from '../posts/post-visibility';
import { deleteUploadedFiles } from '../media/media-files';

const USER_SELECT = {
  id: true,
  email: true,
  username: true,
  avatarUrl: true,
  avatarKey: true,
  isPrivate: true,
  notifyGroupMessages: true,
  notifyChallengeReminders: true,
  notifyFriendRequests: true,
  notifyNewChallenges: true,
  isBanned: true,
  banReason: true,
  bannedAt: true,
  createdAt: true,
} as const;

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly streakService: StreakService,
  ) {}

  async registerDeviceToken(userId: number, deviceToken: DeviceTokenDto) {
    return this.prisma.deviceToken.upsert({
      where: { token: deviceToken.token },
      update: { userId, platform: deviceToken.platform },
      create: {
        userId,
        token: deviceToken.token,
        platform: deviceToken.platform,
      },
    });
  }

  async removeDeviceToken(userId: number, token: string) {
    await this.prisma.deviceToken.deleteMany({ where: { userId, token } });
    return { success: true };
  }

  private handlePrismaError(error: unknown): never {
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      if (error.code === 'P2002') {
        const target = error.meta?.target;
        const fields = Array.isArray(target)
          ? target.join(',')
          : String(target ?? '');

        if (fields.includes('email')) {
          throw new ConflictException('mail already in use');
        }

        if (fields.includes('username')) {
          throw new ConflictException('username already in use');
        }

        throw new ConflictException('unique constraint violation');
      }

      if (error.code === 'P2025') {
        throw new NotFoundException('user not found');
      }
    }

    // Domain exceptions (e.g. NotFoundException from findPublicProfile) must
    // propagate as-is instead of being remapped to a 500.
    if (error instanceof HttpException) {
      throw error;
    }

    throw new InternalServerErrorException('Database operation failed');
  }

  /**
   * Emails and usernames are unique regardless of case: `Bob` and `bob`, or
   * `BOB@x.fr` and `bob@x.fr`, used to be two different accounts.
   */
  private async assertIdentityAvailable(
    identity: { email?: string; username?: string },
    exceptUserId?: number,
  ) {
    const or: Prisma.UserWhereInput[] = [];
    if (identity.email) {
      or.push({ email: { equals: identity.email, mode: 'insensitive' } });
    }
    if (identity.username) {
      or.push({ username: { equals: identity.username, mode: 'insensitive' } });
    }
    if (or.length === 0) return;

    const clash = await this.prisma.user.findFirst({
      where: {
        OR: or,
        ...(exceptUserId !== undefined ? { NOT: { id: exceptUserId } } : {}),
      },
      select: { email: true, username: true },
    });
    if (!clash) return;
    if (
      identity.email &&
      clash.email.toLowerCase() === identity.email.toLowerCase()
    ) {
      throw new ConflictException('mail already in use');
    }
    throw new ConflictException('username already in use');
  }

  async create(email: string, password: string, username: string) {
    try {
      await this.assertIdentityAvailable({ email, username });
      const hashedPassword = await bcrypt.hash(password, 10);

      return await this.prisma.user.create({
        data: {
          email,
          password: hashedPassword,
          username,
        },
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          isBanned: true,
          banReason: true,
          bannedAt: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async findByEmail(email: string) {
    try {
      // Emails are case-insensitive, so a Google account can be linked to an
      // existing password account even when the stored casing differs.
      return await this.prisma.user.findFirst({
        where: {
          email: { equals: email.trim(), mode: 'insensitive' },
        },
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async findByGoogleId(googleId: string) {
    try {
      return await this.prisma.user.findUnique({
        where: { googleId },
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async findByUsername(username: string) {
    try {
      return await this.prisma.user.findFirst({
        where: { username: { equals: username, mode: 'insensitive' } },
        select: { id: true },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  /** Builds a unique username close to [base] by appending a numeric suffix. */
  async generateUniqueUsername(base: string): Promise<string> {
    const cleaned = base
      .toLowerCase()
      .replace(/[^a-z0-9_.]/g, '')
      .slice(0, 20);
    // Same rule as registration: at least 3 characters.
    const sanitized = cleaned.length === 0 ? 'user' : cleaned.padEnd(3, '_');

    let candidate = sanitized;
    let suffix = 1;
    while (await this.findByUsername(candidate)) {
      suffix += 1;
      const suffixText = String(suffix);
      candidate = `${sanitized.slice(0, 24 - suffixText.length)}${suffixText}`;
    }
    return candidate;
  }

  /**
   * Creates a password-less account for a user signing in with Google.
   * Google has already verified the email address, so it is marked verified.
   */
  async createGoogleUser(params: {
    email: string;
    username: string;
    googleId: string;
    avatarUrl?: string | null;
  }) {
    try {
      const username = await this.generateUniqueUsername(params.username);
      return await this.prisma.user.create({
        data: {
          email: params.email,
          username,
          googleId: params.googleId,
          avatarUrl: params.avatarUrl ?? null,
          emailVerified: true,
          emailVerifiedAt: new Date(),
        },
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  /** Links an existing password account to a Google account. */
  async linkGoogleAccount(
    userId: number,
    updates: { googleId: string; avatarUrl?: string | null },
  ) {
    try {
      const existing = await this.findById(userId);

      const data: Prisma.UserUpdateInput = {
        googleId: updates.googleId,
        emailVerified: true,
        emailVerifiedAt: new Date(),
      };

      // Only adopt the Google picture when the user has no avatar yet.
      if (!existing?.avatarUrl && updates.avatarUrl) {
        data.avatarUrl = updates.avatarUrl;
      }

      return await this.prisma.user.update({
        where: { id: userId },
        data,
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          isBanned: true,
          banReason: true,
          bannedAt: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async findByEmailWithPassword(email: string) {
    try {
      // Exact match first (older accounts may differ only by case), then a
      // case-insensitive lookup so `Bob@X.fr` can log into `bob@x.fr`.
      const exact = await this.prisma.user.findUnique({
        where: { email },
        select: { id: true },
      });
      return await this.prisma.user.findFirst({
        where: exact
          ? { id: exact.id }
          : { email: { equals: email, mode: 'insensitive' } },
        select: {
          id: true,
          email: true,
          username: true,
          password: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          isBanned: true,
          banReason: true,
          bannedAt: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async findById(id: number) {
    try {
      return await this.prisma.user.findUnique({
        where: { id },
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          notifyGroupMessages: true,
          notifyChallengeReminders: true,
          notifyFriendRequests: true,
          notifyNewChallenges: true,
          isBanned: true,
          banReason: true,
          bannedAt: true,
          emailVerified: true,
          createdAt: true,
          role: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async findAll() {
    try {
      return this.prisma.user.findMany({
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async searchByUsername(query: string, requesterId: number) {
    try {
      const users = await this.prisma.user.findMany({
        where: {
          username: { contains: query, mode: 'insensitive' },
          NOT: { id: requesterId },
        },
        select: {
          id: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
        },
        orderBy: { username: 'asc' },
        take: 20,
      });

      const visibleUsers: typeof users = [];
      for (const user of users) {
        const blockedCount = await this.prisma.friendship.count({
          where: {
            status: 'BLOCKED',
            OR: [
              { userId: requesterId, friendId: user.id },
              { userId: user.id, friendId: requesterId },
            ],
          },
        });
        if (blockedCount === 0) visibleUsers.push(user);
      }

      return visibleUsers;
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async updateProfile(
    userId: number,
    updates: {
      email?: string;
      username?: string;
      emailVerified?: boolean;
      emailVerifiedAt?: Date | null;
    },
  ) {
    try {
      await this.assertIdentityAvailable(
        { email: updates.email, username: updates.username },
        userId,
      );
      return await this.prisma.user.update({
        where: { id: userId },
        data: updates,
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async updateAvatar(
    userId: number,
    updates: { avatarUrl?: string | null; avatarKey?: string | null },
  ) {
    try {
      return await this.prisma.user.update({
        where: { id: userId },
        data: updates,
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async updatePrivacy(userId: number, isPrivate: boolean) {
    try {
      return await this.prisma.user.update({
        where: { id: userId },
        data: { isPrivate },
        select: {
          id: true,
          email: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          emailVerified: true,
          createdAt: true,
        },
      });
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async updateNotifications(
    userId: number,
    updates: {
      notifyGroupMessages: boolean;
      notifyChallengeReminders: boolean;
      notifyFriendRequests: boolean;
      notifyNewChallenges: boolean;
    },
  ) {
    return this.prisma.user.update({
      where: { id: userId },
      data: updates,
      select: USER_SELECT,
    });
  }

  async deleteAccount(userId: number) {
    try {
      const user = await this.prisma.user.findUnique({
        where: { id: userId },
        select: { avatarUrl: true, posts: { select: { photoUrl: true } } },
      });
      // Dependent rows (posts, messages, participants, friendships, upvotes,
      // refresh tokens) are removed by ON DELETE CASCADE at the DB level.
      await this.prisma.user.delete({ where: { id: userId } });
      // The media files must go too (store policy: delete the user's data).
      await deleteUploadedFiles([
        user?.avatarUrl,
        ...(user?.posts ?? []).map((post) => post.photoUrl),
      ]);
    } catch (error) {
      this.handlePrismaError(error);
    }
  }

  async getAvatarUrl(userId: number): Promise<string | null> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { avatarUrl: true },
    });
    return user?.avatarUrl ?? null;
  }

  async findPublicProfile(targetId: number, requesterId: number) {
    try {
      const target = await this.prisma.user.findUnique({
        where: { id: targetId },
        select: {
          id: true,
          username: true,
          avatarUrl: true,
          avatarKey: true,
          isPrivate: true,
          createdAt: true,
        },
      });

      if (!target) {
        throw new NotFoundException('user not found');
      }

      const isSelf = target.id === requesterId;
      const relation = isSelf
        ? null
        : await this.prisma.friendship.findFirst({
            where: {
              OR: [
                { userId: requesterId, friendId: targetId },
                { userId: targetId, friendId: requesterId },
              ],
            },
            select: { status: true },
          });
      const friendshipStatus = relation?.status ?? null;
      const isFriend = isSelf || friendshipStatus === 'ACCEPTED';

      const isBlocked =
        !isFriend &&
        (await this.prisma.friendship.count({
          where: {
            status: 'BLOCKED',
            OR: [
              { userId: requesterId, friendId: targetId },
              { userId: targetId, friendId: requesterId },
            ],
          },
        })) > 0;

      if (isBlocked) {
        return {
          id: target.id,
          username: target.username,
          avatarUrl: target.avatarUrl,
          avatarKey: target.avatarKey,
          isPrivate: true,
          isFriend: false,
          isSelf: false,
          friendCount: 0,
          posts: [],
        };
      }
      // ponytail: "abonnés" = amis acceptés, the app has no follow model.
      const friendCount = await this.prisma.friendship.count({
        where: {
          status: 'ACCEPTED',
          OR: [{ userId: targetId }, { friendId: targetId }],
        },
      });

      if (target.isPrivate && !isFriend) {
        return {
          id: target.id,
          username: target.username,
          avatarUrl: target.avatarUrl,
          avatarKey: target.avatarKey,
          isPrivate: true,
          isFriend: false,
          isSelf: false,
          friendshipStatus,
          friendCount,
          posts: [],
        };
      }

      // Group-challenge posts stay inside their group feed.
      const [posts, streak] = await Promise.all([
        getViewerRelations(this.prisma, requesterId).then((relations) =>
          this.prisma.post.findMany({
            where: {
              AND: [
                visiblePostWhere(requesterId, relations),
                { userId: targetId, challenge: { conversationId: null } },
              ],
            },
            orderBy: { createdAt: 'desc' },
            include: postIncludeWithUpvotes(requesterId),
          }),
        ),
        // The streak is a bonus on the public profile: never fail the whole
        // profile because its computation failed.
        this.streakService.getStreakForUser(targetId).catch(() => null),
      ]);

      return {
        ...target,
        isFriend,
        isSelf,
        friendshipStatus,
        friendCount,
        streak,
        // Arrow function: map would otherwise pass the index as userId.
        posts: posts.map((post) => formatPostWithUpvotes(post, requesterId)),
      };
    } catch (error) {
      if (error instanceof NotFoundException) throw error;
      this.handlePrismaError(error);
    }
  }
}
