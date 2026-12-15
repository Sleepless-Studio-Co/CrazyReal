import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { NotificationGateway } from './notification.gateway';
import { PrismaService } from '../prisma/prisma.service';

describe('NotificationGateway', () => {
  let gateway: NotificationGateway;
  let jwtService: { verifyAsync: jest.Mock };
  let configService: { getOrThrow: jest.Mock };
  let prisma: {
    challenge: { findMany: jest.Mock };
    user: { findUnique: jest.Mock; findMany: jest.Mock };
  };
  let pushService: { sendToUsers: jest.Mock };
  let server: { to: jest.Mock; emit: jest.Mock };

  beforeEach(() => {
    jwtService = { verifyAsync: jest.fn() };
    configService = { getOrThrow: jest.fn().mockReturnValue('secret') };
    prisma = {
      challenge: { findMany: jest.fn().mockResolvedValue([]) },
      user: {
        findUnique: jest.fn().mockResolvedValue({ id: 42, isBanned: false }),
        findMany: jest.fn().mockResolvedValue([]),
      },
    };
    pushService = { sendToUsers: jest.fn().mockResolvedValue(true) };
    server = {
      to: jest.fn().mockReturnValue({ emit: jest.fn() }),
      emit: jest.fn(),
    };

    gateway = new NotificationGateway(
      jwtService as unknown as JwtService,
      configService as unknown as ConfigService,
      prisma as unknown as PrismaService,
      pushService as any,
    );
    gateway.server = server as any;
  });

  describe('extractToken', () => {
    const extract = (client: any) => (gateway as any).extractToken(client);

    it('returns the raw token when no Bearer prefix is present', () => {
      expect(extract({ handshake: { auth: { token: 'abc' } } })).toBe('abc');
    });

    it('strips the Bearer prefix', () => {
      expect(extract({ handshake: { auth: { token: 'Bearer abc' } } })).toBe(
        'abc',
      );
    });

    it('returns null when no token is provided', () => {
      expect(extract({ handshake: { auth: {} } })).toBeNull();
    });
  });

  describe('handleConnection', () => {
    it('disconnects when no token is supplied', async () => {
      const client = {
        id: 's1',
        handshake: { auth: {} },
        disconnect: jest.fn(),
      };
      await gateway.handleConnection(client as any);
      expect(client.disconnect).toHaveBeenCalled();
    });

    it('joins the user room for a valid token', async () => {
      jwtService.verifyAsync.mockResolvedValue({ sub: 42 });
      const client = {
        id: 's1',
        handshake: { auth: { token: 'Bearer t' } },
        disconnect: jest.fn(),
        join: jest.fn(),
        once: jest.fn(),
      };

      await gateway.handleConnection(client as any);

      expect(jwtService.verifyAsync).toHaveBeenCalledWith('t', {
        secret: 'secret',
      });
      expect(client.join).toHaveBeenCalledWith('user:42');
      expect(client.disconnect).not.toHaveBeenCalled();
    });

    it('disconnects when the token is invalid', async () => {
      jwtService.verifyAsync.mockRejectedValue(new Error('bad token'));
      const client = {
        id: 's1',
        handshake: { auth: { token: 'Bearer t' } },
        disconnect: jest.fn(),
      };

      await gateway.handleConnection(client as any);

      expect(client.disconnect).toHaveBeenCalled();
    });
  });

  describe('sendToUser / sendToUsers / broadcast', () => {
    it('emits to the user room (every device of the user)', () => {
      gateway.sendToUser(1, 'event', { a: 1 });
      expect(server.to).toHaveBeenCalledWith('user:1');
    });

    it('broadcasts to the whole namespace', () => {
      gateway.broadcast('event', { a: 1 });
      expect(server.emit).toHaveBeenCalledWith('event', { a: 1 });
    });

    it('sends to every listed user room at once', async () => {
      await gateway.sendToUsers([1, 2], 'event', {});
      expect(server.to).toHaveBeenCalledWith(['user:1', 'user:2']);
    });

    it('keeps only users who enabled the preference', async () => {
      prisma.user.findMany.mockResolvedValue([{ id: 2 }]);
      await gateway.sendToUsers([1, 2], 'event', {}, 'notifyNewChallenges');
      expect(server.to).toHaveBeenCalledWith(['user:2']);
    });
  });

  describe('scheduled notifications', () => {
    const run = () => (gateway as any).sendChallengeReminders();

    it('only loads challenges that may still be running', async () => {
      await run();
      const { where } = prisma.challenge.findMany.mock.calls[0][0];
      expect(where.date.gte).toBeInstanceOf(Date);
      expect(where.OR).toEqual([
        { endsAt: null },
        { endsAt: { gt: expect.any(Date) } },
      ]);
    });

    it('announces a scheduled global challenge when it starts, once', async () => {
      const now = Date.now();
      prisma.challenge.findMany.mockResolvedValue([
        {
          id: 3,
          title: 'Grimace',
          translations: null,
          conversationId: null,
          conversation: null,
          registrations: [],
          latitude: null,
          type: 'WEEKLY_A',
          durationHours: null,
          endsAt: null,
          date: new Date(now - 30_000),
          createdAt: new Date(now - 3 * 24 * 3600 * 1000),
        },
      ]);
      prisma.user.findMany.mockResolvedValue([{ id: 1 }]);

      await run();
      await run();

      const created = pushService.sendToUsers.mock.calls.filter(
        (call) => call[4]?.event === 'challengeCreated',
      );
      expect(created).toHaveLength(1);
    });

    it('sends map challenge reminders to registered users only', async () => {
      const now = Date.now();
      prisma.challenge.findMany.mockResolvedValue([
        {
          id: 4,
          title: 'Tour Eiffel',
          translations: null,
          conversationId: null,
          conversation: null,
          registrations: [{ userId: 5 }],
          latitude: 48.85,
          type: 'SPECIAL',
          durationHours: null,
          endsAt: new Date(now + 30 * 60 * 1000),
          date: new Date(now - 3600 * 1000),
          createdAt: new Date(now - 3600 * 1000),
        },
      ]);

      await run();

      const reminder = pushService.sendToUsers.mock.calls.find(
        (call) => call[4]?.event === 'challengeReminder',
      );
      expect(reminder?.[0]).toEqual([5]);
    });
  });
});
