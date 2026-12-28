import { randomUUID } from 'node:crypto';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../src/database/prisma.service.js';
import type { Prisma } from '../src/generated/prisma/client.js';

class Rollback extends Error {}

describe('Database schema (e2e)', () => {
  const prisma = new PrismaService(
    new ConfigService({ DATABASE_URL: process.env.DATABASE_URL }),
  );

  afterAll(() => prisma.$disconnect());

  /** Runs the test in a transaction that is always rolled back. */
  async function rolledBack(
    run: (tx: Prisma.TransactionClient) => Promise<void>,
  ): Promise<void> {
    await prisma
      .$transaction(async (tx) => {
        await run(tx);
        throw new Rollback();
      })
      .catch((error: unknown) => {
        if (!(error instanceof Rollback)) throw error;
      });
  }

  async function seed(tx: Prisma.TransactionClient) {
    const suffix = randomUUID();
    const user = await tx.user.create({
      data: {
        email: `${suffix}@example.com`,
        username: suffix,
        displayName: 'Tester',
      },
    });
    const category = await tx.category.create({
      data: { name: 'Cafe', slug: suffix },
    });
    const createPlace = (name: string, latitude: number, longitude: number) =>
      tx.place.create({
        data: {
          name,
          normalizedName: name.toLowerCase(),
          address: 'Ho Chi Minh City',
          latitude,
          longitude,
          categoryId: category.id,
          createdById: user.id,
        },
      });
    return { user, category, createPlace };
  }

  const nearby = (tx: Prisma.TransactionClient, categoryId: string) =>
    tx.$queryRaw<{ name: string; distance: number }[]>`
      SELECT name, ST_Distance(location, origin) AS distance
      FROM places,
        (SELECT ST_SetSRID(ST_MakePoint(${106.7009}::float8, ${10.7769}::float8), 4326)::geography AS origin) AS o
      WHERE category_id = ${categoryId}::uuid
        AND ST_DWithin(location, origin, ${1000}::float8)
      ORDER BY distance, id`;

  it('finds places within a radius, ordered by distance in meters', () =>
    rolledBack(async (tx) => {
      const { category, createPlace } = await seed(tx);
      await createPlace('Far', 10.8769, 106.7009); // about 11 km north
      await createPlace('Near', 10.7814, 106.7009); // about 500 m north
      await createPlace('Here', 10.7769, 106.7009);

      const rows = await nearby(tx, category.id);
      expect(rows.map((row) => row.name)).toEqual(['Here', 'Near']);
      expect(rows[1].distance).toBeGreaterThan(450);
      expect(rows[1].distance).toBeLessThan(550);
    }));

  it('keeps location in step when coordinates change', () =>
    rolledBack(async (tx) => {
      const { category, createPlace } = await seed(tx);
      const place = await createPlace('Moved', 10.8769, 106.7009);
      expect(await nearby(tx, category.id)).toHaveLength(0);
      await tx.place.update({
        where: { id: place.id },
        data: { latitude: 10.7769 },
      });
      expect(await nearby(tx, category.id)).toHaveLength(1);
    }));

  it.each([
    [91, 0, 'places_latitude_check'],
    [0, 181, 'places_longitude_check'],
  ])('rejects coordinates %d, %d', async (latitude, longitude, constraint) => {
    await expect(
      rolledBack(async (tx) => {
        const { createPlace } = await seed(tx);
        await createPlace('Invalid', latitude, longitude);
      }),
    ).rejects.toThrow(constraint);
  });

  it.each([1, 5])('accepts rating %d without text', (rating) =>
    rolledBack(async (tx) => {
      const { user, createPlace } = await seed(tx);
      const place = await createPlace('Rated', 10, 106);
      await tx.review.create({
        data: { userId: user.id, placeId: place.id, rating },
      });
    }),
  );

  it.each([0, 6])('rejects rating %d', async (rating) => {
    await expect(
      rolledBack(async (tx) => {
        const { user, createPlace } = await seed(tx);
        const place = await createPlace('Rated', 10, 106);
        await tx.review.create({
          data: { userId: user.id, placeId: place.id, rating },
        });
      }),
    ).rejects.toThrow('reviews_rating_check');
  });

  it('rejects a second active review', async () => {
    await expect(
      rolledBack(async (tx) => {
        const { user, createPlace } = await seed(tx);
        const place = await createPlace('Reviewed', 10, 106);
        const data = { userId: user.id, placeId: place.id, rating: 4 };
        await tx.review.create({ data });
        await tx.review.create({ data });
      }),
    ).rejects.toMatchObject({ code: 'P2002' });
  });

  it('allows a new review after the old one is soft-deleted', () =>
    rolledBack(async (tx) => {
      const { user, createPlace } = await seed(tx);
      const place = await createPlace('Reviewed', 10, 106);
      const data = { userId: user.id, placeId: place.id, rating: 4 };
      await tx.review.create({ data: { ...data, deletedAt: new Date() } });
      await tx.review.create({ data });
    }));

  it('rejects an email that is not lower-case', async () => {
    await expect(
      prisma.user.create({
        data: {
          email: `${randomUUID()}@Example.com`,
          username: randomUUID(),
          displayName: 'Tester',
        },
      }),
    ).rejects.toThrow('users_email_normalized_check');
  });
});
