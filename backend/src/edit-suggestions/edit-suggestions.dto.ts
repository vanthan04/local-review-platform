import {
  ApiProperty,
  ApiPropertyOptional,
  PartialType,
  PickType,
} from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsDefined,
  IsOptional,
  IsString,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { Trim } from '../common/transforms.js';
import { EditSuggestionStatus } from '../generated/prisma/client.js';
import { PlaceFieldsDto } from '../places/dto/place.dto.js';

export const SUGGESTED_FIELDS = [
  'name',
  'address',
  'latitude',
  'longitude',
] as const;

export class SuggestedChangesDto extends PartialType(
  PickType(PlaceFieldsDto, SUGGESTED_FIELDS),
  { skipNullProperties: false },
) {}

export class CreateEditSuggestionDto {
  @ApiProperty({
    type: SuggestedChangesDto,
    description: 'Send latitude and longitude together',
  })
  @IsDefined()
  @ValidateNested()
  @Type(() => SuggestedChangesDto)
  changes: SuggestedChangesDto;

  @ApiPropertyOptional({ type: String, nullable: true, maxLength: 500 })
  @Trim()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string | null;
}

export class EditSuggestionDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ enum: EditSuggestionStatus })
  status: EditSuggestionStatus;

  @ApiProperty({
    type: SuggestedChangesDto,
    description: 'Only the fields that differ from the place',
  })
  changes: SuggestedChangesDto;
}
