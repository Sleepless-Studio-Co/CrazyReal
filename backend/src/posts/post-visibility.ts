import { Prisma } from '@prisma/client';

/** Minimal Prisma surface needed to read a viewer's relations (eases mocking). */
type FriendshipReader = {
  friendship: {
    findMany(args: {
      where: Prisma.FriendshipWhereInput;
      select: { userId: true; friendId: true; status: true };
    }): Promise<{ userId: number; friendId: number; status: string }[]>;
  };
};

export type ViewerRelations = {
  friendIds: number[];
  blockedIds: number[];
};

/**
 * Accepted friends and blocked users (both directions) of `userId`, in one query.
 */
export async function getViewerRelations(
  prisma: FriendshipReader,
  userId: number,
): Promise<ViewerRelations> {
  const relations =
    (await prisma.friendship.findMany({
      where: {
        status: { in: ['ACCEPTED', 'BLOCKED'] },
        OR: [{ userId }, { friendId: userId }],
      },
      select: { userId: true, friendId: true, status: true },
    })) ?? [];

  const friendIds: number[] = [];
  const blockedIds: number[] = [];
  for (const relation of relations) {
    const otherId =
      relation.userId === userId ? relation.friendId : relation.userId;
    if (relation.status === 'BLOCKED') blockedIds.push(otherId);
    else friendIds.push(otherId);
  }
  return { friendIds, blockedIds };
}

/**
 * The single rule for "can `viewerId` see this post". Use it everywhere a post
 * is read or acted upon (feed, profile, top, upvote, reaction, report, share,
 * realtime) instead of re-writing the conditions by hand.
 *
 * - removed or ghosted (moderation) posts are hidden;
 * - posts of blocked users (either direction) are hidden;
 * - group-challenge posts are visible to the group's members only;
 * - global-challenge posts are visible to the author, their accepted friends,
 *   and everyone when the author's account is public.
 *
 * Combine with other filters through `AND` so the inner `OR` is never
 * overwritten by a spread.
 */
export function visiblePostWhere(
  viewerId: number,
  { friendIds, blockedIds }: ViewerRelations,
): Prisma.PostWhereInput {
  const allowedAuthors = [...new Set([viewerId, ...friendIds])].filter(
    (id) => !blockedIds.includes(id),
  );

  return {
    isGhosted: false,
    moderationStatus: { not: 'REMOVED' },
    ...(blockedIds.length > 0 ? { userId: { notIn: blockedIds } } : {}),
    OR: [
      {
        challenge: {
          conversation: { participants: { some: { userId: viewerId } } },
        },
      },
      {
        challenge: { conversationId: null },
        OR: [
          { userId: { in: allowedAuthors } },
          { user: { isPrivate: false } },
        ],
      },
    ],
  };
}

/**
 * Users allowed to see a newly created global-challenge post, for realtime
 * delivery. `null` means "every connected user" (public author), still minus
 * `excludedIds`.
 */
export function realtimeAudience(
  authorId: number,
  authorIsPrivate: boolean,
  { friendIds, blockedIds }: ViewerRelations,
): { allowedIds: Set<number> | null; excludedIds: Set<number> } {
  return {
    allowedIds: authorIsPrivate ? new Set([authorId, ...friendIds]) : null,
    excludedIds: new Set(blockedIds),
  };
}
