import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { ChatGateway } from './chat.gateway';
import { ChatService } from './chat.service';

describe('ChatGateway', () => {
  let gateway: ChatGateway;
  let chatService: {
    getConversationIdsForUser: jest.Mock;
    isParticipant: jest.Mock;
    getParticipantIds: jest.Mock;
  };
  let jwtService: { verifyAsync: jest.Mock };
  let configService: { getOrThrow: jest.Mock };
  let prismaService: { user: { findMany: jest.Mock; findUnique: jest.Mock } };
  let server: { in: jest.Mock; to: jest.Mock; emit: jest.Mock };

  beforeEach(() => {
    chatService = {
      getConversationIdsForUser: jest.fn().mockResolvedValue([]),
      isParticipant: jest.fn(),
      getParticipantIds: jest.fn().mockResolvedValue([]),
    };
    jwtService = { verifyAsync: jest.fn() };
    configService = { getOrThrow: jest.fn().mockReturnValue('secret') };
    prismaService = {
      user: {
        findMany: jest.fn().mockResolvedValue([]),
        findUnique: jest.fn().mockResolvedValue({ id: 1, isBanned: false }),
      },
    };
    server = {
      in: jest.fn(),
      to: jest.fn().mockReturnValue({ emit: jest.fn() }),
      emit: jest.fn(),
    };

    gateway = new ChatGateway(
      chatService as unknown as ChatService,
      jwtService as unknown as JwtService,
      configService as unknown as ConfigService,
      prismaService as any,
    );
    gateway.server = server as any;
  });

  const makeClient = (overrides: Record<string, unknown> = {}) => ({
    id: 's1',
    handshake: { headers: {}, auth: {} },
    data: {} as { user?: unknown },
    disconnect: jest.fn(),
    once: jest.fn(),
    join: jest.fn(),
    emit: jest.fn(),
    to: jest.fn().mockReturnValue({ emit: jest.fn() }),
    ...overrides,
  });

  describe('extractToken', () => {
    const extract = (client: any) => (gateway as any).extractToken(client);

    it('reads the token from the Authorization header', () => {
      expect(
        extract({
          handshake: { headers: { authorization: 'Bearer abc' }, auth: {} },
        }),
      ).toBe('abc');
    });

    it('falls back to the handshake auth token', () => {
      expect(
        extract({ handshake: { headers: {}, auth: { token: 'Bearer def' } } }),
      ).toBe('def');
    });

    it('returns null when nothing is provided', () => {
      expect(extract({ handshake: { headers: {}, auth: {} } })).toBeNull();
    });
  });

  describe('handleConnection', () => {
    it('disconnects when no token is supplied', async () => {
      const client = makeClient();
      await gateway.handleConnection(client as any);
      expect(client.disconnect).toHaveBeenCalled();
    });

    it('authenticates, stores the user and joins their personal room', async () => {
      jwtService.verifyAsync.mockResolvedValue({
        sub: 1,
        email: 'a@b.com',
        username: 'alice',
        exp: Math.floor(Date.now() / 1000) + 900,
      });
      const client = makeClient({
        handshake: { headers: {}, auth: { token: 'Bearer t' } },
      });

      await gateway.handleConnection(client as any);

      expect(client.data.user).toEqual({
        userId: 1,
        email: 'a@b.com',
        username: 'alice',
      });
      expect(client.join).toHaveBeenCalledWith('user:1');
      expect(client.disconnect).not.toHaveBeenCalled();
    });

    it('disconnects a deleted or banned account even with a valid token', async () => {
      jwtService.verifyAsync.mockResolvedValue({ sub: 1, username: 'alice' });
      prismaService.user.findUnique.mockResolvedValue({
        id: 1,
        isBanned: true,
      });
      const client = makeClient({
        handshake: { headers: {}, auth: { token: 'Bearer t' } },
      });

      await gateway.handleConnection(client as any);

      expect(client.disconnect).toHaveBeenCalled();
      expect(client.join).not.toHaveBeenCalled();
    });

    it('disconnects the socket when its access token expires', async () => {
      jest.useFakeTimers();
      try {
        jwtService.verifyAsync.mockResolvedValue({
          sub: 1,
          username: 'alice',
          exp: Math.floor(Date.now() / 1000) + 60,
        });
        const client = makeClient({
          handshake: { headers: {}, auth: { token: 'Bearer t' } },
        });

        await gateway.handleConnection(client as any);
        expect(client.disconnect).not.toHaveBeenCalled();

        jest.advanceTimersByTime(61_000);
        expect(client.disconnect).toHaveBeenCalled();
      } finally {
        jest.useRealTimers();
      }
    });

    it('disconnects when the token is invalid', async () => {
      jwtService.verifyAsync.mockRejectedValue(new Error('bad'));
      const client = makeClient({
        handshake: { headers: {}, auth: { token: 'Bearer t' } },
      });
      await gateway.handleConnection(client as any);
      expect(client.disconnect).toHaveBeenCalled();
    });
  });

  describe('handleJoinRoom', () => {
    it('rejects an unauthenticated client', async () => {
      const client = makeClient();
      await gateway.handleJoinRoom(client as any, 10);
      expect(client.emit).toHaveBeenCalledWith(
        'joinRoomError',
        'Non authentifié',
      );
    });

    it('rejects a non-participant', async () => {
      const client = makeClient({
        data: { user: { userId: 1, username: 'alice' } },
      });
      chatService.isParticipant.mockResolvedValue(false);
      await gateway.handleJoinRoom(client as any, 10);
      expect(client.emit).toHaveBeenCalledWith(
        'joinRoomError',
        'Accès refusé à cette conversation',
      );
    });

    it('acknowledges a participant', async () => {
      const client = makeClient({
        data: { user: { userId: 1, username: 'alice' } },
      });
      chatService.isParticipant.mockResolvedValue(true);
      await gateway.handleJoinRoom(client as any, 10);
      expect(client.emit).toHaveBeenCalledWith('joinRoomSuccess', {
        conversationId: 10,
      });
    });
  });

  describe('typing indicators', () => {
    it('ignores unauthenticated typing events', async () => {
      const client = makeClient();
      await gateway.handleTyping(client as any, 10);
      expect(chatService.getParticipantIds).not.toHaveBeenCalled();
    });

    it.each(['handleTyping', 'handleStopTyping'] as const)(
      '%s reaches the other current participants only',
      async (handler) => {
        const client = makeClient({
          data: { user: { userId: 1, username: 'alice' } },
        });
        const emit = jest.fn();
        server.to.mockReturnValue({ emit });
        chatService.getParticipantIds.mockResolvedValue([1, 2, 3]);

        await gateway[handler](client as any, 10);

        expect(server.to).toHaveBeenCalledWith(['user:2', 'user:3']);
        expect(emit).toHaveBeenCalledWith(
          handler === 'handleTyping' ? 'userTyping' : 'userStoppedTyping',
          { conversationId: 10, userId: 1, username: 'alice' },
        );
      },
    );

    it.each(['handleTyping', 'handleStopTyping'] as const)(
      '%s is ignored from a non-member (stopTyping used to be relayed)',
      async (handler) => {
        const client = makeClient({
          data: { user: { userId: 9, username: 'mallory' } },
        });
        chatService.getParticipantIds.mockResolvedValue([1, 2]);

        await gateway[handler](client as any, 10);

        expect(server.to).not.toHaveBeenCalled();
      },
    );
  });

  describe('broadcastNewMessage', () => {
    it('sends to current participants only, silently to those who muted', async () => {
      const loudEmit = jest.fn();
      const silentEmit = jest.fn();
      server.to.mockImplementation((rooms: string[]) => ({
        emit: rooms.includes('user:7') ? loudEmit : silentEmit,
      }));
      chatService.getParticipantIds.mockResolvedValue([7, 8]);
      prismaService.user.findMany.mockResolvedValue([{ id: 7 }]);

      await gateway.broadcastNewMessage(10, { id: 5 });

      expect(chatService.getParticipantIds).toHaveBeenCalledWith(10);
      expect(prismaService.user.findMany).toHaveBeenCalledWith({
        where: { id: { in: [7, 8] }, notifyGroupMessages: true },
        select: { id: true },
      });
      expect(server.to).toHaveBeenCalledWith(['user:7']);
      expect(server.to).toHaveBeenCalledWith(['user:8']);
      expect(loudEmit).toHaveBeenCalledWith('newMessage', { id: 5 });
      expect(silentEmit).toHaveBeenCalledWith('newMessage', {
        id: 5,
        silent: true,
      });
    });

    it('does not reach a removed member (not a participant any more)', async () => {
      chatService.getParticipantIds.mockResolvedValue([7]);
      prismaService.user.findMany.mockResolvedValue([{ id: 7 }]);

      await gateway.broadcastNewMessage(10, { id: 5 });

      const rooms = server.to.mock.calls.flatMap(([r]) => r);
      expect(rooms).toEqual(['user:7']);
    });
  });
});
