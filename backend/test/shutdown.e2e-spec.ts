import type { AddressInfo } from 'node:net';
import { setTimeout as sleep } from 'node:timers/promises';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../src/database/prisma.service.js';
import { createHarness } from './harness.js';

describe('Shutdown (e2e)', () => {
  it('finishes a running transaction first', async () => {
    const h = await createHarness();
    const user = await h.register();
    await h.app.listen(0, '127.0.0.1');
    const server = h.app.getHttpServer() as { address(): AddressInfo };
    const other = new PrismaService(
      new ConfigService({ DATABASE_URL: process.env.DATABASE_URL }),
    );

    // Holds the row that the request needs, until the shutdown is under way.
    const { response, closed } = await other.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${user.id}::uuid FOR UPDATE`;
      const response = fetch(
        `http://127.0.0.1:${server.address().port}/api/v1/users/me`,
        {
          method: 'PATCH',
          headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${user.accessToken}`,
          },
          body: JSON.stringify({ displayName: 'Tên Mới' }),
        },
      ).then(({ status }) => status);
      await sleep(500);
      const closed = h.app.close();
      await sleep(500);
      return { response, closed };
    });
    expect(await response).toBe(200);
    await closed;
    await other.$disconnect();
  });
});
