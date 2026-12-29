import {
  ApiProperty,
  ApiPropertyOptional,
  IntersectionType,
} from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsDate,
  IsEnum,
  IsIn,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  ValidateIf,
} from 'class-validator';
import { PageQueryDto } from '../common/paging.js';
import { Trim } from '../common/transforms.js';
import { ReviewWithPlaceDto } from '../contributions/contributions.dto.js';
import { SuggestedChangesDto } from '../edit-suggestions/edit-suggestions.dto.js';
import {
  EditSuggestionStatus,
  ModerationTargetType,
  PlaceStatus,
  ReportReason,
  ReportStatus,
  ReportTargetType,
  ReviewStatus,
} from '../generated/prisma/client.js';
import {
  DuplicateCandidateDto,
  PlaceDto,
  UpdatePlaceDto,
} from '../places/dto/place.dto.js';

export const PLACE_DECISIONS = ['PUBLISHED', 'REJECTED', 'ARCHIVED'] as const;
export type PlaceDecision = (typeof PLACE_DECISIONS)[number];

export class ModerationPlacesQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: PlaceStatus, default: PlaceStatus.PENDING })
  @IsOptional()
  @IsEnum(PlaceStatus)
  status: PlaceStatus = PlaceStatus.PENDING;
}

/** For decisions that always need an explanation. Internal. */
class ReasonDto {
  @ApiProperty({ description: 'Internal', minLength: 5, maxLength: 500 })
  @Trim()
  @IsString()
  @Length(5, 500)
  reason: string;
}

const optionalReason = {
  type: String,
  nullable: true,
  minLength: 5,
  maxLength: 500,
} as const;

export class DecidePlaceDto {
  @ApiProperty({ enum: PLACE_DECISIONS })
  @IsIn(PLACE_DECISIONS)
  status: PlaceDecision;

  @ApiPropertyOptional({
    ...optionalReason,
    description: 'Internal. Required unless the status is PUBLISHED.',
  })
  @ValidateIf(
    ({ status, reason }: DecidePlaceDto) =>
      status !== 'PUBLISHED' || (reason !== undefined && reason !== null),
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

export class EditPlaceDto extends IntersectionType(UpdatePlaceDto, ReasonDto) {
  @ApiProperty({ description: 'updatedAt of the place as it was loaded' })
  @Type(() => Date)
  @IsDate()
  updatedAt: Date;
}

export class DecideReviewDto extends ReasonDto {
  @ApiProperty({ enum: ReviewStatus })
  @IsEnum(ReviewStatus)
  status: ReviewStatus;
}

export class ModerationReportsQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: ReportStatus, default: ReportStatus.OPEN })
  @IsOptional()
  @IsEnum(ReportStatus)
  status: ReportStatus = ReportStatus.OPEN;
}

export const REPORT_DECISIONS = [
  'UNDER_REVIEW',
  'RESOLVED',
  'DISMISSED',
] as const;
export type ReportDecision = (typeof REPORT_DECISIONS)[number];

export class DecideReportDto {
  @ApiProperty({ enum: REPORT_DECISIONS })
  @IsIn(REPORT_DECISIONS)
  status: ReportDecision;

  @ApiPropertyOptional({
    ...optionalReason,
    description: 'Internal. Required to resolve or dismiss.',
  })
  @ValidateIf(
    ({ status, reason }: DecideReportDto) =>
      status !== 'UNDER_REVIEW' || (reason !== undefined && reason !== null),
  )
  @Trim()
  @IsString()
  @Length(5, 500)
  reason?: string | null;
}

export class ReportedReviewDto extends ReviewWithPlaceDto {
  @ApiProperty({ description: 'The author deleted it' })
  isDeleted: boolean;
}

