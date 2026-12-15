import { visiblePostWhere } from './post-visibility';

describe('visiblePostWhere', () => {
  const prismaWith = (relations: object[]) =>
    ({
      friendship: { findMany: jest.fn().mockResolvedValue(relations) },
    }) as any;

  it('always lets the viewer see their own posts', async () => {
    const where = await visiblePostWhere(prismaWith([]), 1);
    expect(where.OR).toContainEqual({ userId: 1 });
  });

  it('requires group membership for group challenge posts (S4)', async () => {
    const where: any = await visiblePostWhere(prismaWith([]), 1);
    expect(where.OR[1].OR).toContainEqual({
      challenge: {
        conversation: { is: { participants: { some: { userId: 1 } } } },
      },
    });
  });

  it('limits global posts to friends or public accounts', async () => {
    const where: any = await visiblePostWhere(
      prismaWith([{ userId: 1, friendId: 2, status: 'ACCEPTED' }]),
      1,
    );
    expect(where.OR[1].OR).toContainEqual({
      challenge: { conversationId: null },
      OR: [{ userId: { in: [2] } }, { user: { isPrivate: false } }],
    });
  });

  it('hides blocked users in both directions and moderated posts (S10)', async () => {
    const where: any = await visiblePostWhere(
      prismaWith([
        { userId: 1, friendId: 3, status: 'BLOCKED' },
        { userId: 4, friendId: 1, status: 'BLOCKED' },
      ]),
      1,
    );
    expect(where.OR[1]).toMatchObject({
      userId: { notIn: [3, 4] },
      isGhosted: false,
      moderationStatus: { not: 'REMOVED' },
    });
  });
});
