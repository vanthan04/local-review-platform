import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { PrismaService } from '../database/prisma.service.js';
import { StorageService } from './storage.service.js';

const INTERVAL_MS = 3_600_000;
const BATCH_SIZE = 100;

/** Deletes files that were never attached, or that have been replaced. */
@Injectable()
export class MediaCleanupService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(MediaCleanupService.name);
  private timer?: NodeJS.Timeout;

  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
  ) {}

  onModuleInit(): void {
    this.timer = setInterval(() => {
      this.run().catch((error: unknown) => {
        this.logger.error({
          event: 'media_cleanup_failed',
          error: error instanceof Error ? error.name : 'Unknown',
        });
      });
    }, INTERVAL_MS);
    this.timer.unref();
  }

  onModuleDestroy(): void {
    clearInterval(this.timer);
  }

  /**
   * Expired media can no longer be attached, so nothing can start using a file
   * while it is being deleted. Files go first: if that fails, the row remains
   * and the next run tries again. Several servers may run this at once.
   */
  async run(): Promise<number> {
    const expired = await this.prisma.media.findMany({
      where: { status: { not: 'ATTACHED' }, expiresAt: { lt: new Date() } },
      orderBy: { expiresAt: 'asc' },
      take: BATCH_SIZE,
      select: { id: true, storageKey: true },
    });
    for (const { storageKey } of expired) await this.storage.delete(storageKey);
    const { count } = await this.prisma.media.deleteMany({
      where: {
        id: { in: expired.map(({ id }) => id) },
        status: { not: 'ATTACHED' },
      },
    });
    if (count > 0) this.logger.log({ event: 'media_cleaned_up', count });
    return count;
  }
}
