import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { FeedGateway } from './feed.gateway';

@Module({
  imports: [AuthModule],
  providers: [FeedGateway],
  exports: [FeedGateway],
})
export class FeedModule {}
