import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsString, Length, ValidateIf } from 'class-validator';
import { Trim } from '../common/transforms.js';
import { ReportReason, ReportStatus } from '../generated/prisma/client.js';

export class CreateReportDto {
  @ApiProperty({ enum: ReportReason })
  @IsEnum(ReportReason)
  reason: ReportReason;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    minLength: 5,
    maxLength: 500,
    description: 'Required when the reason is OTHER',
  })
  @Trim()
  @ValidateIf(
    ({ reason, description }: CreateReportDto) =>
      reason === 'OTHER' || Boolean(description),
  )
  @IsString()
  @Length(5, 500)
  description?: string | null;
}

export class ReportDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ enum: ReportStatus })
  status: ReportStatus;
}
