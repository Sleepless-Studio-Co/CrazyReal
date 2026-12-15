import { PrismaService } from '../prisma/prisma.service';
import {
  Injectable,
  BadRequestException,
  ForbiddenException,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import {
  formatPostWithUpvotes,
  postIncludeWithUpvotes,
} from '../posts/post.utils';
import { NotificationGateway } from '../bootstrap/notification.gateway';
import { PushService } from '../bootstrap/push.service';
import { deleteUploadedFiles } from '../media/media-files';

const MAX_GROUP_MEMBERS = 50;

@Injectable()
export class ChatService {
  constructor(
    private prisma: PrismaService,
    private notificationGateway: NotificationGateway,
    @Optional() private pushService?: PushService,
  ) {}

  async getConversationIdsForUser(userId: number): Promise<number[]> {
    const participations = await this.prisma.participant.findMany({
      where: { userId },
      select: { conversationId: true },
    });
    return participations.map((p) => p.conversationId);
  }

  async getParticipantIds(conversationId: number): Promise<number[]> {
    const participants = await this.prisma.participant.findMany({
      where: { conversationId },
      select: { userId: true },
    });
    return participants.map((p) => p.userId);
  }

  async isParticipant(
    conversationId: number,
    userId: number,
  ): Promise<boolean> {
    const participant = await this.prisma.participant.findUnique({
      where: {
        userId_conversationId: {
          userId,
          conversationId,
        },
      },
    });

    return !!participant;
  }

  async getMembers(conversationId: number, userId: number) {
    const isParticipant = await this.isParticipant(conversationId, userId);
    if (!isParticipant) {
      throw new ForbiddenException("Tu n'as pas accès à ce groupe.");
    }

    return this.prisma.participant.findMany({
      where: { conversationId },
      orderBy: { joinedAt: 'asc' },
      include: {
        user: {
          select: {
            id: true,
            username: true,
            avatarUrl: true,
            avatarKey: true,
          },
        },
      },
    });
  }

  async createGroup(creatorId: number, name: string, participantIds: number[]) {
    const uniqueParticipantIds = [...new Set(participantIds)].filter(
      (id) => id !== creatorId,
    );
    const totalMembers = uniqueParticipantIds.length + 1;

    if (totalMembers < 2) {
      throw new BadRequestException('Un groupe doit avoir au moins 2 membres.');
    }

    if (totalMembers > MAX_GROUP_MEMBERS) {
      throw new BadRequestException(
        'Un groupe ne peut pas dépasser 50 membres.',
      );
    }

    await this.requireFriends(creatorId, uniqueParticipantIds);

    return this.prisma.conversation.create({
      data: {
        isGroup: true,
        name: name,
        participants: {
          create: [
            { userId: creatorId, role: 'ADMIN' },
            ...uniqueParticipantIds.map((id) => ({
              userId: id,
              role: 'MEMBER' as const,
            })),
          ],
        },
      },
      include: {
        participants: {
          include: {
            user: {
              select: {
                id: true,
                username: true,
                avatarUrl: true,
                avatarKey: true,
              },
            },
          },
        },
      },
    });
  }

  async getConversations(userId: number, page = 1, limit = 20) {
    const blockedUserIds = await this.getBlockedUserIds(userId);
    const conversationWhere =
      blockedUserIds.length === 0
        ? {
            participants: {
              some: {
                userId: userId,
              },
            },
          }
        : {
            OR: [
              {
                isGroup: true,
                participants: { some: { userId } },
              },
              {
                isGroup: false,
                participants: {
                  some: { userId },
                  none: { userId: { in: blockedUserIds } },
                },
              },
            ],
          };

    return this.prisma.conversation.findMany({
      where: conversationWhere,
      include: {
        participants: {
          include: {
            user: {
              select: {
                id: true,
                username: true,
                avatarUrl: true,
                avatarKey: true,
              },
            },
          },
        },
      },
      // Dernière activité d'abord (et non date de création du groupe).
      orderBy: [{ lastMessageAt: { sort: 'desc', nulls: 'last' } }, { createdAt: 'desc' }],
      skip: (page - 1) * limit,
      take: limit,
    });
  }

  async leaveGroup(conversationId: number, userId: number) {
    const conversation = await this.prisma.conversation.findUnique({
      where: { id: conversationId },
    });

    if (!conversation) {
      throw new NotFoundException('Conversation introuvable.');
    }

    if (!conversation.isGroup) {
      throw new BadRequestException(
        'Tu ne peux pas quitter une conversation privée.',
      );
    }

    const participant = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId, conversationId } },
    });

    if (!participant) {
      throw new ForbiddenException('Tu ne fais pas partie de ce groupe.');
    }

    await this.prisma.participant.delete({ where: { id: participant.id } });

    const remaining = await this.prisma.participant.findMany({
      where: { conversationId },
      orderBy: { joinedAt: 'asc' },
    });

    if (remaining.length === 0) {
      await this.prisma.conversation.delete({ where: { id: conversationId } });
      return { success: true, deleted: true };
    }

    const hasRemainingAdmin = remaining.some((p) => p.role === 'ADMIN');
    if (participant.role === 'ADMIN' && !hasRemainingAdmin) {
      await this.prisma.participant.update({
        where: { id: remaining[0].id },
        data: { role: 'ADMIN' },
      });
    }

    return { success: true, deleted: false };
  }

  /// Tous les ids doivent être des amis acceptés de `userId` — même règle à la
  /// création du groupe et à l'ajout de membres.
  private async requireFriends(userId: number, targetIds: number[]) {
    if (targetIds.length === 0) return;

    const acceptedFriendships = await this.prisma.friendship.findMany({
      where: {
        status: 'ACCEPTED',
        OR: [
          { userId: userId, friendId: { in: targetIds } },
          { friendId: userId, userId: { in: targetIds } },
        ],
      },
    });

    const friendIds = new Set(
      acceptedFriendships.map((f) =>
        f.userId === userId ? f.friendId : f.userId,
      ),
    );

    const invalidIds = targetIds.filter((id) => !friendIds.has(id));
    if (invalidIds.length > 0) {
      throw new BadRequestException(
        `Les utilisateurs suivants ne sont pas dans ta liste d'amis : ${invalidIds.join(', ')}.`,
      );
    }
  }

  async addMembers(
    conversationId: number,
    requesterId: number,
    userIds: number[],
  ) {
    await this.requireAdmin(conversationId, requesterId);

    await this.prisma.$transaction(async (tx) => {
      // Verrou sur la conversation : deux ajouts concurrents ne peuvent pas
      // lire le même effectif et dépasser MAX_GROUP_MEMBERS ensemble.
      await tx.$executeRaw`SELECT 1 FROM "Conversation" WHERE id = ${conversationId} FOR UPDATE`;

      const current = await tx.participant.findMany({
        where: { conversationId },
        select: { userId: true },
      });
      const currentIds = new Set(current.map((p) => p.userId));

      const toAdd = [...new Set(userIds)].filter((id) => !currentIds.has(id));
      if (toAdd.length === 0) {
        throw new BadRequestException(
          'Ces utilisateurs font déjà partie du groupe.',
        );
      }

      if (currentIds.size + toAdd.length > MAX_GROUP_MEMBERS) {
        throw new BadRequestException(
          'Un groupe ne peut pas dépasser 50 membres.',
        );
      }

      await this.requireFriends(requesterId, toAdd);

      await tx.participant.createMany({
        data: toAdd.map((userId) => ({
          userId,
          conversationId,
          role: 'MEMBER' as const,
        })),
        skipDuplicates: true,
      });
    });

    return this.getMembers(conversationId, requesterId);
  }

  private async requireAdmin(conversationId: number, userId: number) {
    const conversation = await this.prisma.conversation.findUnique({
      where: { id: conversationId },
    });

    if (!conversation) {
      throw new NotFoundException('Conversation introuvable.');
    }

    if (!conversation.isGroup) {
      throw new BadRequestException(
        "Cette action n'est possible que sur un groupe.",
      );
    }

    const requester = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId, conversationId } },
    });

    if (!requester || requester.role !== 'ADMIN') {
      throw new ForbiddenException(
        'Seul un admin du groupe peut effectuer cette action.',
      );
    }

    return conversation;
  }

  async removeMember(
    conversationId: number,
    requesterId: number,
    memberId: number,
  ) {
    await this.requireAdmin(conversationId, requesterId);

    if (memberId === requesterId) {
      throw new BadRequestException(
        'Utilise la sortie de groupe pour te retirer toi-même.',
      );
    }

    const participant = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId: memberId, conversationId } },
    });

    if (!participant) {
      throw new NotFoundException(
        'Cet utilisateur ne fait pas partie du groupe.',
      );
    }

    await this.prisma.participant.delete({ where: { id: participant.id } });
    return { success: true };
  }

  async promoteMember(
    conversationId: number,
    requesterId: number,
    memberId: number,
  ) {
    await this.requireAdmin(conversationId, requesterId);

    const participant = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId: memberId, conversationId } },
    });

    if (!participant) {
      throw new NotFoundException(
        'Cet utilisateur ne fait pas partie du groupe.',
      );
    }

    return this.prisma.participant.update({
      where: { id: participant.id },
      data: { role: 'ADMIN' },
    });
  }

  async demoteMember(
    conversationId: number,
    requesterId: number,
    memberId: number,
  ) {
    await this.requireAdmin(conversationId, requesterId);

    const participant = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId: memberId, conversationId } },
    });

    if (!participant) {
      throw new NotFoundException(
        'Cet utilisateur ne fait pas partie du groupe.',
      );
    }

    if (participant.role === 'MEMBER') {
      return participant;
    }

    const adminCount = await this.prisma.participant.count({
      where: { conversationId, role: 'ADMIN' },
    });

    if (adminCount <= 1) {
      throw new BadRequestException('Le groupe doit garder au moins un admin.');
    }

    return this.prisma.participant.update({
      where: { id: participant.id },
      data: { role: 'MEMBER' },
    });
  }

  async createGroupChallenge(
    conversationId: number,
    userId: number,
    title: string,
    description: string,
    endsAt: Date,
  ) {
    const isParticipant = await this.isParticipant(conversationId, userId);
    if (!isParticipant) {
      throw new ForbiddenException("Tu n'as pas accès à ce groupe.");
    }

    if (endsAt.getTime() <= Date.now()) {
      throw new BadRequestException('La date de fin doit être dans le futur.');
    }

    const challenge = await this.prisma.challenge.create({
      data: {
        title,
        description,
        conversationId,
        endsAt,
        creatorId: userId,
        // date = now : le défi démarre à sa création (fenêtre [date, endsAt]).
      },
    });

    const participants =
      (await this.prisma.participant.findMany({
        where: { conversationId },
        select: { userId: true },
      })) ?? [];
    await this.notificationGateway.sendToUsers(
      participants.map((participant) => participant.userId),
      'challengeCreated',
      {
        challengeId: challenge.id,
        challengeTitle: challenge.title,
        isGlobal: false,
      },
      'notifyNewChallenges',
    );
    await this.pushService?.sendToUsers(
      participants.map((participant) => participant.userId),
      'Nouveau défi',
      challenge.title,
      'challenges',
      {
        event: 'challengeCreated',
        challengeId: String(challenge.id),
        channelId: 'challenges',
      },
      'notifyNewChallenges',
    );
    return challenge;
  }

  async getGroupChallenges(conversationId: number, userId: number) {
    const participant = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId, conversationId } },
    });
    if (!participant) {
      throw new ForbiddenException("Tu n'as pas accès à ce groupe.");
    }

    const challenges = await this.prisma.challenge.findMany({
      where: { conversationId },
      orderBy: { date: 'desc' },
    });

    // `canDelete` évite au client de recalculer les droits (auteur ou admin).
    return challenges.map((challenge) => ({
      ...challenge,
      canDelete: participant.role === 'ADMIN' || challenge.creatorId === userId,
    }));
  }

  async deleteGroupChallenge(conversationId: number, challengeId: number, userId: number) {
    const participant = await this.prisma.participant.findUnique({
      where: { userId_conversationId: { userId, conversationId } },
    });
    if (!participant) {
      throw new ForbiddenException("Tu n'as pas accès à ce groupe.");
    }

    const challenge = await this.prisma.challenge.findUnique({
      where: { id: challengeId },
    });
    if (!challenge || challenge.conversationId !== conversationId) {
      throw new NotFoundException('Défi introuvable.');
    }

    if (participant.role !== 'ADMIN' && challenge.creatorId !== userId) {
      throw new ForbiddenException("Seul l'auteur du défi ou un admin du groupe peut le supprimer.");
    }

    // Post -> Challenge n'a pas de cascade : on retire les publications du défi
    // avec lui (les upvotes suivent par cascade).
    const posts = await this.prisma.post.findMany({
      where: { challengeId },
      select: { photoUrl: true },
    });
    await this.prisma.$transaction(async (tx) => {
      await tx.post.deleteMany({ where: { challengeId } });
      await tx.challenge.delete({ where: { id: challengeId } });
    });
    await deleteUploadedFiles(posts.map((post) => post.photoUrl));

    return { success: true };
  }

  async getGroupFeed(conversationId: number, userId: number) {
    const isParticipant = await this.isParticipant(conversationId, userId);
    if (!isParticipant) {
      throw new ForbiddenException("Tu n'as pas accès à ce groupe.");
    }

    const blockedUserIds = await this.getBlockedUserIds(userId);
    const posts = await this.prisma.post.findMany({
      where: {
        isGhosted: false,
        moderationStatus: { not: 'REMOVED' },
        challenge: { is: { conversationId } },
        ...(blockedUserIds.length > 0
          ? { userId: { notIn: blockedUserIds } }
          : {}),
      },
      orderBy: { createdAt: 'desc' },
      include: postIncludeWithUpvotes(userId),
    });

    return posts.map((post) => formatPostWithUpvotes(post, userId));
  }

  async sendMessage(conversationId: number, senderId: number, content: string) {
    const isParticipant = await this.prisma.participant.findUnique({
      where: {
        userId_conversationId: {
          userId: senderId,
          conversationId: conversationId,
        },
      },
    });

    if (!isParticipant) {
      throw new ForbiddenException(
        'Tu ne fais pas partie de cette discussion.',
      );
    }

    const blockedUserIds = await this.getBlockedUserIds(senderId);
    const hasBlockedParticipant = await this.prisma.participant.findFirst({
      where: {
        conversationId,
        userId: { in: blockedUserIds },
      },
    });
    if (hasBlockedParticipant) {
      throw new ForbiddenException('Tu ne peux plus écrire à cet utilisateur.');
    }

    const [message] = await this.prisma.$transaction([
      this.prisma.message.create({
      data: {
        content: content,
        senderId: senderId,
        conversationId: conversationId,
      },
      include: {
        sender: {
          select: {
            id: true,
            username: true,
            avatarUrl: true,
            avatarKey: true,
          },
        },
      },
      }),
      this.prisma.conversation.update({
        where: { id: conversationId },
        data: { lastMessageAt: new Date() },
      }),
    ]);

    const recipientIds = (
      await this.prisma.participant.findMany({
        where: {
          conversationId,
          userId: { not: senderId },
        },
        select: { userId: true },
      })
    ).map((participant) => participant.userId);

    await this.pushService?.sendToUsers(
      recipientIds,
      `Nouveau message de ${message.sender.username}`,
      message.content,
      'general',
      {
        event: 'newMessage',
        conversationId: String(conversationId),
        messageId: String(message.id),
        senderId: String(senderId),
        channelId: 'general',
      },
      'notifyGroupMessages',
    );

    return message;
  }

  async getMessages(
    conversationId: number,
    userId: number,
    limit = 30,
    cursor?: number,
    after?: number,
  ) {
    const isParticipant = await this.prisma.participant.findUnique({
      where: {
        userId_conversationId: {
          userId: userId,
          conversationId: conversationId,
        },
      },
    });

    if (!isParticipant) {
      throw new ForbiddenException("Tu n'as pas accès à ces messages.");
    }

    const idFilter = cursor
      ? { lt: cursor }
      : after
        ? { gt: after }
        : undefined;

    const messages = await this.prisma.message.findMany({
      where: {
        conversationId: conversationId,
        ...(idFilter ? { id: idFilter } : {}),
      },
      orderBy: { id: after ? 'asc' : 'desc' },
      take: limit,
      include: {
        sender: {
          select: {
            id: true,
            username: true,
            avatarUrl: true,
            avatarKey: true,
          },
        },
      },
    });

    // `after` already returns ascending (oldest→newest); cursor/initial need reversal
    return after ? messages : messages.reverse();
  }

  private async getBlockedUserIds(userId: number): Promise<number[]> {
    const blocked =
      (await this.prisma.friendship.findMany({
        where: {
          status: 'BLOCKED',
          OR: [{ userId }, { friendId: userId }],
        },
        select: { userId: true, friendId: true },
      })) ?? [];

    return blocked.map((relation) =>
      relation.userId === userId ? relation.friendId : relation.userId,
    );
  }
}
