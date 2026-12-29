import {
  ApiProperty,
  ApiPropertyOptional,
  PartialType,
  PickType,
} from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Matches,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { CategoryDto } from '../../categories/categories.controller.js';
import { ErrorResponseDto } from '../../common/error-response.dto.js';
import { Trim } from '../../common/transforms.js';
import { PlaceStatus } from '../../generated/prisma/client.js';

export const MAX_PLACE_IMAGES = 5;

export class DuplicateAcknowledgementDto {
  @ApiProperty({ type: [String], format: 'uuid' })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(20)
  @IsUUID(undefined, { each: true })
  candidateIds: string[];

  @ApiProperty({ example: 'Different cafe on the second floor' })
  @Trim()
  @IsString()
  @Length(5, 300)
  reason: string;
}

export class PlaceFieldsDto {
  @ApiProperty({ example: 'Example Cafe', maxLength: 120 })
  @Trim()
  @IsString()
  @Length(2, 120)
  @Matches(/[\p{L}\p{N}]/u, { message: 'name must contain a letter or digit' })
  name: string;

  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  categoryId: string;

  @ApiPropertyOptional({ type: String, nullable: true, maxLength: 1000 })
  @Trim()
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  description?: string | null;

  @ApiProperty({ example: 'District 1, Ho Chi Minh City', maxLength: 255 })
  @Trim()
  @IsString()
  @Length(5, 255)
  address: string;

  @ApiProperty({ example: 10.7769 })
  @IsNumber()
  @Min(-90)
  @Max(90)
  latitude: number;

  @ApiProperty({ example: 106.7009 })
  @IsNumber()
  @Min(-180)
  @Max(180)
  longitude: number;
}

export class CreatePlaceDto extends PlaceFieldsDto {
  @ApiPropertyOptional({ type: [String], format: 'uuid' })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(MAX_PLACE_IMAGES)
  @ArrayUnique()
  @IsUUID(undefined, { each: true })
  mediaIds?: string[] | null;

  @ApiPropertyOptional({ type: DuplicateAcknowledgementDto })
  @IsOptional()
  @ValidateNested()
  @Type(() => DuplicateAcknowledgementDto)
  duplicateAcknowledgement?: DuplicateAcknowledgementDto | null;

  @ApiPropertyOptional({
    format: 'uuid',
    description:
      'Chosen by the client. Repeating a request with the same value returns the place it created.',
  })
  @IsOptional()
  @IsUUID()
  clientRequestId?: string;
}

export class UpdatePlaceDto extends PartialType(PlaceFieldsDto, {
  skipNullProperties: false,
}) {}

export class PlaceImageDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ description: 'Expires' })
  url: string;
}

export class PlaceDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty()
  name: string;

  @ApiProperty({ type: String, nullable: true })
  description: string | null;

  @ApiProperty()
  address: string;

  @ApiProperty()
  latitude: number;

  @ApiProperty()
  longitude: number;

  @ApiProperty({ type: CategoryDto })
  category: CategoryDto;

  @ApiProperty({ enum: PlaceStatus })
  status: PlaceStatus;

  @ApiProperty()
  averageRating: number;

  @ApiProperty()
  reviewCount: number;

  @ApiProperty({ type: [PlaceImageDto] })
  images: PlaceImageDto[];

  @ApiProperty()
  createdAt: Date;
}

/** A place in a list. */
export class PlaceCardDto extends PickType(PlaceDto, [
  'id',
  'name',
  'address',
  'latitude',
  'longitude',
  'category',
  'averageRating',
  'reviewCount',
] as const) {
  @ApiProperty({
    type: String,
    nullable: true,
    description: 'The first image. Expires',
  })
  thumbnailUrl: string | null;
}

export class DuplicateCandidateDto extends PickType(PlaceDto, [
  'id',
  'name',
  'address',
] as const) {
  @ApiProperty({ example: 18 })
  distanceMeters: number;
}

export class PossibleDuplicateDto extends ErrorResponseDto {
  @ApiPropertyOptional({ type: [DuplicateCandidateDto] })
  candidates?: DuplicateCandidateDto[];
}
