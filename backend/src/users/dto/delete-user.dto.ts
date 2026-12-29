import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength } from 'class-validator';

export class DeleteUserDto {
  @ApiProperty({ description: 'The current password' })
  @IsString()
  @MaxLength(200)
  password: string;
}
