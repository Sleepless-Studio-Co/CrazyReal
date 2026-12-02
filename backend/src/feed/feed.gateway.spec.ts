import { FeedGateway } from './feed.gateway';

describe('FeedGateway', () => {
  const configService = { getOrThrow: () => 'secret' } as any;

  it('broadcasts a new post on the /feed namespace', () => {
    const gateway = new FeedGateway({} as any, configService);
    const emit = jest.fn();
    gateway.server = { emit } as any;

    const post = { id: 1, photoUrl: '/uploads/a.jpg' };
    gateway.broadcastNewPost(post);

    expect(emit).toHaveBeenCalledWith('newPost', post);
  });

  it('disconnects a client without a valid token', async () => {
    const jwtService = {
      verifyAsync: jest.fn().mockRejectedValue(new Error()),
    };
    const gateway = new FeedGateway(jwtService as any, configService);
    const disconnect = jest.fn();

    await gateway.handleConnection({
      handshake: { auth: {} },
      disconnect,
    } as any);

    expect(disconnect).toHaveBeenCalled();
  });

  it('keeps a client with a valid token', async () => {
    const jwtService = { verifyAsync: jest.fn().mockResolvedValue({ sub: 1 }) };
    const gateway = new FeedGateway(jwtService as any, configService);
    const disconnect = jest.fn();

    await gateway.handleConnection({
      handshake: { auth: { token: 'Bearer abc' } },
      disconnect,
    } as any);

    expect(jwtService.verifyAsync).toHaveBeenCalledWith('abc', {
      secret: 'secret',
    });
    expect(disconnect).not.toHaveBeenCalled();
  });
});
