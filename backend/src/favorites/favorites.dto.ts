import { ApiProperty } from '@nestjs/swagger';
import { PlaceCardDto } from '../places/dto/place.dto.js';

export class FavoriteDto {
  @ApiProperty()
  saved: boolean;
}

export class SavedPlaceDto extends PlaceCardDto {
  @ApiProperty()
  savedAt: Date;
}

export class FavoritesDto {
  @ApiProperty({ type: [SavedPlaceDto] })
  items: SavedPlaceDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}
