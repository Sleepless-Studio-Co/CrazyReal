import {
  OnGatewayConnection,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { Server, Socket } from 'socket.io';
import { JWT_CONFIG_KEYS } from '../auth/jwt.config';
import type { JwtPayload } from '../auth/interfaces/jwt-payload.interface';
import { corsOrigins } from '../cors';

@WebSocketGateway({ namespace: '/feed', cors: { origin: corsOrigins } })
export class FeedGateway implements OnGatewayConnection {
  constructor(
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
  ) {}

  @WebSocketServer()
  server: Server;

  async handleConnection(client: Socket) {
    const raw: unknown = client.handshake.auth?.token;
    const token = typeof raw === 'string' ? raw.replace(/^Bearer /, '') : '';
    try {
      await this.jwtService.verifyAsync<JwtPayload>(token, {
        secret: this.configService.getOrThrow<string>(JWT_CONFIG_KEYS.secret),
      });
    } catch {
      client.disconnect();
    }
  }

  broadcastNewPost(post: object) {
    this.server.emit('newPost', post);
  }
}
