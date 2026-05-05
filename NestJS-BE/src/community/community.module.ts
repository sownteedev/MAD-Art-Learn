import { Module } from '@nestjs/common';
import { CommunityController } from './community.controller';
import { CommunityService } from './community.service';
import { ContentModule } from '../content/content.module';
import { RealtimeModule } from '../realtime/realtime.module';

@Module({
  imports: [ContentModule, RealtimeModule],
  controllers: [CommunityController],
  providers: [CommunityService],
})
export class CommunityModule {}
