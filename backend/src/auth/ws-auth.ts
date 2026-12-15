import type { JwtService } from '@nestjs/jwt';
import type { Socket } from 'socket.io';
import type { JwtPayload } from './interfaces/jwt-payload.interface';

type UserReader = {
  user: {
    findUnique(args: {
      where: { id: number };
      select: { id: true; isBanned: true };
    }): Promise<{ id: number; isBanned: boolean } | null>;
  };
};

/** Reads the access token from the handshake (`auth.token` or the header). */
export function extractSocketToken(client: Socket): string | null {
  const authToken: unknown = client.handshake?.auth?.token;
  if (typeof authToken === 'string' && authToken.length > 0) {
    return authToken.startsWith('Bearer ') ? authToken.slice(7) : authToken;
  }

  const authHeader = client.handshake?.headers?.authorization;
  if (typeof authHeader === 'string' && authHeader.startsWith('Bearer ')) {
    return authHeader.slice(7);
  }

  return null;
}

/**
 * Verifies the socket's access token and that the account still exists and is
 * not banned. The socket is disconnected when the token expires: the token is
 * only checked at handshake, so without this a socket outlives its token (and
 * a deleted or banned account) indefinitely. Clients reconnect with a fresh
 * token.
 *
 * Returns the payload, or null after disconnecting the client.
 */
export async function authenticateSocket(
  client: Socket,
  jwtService: JwtService,
  secret: string,
  prisma: UserReader,
): Promise<JwtPayload | null> {
  const token = extractSocketToken(client);
  if (!token) {
    client.disconnect(true);
    return null;
  }

  let payload: JwtPayload & { exp?: number };
  try {
    payload = await jwtService.verifyAsync<JwtPayload & { exp?: number }>(
      token,
      { secret },
    );
  } catch {
    client.disconnect(true);
    return null;
  }

  const user = await prisma.user.findUnique({
    where: { id: payload.sub },
    select: { id: true, isBanned: true },
  });
  if (!user || user.isBanned) {
    client.disconnect(true);
    return null;
  }

  if (typeof payload.exp === 'number') {
    // setTimeout overflows past ~24.8 days; access tokens live minutes.
    const delay = Math.min(
      Math.max(payload.exp * 1000 - Date.now(), 0),
      2_147_483_647,
    );
    const timer = setTimeout(() => client.disconnect(true), delay);
    timer.unref?.();
    client.once('disconnect', () => clearTimeout(timer));
  }

  return payload;
}

/** Room joined by every socket of a user, to reach or evict all of them. */
export function userRoom(userId: number): string {
  return `user:${userId}`;
}
