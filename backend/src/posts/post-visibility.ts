import type { Prisma } from '@prisma/client';
import type { PrismaService } from '../prisma/prisma.service';

/**
 * La règle « qui peut voir ce post », écrite une seule fois (audit S1/S3/S4/S10).
 * - son propre post : toujours ;
 * - défi de groupe : il faut être membre du groupe ;
 * - défi global : auteur ami ou compte public ;
 * - jamais un auteur bloqué (dans un sens ou dans l'autre), ni un post masqué
 *   par la modération.
 */
export async function visiblePostWhere(
  prisma: PrismaService,
  viewerId: number,
): Promise<Prisma.PostWhereInput> {
  const relations = await prisma.friendship.findMany({
    where: {
      status: { in: ['ACCEPTED', 'BLOCKED'] },
      OR: [{ userId: viewerId }, { friendId: viewerId }],
    },
    select: { userId: true, friendId: true, status: true },
  });
  const other = (r: { userId: number; friendId: number }) =>
    r.userId === viewerId ? r.friendId : r.userId;
  const friendIds = relations.filter((r) => r.status === 'ACCEPTED').map(other);
  const blockedIds = relations.filter((r) => r.status === 'BLOCKED').map(other);

  return {
    OR: [
      { userId: viewerId },
      {
        userId: { notIn: blockedIds },
        isGhosted: false,
        moderationStatus: { not: 'REMOVED' },
        OR: [
          {
            challenge: {
              conversation: {
                is: { participants: { some: { userId: viewerId } } },
              },
            },
          },
          {
            challenge: { conversationId: null },
            OR: [{ userId: { in: friendIds } }, { user: { isPrivate: false } }],
          },
        ],
      },
    ],
  };
}
