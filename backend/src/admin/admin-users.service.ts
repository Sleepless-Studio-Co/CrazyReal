import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

// Jamais de mot de passe ni de jeton dans les réponses admin.
const userAdminSelect = {
  id: true,
  username: true,
  email: true,
  avatarUrl: true,
  avatarKey: true,
  role: true,
  emailVerified: true,
  createdAt: true,
  isBanned: true,
  banReason: true,
  bannedAt: true,
} satisfies Prisma.UserSelect;

@Injectable()
export class AdminUsersService {
  constructor(private readonly prisma: PrismaService) {}

  async listUsers(
    q: string | undefined,
    filter: 'all' | 'admin' | 'banned',
    page: number,
    pageSize: number,
  ) {
    const search = q?.trim();
    const where: Prisma.UserWhereInput = {
      ...(search
        ? {
            OR: [
              { username: { contains: search, mode: 'insensitive' } },
              { email: { contains: search, mode: 'insensitive' } },
            ],
          }
        : {}),
      ...(filter === 'admin' ? { role: Role.ADMIN } : {}),
      ...(filter === 'banned' ? { isBanned: true } : {}),
    };

    const [items, total] = await this.prisma.$transaction([
      this.prisma.user.findMany({
        where,
        select: userAdminSelect,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * pageSize,
        take: pageSize,
      }),
      this.prisma.user.count({ where }),
    ]);

    return { items, total, page, pageSize };
  }

  async setRole(adminId: number, userId: number, role: Role) {
    if (userId === adminId) {
      throw new ConflictException('Vous ne pouvez pas modifier votre propre rôle.');
    }
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, isBanned: true },
    });
    if (!user) throw new NotFoundException('Utilisateur introuvable.');
    if (role === Role.ADMIN && user.isBanned) {
      throw new ConflictException('Débannissez ce compte avant de le passer admin.');
    }

    return this.prisma.user.update({
      where: { id: userId },
      data: { role },
      select: userAdminSelect,
    });
  }
}
