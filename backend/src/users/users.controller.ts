import { Body, Controller, Get, Patch } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiTags,
  ApiUnauthorizedResponse,
} from '@nestjs/swagger';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import { PrismaService } from '../database/prisma.service.js';
import { CurrentUserDto, currentUserSelect } from './dto/current-user.dto.js';
import { UpdateUserDto } from './dto/update-user.dto.js';

@ApiTags('users')
@ApiBearerAuth()
@ApiUnauthorizedResponse({ type: ErrorResponseDto })
@Controller('users')
export class UsersController {
  constructor(private readonly prisma: PrismaService) {}

  @Get('me')
  @ApiOkResponse({ type: CurrentUserDto })
  getMe(@CurrentUser() user: AuthenticatedUser): Promise<CurrentUserDto> {
    return this.prisma.user.findUniqueOrThrow({
      where: { id: user.id },
      select: currentUserSelect,
    });
  }

  @Patch('me')
  @ApiOkResponse({ type: CurrentUserDto })
  updateMe(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateUserDto,
  ): Promise<CurrentUserDto> {
    return this.prisma.user.update({
      where: { id: user.id },
      data: {
        displayName: dto.displayName,
        bio: dto.bio === '' ? null : dto.bio,
      },
      select: currentUserSelect,
    });
  }
}
