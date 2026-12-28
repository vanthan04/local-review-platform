import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsOptional,
  IsString,
  IsUUID,
  Length,
  MaxLength,
  ValidateIf,
} from 'class-validator';
import { Trim } from '../../common/transforms.js';

export class UpdateUserDto {
  @ApiPropertyOptional({ maxLength: 50 })
  @Trim()
  // Not @IsOptional(), which would also accept null.
  @ValidateIf((_, value) => value !== undefined)
  @IsString()
  @Length(1, 50)
  displayName?: string;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    maxLength: 300,
    description: 'Send null to clear.',
  })
  @Trim()
  @IsOptional()
  @IsString()
  @MaxLength(300)
  bio?: string | null;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    format: 'uuid',
    description: 'Confirmed media with purpose AVATAR. Send null to remove.',
  })
  @IsOptional()
  @IsUUID()
  avatarMediaId?: string | null;
}
