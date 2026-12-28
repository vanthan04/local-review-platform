import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsDate,
  IsEnum,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Length,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';
import { ToNumber, Trim } from '../common/transforms.js';
import { PlaceStatus } from '../generated/prisma/client.js';
import { DuplicateCandidateDto, PlaceDto } from '../places/dto/place.dto.js';

export const PLACE_DECISIONS = ['PUBLISHED', 'REJECTED'] as const;
export type PlaceDecision = (typeof PLACE_DECISIONS)[number];

export class ModerationPlacesQueryDto {
  @ApiPropertyOptional({ enum: PlaceStatus, default: PlaceStatus.PENDING })
  @IsOptional()
  @IsEnum(PlaceStatus)
  status: PlaceStatus = PlaceStatus.PENDING;

  @ApiPropertyOptional({ default: 20, maximum: 50 })
  @IsOptional()
  @ToNumber()
  @IsInt()
  @Min(1)
  @Max(50)
  limit: number = 20;

  @ApiPropertyOptional({
    description: 'nextCursor of the previous page, with the same status',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  cursor?: string;
}

export class DecidePlaceDto {
  @ApiProperty({ enum: PLACE_DECISIONS })
  @IsIn(PLACE_DECISIONS)
  status: PlaceDecision;

  @ApiPropertyOptional({
    description: 'Internal. Required to reject.',
    minLength: 5,
    maxLength: 500,
  })
  @ValidateIf(
    ({ status, reason }: DecidePlaceDto) =>
      status === 'REJECTED' || (reason !== undefined && reason !== null),
  )
  @Trim()
  @IsString()
  @Length(5, 500)
  reason?: string | null;

  @ApiProperty({
    description:
      'updatedAt of the place as it was reviewed, so that later edits are not approved unseen',
  })
  @Type(() => Date)
  @IsDate()
  updatedAt: Date;
}

export class SubmitterDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty()
  username: string;

  @ApiProperty()
  displayName: string;
}

export class SimilarPlaceDto extends DuplicateCandidateDto {
  @ApiProperty({ enum: PlaceStatus })
  status: PlaceStatus;
}

export class ModerationPlaceDto extends PlaceDto {
  @ApiProperty()
  updatedAt: Date;

  @ApiProperty({ type: SubmitterDto })
  createdBy: SubmitterDto;

  @ApiProperty({
    type: String,
    nullable: true,
    description: 'Why the submitter says this is not a duplicate',
  })
  duplicateJustification: string | null;

  @ApiProperty({
    type: [SimilarPlaceDto],
    description: 'Published and pending places nearby with a similar name',
  })
  similarPlaces: SimilarPlaceDto[];
}

export class ModerationPlacesDto {
  @ApiProperty({ type: [ModerationPlaceDto] })
  items: ModerationPlaceDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}
