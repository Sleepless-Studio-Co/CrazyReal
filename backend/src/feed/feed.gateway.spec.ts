import { FeedGateway } from './feed.gateway';
import { MediaUrlSigner } from '../media/media-url.signer';

describe('FeedGateway', () => {
  const signer = new MediaUrlSigner({
    get: () => undefined,
    getOrThrow: () => 'jwt-secret',
  } as any);

  function setup(
    relations: { userId: number; friendId: number; status: string }[],
  ) {
    const prisma = {
      friendship: { findMany: jest.fn().mockResolvedValue(relations) },
      user: {
        findUnique: jest.fn().mockResolvedValue({ id: 1, isBanned: false }),
      },
    };
    const jwt = { verifyAsync: jest.fn() };
    const config = { getOrThrow: () => 'secret' };
    const gateway = new FeedGateway(
      jwt as any,
      config as any,
      prisma as any,
      signer,
    );
    const sockets = [1, 2, 3, 4].map((userId) => ({
      data: { userId },
      emit: jest.fn(),
    }));
    // A socket that never authenticated must get nothing.
    const anonymous = { data: {}, emit: jest.fn() };
    gateway.server = {
      fetchSockets: jest.fn().mockResolvedValue([...sockets, anonymous]),
    } as any;
    return { gateway, jwt, prisma, sockets, anonymous };
  }

  const receivers = (sockets: { emit: jest.Mock }[]) =>
    sockets.flatMap((s, i) => (s.emit.mock.calls.length ? [i + 1] : []));

  it("delivers a private account's post to the author and friends only", async () => {
    const { gateway, sockets, anonymous } = setup([
      { userId: 1, friendId: 2, status: 'ACCEPTED' },
    ]);

    await gateway.broadcastNewPost({ id: 9 }, { id: 1, isPrivate: true });

    expect(receivers(sockets)).toEqual([1, 2]);
    expect(anonymous.emit).not.toHaveBeenCalled();
  });

  it("delivers a public account's post to everyone except blocked users", async () => {
    const { gateway, sockets } = setup([
      { userId: 3, friendId: 1, status: 'BLOCKED' },
    ]);

    await gateway.broadcastNewPost({ id: 9 }, { id: 1, isPrivate: false });

    expect(receivers(sockets)).toEqual([1, 2, 4]);
  });

  it('signs media URLs in the realtime payload', async () => {
    const { gateway, sockets } = setup([]);

    await gateway.broadcastNewPost(
      { id: 9, photoUrl: '/uploads/image-1.jpg' },
      { id: 1, isPrivate: false },
    );

    const payload = sockets[0].emit.mock.calls[0][1] as { photoUrl: string };
    expect(payload.photoUrl).toMatch(/^\/uploads\/image-1\.jpg\?exp=\d+&sig=/);
  });

  it('refuses a socket without a valid token', async () => {
    const { gateway } = setup([]);
    const client = {
      handshake: { auth: {}, headers: {} },
      data: {},
      disconnect: jest.fn(),
    };

    await gateway.handleConnection(client as any);

    expect(client.disconnect).toHaveBeenCalled();
    expect(client.data).toEqual({});
  });
});
