import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseGuards,
  UseInterceptors,
  UnsupportedMediaTypeException,
} from '@nestjs/common';
import { randomUUID } from 'crypto';
import { detectMediaFile } from '../media/file-signature';
import { FileInterceptor } from '@nestjs/platform-express';
import { promises as fs } from 'fs';
import { diskStorage } from 'multer';
import { basename, extname, join } from 'path';
import {
  ApiBearerAuth,
  ApiBody,
  ApiConsumes,
  ApiOperation,
  ApiResponse,
} from '@nestjs/swagger';
import { UsersService } from './users.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser } from '../auth/current-user.decorator';
import type { ValidatedUser } from '../auth/interfaces/auth-user.interface';
import { UpdatePrivacyDto } from './dto/update-privacy.dto';
import { UpdateAvatarKeyDto } from './dto/update-avatar-key.dto';
import { DeviceTokenDto } from './dto/device-token.dto';
import { UpdateNotificationsDto } from './dto/update-notifications.dto';

const ALLOWED_AVATAR_MIME_TYPES = new Set([
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/gif',
]);

const ALLOWED_AVATAR_EXTENSIONS = new Set([
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
]);

@Controller('users')
export class UsersController {
  constructor(private readonly usersService: UsersService) {}

  @Post('device-token')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  registerDeviceToken(
    @CurrentUser() user: ValidatedUser,
    @Body() body: DeviceTokenDto,
  ) {
    return this.usersService.registerDeviceToken(user.userId, body);
  }

  @Delete('device-token')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  removeDeviceToken(
    @CurrentUser() user: ValidatedUser,
    @Body() body: Pick<DeviceTokenDto, 'token'>,
  ) {
    return this.usersService.removeDeviceToken(user.userId, body.token);
  }

  // Must be declared before GET :id, otherwise "search" is parsed as an id.
  @Get('search')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Search users by username' })
  @ApiResponse({ status: 200, description: 'Matching users with privacy flag' })
  search(@Query('q') q: string, @CurrentUser() user: ValidatedUser) {
    const query = (q ?? '').trim();
    if (query.length < 1) {
      return [];
    }
    return this.usersService.searchByUsername(query, user.userId);
  }

  @Get(':id')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Get a user profile (privacy-aware)' })
  @ApiResponse({
    status: 200,
    description:
      'Full profile if public, own profile, or accepted friend; minimal locked profile otherwise',
  })
  findOne(
    @Param('id', ParseIntPipe) id: number,
    @CurrentUser() user: ValidatedUser,
  ) {
    return this.usersService.findPublicProfile(id, user.userId);
  }

  @Delete('me')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Delete the authenticated user account' })
  @ApiResponse({ status: 200, description: 'Account deleted' })
  async deleteAccount(@CurrentUser() user: ValidatedUser) {
    await this.deleteStoredAvatar(user.avatarUrl);
    await this.usersService.deleteAccount(user.userId);
    return { message: 'Account deleted' };
  }

  @Patch('me/privacy')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Set the account to public or private' })
  @ApiResponse({ status: 200, description: 'Privacy setting updated' })
  async updatePrivacy(
    @CurrentUser() user: ValidatedUser,
    @Body() body: UpdatePrivacyDto,
  ) {
    const updatedUser = await this.usersService.updatePrivacy(
      user.userId,
      body.isPrivate,
    );

    return { user: updatedUser };
  }

  @Patch('me/notifications')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  updateNotifications(
    @CurrentUser() user: ValidatedUser,
    @Body() body: UpdateNotificationsDto,
  ) {
    return this.usersService
      .updateNotifications(user.userId, body)
      .then((updatedUser) => ({ user: updatedUser }));
  }

  @Patch('me/avatar')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Update the base avatar selection' })
  @ApiResponse({ status: 200, description: 'Avatar updated successfully' })
  async updateAvatarKey(
    @CurrentUser() user: ValidatedUser,
    @Body() body: UpdateAvatarKeyDto,
  ) {
    const previousAvatarUrl = user.avatarUrl;

    const updatedUser = await this.usersService.updateAvatar(user.userId, {
      avatarKey: body.avatarKey,
      avatarUrl: null,
    });

    await this.deleteStoredAvatar(previousAvatarUrl);

    return { user: updatedUser };
  }

  @Post('me/avatar')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Upload a custom avatar image' })
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      properties: {
        file: {
          type: 'string',
          format: 'binary',
        },
      },
    },
  })
  @UseInterceptors(
    FileInterceptor('file', {
      storage: diskStorage({
        destination: './uploads',
        filename: (req, file, callback) => {
          const uniqueSuffix = randomUUID();
          const ext = extname(file.originalname).toLowerCase();
          callback(null, `avatar-${uniqueSuffix}${ext}`);
        },
      }),
      fileFilter: (_req, file, callback) => {
        const ext = extname(file.originalname).toLowerCase();
        const hasAllowedMimeType = ALLOWED_AVATAR_MIME_TYPES.has(file.mimetype);
        const hasAllowedExtension = ALLOWED_AVATAR_EXTENSIONS.has(ext);
        const isGenericBinaryUpload =
          file.mimetype === 'application/octet-stream';

        if (
          !hasAllowedExtension ||
          (!hasAllowedMimeType && !isGenericBinaryUpload)
        ) {
          callback(
            new BadRequestException(
              'Only JPEG, PNG, WebP, and GIF avatar images are allowed',
            ),
            false,
          );
          return;
        }

        callback(null, true);
      },
      limits: {
        fileSize: 5 * 1024 * 1024,
      },
    }),
  )
  async uploadAvatar(
    @UploadedFile() file: Express.Multer.File,
    @CurrentUser() user: ValidatedUser,
  ) {
    if (!file) {
      throw new BadRequestException('Avatar file is required');
    }
    // S9 : le contenu doit être une vraie image, pas seulement l'extension.
    if ((await detectMediaFile(file.path)) !== 'image') {
      await fs.unlink(file.path).catch(() => undefined);
      throw new UnsupportedMediaTypeException(
        'Only JPEG, PNG, WebP, and GIF avatar images are allowed',
      );
    }

    const avatarUrl = `/uploads/${file.filename}`;
    const previousAvatarUrl = user.avatarUrl;

    const updatedUser = await this.usersService.updateAvatar(user.userId, {
      avatarUrl,
      avatarKey: null,
    });

    await this.deleteStoredAvatar(previousAvatarUrl);

    return { user: updatedUser };
  }

  @Delete('me/avatar')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Remove avatar information' })
  async clearAvatar(@CurrentUser() user: ValidatedUser) {
    const previousAvatarUrl = user.avatarUrl;

    const updatedUser = await this.usersService.updateAvatar(user.userId, {
      avatarUrl: null,
      avatarKey: null,
    });

    await this.deleteStoredAvatar(previousAvatarUrl);

    return { user: updatedUser };
  }

  private async deleteStoredAvatar(avatarUrl?: string | null) {
    if (!avatarUrl || !avatarUrl.startsWith('/uploads/')) {
      return;
    }

    const fileName = basename(avatarUrl);
    const filePath = join(process.cwd(), 'uploads', fileName);

    try {
      await fs.unlink(filePath);
    } catch (error) {
      if (
        typeof error === 'object' &&
        error !== null &&
        'code' in error &&
        (error as { code?: string }).code === 'ENOENT'
      ) {
        return;
      }
    }
  }
}
