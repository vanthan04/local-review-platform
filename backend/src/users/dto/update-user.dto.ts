import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsOptional,
  IsString,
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
}
