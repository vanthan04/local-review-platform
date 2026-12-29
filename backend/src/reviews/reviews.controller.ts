import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiConflictResponse,
  ApiCreatedResponse,
  ApiForbiddenResponse,
  ApiNoContentResponse,
  ApiNotFoundResponse,
  ApiOkResponse,
  ApiTags,
  ApiUnprocessableEntityResponse,
} from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { Public } from '../auth/public.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import {
  CreateReviewDto,
  MyReviewDto,
  ReviewDto,
  ReviewsDto,
  ReviewsQueryDto,
  UpdateReviewDto,
} from './reviews.dto.js';
import { ReviewsService } from './reviews.service.js';

@ApiTags('reviews')
@ApiBearerAuth()
@ApiNotFoundResponse({ type: ErrorResponseDto })
@Controller()
export class ReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Get('places/:placeId/reviews')
  @Public()
  @ApiOkResponse({ type: ReviewsDto })
  list(
    @Param('placeId', ParseUUIDPipe) placeId: string,
    @Query() query: ReviewsQueryDto,
  ): Promise<ReviewsDto> {
    return this.reviews.list(placeId, query);
  }

  @Get('places/:placeId/reviews/mine')
  @ApiOkResponse({ type: MyReviewDto })
  mine(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) placeId: string,
  ): Promise<MyReviewDto> {
    return this.reviews.getMine(user.id, placeId);
  }

  @Post('places/:placeId/reviews')
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiCreatedResponse({ type: ReviewDto })
  @ApiForbiddenResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  create(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) placeId: string,
    @Body() dto: CreateReviewDto,
  ): Promise<ReviewDto> {
    return this.reviews.create(user.id, placeId, dto);
  }

  @Patch('reviews/:reviewId')
  @ApiOkResponse({ type: ReviewDto })
  @ApiForbiddenResponse({ type: ErrorResponseDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  update(
    @CurrentUser() user: AuthenticatedUser,
    @Param('reviewId', ParseUUIDPipe) id: string,
    @Body() dto: UpdateReviewDto,
  ): Promise<ReviewDto> {
    return this.reviews.update(user.id, id, dto);
  }

  @Delete('reviews/:reviewId')
  @HttpCode(204)
  @ApiNoContentResponse()
  @ApiForbiddenResponse({ type: ErrorResponseDto })
  delete(
    @CurrentUser() user: AuthenticatedUser,
    @Param('reviewId', ParseUUIDPipe) id: string,
  ): Promise<void> {
    return this.reviews.delete(user.id, id);
  }
}
