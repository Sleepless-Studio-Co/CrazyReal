import {
  getViewerRelations,
  realtimeAudience,
  visiblePostWhere,
} from './post-visibility';

describe('post visibility', () => {
  it('splits friends and blocked users, in both directions', async () => {
    const prisma = {
      friendship: {
        findMany: jest.fn().mockResolvedValue([
          { userId: 1, friendId: 2, status: 'ACCEPTED' },
          { userId: 3, friendId: 1, status: 'ACCEPTED' },
          { userId: 4, friendId: 1, status: 'BLOCKED' },
        ]),
      },
    };

    await expect(getViewerRelations(prisma, 1)).resolves.toEqual({
      friendIds: [2, 3],
      blockedIds: [4],
    });
    const [args] = prisma.friendship.findMany.mock.calls[0] as [
      { where: { status: unknown } },
    ];
    expect(args.where.status).toEqual({
      in: ['ACCEPTED', 'BLOCKED'],
    });
  });

  it('hides moderated posts and blocked authors, and requires group membership', () => {
    const where = visiblePostWhere(1, { friendIds: [2, 4], blockedIds: [4] });

    expect(where.isGhosted).toBe(false);
    expect(where.moderationStatus).toEqual({ not: 'REMOVED' });
    expect(where.userId).toEqual({ notIn: [4] });
    expect(where.OR).toEqual([
      {
        challenge: {
          conversation: { participants: { some: { userId: 1 } } },
        },
      },
      {
        challenge: { conversationId: null },
        // A blocked friend is not an allowed author.
        OR: [{ userId: { in: [1, 2] } }, { user: { isPrivate: false } }],
      },
    ]);
  });

  it('computes the realtime audience of a new post', () => {
    const relations = { friendIds: [2], blockedIds: [3] };
    expect(realtimeAudience(1, true, relations)).toEqual({
      allowedIds: new Set([1, 2]),
      excludedIds: new Set([3]),
    });
    expect(realtimeAudience(1, false, relations).allowedIds).toBeNull();
  });
});
