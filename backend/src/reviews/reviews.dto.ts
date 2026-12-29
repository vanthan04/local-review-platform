import {
  ApiProperty,
  ApiPropertyOptional,
  PartialType,
  PickType,
} from '@nestjs/swagger';
import {
  ArrayMaxSize,
  ArrayUnique,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { ToNumber, Trim } from '../common/transforms.js';
import { ReviewStatus } from '../generated/prisma/client.js';
import { CurrentUserDto } from '../users/dto/current-user.dto.js';

export const MAX_REVIEW_IMAGES = 5;
export const REVIEW_SORTS = ['newest', 'highest', 'lowest'] as const;
export type ReviewSort = (typeof REVIEW_SORTS)[number];

export class CreateReviewDto {
  @ApiProperty({ minimum: 1, maximum: 5 })
  @IsInt()
  @Min(1)
  @Max(5)
  rating: number;

  @ApiPropertyOptional({ type: String, nullable: true, maxLength: 2000 })
  @Trim()
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  content?: string | null;

  @ApiPropertyOptional({
    type: [String],
    format: 'uuid',
    description:
      'All images in order. An update keeps the images that are listed again.',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(MAX_REVIEW_IMAGES)
  @ArrayUnique()
  @IsUUID(undefined, { each: true })
  mediaIds?: string[] | null;
}

export class UpdateReviewDto extends PartialType(CreateReviewDto, {
  skipNullProperties: false,
}) {}

export class ReviewsQueryDto {
  @ApiPropertyOptional({ enum: REVIEW_SORTS, default: 'newest' })
  @IsOptional()
  @IsIn(REVIEW_SORTS)
  sort: ReviewSort = 'newest';

  @ApiPropertyOptional({ default: 20, maximum: 50 })
  @IsOptional()
  @ToNumber()
  @IsInt()
  @Min(1)
  @Max(50)
  limit: number = 20;

  @ApiPropertyOptional({
    description: 'nextCursor of the previous page, with the same sort',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  cursor?: string;
}

export class ReviewAuthorDto extends PickType(CurrentUserDto, [
  'id',
  'username',
  'displayName',
  'avatarUrl',
] as const) {}

export class ReviewImageDto {
  @ApiProperty({ format: 'uuid' })
  mediaId: string;

  @ApiProperty({ description: 'Expires' })
  url: string;
}

export class ReviewDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ minimum: 1, maximum: 5 })
  rating: number;

  @ApiProperty({ type: String, nullable: true })
  content: string | null;

  @ApiProperty({
    enum: ReviewStatus,
    description: 'Anything but PUBLISHED is visible only to the author',
  })
  status: ReviewStatus;

  @ApiProperty()
  createdAt: Date;

  @ApiProperty({ type: ReviewAuthorDto })
  author: ReviewAuthorDto;

  @ApiProperty({ type: [ReviewImageDto] })
  images: ReviewImageDto[];
}

export class ReviewsDto {
  @ApiProperty({ type: [ReviewDto] })
  items: ReviewDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}

export const REVIEW_BLOCKS = [
  'SELF_REVIEW_NOT_ALLOWED',
  'REVIEW_ALREADY_EXISTS',
] as const;
export type ReviewBlock = (typeof REVIEW_BLOCKS)[number];

export class MyReviewDto {
  @ApiProperty({ type: ReviewDto, nullable: true })
  review: ReviewDto | null;

  @ApiProperty({
    enum: REVIEW_BLOCKS,
    nullable: true,
    description: 'Why a new review would be refused, or null',
  })
  blockedBy: ReviewBlock | null;
}