export class ModerationReportDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ enum: ReportTargetType })
  targetType: ReportTargetType;

  @ApiProperty({ enum: ReportReason })
  reason: ReportReason;

  @ApiProperty({ type: String, nullable: true })
  description: string | null;

  @ApiProperty({ enum: ReportStatus })
  status: ReportStatus;

  @ApiProperty()
  createdAt: Date;

  @ApiProperty({ type: Date, nullable: true })
  handledAt: Date | null;

  @ApiProperty({ type: SubmitterDto })
  reporter: SubmitterDto;

  @ApiProperty({ type: SubmitterDto, nullable: true })
  handledBy: SubmitterDto | null;

  @ApiProperty({ type: ModerationPlaceDto, nullable: true })
  place: ModerationPlaceDto | null;

  @ApiProperty({ type: ReportedReviewDto, nullable: true })
  review: ReportedReviewDto | null;
}

export class ModerationReportsDto {
  @ApiProperty({ type: [ModerationReportDto] })
  items: ModerationReportDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}

export class ModerationSuggestionsQueryDto extends PageQueryDto {
  @ApiPropertyOptional({
    enum: EditSuggestionStatus,
    default: EditSuggestionStatus.PENDING,
  })
  @IsOptional()
  @IsEnum(EditSuggestionStatus)
  status: EditSuggestionStatus = EditSuggestionStatus.PENDING;
}

export const SUGGESTION_DECISIONS = ['APPROVED', 'REJECTED'] as const;
export type SuggestionDecision = (typeof SUGGESTION_DECISIONS)[number];

export class DecideSuggestionDto {
  @ApiProperty({ enum: SUGGESTION_DECISIONS })
  @IsIn(SUGGESTION_DECISIONS)
  status: SuggestionDecision;

  @ApiPropertyOptional({
    ...optionalReason,
    description: 'Internal. Required to reject.',
  })
  @ValidateIf(
    ({ status, reason }: DecideSuggestionDto) =>
      status !== 'APPROVED' || (reason !== undefined && reason !== null),
  )
  @Trim()
  @IsString()
  @Length(5, 500)
  reason?: string | null;
}

export class ModerationSuggestionDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ enum: EditSuggestionStatus })
  status: EditSuggestionStatus;

  @ApiProperty({ type: SuggestedChangesDto })
  changes: SuggestedChangesDto;

  @ApiProperty({
    type: SuggestedChangesDto,
    description: 'The same fields when the suggestion was submitted',
  })
  previousValues: SuggestedChangesDto;

  @ApiProperty({ type: String, nullable: true })
  note: string | null;

  @ApiProperty({ type: String, nullable: true })
  decisionReason: string | null;

  @ApiProperty()
  createdAt: Date;

  @ApiProperty({ type: Date, nullable: true })
  handledAt: Date | null;

  @ApiProperty({ type: SubmitterDto })
  submittedBy: SubmitterDto;

  @ApiProperty({ type: SubmitterDto, nullable: true })
  handledBy: SubmitterDto | null;

  @ApiProperty({ type: ModerationPlaceDto, description: 'As it is now' })
  place: ModerationPlaceDto;
}

export class ModerationSuggestionsDto {
  @ApiProperty({ type: [ModerationSuggestionDto] })
  items: ModerationSuggestionDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}

export class ModerationActionsQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: ModerationTargetType })
  @IsOptional()
  @IsEnum(ModerationTargetType)
  targetType?: ModerationTargetType;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  targetId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  actorId?: string;
}

export class ModerationActionDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ type: SubmitterDto })
  actor: SubmitterDto;

  @ApiProperty({ enum: ModerationTargetType })
  targetType: ModerationTargetType;

  @ApiProperty({ format: 'uuid' })
  targetId: string;

  @ApiProperty({ example: 'APPROVE' })
  action: string;

  @ApiProperty({ type: Object, nullable: true })
  before: unknown;

  @ApiProperty({ type: Object, nullable: true })
  after: unknown;

  @ApiProperty({ type: String, nullable: true })
  reason: string | null;

  @ApiProperty()
  createdAt: Date;
}

export class ModerationActionsDto {
  @ApiProperty({ type: [ModerationActionDto] })
  items: ModerationActionDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor: string | null;
}
