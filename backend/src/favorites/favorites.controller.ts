import {
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiNoContentResponse,
  ApiNotFoundResponse,
  ApiOkResponse,
  ApiTags,
} from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import { PageQueryDto } from '../common/paging.js';
import { FavoriteDto, FavoritesDto } from './favorites.dto.js';
import { FavoritesService } from './favorites.service.js';

/** Private to each user. */
@ApiTags('favorites')
@ApiBearerAuth()
@Controller()
export class FavoritesController {
  constructor(private readonly favorites: FavoritesService) {}

  @Get('users/me/favorites')
  @ApiOkResponse({ type: FavoritesDto })
  list(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: PageQueryDto,
  ): Promise<FavoritesDto> {
    return this.favorites.list(user.id, query);
  }

  @Get('places/:placeId/favorite')
  @ApiOkResponse({ type: FavoriteDto })
  get(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) placeId: string,
  ): Promise<FavoriteDto> {
    return this.favorites.get(user.id, placeId);
  }

  @Post('places/:placeId/favorite')
  @HttpCode(204)
  @ApiNoContentResponse()
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  add(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) placeId: string,
  ): Promise<void> {
    return this.favorites.add(user.id, placeId);
  }

  @Delete('places/:placeId/favorite')
  @HttpCode(204)
  @ApiNoContentResponse()
  remove(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) placeId: string,
  ): Promise<void> {
    return this.favorites.remove(user.id, placeId);
  }
}
