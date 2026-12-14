import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { AdminGuard } from '../auth/admin.guard';
import { CurrentUser } from '../auth/current-user.decorator';
import type { ValidatedUser } from '../auth/interfaces/auth-user.interface';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { AdminUsersService } from './admin-users.service';
import { ListUsersQueryDto, SetRoleDto } from './dto/admin-users.dto';

@Controller('admin/users')
@UseGuards(JwtAuthGuard, AdminGuard)
@ApiBearerAuth('access-token')
export class AdminUsersController {
  constructor(private readonly adminUsers: AdminUsersService) {}

  @Get()
  @ApiOperation({ summary: 'Lister les utilisateurs (recherche, filtre, pagination)' })
  list(@Query() query: ListUsersQueryDto) {
    return this.adminUsers.listUsers(
      query.q,
      query.filter ?? 'all',
      query.page ?? 1,
      query.pageSize ?? 20,
    );
  }

  @Patch(':id/role')
  @ApiOperation({ summary: 'Passer un utilisateur admin ou le repasser simple utilisateur' })
  setRole(
    @CurrentUser() admin: ValidatedUser,
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: SetRoleDto,
  ) {
    return this.adminUsers.setRole(admin.userId, id, dto.role);
  }
}
