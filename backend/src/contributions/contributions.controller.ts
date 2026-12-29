import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { PageQueryDto } from '../common/paging.js';
import { MyPlacesDto, MyReviewsDto } from './contributions.dto.js';
import { ContributionsService } from './contributions.service.js';

@ApiTags('users')
@ApiBearerAuth()
@Controller('users/me')
export class ContributionsController {
  constructor(private readonly contributions: ContributionsService) {}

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
