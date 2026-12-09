import {
  OnGatewayConnection,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { Server, Socket } from 'socket.io';
import { authenticateSocket } from '../auth/ws-auth';
import { JWT_CONFIG_KEYS } from '../auth/jwt.config';
import { corsOrigins } from '../cors';

/**
 * S1 : le namespace est authentifié et n'envoie plus le post, seulement un
 * signal { id, challengeId }. L'app recharge son feed par REST, qui applique
 * les règles de visibilité (amis, comptes privés, blocages).
 */
@WebSocketGateway({ namespace: '/feed', cors: { origin: corsOrigins } })
export class FeedGateway implements OnGatewayConnection {
  constructor(
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
  ) {}

  @WebSocketServer()
  server: Server;

  async handleConnection(client: Socket) {
    await authenticateSocket(
      client,
      this.jwtService,
      this.configService.getOrThrow<string>(JWT_CONFIG_KEYS.secret),
    );
  }

  broadcastNewPost(post: { id: number; challengeId: number }) {
    this.server.emit('newPost', { id: post.id, challengeId: post.challengeId });
  }
}
