import { Injectable } from '@nestjs/common';
import { PeriodicTask } from '../common/periodic-task.js';
import { PrismaService } from '../database/prisma.service.js';

/**
 * Deletes expired sessions and reset codes. Revoked sessions stay until they
 * expire, because using one again must still end its whole family.
 */
@Injectable()
export class SessionCleanupService extends PeriodicTask {
  protected readonly intervalMs = 6 * 3_600_000;

  constructor(private readonly prisma: PrismaService) {
    super();
  }

  async run(): Promise<void> {
    const where = { expiresAt: { lt: new Date() } };
    await this.prisma.refreshSession.deleteMany({ where });
    await this.prisma.passwordResetToken.deleteMany({ where });
  }
}
