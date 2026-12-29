import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import { ApiNoContentResponse, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { Public } from '../auth/public.decorator.js';
import { SendErrorDto, SendEventsDto } from './telemetry.dto.js';
import { TelemetryService } from './telemetry.service.js';

/** Public, so that the data cannot be linked to an account. */
@Public()
@ApiTags('telemetry')
@Throttle({ default: { limit: 30, ttl: 60_000 } })
@Controller('telemetry')
export class TelemetryController {
  constructor(private readonly telemetry: TelemetryService) {}

  @Post('events')
  @HttpCode(204)
  @ApiNoContentResponse()
  events(@Body() dto: SendEventsDto): Promise<void> {
    return this.telemetry.saveEvents(dto);
  }

  @Post('errors')
  @HttpCode(204)
  @ApiNoContentResponse()
  error(@Body() dto: SendErrorDto): Promise<void> {
    return this.telemetry.saveError(dto);
  }
}
