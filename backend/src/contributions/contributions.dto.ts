import { ApiProperty, IntersectionType, PickType } from '@nestjs/swagger';
import { PlaceCardDto, PlaceDto } from '../places/dto/place.dto.js';
import { ReviewDto } from '../reviews/reviews.dto.js';

export class MyPlaceDto extends IntersectionType(
  PlaceCardDto,
  PickType(PlaceDto, ['status', 'createdAt'] as const),
) {}

export class MyPlacesDto {
  @ApiProperty({ type: [MyPlaceDto] })
  items: MyPlaceDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}

export class ReviewedPlaceDto extends PickType(PlaceDto, [
  'id',
  'name',
] as const) {}

export class ReviewWithPlaceDto extends ReviewDto {
  @ApiProperty({ type: ReviewedPlaceDto })
  place: ReviewedPlaceDto;
}

export class MyReviewsDto {
  @ApiProperty({ type: [ReviewWithPlaceDto] })
  items: ReviewWithPlaceDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}

export class ContributionStatsDto {
  @ApiProperty({ description: 'Places with any status' })
  submittedPlaces: number;

  @ApiProperty()
  publishedPlaces: number;

  @ApiProperty()
  rejectedPlaces: number;

  @ApiProperty({ description: 'Reviews that everyone can see' })
  reviews: number;
}
