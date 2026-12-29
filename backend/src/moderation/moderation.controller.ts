import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Query,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiConflictResponse,
  ApiForbiddenResponse,
  ApiNotFoundResponse,
  ApiOkResponse,
  ApiTags,
  ApiUnprocessableEntityResponse,
} from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { Roles } from '../auth/roles.decorator.js';
import { ReviewWithPlaceDto } from '../contributions/contributions.dto.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import {
  DecidePlaceDto,
  DecideReportDto,
  DecideReviewDto,
  DecideSuggestionDto,
  EditPlaceDto,
  ModerationActionsDto,
  ModerationActionsQueryDto,
  ModerationPlaceDto,
  ModerationPlacesDto,
  ModerationPlacesQueryDto,
  ModerationReportDto,
  ModerationReportsDto,
  ModerationReportsQueryDto,
  ModerationSuggestionDto,
  ModerationSuggestionsDto,
  ModerationSuggestionsQueryDto,
} from './moderation.dto.js';
import { ContentModerationService } from './content-moderation.service.js';
import { ModerationService } from './moderation.service.js';
import { SuggestionModerationService } from './suggestion-moderation.service.js';

/** Only for moderators and admins. */
@ApiTags('moderation')
@ApiBearerAuth()
@ApiForbiddenResponse({ type: ErrorResponseDto })
@Roles('MODERATOR', 'ADMIN')
@Controller('moderation')
export class ModerationController {
  constructor(
    private readonly moderation: ModerationService,
    private readonly content: ContentModerationService,
    private readonly suggestions: SuggestionModerationService,
  ) {}

  @Get('places')
  @ApiOkResponse({ type: ModerationPlacesDto })
  places(
    @Query() query: ModerationPlacesQueryDto,
  ): Promise<ModerationPlacesDto> {
    return this.moderation.listPlaces(query);
  }

  @Patch('places/:placeId/status')
  @ApiOkResponse({ type: ModerationPlaceDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  decide(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) id: string,
    @Body() dto: DecidePlaceDto,
  ): Promise<ModerationPlaceDto> {
    return this.moderation.decidePlace(user.id, id, dto);
  }

  @Patch('places/:placeId')
  @ApiOkResponse({ type: ModerationPlaceDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  editPlace(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) id: string,
    @Body() dto: EditPlaceDto,
  ): Promise<ModerationPlaceDto> {
    return this.moderation.editPlace(user.id, id, dto);
  }

  @Get('edit-suggestions')
  @ApiOkResponse({ type: ModerationSuggestionsDto })
  editSuggestions(
    @Query() query: ModerationSuggestionsQueryDto,
  ): Promise<ModerationSuggestionsDto> {
    return this.suggestions.list(query);
  }

  @Patch('edit-suggestions/:suggestionId')
  @ApiOkResponse({ type: ModerationSuggestionDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  decideSuggestion(
    @CurrentUser() user: AuthenticatedUser,
    @Param('suggestionId', ParseUUIDPipe) id: string,
    @Body() dto: DecideSuggestionDto,
  ): Promise<ModerationSuggestionDto> {
    return this.suggestions.decide(user.id, id, dto);
  }

  @Get('reports')
  @ApiOkResponse({ type: ModerationReportsDto })
  reports(
    @Query() query: ModerationReportsQueryDto,
  ): Promise<ModerationReportsDto> {
    return this.content.listReports(query);
  }

  @Patch('reports/:reportId')
  @ApiOkResponse({ type: ModerationReportDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  decideReport(
    @CurrentUser() user: AuthenticatedUser,
    @Param('reportId', ParseUUIDPipe) id: string,
    @Body() dto: DecideReportDto,
  ): Promise<ModerationReportDto> {
    return this.content.decideReport(user.id, id, dto);
  }

  @Patch('reviews/:reviewId/status')
  @ApiOkResponse({ type: ReviewWithPlaceDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  decideReview(
    @CurrentUser() user: AuthenticatedUser,
    @Param('reviewId', ParseUUIDPipe) id: string,
    @Body() dto: DecideReviewDto,
  ): Promise<ReviewWithPlaceDto> {
    return this.content.decideReview(user.id, id, dto);
  }

  /** The audit log, for admins only. */
  @Get('actions')
  @Roles('ADMIN')
  @ApiOkResponse({ type: ModerationActionsDto })
  actions(
    @Query() query: ModerationActionsQueryDto,
  ): Promise<ModerationActionsDto> {
    return this.content.listActions(query);
  }
}
