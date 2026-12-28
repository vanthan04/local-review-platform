import { ApiProperty } from '@nestjs/swagger';
import {
  IsEmail,
  IsNotEmpty,
  IsString,
  Length,
  Matches,
  MaxLength,
} from 'class-validator';
import { Trim, TrimLowerCase } from '../../common/transforms.js';
import { CurrentUserDto } from '../../users/dto/current-user.dto.js';

export class RegisterDto {
  @ApiProperty({ example: 'user@example.com' })
  @TrimLowerCase()
  @IsEmail()
  @MaxLength(254)
  email: string;

  @ApiProperty({ minLength: 8, maxLength: 128 })
  @IsString()
  @Length(8, 128)
  password: string;

  @ApiProperty({ example: 'local_explorer', pattern: '^[a-z0-9_]{3,30}$' })
  @TrimLowerCase()
  @Matches(/^[a-z0-9_]{3,30}$/, {
    message:
      'username must have 3 to 30 letters without accents, digits or underscores',
  })
  username: string;

  @ApiProperty({ example: 'Local Explorer', maxLength: 50 })
  @Trim()
  @IsString()
  @Length(1, 50)
  displayName: string;
}

export class LoginDto {
  @ApiProperty({ example: 'user@example.com' })
  @TrimLowerCase()
  @IsEmail()
  @MaxLength(254)
  email: string;

  @ApiProperty()
  @IsString()
  @Length(1, 128)
  password: string;
}

export class RefreshTokenDto {
  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  refreshToken: string;
}

export class ForgotPasswordDto {
  @ApiProperty({ example: 'user@example.com' })
  @TrimLowerCase()
  @IsEmail()
  @MaxLength(254)
  email: string;
}

export class ResetPasswordDto {
  @ApiProperty({ description: 'The code from the password reset email' })
  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  token: string;

  @ApiProperty({ minLength: 8, maxLength: 128 })
  @IsString()
  @Length(8, 128)
  newPassword: string;
}

export class TokenPairDto {
  @ApiProperty()
  accessToken: string;

  @ApiProperty()
  refreshToken: string;
}

export class AuthSessionDto extends TokenPairDto {
  @ApiProperty({ type: CurrentUserDto })
  user: CurrentUserDto;
}

export class AcceptedDto {
  @ApiProperty({ example: 'accepted' })
  status: string;
}
