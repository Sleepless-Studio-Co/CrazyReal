import {
  OnGatewayConnection,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { Server, Socket } from 'socket.io';
import { PrismaService } from '../prisma/prisma.service';
import { JWT_CONFIG_KEYS } from '../auth/jwt.config';
import { authenticateSocket } from '../auth/ws-auth';
import { MediaUrlSigner } from '../media/media-url.signer';
import { getViewerRelations, realtimeAudience } from '../posts/post-visibility';
import { corsOrigins } from '../config/cors';

type FeedSocketData = { userId?: number };

/**
 * Realtime "new post" channel. Authenticated, and each post is only delivered
 * to the users allowed to see it (same rule as GET /posts): a private
 * account's post never reaches non-friends, and blocked users get nothing.
 */
@WebSocketGateway({ namespace: '/feed', cors: { origin: corsOrigins() } })
export class FeedGateway implements OnGatewayConnection {
  @WebSocketServer()
  server: Server;

  constructor(
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    private readonly prisma: PrismaService,
    private readonly mediaUrlSigner: MediaUrlSigner,
  ) {}

  async handleConnection(client: Socket) {
    const payload = await authenticateSocket(
      client,
      this.jwtService,
      this.configService.getOrThrow<string>(JWT_CONFIG_KEYS.secret),
      this.prisma,
    );
    if (payload) (client.data as FeedSocketData).userId = payload.sub;
  }

  async broadcastNewPost(
    post: object,
    author: { id: number; isPrivate: boolean },
  ) {
    if (!this.server) return;

    const relations = await getViewerRelations(this.prisma, author.id);
    const { allowedIds, excludedIds } = realtimeAudience(
      author.id,
      author.isPrivate,
      relations,
    );
    const payload = this.mediaUrlSigner.signDeep(post);

    const sockets = await this.server.fetchSockets();
    for (const socket of sockets) {
      const { userId } = socket.data as FeedSocketData;
      if (userId === undefined) continue;
      if (excludedIds.has(userId)) continue;
      if (allowedIds && !allowedIds.has(userId)) continue;
      socket.emit('newPost', payload);
    }
  }
}
