import { ServiceUnavailableException } from '@nestjs/common';
import { HealthController } from './health.controller';
import { PrismaService } from './prisma/prisma.service';

describe('HealthController', () => {
  const build = (queryRaw: jest.Mock) =>
    new HealthController({ $queryRaw: queryRaw } as unknown as PrismaService);

  it('returns ok when the database answers', async () => {
    await expect(
      build(jest.fn().mockResolvedValue([{ '?column?': 1 }])).check(),
    ).resolves.toEqual({
      status: 'ok',
    });
  });

  it('throws 503 when the database is unreachable', async () => {
    await expect(
      build(jest.fn().mockRejectedValue(new Error('down'))).check(),
    ).rejects.toBeInstanceOf(ServiceUnavailableException);
  });
});
