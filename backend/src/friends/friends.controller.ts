import {
  Controller,
  Post,
  Patch,
  Get,
  Delete,
  Param,
  UseGuards,
  ParseIntPipe,
} from '@nestjs/common';
import { FriendsService } from './friends.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser } from '../auth/current-user.decorator';
import type { ValidatedUser } from '../auth/interfaces/auth-user.interface';

@UseGuards(JwtAuthGuard)
@Controller('friends')
export class FriendsController {
  constructor(private readonly friendsService: FriendsService) {}

  @Post('request/:username')
  sendRequest(
    @CurrentUser() user: ValidatedUser,
    @Param('username') username: string,
  ) {
    return this.friendsService.sendFriendRequest(user.userId, username);
  }

  @Patch('accept/:requestId')
  acceptRequest(
    @CurrentUser() user: ValidatedUser,
    @Param('requestId', ParseIntPipe) requestId: number,
  ) {
    return this.friendsService.acceptFriendRequest(user.userId, requestId);
  }

  @Patch('reject/:requestId')
  rejectRequest(
    @CurrentUser() user: ValidatedUser,
    @Param('requestId', ParseIntPipe) requestId: number,
  ) {
    return this.friendsService.rejectFriendRequest(user.userId, requestId);
  }

  @Post('block/:username')
  blockUser(
    @CurrentUser() user: ValidatedUser,
    @Param('username') username: string,
  ) {
    return this.friendsService.blockUser(user.userId, username);
  }

  @Get()
  getFriends(@CurrentUser() user: ValidatedUser) {
    return this.friendsService.getFriends(user.userId);
  }

  @Get('requests')
  getPendingRequests(@CurrentUser() user: ValidatedUser) {
    return this.friendsService.getPendingRequests(user.userId);
  }

  @Get('sent')
  getSentRequests(@CurrentUser() user: ValidatedUser) {
    return this.friendsService.getSentRequests(user.userId);
  }

  // Retirer un ami ou annuler une demande (envoyée ou reçue).
  @Delete(':userId')
  removeRelation(
    @CurrentUser() user: ValidatedUser,
    @Param('userId', ParseIntPipe) otherUserId: number,
  ) {
    return this.friendsService.removeRelation(user.userId, otherUserId);
  }

  @Get('blocked')
  getBlockedUsers(@CurrentUser() user: ValidatedUser) {
    return this.friendsService.getBlockedUsers(user.userId);
  }

  @Delete('blocked/:userId')
  unblockUser(
    @CurrentUser() user: ValidatedUser,
    @Param('userId', ParseIntPipe) blockedUserId: number,
  ) {
    return this.friendsService.unblockUser(user.userId, blockedUserId);
  }
}
