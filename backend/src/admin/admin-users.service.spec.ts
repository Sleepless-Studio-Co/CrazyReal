import { ConflictException, NotFoundException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { AdminUsersService } from './admin-users.service';

describe('AdminUsersService', () => {
  const prisma = {
    $transaction: jest.fn(),
    user: { findMany: jest.fn(), count: jest.fn(), findUnique: jest.fn(), update: jest.fn() },
  };
  let service: AdminUsersService;

  beforeEach(() => {
    jest.resetAllMocks();
    prisma.$transaction.mockImplementation((ops: Promise<unknown>[]) => Promise.all(ops));
    service = new AdminUsersService(prisma as never);
  });

  it('recherche par pseudo ou email, sans mot de passe dans la sélection', async () => {
    prisma.user.findMany.mockResolvedValue([]);
    prisma.user.count.mockResolvedValue(0);

    const res = await service.listUsers(' lea ', 'banned', 2, 10);

    const query = prisma.user.findMany.mock.calls[0][0];
    expect(query.where.isBanned).toBe(true);
    expect(query.where.OR).toHaveLength(2);
    expect(query.skip).toBe(10);
    expect(query.take).toBe(10);
    expect(query.select.password).toBeUndefined();
    expect(res).toEqual({ items: [], total: 0, page: 2, pageSize: 10 });
  });

  it('refuse de modifier son propre rôle', async () => {
    await expect(service.setRole(1, 1, Role.USER)).rejects.toBeInstanceOf(ConflictException);
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('refuse un utilisateur inconnu', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    await expect(service.setRole(1, 2, Role.ADMIN)).rejects.toBeInstanceOf(NotFoundException);
  });

  it('refuse de promouvoir un compte banni', async () => {
    prisma.user.findUnique.mockResolvedValue({ id: 2, isBanned: true });
    await expect(service.setRole(1, 2, Role.ADMIN)).rejects.toBeInstanceOf(ConflictException);
  });

  it('change le rôle', async () => {
    prisma.user.findUnique.mockResolvedValue({ id: 2, isBanned: false });
    prisma.user.update.mockResolvedValue({ id: 2, role: Role.ADMIN });
    await expect(service.setRole(1, 2, Role.ADMIN)).resolves.toEqual({ id: 2, role: Role.ADMIN });
    expect(prisma.user.update.mock.calls[0][0].data).toEqual({ role: Role.ADMIN });
  });
});
