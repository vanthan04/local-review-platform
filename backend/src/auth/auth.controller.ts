import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import {
  ApiAcceptedResponse,
  ApiConflictResponse,
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiTags,
  ApiTooManyRequestsResponse,
  ApiUnauthorizedResponse,
  ApiUnprocessableEntityResponse,
} from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import { AuthService } from './auth.service.js';
import {
  AcceptedDto,
  AuthSessionDto,
  ForgotPasswordDto,
  LoginDto,
  RefreshTokenDto,
  RegisterDto,
  ResetPasswordDto,
  TokenPairDto,
} from './dto/auth.dto.js';
import { Public } from './public.decorator.js';
import { TokenService } from './token.service.js';

const perMinute = (limit: number) =>
  Throttle({ default: { limit, ttl: 60_000 } });

@Public()
@ApiTags('auth')
@ApiTooManyRequestsResponse({ type: ErrorResponseDto })
@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly tokens: TokenService,
  ) {}

  @Post('register')
  @perMinute(5)
  @ApiCreatedResponse({ type: AuthSessionDto })
  @ApiConflictResponse({ type: ErrorResponseDto })
  register(@Body() dto: RegisterDto): Promise<AuthSessionDto> {
    return this.auth.register(dto);
  }

  @Post('login')
  @HttpCode(200)
  @perMinute(10)
  @ApiOkResponse({ type: AuthSessionDto })
  @ApiUnauthorizedResponse({ type: ErrorResponseDto })
  login(@Body() dto: LoginDto): Promise<AuthSessionDto> {
    return this.auth.login(dto);
  }

  @Post('refresh')
  @HttpCode(200)
  @perMinute(30)
  @ApiOkResponse({ type: TokenPairDto })
  @ApiUnauthorizedResponse({ type: ErrorResponseDto })
  refresh(@Body() dto: RefreshTokenDto): Promise<TokenPairDto> {
    return this.tokens.rotate(dto.refreshToken);
  }

  @Post('logout')
  @HttpCode(204)
  @perMinute(30)
  @ApiNoContentResponse()
  logout(@Body() dto: RefreshTokenDto): Promise<void> {
    return this.tokens.endSession(dto.refreshToken);
  }

  @Post('forgot-password')
  @HttpCode(202)
  @perMinute(5)
  @ApiAcceptedResponse({ type: AcceptedDto })
  forgotPassword(@Body() dto: ForgotPasswordDto): AcceptedDto {
    this.auth.requestPasswordReset(dto.email);
    return { status: 'accepted' };
  }

  @Post('reset-password')
  @HttpCode(204)
  @perMinute(10)
  @ApiNoContentResponse()
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  resetPassword(@Body() dto: ResetPasswordDto): Promise<void> {
    return this.auth.resetPassword(dto);
  }
}
