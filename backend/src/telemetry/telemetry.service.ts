import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { PrismaService } from '../database/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';
import { SendErrorDto, SendEventsDto } from './telemetry.dto.js';

const KEEP_DAYS = 180;
const INTERVAL_MS = 6 * 3_600_000;

@Injectable()
export class TelemetryService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(TelemetryService.name);
  private timer?: NodeJS.Timeout;

  constructor(private readonly prisma: PrismaService) {}

  onModuleInit(): void {
    this.timer = setInterval(() => {
      this.deleteOld().catch((error: unknown) => {
        this.logger.error({
          event: 'telemetry_cleanup_failed',
          error: error instanceof Error ? error.name : 'Unknown',
        });
      });
    }, INTERVAL_MS);
    this.timer.unref();
  }

  onModuleDestroy(): void {
    clearInterval(this.timer);
  }

  async saveEvents({ events, ...source }: SendEventsDto): Promise<void> {
    await this.prisma.analyticsEvent.createMany({
      data: events.map(({ id, name, properties }) => ({
        ...source,
        id,
        name,
        properties: properties && ({ ...properties } as Prisma.InputJsonObject),
      })),
      skipDuplicates: true,
    });
  }

  async saveError(error: SendErrorDto): Promise<void> {
    await this.prisma.errorReport.createMany({
      data: { ...error },
      skipDuplicates: true,
    });
    this.logger.warn({
      event: 'app_error_reported',
      type: error.type,
      platform: error.platform,
      appVersion: error.appVersion,
    });
  }

  async deleteOld(): Promise<void> {
    const where = {
      createdAt: { lt: new Date(Date.now() - KEEP_DAYS * 86_400_000) },
    };
    await this.prisma.analyticsEvent.deleteMany({ where });
    await this.prisma.errorReport.deleteMany({ where });
  }
}
