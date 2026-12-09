import { authenticateSocket } from './ws-auth';

describe('authenticateSocket', () => {
  afterEach(() => jest.useRealTimers());

  it('disconnects the socket when the access token expires (S13)', async () => {
    jest.useFakeTimers({ now: 1_000_000 });
    const jwt = {
      verifyAsync: jest.fn().mockResolvedValue({ sub: 1, exp: 1_000 + 60 }),
    };
    const client = {
      handshake: { headers: {}, auth: { token: 't' } },
      disconnect: jest.fn(),
      once: jest.fn(),
    } as any;

    await expect(authenticateSocket(client, jwt as any, 's')).resolves.toEqual(
      expect.objectContaining({ sub: 1 }),
    );
    expect(client.disconnect).not.toHaveBeenCalled();

    jest.advanceTimersByTime(60_000);
    expect(client.disconnect).toHaveBeenCalledWith(true);
  });
});
