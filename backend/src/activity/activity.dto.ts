import { ApiProperty } from '@nestjs/swagger';

export const ACTIVITY_TYPES = [
  'PLACE_APPROVE',
  'PLACE_REJECT',
  'PLACE_ARCHIVE',
  'PLACE_RESTORE',
  'PLACE_EDIT',
  'REVIEW_HIDE',
  'REVIEW_RESTORE',
  'REVIEW_REMOVE',
  'REVIEW_RECEIVED',
  'SUGGESTION_APPROVED',
  'SUGGESTION_REJECTED',
  'REPORT_RESOLVED',
  'REPORT_DISMISSED',
] as const;
export type ActivityType = (typeof ACTIVITY_TYPES)[number];

export class ActivityDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ enum: ACTIVITY_TYPES })
  type: ActivityType;

  @ApiProperty()
  createdAt: Date;

  @ApiProperty({ format: 'uuid' })
  placeId: string;

  @ApiProperty()
  placeName: string;

  @ApiProperty({
    type: Number,
    nullable: true,
    description: 'Only for REVIEW_RECEIVED',
  })
  rating: number | null;
}

export class ActivitiesDto {
  @ApiProperty({ type: [ActivityDto] })
  items: ActivityDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}
