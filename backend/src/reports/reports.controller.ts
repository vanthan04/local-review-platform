import { Body, Controller, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiConflictResponse,
  ApiCreatedResponse,
  ApiForbiddenResponse,
  ApiNotFoundResponse,
  ApiTags,
} from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import {
  type AuthenticatedUser,
  CurrentUser,
} from '../auth/current-user.decorator.js';
import { ErrorResponseDto } from '../common/error-response.dto.js';
import { CreateReportDto, ReportDto } from './reports.dto.js';
import { ReportsService } from './reports.service.js';

@ApiTags('reports')
@ApiBearerAuth()
@ApiNotFoundResponse({ type: ErrorResponseDto })
@ApiConflictResponse({ type: ErrorResponseDto })
@Throttle({ default: { limit: 10, ttl: 60_000 } })
@Controller()
export class ReportsController {
  constructor(private readonly reports: ReportsService) {}

  @Post('places/:placeId/report')
  @ApiCreatedResponse({ type: ReportDto })
  reportPlace(
    @CurrentUser() user: AuthenticatedUser,
    @Param('placeId', ParseUUIDPipe) id: string,
    @Body() dto: CreateReportDto,
  ): Promise<ReportDto> {
    return this.reports.reportPlace(user.id, id, dto);
  }

  @Post('reviews/:reviewId/report')
  @ApiCreatedResponse({ type: ReportDto })
  @ApiForbiddenResponse({ type: ErrorResponseDto })
  reportReview(
    @CurrentUser() user: AuthenticatedUser,
    @Param('reviewId', ParseUUIDPipe) id: string,
    @Body() dto: CreateReportDto,
  ): Promise<ReportDto> {
    return this.reports.reportReview(user.id, id, dto);
  }
}
