import {
  WebSocketGateway,
  WebSocketServer,
  OnGatewayConnection,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';
import { Injectable, Logger } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { Challenge } from '@prisma/client';
import { JWT_CONFIG_KEYS } from '../auth/jwt.config';
import { PrismaService } from '../prisma/prisma.service';
import { PushService } from './push.service';
import type { NotificationPreference } from './push.service';
import {
  authenticateSocket,
  extractSocketToken,
  userRoom,
} from '../auth/ws-auth';
import { corsOrigins } from '../config/cors';

const HOUR_MS = 60 * 60 * 1000;
// Custom durations are capped at one year by the admin DTO.
const MAX_CHALLENGE_DURATION_MS = 8760 * HOUR_MS;
// A scheduled challenge is announced if it started within this window
// (the loop runs every minute).
const START_ANNOUNCE_WINDOW_MS = 2 * 60 * 1000;

export function challengeEndsAt(challenge: {
  date: Date;
  type: string;
  durationHours: number | null;
  endsAt: Date | null;
}): Date {
  const durationHours =
    challenge.durationHours ?? (challenge.type === 'SPECIAL' ? 24 : 84);
  return (
    challenge.endsAt ??
    new Date(challenge.date.getTime() + durationHours * HOUR_MS)
  );
}

type ReminderChallenge = Challenge & {
  conversation: { participants: { userId: number }[] } | null;
  registrations: { userId: number }[];
};

@WebSocketGateway({
  namespace: '/notifications',
  cors: { origin: corsOrigins() },
})
@Injectable()
export class NotificationGateway implements OnGatewayConnection {
  private readonly logger = new Logger(NotificationGateway.name);
  private reminderTimer?: NodeJS.Timeout;
  // ponytail: en mémoire, donc un redémarrage peut renvoyer un rappel déjà
  // parti ; à stocker en base le jour où ça gêne.
  private readonly sentReminderKeys = new Set<string>();

  constructor(
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    private readonly prisma: PrismaService,
    private readonly pushService: PushService,
  ) {}

  @WebSocketServer()
  server: Server;

  async handleConnection(client: Socket) {
    const payload = await authenticateSocket(
      client,
      this.jwtService,
      this.configService.getOrThrow<string>(JWT_CONFIG_KEYS.secret),
      this.prisma,
    );
    if (!payload) return;
    // Every socket of a user joins their room: reaching (or evicting) a user
    // needs no bookkeeping, and multiple devices just work.
    await client.join(userRoom(payload.sub));
  }

  /** Kept for compatibility with existing tests; see extractSocketToken. */
  private extractToken(client: Socket): string | null {
    return extractSocketToken(client);
  }

  onModuleInit() {
    this.reminderTimer = setInterval(() => {
      void this.runScheduledNotifications();
    }, 60_000);
    this.reminderTimer.unref?.();
    void this.runScheduledNotifications();
  }

  onModuleDestroy() {
    if (this.reminderTimer) clearInterval(this.reminderTimer);
  }

  sendToUser(userId: number, event: string, data: any) {
    this.server?.to(userRoom(userId)).emit(event, data);
  }

  broadcast(event: string, data: any) {
    this.server?.emit(event, data);
  }

  async sendToUsers(
    userIds: number[],
    event: string,
    data: any,
    preference?: NotificationPreference,
  ) {
    if (userIds.length === 0) return;
    const users = preference
      ? await this.prisma.user.findMany({
          where: { id: { in: userIds }, [preference]: true },
          select: { id: true },
        })
      : userIds.map((id) => ({ id }));
    if (users.length === 0 || !this.server) return;
    this.server.to(users.map((user) => userRoom(user.id))).emit(event, data);
  }

  private async runScheduledNotifications() {
    try {
      await this.sendChallengeReminders();
    } catch (error) {
      // A failing tick (DB hiccup) must not become an unhandled rejection.
      this.logger.warn(`scheduled notifications failed: ${String(error)}`);
    }
  }

  /** Who a challenge notification goes to. */
  private async audienceFor(challenge: ReminderChallenge): Promise<number[]> {
    if (challenge.conversation) {
      return challenge.conversation.participants.map((p) => p.userId);
    }
    if (challenge.latitude != null) {
      // Map challenges only concern the people registered to them.
      return challenge.registrations.map((r) => r.userId);
    }
    return (await this.prisma.user.findMany({ select: { id: true } })).map(
      (user) => user.id,
    );
  }

  private async sendChallengeReminders() {
    const now = new Date();
    // Only challenges that may still be running: the previous query loaded
    // every challenge since the project started, every minute.
    const challenges: ReminderChallenge[] =
      await this.prisma.challenge.findMany({
        where: {
          isActive: true,
          date: {
            lte: now,
            gte: new Date(now.getTime() - MAX_CHALLENGE_DURATION_MS),
          },
          OR: [{ endsAt: null }, { endsAt: { gt: now } }],
        },
        include: {
          conversation: {
            select: { participants: { select: { userId: true } } },
          },
          registrations: { select: { userId: true } },
        },
      });

    for (const challenge of challenges) {
      await this.announceScheduledStart(challenge, now);

      const remainingMs = challengeEndsAt(challenge).getTime() - now.getTime();
      if (remainingMs <= 0) continue;

      const thresholds = [24, 1];
      for (const [index, thresholdHours] of thresholds.entries()) {
        const thresholdMs = thresholdHours * HOUR_MS;
        const nextThresholdMs = thresholds[index + 1]
          ? thresholds[index + 1] * HOUR_MS
          : 0;
        if (
          remainingMs > thresholdMs ||
          (nextThresholdMs > 0 && remainingMs <= nextThresholdMs)
        ) {
          continue;
        }

        const key = `${challenge.id}:${thresholdHours}`;
        if (this.sentReminderKeys.has(key)) continue;
        const userIds = await this.audienceFor(challenge);
        await this.sendToUsers(
          userIds,
          'challengeReminder',
          {
            challengeId: challenge.id,
            challengeTitle: challenge.title,
            // null pour les défis de groupe ; l'app choisit sinon le titre dans sa langue.
            challengeTranslations: challenge.translations,
            hoursRemaining: thresholdHours,
            isGlobal: challenge.conversationId == null,
          },
          'notifyChallengeReminders',
        );
        const pushDelivered = await this.pushService.sendToUsers(
          userIds,
          'Défi bientôt terminé',
          `${challenge.title} : plus que ${thresholdHours} h restantes`,
          'challenges',
          {
            event: 'challengeReminder',
            challengeId: String(challenge.id),
            hoursRemaining: String(thresholdHours),
            channelId: 'challenges',
          },
          'notifyChallengeReminders',
        );
        if (pushDelivered || userIds.length === 0) {
          this.sentReminderKeys.add(key);
        }
      }
    }
  }

  /**
   * A global challenge created ahead of time is announced when it actually
   * starts (it used to be announced at creation, days before, even inactive).
   */
  private async announceScheduledStart(
    challenge: ReminderChallenge,
    now: Date,
  ) {
    if (challenge.conversationId != null) return;
    const startsAt = challenge.date.getTime();
    const wasScheduled = challenge.createdAt.getTime() < startsAt - 60_000;
    if (!wasScheduled) return; // already announced at creation
    if (now.getTime() - startsAt > START_ANNOUNCE_WINDOW_MS) return;

    const key = `${challenge.id}:start`;
    if (this.sentReminderKeys.has(key)) return;
    this.sentReminderKeys.add(key);

    await this.notifyChallengeCreated(
      challenge,
      await this.audienceFor(challenge),
    );
  }

  /** "New challenge" notification (socket + push) for a global challenge. */
  async notifyChallengeCreated(
    challenge: Pick<Challenge, 'id' | 'title' | 'translations'>,
    userIds: number[],
  ) {
    await this.sendToUsers(
      userIds,
      'challengeCreated',
      {
        challengeId: challenge.id,
        challengeTitle: challenge.title,
        // L'app choisit le titre dans sa langue (cf. global_notification_service).
        challengeTranslations: challenge.translations,
        isGlobal: true,
      },
      'notifyNewChallenges',
    );
    await this.pushService.sendToUsers(
      userIds,
      'Nouveau défi global',
      challenge.title,
      'challenges',
      {
        event: 'challengeCreated',
        challengeId: String(challenge.id),
        isGlobal: 'true',
        channelId: 'challenges',
      },
      'notifyNewChallenges',
    );
  }
}
