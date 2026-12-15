import {
  WebSocketGateway,
  WebSocketServer,
  SubscribeMessage,
  MessageBody,
  ConnectedSocket,
  OnGatewayConnection,
} from '@nestjs/websockets';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { Server, Socket } from 'socket.io';
import { ChatService } from './chat.service';
import { JWT_CONFIG_KEYS } from '../auth/jwt.config';
import type { ValidatedUser } from '../auth/interfaces/auth-user.interface';
import { PrismaService } from '../prisma/prisma.service';
import {
  authenticateSocket,
  extractSocketToken,
  userRoom,
} from '../auth/ws-auth';
import { corsOrigins } from '../config/cors';

type ChatSocketData = { user?: ValidatedUser };

// pingInterval/pingTimeout courts : sur réseau mobile/émulateur le websocket
// peut mourir silencieusement ; on veut détecter la coupure en ~15 s (et non
// ~70 s) pour reconnecter et re-synchroniser vite.
//
// Les messages et événements de frappe partent vers la room personnelle
// (`user:<id>`) de chaque participant ACTUEL, lu en base à chaque envoi : un
// membre retiré ou parti ne reçoit plus rien, même si son socket est resté
// connecté, et un groupe créé après la connexion est couvert sans joinRoom.
@WebSocketGateway({
  namespace: '/chat',
  cors: { origin: corsOrigins() },
  pingTimeout: 10000,
  pingInterval: 5000,
})
export class ChatGateway implements OnGatewayConnection {
  constructor(
    private readonly chatService: ChatService,
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    private readonly prisma: PrismaService,
  ) {}

  @WebSocketServer()
  server: Server;

  async handleConnection(client: Socket) {
    // Vérifie le token, l'existence du compte (ni supprimé ni banni) et
    // déconnecte le socket à l'expiration du token : l'app se reconnecte
    // avec un token rafraîchi.
    const payload = await authenticateSocket(
      client,
      this.jwtService,
      this.configService.getOrThrow<string>(JWT_CONFIG_KEYS.secret),
      this.prisma,
    );
    if (!payload) {
      console.warn(`[ws-auth] Connexion WebSocket ${client.id} refusée.`);
      return;
    }

    const user = {
      userId: payload.sub,
      email: payload.email,
      username: payload.username,
    } satisfies ValidatedUser;
    (client.data as ChatSocketData).user = user;
    await client.join(userRoom(user.userId));
  }

  /** Conservé pour les tests et la compatibilité ; voir extractSocketToken. */
  private extractToken(client: Socket): string | null {
    return extractSocketToken(client);
  }

  @SubscribeMessage('joinRoom')
  async handleJoinRoom(
    @ConnectedSocket() client: Socket,
    @MessageBody() conversationId: number,
  ) {
    const { user } = client.data as ChatSocketData;
    if (!user) {
      client.emit('joinRoomError', 'Non authentifié');
      return;
    }

    const isParticipant = await this.isParticipantSafe(
      conversationId,
      user.userId,
    );
    if (!isParticipant) {
      client.emit('joinRoomError', 'Accès refusé à cette conversation');
      return;
    }

    // Plus besoin de rejoindre une room de conversation (diffusion par
    // utilisateur) ; on garde l'accusé de réception attendu par l'app.
    client.emit('joinRoomSuccess', { conversationId });
  }

  @SubscribeMessage('typing')
  async handleTyping(
    @ConnectedSocket() client: Socket,
    @MessageBody() conversationId: number,
  ) {
    await this.relayTyping(client, conversationId, 'userTyping');
  }

  @SubscribeMessage('stopTyping')
  async handleStopTyping(
    @ConnectedSocket() client: Socket,
    @MessageBody() conversationId: number,
  ) {
    // Même contrôle d'appartenance que `typing` (n'importe qui pouvait
    // l'envoyer dans n'importe quel groupe).
    await this.relayTyping(client, conversationId, 'userStoppedTyping');
  }

  private async relayTyping(
    client: Socket,
    conversationId: number,
    event: string,
  ) {
    const { user } = client.data as ChatSocketData;
    if (!user) return;

    const participantIds =
      await this.chatService.getParticipantIds(conversationId);
    if (!participantIds.includes(user.userId)) return;

    const rooms = participantIds
      .filter((id) => id !== user.userId)
      .map(userRoom);
    if (rooms.length === 0) return;

    this.server.to(rooms).emit(event, {
      conversationId,
      userId: user.userId,
      username: user.username,
    });
  }

  private async isParticipantSafe(conversationId: unknown, userId: number) {
    if (!Number.isInteger(conversationId)) return false;
    return this.chatService.isParticipant(conversationId as number, userId);
  }

  /**
   * Envoie le message à tous les participants actuels. Ceux qui ont coupé les
   * notifications de groupe le reçoivent quand même (sinon leur écran de
   * discussion ne se met plus à jour), avec `silent: true` pour que l'app
   * n'affiche pas de notification.
   */
  async broadcastNewMessage(conversationId: number, message: object) {
    const participantIds =
      await this.chatService.getParticipantIds(conversationId);
    if (participantIds.length === 0) return;

    const enabledUsers = await this.prisma.user.findMany({
      where: { id: { in: participantIds }, notifyGroupMessages: true },
      select: { id: true },
    });
    const enabledIds = new Set(enabledUsers.map((user) => user.id));

    const loud = participantIds
      .filter((id) => enabledIds.has(id))
      .map(userRoom);
    const silent = participantIds
      .filter((id) => !enabledIds.has(id))
      .map(userRoom);
    if (loud.length > 0) this.server.to(loud).emit('newMessage', message);
    if (silent.length > 0) {
      this.server.to(silent).emit('newMessage', { ...message, silent: true });
    }
  }
}
