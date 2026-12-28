import { ApiProperty } from '@nestjs/swagger';
import {
  IsEnum,
  IsIn,
  IsInt,
  IsString,
  IsUUID,
  Length,
  Max,
  Min,
} from 'class-validator';
import { MediaPurpose } from '../generated/prisma/client.js';

export const MAX_UPLOAD_BYTES = 5 * 1024 * 1024;
export const UPLOAD_TYPES = ['image/jpeg', 'image/png', 'image/webp'];

export class CreateUploadDto {
  @ApiProperty({ example: 'place.jpg' })
  @IsString()
  @Length(1, 255)
  fileName: string;

  @ApiProperty({ enum: UPLOAD_TYPES })
  @IsIn(UPLOAD_TYPES)
  contentType: string;

  @ApiProperty({ maximum: MAX_UPLOAD_BYTES, description: 'Bytes' })
  @IsInt()
  @Min(1)
  @Max(MAX_UPLOAD_BYTES)
  fileSize: number;

  @ApiProperty({ enum: MediaPurpose })
  @IsEnum(MediaPurpose)
  purpose: MediaPurpose;
}

export class UploadDto {
  @ApiProperty({ format: 'uuid' })
  mediaId: string;

  @ApiProperty({
    description:
      'PUT the file here with the same Content-Type and Content-Length',
  })
  uploadUrl: string;

  @ApiProperty()
  expiresAt: Date;
}

export class ConfirmUploadDto {
  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  mediaId: string;
}

export class ConfirmedUploadDto {
  @ApiProperty({ format: 'uuid' })
  mediaId: string;

  @ApiProperty({ example: 'CONFIRMED' })
  status: string;
}
