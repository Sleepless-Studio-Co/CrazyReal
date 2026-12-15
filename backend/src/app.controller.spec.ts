import { Test, TestingModule } from '@nestjs/testing';
import { AppController } from './app.controller';
import { PrismaService } from './prisma/prisma.service';
import { FeedGateway } from './feed/feed.gateway';
import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import { mkdtempSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import { visiblePostWhere } from './posts/post-visibility';

// A real file with JPEG magic bytes: uploads are checked by content.
const tmp = mkdtempSync(join(tmpdir(), 'crazyreal-upload-'));
function jpegFile(name = 'test-image.jpg'): Express.Multer.File {
  const path = join(tmp, name);
  writeFileSync(path, Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0x10]));
  return {
    filename: name,
    originalname: 'test.jpg',
    mimetype: 'image/jpeg',
    path,
  } as Express.Multer.File;
}
const author = {
  id: 123,
  username: 'test-user',
  avatarUrl: null,
  avatarKey: null,
  isPrivate: false,
};

describe('AppController', () => {
  let appController: AppController;
  let prismaService: {
    challenge: {
      findMany: jest.Mock;
      findUnique: jest.Mock;
    };
    participant: {
      findUnique: jest.Mock;
    };
    post: {
      create: jest.Mock;
      findFirst: jest.Mock;
      findMany: jest.Mock;
    };
    friendship: {
      findMany: jest.Mock;
    };
  };
  let feedGateway: {
    broadcastNewPost: jest.Mock;
  };

  beforeEach(async () => {
    prismaService = {
      challenge: {
        findMany: jest.fn(),
        findUnique: jest.fn(),
      },
      participant: {
        findUnique: jest.fn(),
      },
      post: {
        create: jest.fn(),
        findFirst: jest.fn(),
        findMany: jest.fn(),
      },
      friendship: {
        findMany: jest.fn(),
      },
    };
    feedGateway = {
      broadcastNewPost: jest.fn().mockResolvedValue(undefined),
    };

    const app: TestingModule = await Test.createTestingModule({
      controllers: [AppController],
      providers: [
        {
          provide: PrismaService,
          useValue: prismaService,
        },
        {
          provide: FeedGateway,
          useValue: feedGateway,
        },
      ],
    }).compile();

    appController = app.get<AppController>(AppController);
  });

  describe('getCurrentChallenge', () => {
    it('should return the active challenge from candidates', async () => {
      const now = new Date();
      const challenge = {
        id: 1,
        title: 'Grimace Challenge',
        description: 'Fais une grimace ! 🤪',
        date: new Date(now.getTime() - 60 * 60 * 1000),
        type: 'WEEKLY_A',
        isActive: true,
      };
      prismaService.challenge.findMany.mockResolvedValue([challenge]);

      await expect(appController.getCurrentChallenge()).resolves.toEqual(
        challenge,
      );
      expect(prismaService.challenge.findMany).toHaveBeenCalled();
    });

    it('should throw NotFoundException when no active challenge exists', async () => {
      prismaService.challenge.findMany.mockResolvedValue([]);

      await expect(appController.getCurrentChallenge()).rejects.toThrow(
        NotFoundException,
      );
    });
  });

  describe('getNearbyChallenges', () => {
    const user = { userId: 1 } as any;

    it('keeps live and upcoming challenges within the radius, closest first', async () => {
      const now = Date.now();
      const base = {
        type: 'SPECIAL',
        durationHours: null,
        endsAt: null,
        isActive: true,
        registrations: [],
        _count: { registrations: 0 },
      };
      const hour = 60 * 60 * 1000;
      prismaService.challenge.findMany.mockResolvedValue([
        // Tour Eiffel, en cours
        { ...base, id: 1, date: new Date(now - hour), latitude: 48.8584, longitude: 2.2945 },
        // Lyon, hors rayon
        { ...base, id: 2, date: new Date(now - hour), latitude: 45.764, longitude: 4.8357 },
        // Louvre, à venir + inscrit
        { ...base, id: 4, date: new Date(now + hour), latitude: 48.8606, longitude: 2.3376,
          registrations: [{ id: 9 }], _count: { registrations: 3 } },
        // Terminé
        { ...base, id: 5, date: new Date(now - 48 * hour), latitude: 48.853, longitude: 2.35 },
      ]);

      // Notre-Dame
      const result = await appController.getNearbyChallenges(user, '48.853', '2.3499', '30');

      expect(result.map((c) => c.id)).toEqual([4, 1]);
      expect(result[0]).toMatchObject({ isLive: false, registered: true, participants: 3 });
      expect(result[1].isLive).toBe(true);
      expect(result[1].distanceKm).toBeGreaterThan(3);
      expect(result[1].distanceKm).toBeLessThan(5);
    });

    it('rejects invalid coordinates and radius over 30 km', async () => {
      await expect(appController.getNearbyChallenges(user, 'abc', '2', '10')).rejects.toThrow(
        BadRequestException,
      );
      await expect(appController.getNearbyChallenges(user, '48', '2', '31')).rejects.toThrow(
        BadRequestException,
      );
    });
  });

  describe('uploadPhoto', () => {
    it('should associate post with the current active challenge', async () => {
      const now = new Date();
      const challenge = {
        id: 42,
        title: 'Test Challenge',
        description: 'Test',
        date: new Date(now.getTime() - 60 * 60 * 1000),
        type: 'WEEKLY_A',
        isActive: true,
      };
      const file = jpegFile();
      const user = {
        userId: 123,
        email: 'user@example.com',
        username: 'test-user',
      };

      prismaService.challenge.findMany.mockResolvedValue([challenge]);
      prismaService.post.create.mockResolvedValue({
        id: 1,
        photoUrl: 'http://localhost:3000/uploads/test-image.jpg',
        challengeId: 42,
        userId: 123,
        user: author,
      });
      prismaService.post.findFirst.mockResolvedValue(null);

      await appController.uploadPhoto(file, user);

      expect(prismaService.post.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            challengeId: 42,
            userId: 123,
          }),
        }),
      );
      // Realtime delivery is audience-aware: it needs the author's privacy.
      expect(feedGateway.broadcastNewPost).toHaveBeenCalledWith(
        expect.objectContaining({ id: 1, user: expect.not.objectContaining({ isPrivate: false }) }),
        { id: 123, isPrivate: false },
      );
    });

    it('rejects a file whose content is not an image (415)', async () => {
      const now = new Date();
      prismaService.challenge.findMany.mockResolvedValue([
        { id: 42, date: new Date(now.getTime() - 3600 * 1000), type: 'WEEKLY_A', isActive: true },
      ]);
      prismaService.post.findFirst.mockResolvedValue(null);
      const path = join(tmp, 'evil.jpg');
      writeFileSync(path, '<html><script>alert(1)</script></html>');
      const file = {
        filename: 'evil.jpg',
        originalname: 'evil.jpg',
        mimetype: 'image/jpeg',
        path,
      } as Express.Multer.File;

      await expect(
        appController.uploadPhoto(file, { userId: 123, email: 'e', username: 'u' }),
      ).rejects.toMatchObject({ status: 415 });
      expect(prismaService.post.create).not.toHaveBeenCalled();
    });

    it('should post to an explicit group challenge when the user is a member', async () => {
      const now = new Date();
      const file = jpegFile('group.jpg');
      const user = {
        userId: 123,
        email: 'user@example.com',
        username: 'test-user',
      };

      prismaService.challenge.findUnique.mockResolvedValue({
        id: 77,
        title: 'Group challenge',
        conversationId: 5,
        date: new Date(now.getTime() - 60 * 60 * 1000),
        endsAt: new Date(now.getTime() + 60 * 60 * 1000),
        isActive: true,
      });
      prismaService.participant.findUnique.mockResolvedValue({ id: 1 });
      prismaService.post.create.mockResolvedValue({
        id: 2,
        photoUrl: '/uploads/test-image.jpg',
        challengeId: 77,
        userId: 123,
        user: author,
      });

      await appController.uploadPhoto(file, user, '77');

      expect(prismaService.post.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            challengeId: 77,
            userId: 123,
          }),
        }),
      );
    });

    it('should reject a second post for the same challenge and user', async () => {
      const now = new Date();
      const challenge = {
        id: 42,
        date: new Date(now.getTime() - 60 * 60 * 1000),
        type: 'WEEKLY_A',
        isActive: true,
      };
      const file = jpegFile('dup.jpg');
      const user = { userId: 123, email: 'user@example.com', username: 'test-user' };

      prismaService.challenge.findMany.mockResolvedValue([challenge]);
      prismaService.post.findFirst.mockResolvedValue({ id: 1 });

      await expect(appController.uploadPhoto(file, user)).rejects.toThrow(
        ConflictException,
      );
      expect(prismaService.post.create).not.toHaveBeenCalled();
    });

    it('should throw BadRequestException when no active challenge exists', async () => {
      const file = jpegFile('none.jpg');
      const user = {
        userId: 123,
        email: 'user@example.com',
        username: 'test-user',
      };

      prismaService.challenge.findMany.mockResolvedValue([]);

      await expect(appController.uploadPhoto(file, user)).rejects.toThrow(
        BadRequestException,
      );
    });
  });

  describe('getPosts', () => {
    it('applies the shared post visibility rule to the feed', async () => {
      prismaService.challenge.findMany.mockResolvedValue([]);
      prismaService.friendship.findMany.mockResolvedValue([
        { userId: 10, friendId: 20, status: 'ACCEPTED' },
      ]);
      prismaService.challenge.findMany.mockResolvedValue([]);
      prismaService.post.findMany.mockResolvedValue([]);

      await appController.getPosts({
        userId: 10,
        email: 'user@example.com',
        username: 'user',
      });

      const query = prismaService.post.findMany.mock.calls[0][0] as any;
      expect(query.where.AND[0]).toEqual(
        visiblePostWhere(10, { friendIds: [20], blockedIds: [] }),
      );
    });
  });

  describe('getTopPosts', () => {
    const user = { userId: 10, email: 'user@example.com', username: 'user' };

    it('ranks upvoted posts of completed global challenges only', async () => {
      const now = Date.now();
      prismaService.challenge.findMany.mockResolvedValue([
        // Terminé : commencé il y a 10 jours, durée 24 h.
        { id: 1, date: new Date(now - 10 * 24 * 3600 * 1000), type: 'SPECIAL', durationHours: null, endsAt: null, isActive: true },
        // En cours : commencé il y a 1 h.
        { id: 2, date: new Date(now - 3600 * 1000), type: 'WEEKLY_A', durationHours: null, endsAt: null, isActive: true },
      ]);
      prismaService.friendship.findMany.mockResolvedValue([
        { userId: 20, friendId: 10, status: 'ACCEPTED' },
      ]);
      prismaService.post.findMany.mockResolvedValue([]);

      await appController.getTopPosts(user);

      expect(prismaService.challenge.findMany).toHaveBeenCalledWith({
        where: expect.objectContaining({ conversationId: null }),
      });
      const query = prismaService.post.findMany.mock.calls[0][0] as any;
      expect(query.where.AND[0]).toEqual(
        visiblePostWhere(10, { friendIds: [20], blockedIds: [] }),
      );
      expect(query.where.AND[1].challengeId).toEqual({ in: [1] });
      expect(query.where.AND[1].upVotes).toEqual({ some: {} });
      expect(query.where.AND[1].createdAt).toBeUndefined();
      expect(query.orderBy[0]).toEqual({ upVotes: { _count: 'desc' } });
    });

    it('restricts posts to the requested period', async () => {
      prismaService.challenge.findMany.mockResolvedValue([]);
      prismaService.friendship.findMany.mockResolvedValue([]);
      prismaService.post.findMany.mockResolvedValue([]);

      const before = Date.now();
      await appController.getTopPosts(user, 'week');

      const query = prismaService.post.findMany.mock.calls[0][0] as any;
      const since = query.where.AND[1].createdAt.gte.getTime();
      expect(before - since).toBeGreaterThanOrEqual(7 * 24 * 3600 * 1000 - 1000);
      expect(before - since).toBeLessThanOrEqual(7 * 24 * 3600 * 1000 + 1000);
    });

    it('rejects an unknown period', async () => {
      await expect(appController.getTopPosts(user, 'year')).rejects.toThrow(BadRequestException);
    });
  });
});
