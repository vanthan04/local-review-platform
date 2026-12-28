import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiOkResponse,
  ApiTags,
  ApiUnprocessableEntityResponse,
} from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import {
  ConfirmedUploadDto,
  ConfirmUploadDto,
  CreateUploadDto,
  UploadDto,
} from './dto.js';
import { MediaService } from './media.service.js';

@ApiTags('media')
@ApiBearerAuth()
@Throttle({ default: { limit: 30, ttl: 60_000 } })
@Controller('media')
export class MediaController {
  constructor(private readonly media: MediaService) {}

  @Post('presigned-url')
  @ApiCreatedResponse({ type: UploadDto })
  createUpload(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateUploadDto,
  ): Promise<UploadDto> {
    return this.media.createUpload(user.id, dto);
  }

  @Post('confirm')
  @HttpCode(200)
  @ApiOkResponse({ type: ConfirmedUploadDto })
  @ApiUnprocessableEntityResponse({ type: ErrorResponseDto })
  confirm(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: ConfirmUploadDto,
  ): Promise<ConfirmedUploadDto> {
    return this.media.confirm(user.id, dto.mediaId);
  }
}
