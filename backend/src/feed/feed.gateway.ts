import { WebSocketGateway, WebSocketServer } from '@nestjs/websockets';
import { Server } from 'socket.io';
import { corsOrigins } from '../cors';

@WebSocketGateway({ namespace: '/feed', cors: { origin: corsOrigins } })
export class FeedGateway {
  @WebSocketServer()
  server: Server;

  broadcastNewPost(post: object) {
    this.server.emit('newPost', post);
  }
}
