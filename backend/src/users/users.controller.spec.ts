import { BadRequestException } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { UsersController } from './users.controller';
import { UsersService } from './users.service';
import { mkdtempSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';

describe('UsersController', () => {
  let controller: UsersController;
  let usersService: {
    searchByUsername: jest.Mock;
    findPublicProfile: jest.Mock;
    deleteAccount: jest.Mock;
    updatePrivacy: jest.Mock;
    updateAvatar: jest.Mock;
    getAvatarUrl: jest.Mock;
  };

  const user = { userId: 1, email: 'a@b.com', username: 'alice' };

  beforeEach(async () => {
    usersService = {
      searchByUsername: jest.fn(),
      findPublicProfile: jest.fn(),
      deleteAccount: jest.fn(),
      updatePrivacy: jest.fn(),
      updateAvatar: jest.fn(),
      // The JWT user carries no avatar: the previous one is read from the DB.
      getAvatarUrl: jest.fn().mockResolvedValue(null),
    };

    const module: TestingModule = await Test.createTestingModule({
      controllers: [UsersController],
      providers: [{ provide: UsersService, useValue: usersService }],
    }).compile();

    controller = module.get<UsersController>(UsersController);
  });

  it('should be defined', () => {
    expect(controller).toBeDefined();
  });

  describe('search', () => {
    it.each([undefined, '', '   '])(
      'returns an empty list for %p without hitting the service',
      (q) => {
        expect(controller.search(q as string, user)).toEqual([]);
        expect(usersService.searchByUsername).not.toHaveBeenCalled();
      },
    );

    it('trims the query and passes the requester id', async () => {
      usersService.searchByUsername.mockResolvedValue([{ id: 2 }]);
      await expect(controller.search('  bob ', user)).resolves.toEqual([
        { id: 2 },
      ]);
      expect(usersService.searchByUsername).toHaveBeenCalledWith('bob', 1);
    });
  });

  describe('findOne', () => {
    it('delegates to findPublicProfile as the authenticated user', async () => {
      usersService.findPublicProfile.mockResolvedValue({ id: 2 });
      await expect(controller.findOne(2, user)).resolves.toEqual({ id: 2 });
      expect(usersService.findPublicProfile).toHaveBeenCalledWith(2, 1);
    });
  });

  describe('deleteAccount', () => {
    it('deletes the account and returns a confirmation message', async () => {
      usersService.deleteAccount.mockResolvedValue(undefined);
      await expect(controller.deleteAccount(user)).resolves.toEqual({
        message: 'Account deleted',
      });
      expect(usersService.deleteAccount).toHaveBeenCalledWith(1);
    });
  });

  describe('updatePrivacy', () => {
    it('updates the privacy flag and returns the updated user', async () => {
      usersService.updatePrivacy.mockResolvedValue({ id: 1, isPrivate: true });
      await expect(
        controller.updatePrivacy(user, { isPrivate: true }),
      ).resolves.toEqual({ user: { id: 1, isPrivate: true } });
      expect(usersService.updatePrivacy).toHaveBeenCalledWith(1, true);
    });
  });

  describe('updateAvatarKey', () => {
    it('clears the uploaded avatar and stores the new base key', async () => {
      usersService.updateAvatar.mockResolvedValue({
        id: 1,
        avatarKey: 'ember',
      });
      await expect(
        controller.updateAvatarKey(user, { avatarKey: 'ember' }),
      ).resolves.toEqual({ user: { id: 1, avatarKey: 'ember' } });
      expect(usersService.updateAvatar).toHaveBeenCalledWith(1, {
        avatarKey: 'ember',
        avatarUrl: null,
      });
    });
  });

  describe('uploadAvatar', () => {
    it('throws BadRequestException when no file is provided', async () => {
      await expect(
        controller.uploadAvatar(undefined as any, user),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(usersService.updateAvatar).not.toHaveBeenCalled();
    });

    it('stores the uploaded avatar url', async () => {
      const dir = mkdtempSync(join(tmpdir(), 'crazyreal-avatar-'));
      const path = join(dir, 'avatar-123.png');
      writeFileSync(path, Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
      const file = { filename: 'avatar-123.png', path } as Express.Multer.File;
      usersService.updateAvatar.mockResolvedValue({ id: 1 });

      await expect(controller.uploadAvatar(file, user)).resolves.toEqual({
        user: { id: 1 },
      });
      expect(usersService.updateAvatar).toHaveBeenCalledWith(1, {
        avatarUrl: '/uploads/avatar-123.png',
        avatarKey: null,
      });
    });
  });

  describe('uploadAvatar content check', () => {
    it('refuses a file that is not really an image', async () => {
      const dir = mkdtempSync(join(tmpdir(), 'crazyreal-avatar-'));
      const path = join(dir, 'avatar-evil.png');
      writeFileSync(path, '<html></html>');
      const file = { filename: 'avatar-evil.png', path } as Express.Multer.File;

      await expect(controller.uploadAvatar(file, user)).rejects.toBeInstanceOf(
        BadRequestException,
      );
      expect(usersService.updateAvatar).not.toHaveBeenCalled();
    });
  });

  describe('clearAvatar', () => {
    it('removes avatar information', async () => {
      usersService.updateAvatar.mockResolvedValue({ id: 1 });
      await controller.clearAvatar(user);
      expect(usersService.updateAvatar).toHaveBeenCalledWith(1, {
        avatarUrl: null,
        avatarKey: null,
      });
    });
  });
});
