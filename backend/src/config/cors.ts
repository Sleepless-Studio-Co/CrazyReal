import 'dotenv/config';

/**
 * Allowed browser origins (REST and sockets), from CORS_ORIGINS
 * (comma-separated; CHAT_CORS_ORIGIN is still read for compatibility).
 * Native mobile clients are not subject to CORS. Unset keeps the previous
 * permissive behaviour, which is fine in development only.
 *
 * Read at import time because gateway decorators are evaluated then.
 */
export function corsOrigins(): string[] | boolean {
  const raw = process.env.CORS_ORIGINS ?? process.env.CHAT_CORS_ORIGIN;
  if (!raw) return true;
  const origins = raw
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  return origins.length > 0 ? origins : true;
}
