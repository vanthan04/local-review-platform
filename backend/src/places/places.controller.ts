import {
  Body,
  Controller,
  Get,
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
import { OptionalAuth, Public } from '../auth/public.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import {
  CreatePlaceDto,
  PlaceDto,
  PossibleDuplicateDto,
  UpdatePlaceDto,
} from './dto/place.dto.js';
import {
  MapPlacesDto,
  MapQueryDto,
  NearbyPlacesDto,
  NearbyQueryDto,
} from './dto/search.dto.js';
import { PlacesSearchService } from './places-search.service.js';
import { PlacesService } from './places.service.js';

@ApiTags('places')
@ApiBearerAuth()
@Controller('places')
export class PlacesController {
  constructor(
    private readonly places: PlacesService,
    private readonly search: PlacesSearchService,
  ) {}

  @Get('map')
  @Public()
  @ApiOkResponse({ type: MapPlacesDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  map(@Query() query: MapQueryDto): Promise<MapPlacesDto> {
    return this.search.inViewport(query);
  }

  @Get('nearby')
  @Public()
  @ApiOkResponse({ type: NearbyPlacesDto })
  nearby(@Query() query: NearbyQueryDto): Promise<NearbyPlacesDto> {
    return this.search.nearby(query);
  }

  @Post()
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiCreatedResponse({ type: PlaceDto })
  @ApiConflictResponse({ type: PossibleDuplicateDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  create(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreatePlaceDto,
  ): Promise<PlaceDto> {
    return this.places.create(user.id, dto);
  }

  @Get(':placeId')
  @OptionalAuth()
  @ApiOkResponse({ type: PlaceDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  get(
    @Param('placeId', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthenticatedUser | undefined,
  ): Promise<PlaceDto> {
    return this.places.get(id, user);
  }

  @Patch(':placeId')
  @ApiOkResponse({ type: PlaceDto })
  @ApiForbiddenResponse({ type: ErrorResponseDto })
  @ApiNotFoundResponse({ type: ErrorResponseDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  update(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) id: string,
    @Body() dto: UpdatePlaceDto,
  ): Promise<PlaceDto> {
    return this.places.update(user.id, id, dto);
  }
}
