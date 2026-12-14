import { Module } from '@nestjs/common';
import { AdminService } from './admin.service';
import { AdminController } from './admin.controller';
import { AdminUsersController } from './admin-users.controller';
import { AdminUsersService } from './admin-users.service';
import { PrismaModule } from '../prisma/prisma.module';
import { AdminGuard } from '../auth/admin.guard';
import { NotificationsModule } from '../bootstrap/notifications.module';

@Module({
  imports: [PrismaModule, NotificationsModule],
  providers: [AdminService, AdminUsersService, AdminGuard],
  controllers: [AdminController, AdminUsersController],
})
export class AdminModule {}
