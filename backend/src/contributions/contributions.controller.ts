import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { PageQueryDto } from '../common/paging.js';
import { ActivitiesDto } from '../activity/activity.dto.js';
import { ActivityService } from '../activity/activity.service.js';
import {
  ContributionStatsDto,
  MyPlacesDto,
  MyReviewsDto,
} from './contributions.dto.js';
import { ContributionsService } from './contributions.service.js';

@ApiTags('users')
@ApiBearerAuth()
@Controller('users/me')
export class ContributionsController {
  constructor(
    private readonly contributions: ContributionsService,
    private readonly activity: ActivityService,
  ) {}

  @Get('stats')
  @ApiOkResponse({ type: ContributionStatsDto })
  stats(@CurrentUser() user: AuthenticatedUser): Promise<ContributionStatsDto> {
    return this.contributions.stats(user.id);
  }

  @Get('activity')
  @ApiOkResponse({ type: ActivitiesDto })
  activities(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: PageQueryDto,
  ): Promise<ActivitiesDto> {
    return this.activity.list(user.id, query);
  }

  @Get('places')
  @ApiOkResponse({ type: MyPlacesDto })
  places(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: PageQueryDto,
  ): Promise<MyPlacesDto> {
    return this.contributions.listPlaces(user.id, query);
  }

  @Get('reviews')
  @ApiOkResponse({ type: MyReviewsDto })
  reviews(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: PageQueryDto,
  ): Promise<MyReviewsDto> {
    return this.contributions.listReviews(user.id, query);
  }
}
