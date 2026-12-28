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
} from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { Roles } from '../auth/roles.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import {
  DecidePlaceDto,
  ModerationPlaceDto,
  ModerationPlacesDto,
  ModerationPlacesQueryDto,
} from './moderation.dto.js';
import { ModerationService } from './moderation.service.js';

/** Only for moderators and admins. */
@ApiTags('moderation')
@ApiBearerAuth()
@ApiForbiddenResponse({ type: ErrorResponseDto })
@Roles('MODERATOR', 'ADMIN')
@Controller('moderation')
export class ModerationController {
  constructor(private readonly moderation: ModerationService) {}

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
}
