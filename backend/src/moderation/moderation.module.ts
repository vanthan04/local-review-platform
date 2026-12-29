import { Module } from '@nestjs/common';
import { PlacesModule } from '../places/places.module.js';
import { ReviewsModule } from '../reviews/reviews.module.js';
import { ContentModerationService } from './content-moderation.service.js';
import { ModerationController } from './moderation.controller.js';
import { ModerationService } from './moderation.service.js';
import { SuggestionModerationService } from './suggestion-moderation.service.js';

@Module({
  imports: [PlacesModule, ReviewsModule],
  controllers: [ModerationController],
  providers: [
    ModerationService,
    ContentModerationService,
    SuggestionModerationService,
  ],
})
export class ModerationModule {}
