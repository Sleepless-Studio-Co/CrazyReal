import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ForbiddenException,
  Optional,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationGateway } from '../bootstrap/notification.gateway';
import { PushService } from '../bootstrap/push.service';

// Only what another user may see: never email, role, ban or verification data.
const PUBLIC_USER_SELECT = {
  id: true,
  username: true,
  avatarUrl: true,
  avatarKey: true,
} as const;

@Injectable()
export class FriendsService {
  constructor(
    private prisma: PrismaService,
    private notificationGateway: NotificationGateway,
    @Optional() private pushService?: PushService,
  ) {}

  // 1. Envoyer une demande d'ami via le pseudo
  private findUserByUsername(username: string) {
    // Pseudos uniques sans tenir compte de la casse : « Bob » trouve « bob ».
    return this.prisma.user.findFirst({
      where: { username: { equals: username.trim(), mode: 'insensitive' } },
      select: { id: true, isPrivate: true },
    });
  }

  async sendFriendRequest(currentUserId: number, targetUsername: string) {
    // Étape A : Trouver l'utilisateur cible par son pseudo
    const targetUser = await this.findUserByUsername(targetUsername);

    if (!targetUser) {
      throw new NotFoundException('Utilisateur introuvable avec ce pseudo.');
    }

    const friendId = targetUser.id;

    if (currentUserId === friendId) {
      throw new BadRequestException("Tu ne peux pas t'ajouter en ami.");
    }

    // Étape B : Vérifier si une relation existe déjà
    const existingRequest = await this.prisma.friendship.findFirst({
      where: {
        OR: [
          { userId: currentUserId, friendId: friendId },
          { userId: friendId, friendId: currentUserId },
        ],
      },
    });

    if (existingRequest?.status === 'BLOCKED') {
      throw new ForbiddenException(
        "Impossible d'envoyer une demande à cet utilisateur.",
      );
    }

    if (existingRequest) {
      throw new BadRequestException('Une demande ou une relation existe déjà.');
    }

    // Étape C : Créer la demande. Compte public = abonnement immédiat.
    const friendship = await this.prisma.friendship.create({
      data: {
        userId: currentUserId,
        friendId: friendId,
        status: targetUser.isPrivate ? 'PENDING' : 'ACCEPTED',
      },
      include: {
        requester: { select: { username: true } },
      },
    });

    // Notify target user (only for real requests; public follows are silent)
    if (friendship.status === 'PENDING') {
      await this.notificationGateway.sendToUsers(
        [friendId],
        'friendRequestReceived',
        { requesterUsername: friendship.requester.username },
        'notifyFriendRequests',
      );
      await this.pushService?.sendToUsers(
        [friendId],
        "Demande d'ami",
        `${friendship.requester.username} vous a envoyé une demande d'ami`,
        'friend_requests',
        { event: 'friendRequestReceived', channelId: 'friend_requests' },
        'notifyFriendRequests',
      );
    }

    return friendship;
  }

  async acceptFriendRequest(userId: number, requestId: number) {
    const request = await this.prisma.friendship.findUnique({
      where: { id: requestId },
    });

    if (!request || request.friendId !== userId) {
      throw new NotFoundException('Demande introuvable ou non autorisée.');
    }

    if (request.status !== 'PENDING') {
      throw new BadRequestException("Cette demande n'est plus en attente.");
    }

    return this.prisma.friendship.update({
      where: { id: requestId },
      data: { status: 'ACCEPTED' },
    });
  }

  async rejectFriendRequest(userId: number, requestId: number) {
    const request = await this.prisma.friendship.findUnique({
      where: { id: requestId },
    });

    if (!request || request.friendId !== userId) {
      throw new NotFoundException('Demande introuvable ou non autorisée.');
    }

    if (request.status !== 'PENDING') {
      throw new BadRequestException("Cette demande n'est plus en attente.");
    }

    await this.prisma.friendship.delete({ where: { id: requestId } });
    return { success: true };
  }

