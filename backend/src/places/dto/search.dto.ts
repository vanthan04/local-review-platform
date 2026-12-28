import { ApiProperty, ApiPropertyOptional, PickType } from '@nestjs/swagger';
import {
  IsIn,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { ToNumber } from '../../common/transforms.js';
import { PlaceDto } from './place.dto.js';

export const MAX_MAP_PLACES = 300;
export const MAX_MAP_SPAN_DEGREES = 5;
export const MAX_RADIUS_METERS = 20_000;
export const PLACE_SORTS = ['nearest', 'newest'] as const;
export type PlaceSort = (typeof PLACE_SORTS)[number];

/** Filters that the map and the list share. */
export class PlaceFiltersDto {
  @ApiPropertyOptional({
    maxLength: 100,
    description:
      'Every word must start a word of the name or address. Accents and case do not matter.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  q?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiPropertyOptional({ minimum: 1, maximum: 5 })
  @IsOptional()
  @ToNumber()
  @IsNumber()
  @Min(1)
  @Max(5)
  minRating?: number;
}

export class MapQueryDto extends PlaceFiltersDto {
  @ApiProperty({ example: 10.8 })
  @ToNumber()
  @IsNumber()
  @Min(-90)
  @Max(90)
  north: number;

  @ApiProperty({ example: 10.7 })
  @ToNumber()
  @IsNumber()
  @Min(-90)
  @Max(90)
  south: number;

  @ApiProperty({ example: 106.8 })
  @ToNumber()
  @IsNumber()
  @Min(-180)
  @Max(180)
  east: number;

  @ApiProperty({
    example: 106.6,
    description: 'Greater than east when the area crosses the 180th meridian',
  })
  @ToNumber()
  @IsNumber()
  @Min(-180)
  @Max(180)
  west: number;

  @ApiPropertyOptional({ default: MAX_MAP_PLACES, maximum: MAX_MAP_PLACES })
  @IsOptional()
  @ToNumber()
  @IsInt()
  @Min(1)
  @Max(MAX_MAP_PLACES)
  limit: number = MAX_MAP_PLACES;
}

export class MapPlaceDto extends PickType(PlaceDto, [
  'id',
  'name',
  'latitude',
  'longitude',
] as const) {}

export class MapPlacesDto {
  @ApiProperty({ type: [MapPlaceDto] })
  items: MapPlaceDto[];

  @ApiProperty({ description: 'More places exist in this area' })
  truncated: boolean;
}

export class PlacesQueryDto extends PlaceFiltersDto {
  @ApiProperty({ example: 10.7769 })
  @ToNumber()
  @IsNumber()
  @Min(-90)
  @Max(90)
  latitude: number;

  @ApiProperty({ example: 106.7009 })
  @ToNumber()
  @IsNumber()
  @Min(-180)
  @Max(180)
  longitude: number;

  @ApiPropertyOptional({
    maximum: MAX_RADIUS_METERS,
    description: 'In meters. Everywhere when left out.',
  })
  @IsOptional()
  @ToNumber()
  @IsInt()
  @Min(1)
  @Max(MAX_RADIUS_METERS)
  radius?: number;

  @ApiPropertyOptional({ enum: PLACE_SORTS, default: 'nearest' })
  @IsOptional()
  @IsIn(PLACE_SORTS)
  sort: PlaceSort = 'nearest';

  @ApiPropertyOptional({ default: 20, maximum: 50 })
  @IsOptional()
  @ToNumber()
  @IsInt()
  @Min(1)
  @Max(50)
  limit: number = 20;

  @ApiPropertyOptional({
    description: 'nextCursor of the previous page, with the same other values',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  cursor?: string;
}

export class PlaceSummaryDto extends PickType(PlaceDto, [
  'id',
  'name',
  'address',
  'latitude',
  'longitude',
  'category',
  'averageRating',
  'reviewCount',
] as const) {
  @ApiProperty({ example: 350 })
  distanceMeters: number;

  @ApiProperty({
    type: String,
    nullable: true,
    description: 'The first image. Expires',
  })
  thumbnailUrl: string | null;
}

export class PlaceSummariesDto {
  @ApiProperty({ type: [PlaceSummaryDto] })
  items: PlaceSummaryDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}
