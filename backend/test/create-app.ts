import type { NestExpressApplication } from '@nestjs/platform-express';
import { Test } from '@nestjs/testing';
import { ThrottlerStorage } from '@nestjs/throttler';
import { AppModule } from '../src/app.module.js';
import { configureApp } from '../src/app.setup.js';
import { MailService } from '../src/mail/mail.service.js';

export class FakeMail {
  readonly sent: { to: string; token: string }[] = [];

  sendPasswordReset(to: string, token: string): Promise<void> {
    this.sent.push({ to, token });
    return Promise.resolve();
  }
}

export async function createApp({ rateLimits = false } = {}) {
  const mail = new FakeMail();
  let builder = Test.createTestingModule({ imports: [AppModule] })
    .overrideProvider(MailService)
    .useValue(mail);
  if (!rateLimits) {
    builder = builder.overrideProvider(ThrottlerStorage).useValue({
      increment: () =>
        Promise.resolve({
          totalHits: 1,
          timeToExpire: 0,
          isBlocked: false,
          timeToBlockExpire: 0,
        }),
    });
  }
  const module = await builder.compile();
  const app = module.createNestApplication<NestExpressApplication>();
  configureApp(app);
  await app.init();
  return { app, mail };
}