  async blockUser(currentUserId: number, targetUsername: string) {
    const targetUser = await this.findUserByUsername(targetUsername);

    if (!targetUser) {
      throw new NotFoundException('Utilisateur introuvable avec ce pseudo.');
    }

    if (currentUserId === targetUser.id) {
      throw new BadRequestException('Tu ne peux pas te bloquer toi-même.');
    }

    const existingRequest = await this.prisma.friendship.findFirst({
      where: {
        OR: [
          { userId: currentUserId, friendId: targetUser.id },
          { userId: targetUser.id, friendId: currentUserId },
        ],
      },
    });

    const blockedRelation = existingRequest
      ? await this.prisma.friendship.update({
          where: { id: existingRequest.id },
          data: {
            userId: currentUserId,
            friendId: targetUser.id,
            status: 'BLOCKED',
          },
        })
      : await this.prisma.friendship.create({
          data: {
            userId: currentUserId,
            friendId: targetUser.id,
            status: 'BLOCKED',
          },
        });

    await this.leaveSharedGroups(currentUserId, targetUser.id);
    return blockedRelation;
  }

  private async leaveSharedGroups(userId: number, blockedUserId: number) {
    const sharedGroups = await this.prisma.conversation.findMany({
      where: {
        isGroup: true,
        AND: [
          { participants: { some: { userId } } },
          { participants: { some: { userId: blockedUserId } } },
        ],
      },
      select: { id: true },
    });

    if (sharedGroups.length === 0) return;

    await this.prisma.participant.deleteMany({
      where: {
        conversationId: { in: sharedGroups.map((group) => group.id) },
        userId,
      },
    });
  }

  async getBlockedUsers(userId: number) {
    const blocked = await this.prisma.friendship.findMany({
      where: { userId, status: 'BLOCKED' },
      include: {
        receiver: { select: PUBLIC_USER_SELECT },
      },
      orderBy: { createdAt: 'desc' },
    });

    return blocked.map((relation) => relation.receiver);
  }

  async unblockUser(userId: number, blockedUserId: number) {
    const relation = await this.prisma.friendship.findFirst({
      where: { userId, friendId: blockedUserId, status: 'BLOCKED' },
    });

    if (!relation) {
      throw new NotFoundException("Cet utilisateur n'est pas bloqué.");
    }

    await this.prisma.friendship.delete({ where: { id: relation.id } });
    return { success: true };
  }

  /**
   * Retire un ami, ou annule une demande envoyée / refuse une demande reçue.
   * Un blocage n'est jamais levé ici (voir unblockUser).
   */
  async removeRelation(userId: number, otherUserId: number) {
    const relation = await this.prisma.friendship.findFirst({
      where: {
        status: { in: ['ACCEPTED', 'PENDING'] },
        OR: [
          { userId, friendId: otherUserId },
          { userId: otherUserId, friendId: userId },
        ],
      },
    });

    if (!relation) {
      throw new NotFoundException('Aucune relation avec cet utilisateur.');
    }

    await this.prisma.friendship.delete({ where: { id: relation.id } });
    return { success: true };
  }

  async getFriends(userId: number) {
    const friendships = await this.prisma.friendship.findMany({
      where: {
        status: 'ACCEPTED',
        OR: [{ userId: userId }, { friendId: userId }],
      },
      include: {
        requester: { select: PUBLIC_USER_SELECT },
        receiver: { select: PUBLIC_USER_SELECT },
      },
    });

    return friendships.map((f) =>
      f.userId === userId ? f.receiver : f.requester,
    );
  }

  async getPendingRequests(userId: number) {
    const requests = await this.prisma.friendship.findMany({
      where: {
        friendId: userId,
        status: 'PENDING',
      },
      include: {
        requester: { select: PUBLIC_USER_SELECT },
      },
    });

    return requests.map((req) => ({
      requestId: req.id,
      requester: req.requester,
      createdAt: req.createdAt,
    }));
  }

  async getSentRequests(userId: number) {
    const requests = await this.prisma.friendship.findMany({
      where: { userId, status: 'PENDING' },
      include: { receiver: { select: PUBLIC_USER_SELECT } },
      orderBy: { createdAt: 'desc' },
    });

    return requests.map((req) => ({
      requestId: req.id,
      receiver: req.receiver,
      createdAt: req.createdAt,
    }));
  }
}
