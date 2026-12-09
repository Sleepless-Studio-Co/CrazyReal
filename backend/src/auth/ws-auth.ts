import type { JwtService } from '@nestjs/jwt';
import type { Socket } from 'socket.io';
import type { JwtPayload } from './interfaces/jwt-payload.interface';

export function extractSocketToken(client: Socket): string | null {
  const header = client.handshake.headers?.authorization;
  const raw =
    typeof header === 'string' && header.length > 0
      ? header
      : client.handshake.auth?.token;
  if (typeof raw !== 'string' || raw.length === 0) return null;
  return raw.startsWith('Bearer ') ? raw.slice(7) : raw;
}

/**
 * Vérifie le JWT du handshake. Le socket est coupé à l'expiration du token
 * (S13) : le client se reconnecte alors avec un token frais.
 * Retourne null (et déconnecte) si le token est absent ou invalide.
 */
export async function authenticateSocket(
  client: Socket,
  jwtService: JwtService,
  secret: string,
): Promise<JwtPayload | null> {
  const token = extractSocketToken(client);
  try {
    if (!token) throw new Error('missing token');
    const payload = await jwtService.verifyAsync<JwtPayload & { exp?: number }>(
      token,
      { secret },
    );
    if (payload.exp) {
      const timer = setTimeout(
        () => client.disconnect(true),
        payload.exp * 1000 - Date.now(),
      );
      client.once('disconnect', () => clearTimeout(timer));
    }
    return payload;
  } catch {
    client.disconnect(true);
    return null;
  }
}
