import { Injectable } from '@nestjs/common';
import { PeriodicTask } from '../common/periodic-task.js';
import { PrismaService } from '../database/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';
import { SendErrorDto, SendEventsDto } from './telemetry.dto.js';

const KEEP_DAYS = 180;

@Injectable()
export class TelemetryService extends PeriodicTask {
  protected readonly intervalMs = 6 * 3_600_000;

  constructor(private readonly prisma: PrismaService) {
    super();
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

  /** Deletes what is older than the promised 180 days. */
  async run(): Promise<void> {
    const where = {
      createdAt: { lt: new Date(Date.now() - KEEP_DAYS * 86_400_000) },
    };
    await this.prisma.analyticsEvent.deleteMany({ where });
    await this.prisma.errorReport.deleteMany({ where });
  }
}
