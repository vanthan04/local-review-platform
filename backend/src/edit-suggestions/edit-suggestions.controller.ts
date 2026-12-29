import { Body, Controller, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiConflictResponse,
  ApiCreatedResponse,
  ApiNotFoundResponse,
  ApiTags,
  ApiUnprocessableEntityResponse,
} from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import {
  CreateEditSuggestionDto,
  EditSuggestionDto,
} from './edit-suggestions.dto.js';
import { EditSuggestionsService } from './edit-suggestions.service.js';

@ApiTags('places')
@ApiBearerAuth()
@Controller('places/:placeId/edit-suggestions')
export class EditSuggestionsController {
  constructor(private readonly suggestions: EditSuggestionsService) {}

  @Post()
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiCreatedResponse({ type: EditSuggestionDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  create(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) placeId: string,
    @Body() dto: CreateEditSuggestionDto,
  ): Promise<EditSuggestionDto> {
    return this.suggestions.create(user.id, placeId, dto);
  }
}
