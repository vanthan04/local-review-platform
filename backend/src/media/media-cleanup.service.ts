import { Injectable } from '@nestjs/common';
import { PeriodicTask } from '../common/periodic-task.js';
import { PrismaService } from '../database/prisma.service.js';
import { StorageService } from './storage.service.js';

const BATCH_SIZE = 100;

/** Deletes files that were never attached, or that have been replaced. */
@Injectable()
export class MediaCleanupService extends PeriodicTask {
  protected readonly intervalMs = 3_600_000;

  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
  ) {
    super();
  }

  /**
   * Expired media can no longer be attached, so nothing can start using a file
   * while it is being deleted. Files go first: if that fails, the row remains
   * and the next run tries again.
   */
  async run(): Promise<number> {
    const failed: string[] = [];
    let total = 0;
    for (;;) {
      const expired = await this.prisma.media.findMany({
        where: {
          id: { notIn: failed },
          status: { not: 'ATTACHED' },
          expiresAt: { lt: new Date() },
        },
        orderBy: { expiresAt: 'asc' },
        take: BATCH_SIZE,
        select: { id: true, storageKey: true },
      });
      const deleted: string[] = [];
      for (const { id, storageKey } of expired) {
        try {
          await this.storage.delete(storageKey);
          deleted.push(id);
        } catch {
          failed.push(id);
        }
      }
      const { count } = await this.prisma.media.deleteMany({
        where: { id: { in: deleted }, status: { not: 'ATTACHED' } },
      });
      total += count;
      // When nothing can be deleted, the storage itself has a problem.
      if (expired.length < BATCH_SIZE || deleted.length === 0) break;
    }
    if (total > 0 || failed.length > 0) {
      this.logger.log({
        event: 'media_cleaned_up',
        count: total,
        failed: failed.length,
      });
    }
    return total;
  }
}
