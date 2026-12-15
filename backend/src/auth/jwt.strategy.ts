import {
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { ConfigService } from '@nestjs/config';
import type { Request } from 'express';
import { JwtPayload } from './interfaces/jwt-payload.interface';
import { ValidatedUser } from './interfaces/auth-user.interface';
import { JWT_CONFIG_KEYS } from './jwt.config';
import { PrismaService } from '../prisma/prisma.service';

// Routes encore accessibles à un compte banni : l'app lit le statut de ban via
// GET /auth/me pour afficher l'écran dédié, et doit pouvoir se déconnecter.
const BANNED_ALLOWED = new Set(['GET /auth/me', 'POST /auth/logout']);

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(
    configService: ConfigService,
    private readonly prisma: PrismaService,
  ) {
    const jwtSecret = configService.getOrThrow<string>(JWT_CONFIG_KEYS.secret);

    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: jwtSecret,
      passReqToCallback: true,
    });
  }

  // ponytail: une requête DB par appel authentifié ; mettre en cache si ça devient un goulot.
  async validate(req: Request, payload: JwtPayload): Promise<ValidatedUser> {
    const user = await this.prisma.user.findUnique({
      where: { id: payload.sub },
      select: { isBanned: true },
    });
    if (!user) {
      throw new UnauthorizedException();
    }
    if (
      user.isBanned &&
      !BANNED_ALLOWED.has(`${req.method} ${req.path.replace(/\/$/, '')}`)
    ) {
      throw new ForbiddenException('Account banned');
    }

    return {
      userId: payload.sub,
      email: payload.email,
      username: payload.username,
    };
  }
}
