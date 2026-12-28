import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import { PrismaService } from '../src/database/prisma.service.js';
import type { PlaceStatus } from '../src/generated/prisma/client.js';
import { MediaCleanupService } from '../src/media/media-cleanup.service.js';
import { StorageService } from '../src/media/storage.service.js';
import { createApp } from './create-app.js';

describe('Place search and media cleanup (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let userId: string;
  // Separates this run from places that other tests leave behind.
  let categoryId: string;
  let otherCategoryId: string;

  beforeAll(async () => {
    ({ app } = await createApp());
    prisma = app.get(PrismaService);
    const suffix = randomUUID();
    ({ id: userId } = await prisma.user.create({
      data: {
        email: `${suffix}@example.com`,
        username: suffix,
        displayName: 'Tester',
      },
    }));
    const category = () =>
      prisma.category.create({
        data: { name: 'Thử', slug: randomUUID(), isActive: false },
      });
    ({ id: categoryId } = await category());
    ({ id: otherCategoryId } = await category());
  });
  afterEach(() => prisma.place.deleteMany({ where: { createdById: userId } }));
  afterAll(async () => {
    await prisma.category.deleteMany({
      where: { id: { in: [categoryId, otherCategoryId] } },
    });
    await app.close();
  });

  const add = (
    name: string,
    latitude: number,
    longitude: number,
    data: {
      status?: PlaceStatus;
      deletedAt?: Date;
      categoryId?: string;
      averageRating?: number;
      reviewCount?: number;
    } = {},
  ) =>
    prisma.place.create({
      data: {
        name,
        normalizedName: name.toLowerCase(),
        address: 'Ho Chi Minh City',
        latitude,
        longitude,
        categoryId,
        createdById: userId,
        status: 'PUBLISHED',
        ...data,
      },
    });
  const get = (path: string, query: object) =>
    request(app.getHttpServer())
      .get(`/api/v1/places/${path}`)
      .query({ categoryId, ...query });
  const names = (body: { items: { name: string }[] }) =>
    body.items.map(({ name }) => name);

  describe('map', () => {
    const area = { north: 10.8, south: 10.7, east: 106.8, west: 106.6 };

    it('returns only published places inside the area, as light markers', async () => {
      const inside = await add('Inside', 10.75, 106.7);
      await add('North', 10.81, 106.7);
      await add('East', 10.75, 106.81);
      await add('Pending', 10.75, 106.7, { status: 'PENDING' });
      await add('Deleted', 10.75, 106.7, { deletedAt: new Date() });
      await add('Other', 10.75, 106.7, { categoryId: otherCategoryId });
      const { body } = await get('map', area).expect(200);
      expect(body).toEqual({
        items: [
          {
            id: inside.id,
            name: 'Inside',
            latitude: 10.75,
            longitude: 106.7,
          },
        ],
        truncated: false,
      });
    });

    it('keeps the most reviewed places when there are too many', async () => {
      await add('Few', 10.75, 106.7, { reviewCount: 1 });
      await add('Many', 10.75, 106.7, { reviewCount: 9 });
      const { body } = await get('map', { ...area, limit: 1 }).expect(200);
      expect(names(body)).toEqual(['Many']);
      expect(body.truncated).toBe(true);
    });

    it('supports an area across the 180th meridian', async () => {
      await add('West side', -17, 179.5);
      await add('East side', -17, -179.5);
      await add('Elsewhere', -17, 0);
      const { body } = await get('map', {
        north: -16,
        south: -18,
        west: 179,
        east: -179,
      }).expect(200);
      expect(names(body).sort()).toEqual(['East side', 'West side']);
    });

    it('rejects an area that is too large or upside down', async () => {
      for (const change of [{ east: 112 }, { north: 16 }, { north: 10.6 }]) {
        const { status, body } = await get('map', { ...area, ...change });
        expect([status, body.code]).toEqual([422, 'LOCATION_QUERY_INVALID']);
      }
    });

    it.each([
      ['north', 91],
      ['west', 'abc'],
      ['limit', 301],
      ['categoryId', 'cafe'],
    ])('rejects invalid %s', async (field, value) => {
      const { status, body } = await get('map', { ...area, [field]: value });
      expect(status).toBe(400);
      expect(body.details[0].field).toBe(field);
    });

    it('requires every side', () => get('map', { north: 10.8 }).expect(400));
  });

  describe('nearby', () => {
    const origin = { latitude: 10.7769, longitude: 106.7009 };

    it('orders by distance and hides unpublished and distant places', async () => {
      await add('Far', 10.8769, 106.7009); // about 11 km
      await add('Near', 10.7814, 106.7009); // about 500 m
      await add('Here', 10.7769, 106.7009);
      await add('Pending', 10.7769, 106.7009, { status: 'PENDING' });
      const { body } = await get('nearby', origin).expect(200);
      expect(names(body)).toEqual(['Here', 'Near']);
      expect(body.items[0].distanceMeters).toBe(0);
      expect(body.items[1].distanceMeters).toBeGreaterThan(450);
      expect(body.items[1].distanceMeters).toBeLessThan(550);
      expect(body.items[0].category.id).toBe(categoryId);
      expect(body.nextCursor).toBeNull();
      const wide = await get('nearby', { ...origin, radius: 20000 });
      expect(names(wide.body)).toEqual(['Here', 'Near', 'Far']);
    });

    it('filters by rating', async () => {
      await add('Good', 10.777, 106.701, { averageRating: 4.5 });
      await add('Bad', 10.777, 106.701, { averageRating: 2 });
      const { body } = await get('nearby', { ...origin, minRating: 4 });
      expect(names(body)).toEqual(['Good']);
    });

    it('pages through every place once, even at equal distances', async () => {
      for (let i = 0; i < 5; i++) await add(`Same ${i}`, 10.777, 106.701);
      await add('Last', 10.779, 106.701);
      const seen: string[] = [];
      let cursor: string | undefined;
      do {
        const { body } = await get('nearby', { ...origin, limit: 2, cursor });
        expect(body.items.length).toBeLessThanOrEqual(2);
        seen.push(...names(body));
        cursor = (body.nextCursor as string | null) ?? undefined;
      } while (cursor);
      expect(seen).toHaveLength(6);
      expect(new Set(seen).size).toBe(6);
      expect(seen.at(-1)).toBe('Last');
    });

    it.each([
      ['radius', 20001],
      ['latitude', ''],
      ['minRating', 6],
      ['cursor', 'abc'],
      ['cursor', Buffer.from('["x","y"]').toString('base64url')],
    ])('rejects invalid %s', async (field, value) => {
      const { status, body } = await get('nearby', {
        ...origin,
        [field]: value,
      });
      expect(status).toBe(400);
      expect(body.details[0].field).toBe(field);
    });
  });

  describe('media cleanup', () => {
    it('deletes only expired files that are not in use', async () => {
      const storage = app.get(StorageService);
      const create = async (
        status: 'PENDING' | 'CONFIRMED' | 'ATTACHED',
        expiresInMs: number,
      ) => {
        const storageKey = `places/${randomUUID()}.jpg`;
        await storage.write(storageKey, Buffer.from('x'), 'image/jpeg');
        return prisma.media.create({
          data: {
            ownerId: userId,
            purpose: 'PLACE_IMAGE',
            storageKey,
            contentType: 'image/jpeg',
            fileSize: 1,
            status,
            expiresAt: new Date(Date.now() + expiresInMs),
          },
        });
      };
      const removed = [
        await create('PENDING', -1000),
        await create('CONFIRMED', -1000),
      ];
      const kept = [
        await create('ATTACHED', -1000),
        await create('CONFIRMED', 60_000),
      ];
      const cleanup = app.get(MediaCleanupService);
      while ((await cleanup.run()) > 0);

      const left = await prisma.media.findMany({ where: { ownerId: userId } });
      expect(left.map(({ id }) => id).sort()).toEqual(
        kept.map(({ id }) => id).sort(),
      );
      for (const { storageKey } of removed) {
        expect(await storage.read(storageKey, 10)).toBeNull();
      }
      for (const { storageKey } of kept) {
        expect(await storage.read(storageKey, 10)).not.toBeNull();
      }
    });
  });
});
