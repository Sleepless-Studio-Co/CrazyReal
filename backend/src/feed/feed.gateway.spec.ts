import { FeedGateway } from './feed.gateway';

describe('FeedGateway', () => {
  const jwtService = { verifyAsync: jest.fn() };
  const configService = { getOrThrow: jest.fn().mockReturnValue('secret') };
  const gateway = new FeedGateway(jwtService as any, configService as any);
  const socket = (token?: string) =>
    ({
      handshake: { headers: {}, auth: token ? { token } : {} },
      disconnect: jest.fn(),
      once: jest.fn(),
    }) as any;

  it('disconnects a client without token (S1)', async () => {
    const client = socket();
    await gateway.handleConnection(client);
    expect(client.disconnect).toHaveBeenCalled();
  });

  it('keeps a client with a valid token', async () => {
    jwtService.verifyAsync.mockResolvedValue({ sub: 1 });
    const client = socket('good');
    await gateway.handleConnection(client);
    expect(client.disconnect).not.toHaveBeenCalled();
  });

  it('only broadcasts ids, never the post content', () => {
    const emit = jest.fn();
    gateway.server = { emit } as any;

    gateway.broadcastNewPost({
      id: 1,
      challengeId: 2,
      photoUrl: '/uploads/a.jpg',
    } as any);

    expect(emit).toHaveBeenCalledWith('newPost', { id: 1, challengeId: 2 });
  });
});
