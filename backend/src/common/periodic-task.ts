import { Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';

const FIRST_RUN_MS = 60_000;

/** Work that repeats while the server runs, and starts soon after it does. */
export abstract class PeriodicTask implements OnModuleInit, OnModuleDestroy {
  protected readonly logger = new Logger(this.constructor.name);
  protected abstract readonly intervalMs: number;
  private timer?: NodeJS.Timeout;

  /** Several servers may run this at once. */
  abstract run(): Promise<unknown>;

  onModuleInit(): void {
    this.schedule(FIRST_RUN_MS);
  }

  onModuleDestroy(): void {
    clearTimeout(this.timer);
    this.timer = undefined;
  }

  private schedule(delay: number): void {
    this.timer = setTimeout(() => void this.runAndRepeat(), delay);
    this.timer.unref();
  }

  private async runAndRepeat(): Promise<void> {
    try {
      await this.run();
    } catch (error) {
      this.logger.error({
        event: 'periodic_task_failed',
        error: error instanceof Error ? error.name : 'Unknown',
      });
    }
    // Not after the server started to shut down.
    if (this.timer) this.schedule(this.intervalMs);
  }
}
