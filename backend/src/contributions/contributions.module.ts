import { Module } from '@nestjs/common';
import { PlacesModule } from '../places/places.module.js';
import { ReviewsModule } from '../reviews/reviews.module.js';
import { ActivityService } from '../activity/activity.service.js';
import { ContributionsController } from './contributions.controller.js';
import { ContributionsService } from './contributions.service.js';

@Module({
  imports: [PlacesModule, ReviewsModule],
  controllers: [ContributionsController],
  providers: [ContributionsService, ActivityService],
})
export class ContributionsModule {}
