import { Body, Controller, Delete, Get, HttpCode, Patch } from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import {
  ApiBearerAuth,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiTags,
  ApiUnauthorizedResponse,
  ApiUnprocessableEntityResponse,
} from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import { CurrentUserDto } from './dto/current-user.dto.js';
import { DeleteUserDto } from './dto/delete-user.dto.js';
import { UpdateUserDto } from './dto/update-user.dto.js';
import { UsersService } from './users.service.js';

@ApiTags('users')
@ApiBearerAuth()
@ApiUnauthorizedResponse({ type: ErrorResponseDto })
@Controller('users')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get('me')
  @ApiOkResponse({ type: CurrentUserDto })
  getMe(@CurrentUser() user: AuthenticatedUser): Promise<CurrentUserDto> {
    return this.users.get(user.id);
  }

  @Patch('me')
  @ApiOkResponse({ type: CurrentUserDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  updateMe(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateUserDto,
  ): Promise<CurrentUserDto> {
    return this.users.update(user.id, dto);
  }

  /** Cannot be undone. Places and reviews stay, without the user's name. */
  @Delete('me')
  @HttpCode(204)
  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  @ApiNoContentResponse()
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  deleteMe(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: DeleteUserDto,
  ): Promise<void> {
    return this.users.delete(user.id, dto.password);
  }
}
