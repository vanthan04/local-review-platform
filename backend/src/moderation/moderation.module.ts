import { Module } from '@nestjs/common';
import { PlacesModule } from '../places/places.module.js';
import { ModerationController } from './moderation.controller.js';
import { ModerationService } from './moderation.service.js';

@Module({
  imports: [PlacesModule],
  controllers: [ModerationController],
  providers: [ModerationService],
})
export class ModerationModule {}
