import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';

/** Documented in docs/17-analytics-and-product-metrics.md. */
export const EVENT_NAMES = [
  'app_opened',
  'sign_up_completed',
  'login_completed',
  'map_opened',
  'category_filter_selected',
  'place_search_submitted',
  'place_detail_viewed',
  'place_submission_started',
  'place_submission_completed',
  'review_submission_started',
  'review_submission_completed',
  'place_favorited',
  'place_report_submitted',
] as const;

/** Everything else is refused, so personal data cannot arrive by mistake. */
export class EventPropertiesDto {
  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  placeId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(100_000)
  resultCount?: number;
}

export class AnalyticsEventDto {
  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  id: string;

  @ApiProperty({ enum: EVENT_NAMES })
  @IsIn(EVENT_NAMES)
  name: (typeof EVENT_NAMES)[number];

  @ApiPropertyOptional({ type: EventPropertiesDto })
  @IsOptional()
  @ValidateNested()
  @Type(() => EventPropertiesDto)
  properties?: EventPropertiesDto;
}

class SourceDto {
  @ApiProperty({
    format: 'uuid',
    description: 'Random, and made again when the user agrees again',
  })
  @IsUUID()
  installId: string;

  @ApiProperty({ enum: ['android', 'ios', 'other'] })
  @IsIn(['android', 'ios', 'other'])
  platform: string;

  @ApiProperty({ example: '1.0.0' })
  @Matches(/^[0-9A-Za-z.+-]{1,30}$/)
  appVersion: string;
}

export class SendEventsDto extends SourceDto {
  @ApiProperty({ type: [AnalyticsEventDto], maxItems: 50 })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @ValidateNested({ each: true })
  @Type(() => AnalyticsEventDto)
  events: AnalyticsEventDto[];
}

export class SendErrorDto extends SourceDto {
  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  id: string;

  @ApiProperty({
    example: 'StateError',
    description: 'The class of the error, never its message',
  })
  @Matches(/^[\w$<>?, .]{1,100}$/)
  type: string;

  @ApiProperty({ maxLength: 8000 })
  @MaxLength(8000)
  stack: string;
}
