import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import { PrismaService } from '../src/database/prisma.service.js';
import { Prisma, type PlaceStatus } from '../src/generated/prisma/client.js';
import { MediaCleanupService } from '../src/media/media-cleanup.service.js';
import { StorageService } from '../src/media/storage.service.js';
import { normalizeName } from '../src/places/normalize-name.js';
import { createApp } from './create-app.js';

describe('Place search and media cleanup (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let userId: string;
  // Separates this run from places that other tests leave behind.
  let categoryId: string;
  let otherCategoryId: string;

  /**
   * The plan of the search query behind a request. Reading and sorting all rows
   * is made to look expensive, and there are enough places to choose between the
   * indexes. They are rolled back, so that no other test sees them.
   */
  async function planOf(path: string): Promise<string> {
    const query = vi.spyOn(prisma, '$queryRaw');
    await request(app.getHttpServer()).get(`/api/v1/${path}`).expect(200);
    const [strings, ...values] = query.mock.calls[0] as unknown as [
      TemplateStringsArray,
      ...unknown[],
    ];
    query.mockRestore();
    const sql = Prisma.sql(strings, ...values);
    const rollback = new Error('Rollback');
    let plan = '';
    await prisma
      .$transaction(async (tx) => {
        await tx.$executeRaw`
          INSERT INTO places (id, name, normalized_name, address, latitude,
            longitude, category_id, created_by_id, status, updated_at)
          SELECT gen_random_uuid(), 'Plan ' || n, 'plan ' || n, 'Address ' || n,
            9 + (n % 50) * 0.08, 105 + (n / 50) * 0.08,
            ${categoryId}::uuid, ${userId}::uuid, 'PUBLISHED', now()
          FROM generate_series(0, 2499) AS n`;
        await tx.$executeRaw`ANALYZE places`;
        await tx.$executeRaw`SELECT set_config('enable_seqscan', 'off', true), set_config('enable_sort', 'off', true)`;
        const rows = await tx.$queryRaw<
          { 'QUERY PLAN': string }[]
        >`EXPLAIN ${sql}`;
        plan = rows.map((row) => row['QUERY PLAN']).join('\n');
        throw rollback;
      })
      .catch((error: unknown) => {
        if (error !== rollback) throw error;
      });
    return plan;
  }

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
      address?: string;
      createdAt?: Date;
    } = {},
  ) =>
    prisma.place.create({
      data: {
        name,
        normalizedName: normalizeName(name),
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
      .get(`/api/v1/places${path}`)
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
      const { body } = await get('/map', area).expect(200);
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
      const { body } = await get('/map', { ...area, limit: 1 }).expect(200);
      expect(names(body)).toEqual(['Many']);
      expect(body.truncated).toBe(true);
    });

    it('supports an area across the 180th meridian', async () => {
      await add('West side', -17, 179.5);
      await add('East side', -17, -179.5);
      await add('Elsewhere', -17, 0);
      const { body } = await get('/map', {
        north: -16,
        south: -18,
        west: 179,
        east: -179,
      }).expect(200);
      expect(names(body).sort()).toEqual(['East side', 'West side']);
    });

    it('rejects an area that is too large or upside down', async () => {
      for (const change of [{ east: 112 }, { north: 16 }, { north: 10.6 }]) {
        const { status, body } = await get('/map', { ...area, ...change });
        expect([status, body.code]).toEqual([422, 'LOCATION_QUERY_INVALID']);
      }
    });

    it.each([
      ['north', 91],
      ['west', 'abc'],
      ['limit', 301],
      ['categoryId', 'cafe'],
    ])('rejects invalid %s', async (field, value) => {
      const { status, body } = await get('/map', { ...area, [field]: value });
      expect(status).toBe(400);
      expect(body.details[0].field).toBe(field);
    });

    it('requires every side', () => get('/map', { north: 10.8 }).expect(400));
  });

  describe('list', () => {
    const origin = { latitude: 10.7769, longitude: 106.7009 };

    async function pages(query: object): Promise<string[]> {
      const seen: string[] = [];
      let cursor: string | undefined;
      do {
        const { body } = await get('', { ...query, cursor }).expect(200);
        seen.push(...names(body));
        cursor = (body.nextCursor as string | null) ?? undefined;
      } while (cursor);
      return seen;
    }

    it('orders by distance and hides unpublished and distant places', async () => {
      await add('Far', 10.8769, 106.7009); // about 11 km
      await add('Near', 10.7814, 106.7009); // about 500 m
      await add('Here', 10.7769, 106.7009);
      await add('Pending', 10.7769, 106.7009, { status: 'PENDING' });
      const { body } = await get('', { ...origin, radius: 2000 }).expect(200);
      expect(names(body)).toEqual(['Here', 'Near']);
      expect(body.items[0].distanceMeters).toBe(0);
      expect(body.items[1].distanceMeters).toBeGreaterThan(450);
      expect(body.items[1].distanceMeters).toBeLessThan(550);
      expect(body.items[0].category.id).toBe(categoryId);
      expect(body.nextCursor).toBeNull();
      expect(body.items[0].thumbnailUrl).toBeNull();
      const everywhere = await get('', origin);
      expect(names(everywhere.body)).toEqual(['Here', 'Near', 'Far']);
    });

    it('filters by rating', async () => {
      await add('Good', 10.777, 106.701, { averageRating: 4.5 });
      await add('Bad', 10.777, 106.701, { averageRating: 2 });
      const { body } = await get('', { ...origin, minRating: 4 });
      expect(names(body)).toEqual(['Good']);
    });

    it('sorts by newest and pages through equal times', async () => {
      const at = (day: number) => new Date(Date.UTC(2026, 0, day));
      await add('Old', 10.7769, 106.7009, { createdAt: at(1) });
      await add('Same A', 20, 100, { createdAt: at(2) });
      await add('Same B', 10.78, 106.7009, { createdAt: at(2) });
      await add('New', -30, 20, { createdAt: at(3) });
      const seen = await pages({ ...origin, sort: 'newest', limit: 1 });
      expect(seen[0]).toBe('New');
      expect(seen.slice(1, 3).sort()).toEqual(['Same A', 'Same B']);
      expect(seen.slice(3)).toEqual(['Old']);
    });

    it('can use the spatial index for the order and the radius', async () => {
      const position = 'latitude=10.7769&longitude=106.7009';
      expect(await planOf(`places?${position}`)).toMatch(
        /Index Scan using places_location_idx[^]*Order By: \(location <->/,
      );
      expect(await planOf(`places?${position}&radius=500`)).toContain(
        'places_location_idx',
      );
      expect(
        await planOf('places/map?north=10.8&south=10.7&east=106.8&west=106.7'),
      ).toContain('places_latitude_longitude_idx');
      expect(await planOf(`places?${position}&q=quan+bun`)).toMatch(
        /places_(search_text|location)_idx/,
      );
    });

    it('pages through every place once, even at equal distances', async () => {
      for (let i = 0; i < 5; i++) await add(`Same ${i}`, 10.777, 106.701);
      await add('Last', 10.779, 106.701);
      const seen = await pages({ ...origin, limit: 2 });
      expect(seen).toHaveLength(6);
      expect(new Set(seen).size).toBe(6);
      expect(seen.at(-1)).toBe('Last');
    });

    it('links to the first image', async () => {
      const place = await add('Photo', 10.777, 106.701);
      for (const sortOrder of [1, 0]) {
        await prisma.placeImage.create({
          data: {
            sortOrder,
            place: { connect: { id: place.id } },
            createdBy: { connect: { id: userId } },
            media: {
              create: {
                ownerId: userId,
                purpose: 'PLACE_IMAGE',
                storageKey: `places/${place.id}-${sortOrder}.jpg`,
                contentType: 'image/jpeg',
                fileSize: 1,
                status: 'ATTACHED',
                expiresAt: new Date(),
              },
            },
          },
        });
      }
      const { body } = await get('', origin).expect(200);
      expect(body.items[0].thumbnailUrl).toContain(`${place.id}-0.jpg`);
      expect(body.items[0]).not.toHaveProperty('images');
      await prisma.placeImage.deleteMany({ where: { placeId: place.id } });
      await prisma.media.deleteMany({ where: { ownerId: userId } });
    });

    it.each([
      ['radius', 20001],
      ['latitude', ''],
      ['minRating', 6],
      ['sort', 'best'],
      ['q', 'a'.repeat(101)],
      ['cursor', 'abc'],
      ['cursor', Buffer.from('["x","y"]').toString('base64url')],
    ])('rejects invalid %s', async (field, value) => {
      const { status, body } = await get('', {
        ...origin,
        [field]: value,
      });
      expect(status).toBe(400);
      expect(body.details[0].field).toBe(field);
    });
  });

  describe('text search', () => {
    const origin = { latitude: 10.7769, longitude: 106.7009 };
    const search = async (q: string) => {
      const { body } = await get('', { ...origin, q }).expect(200);
      return names(body);
    };

    it.each([
      ['pho', ['Phở Hòa', 'Phở Đen']],
      ['PHỞ hòa', ['Phở Hòa']],
      ['phở'.normalize('NFD'), ['Phở Hòa', 'Phở Đen']],
      ['den pho', ['Phở Đen']],
      ['ph', ['Phở Hòa', 'Phở Đen']],
      ['ho', ['Phở Hòa']],
      ['oa', []],
      ['pho dien bien', ['Phở Đen']],
      ['q.3', ['Phở Đen']],
      ['da kao', ['Phở Hòa']],
      ['100%', ['Phở Đen']],
      ['_', []],
      ['!!!', []],
      ['  ', ['Phở Hòa', 'Phở Đen']],
    ])('finds %j', async (q, expected) => {
      await add('Phở Hòa', 10.7769, 106.7009, { address: '5 Đa Kao, Quận 1' });
      await add('Phở Đen', 10.7869, 106.7009, {
        address: '100–102 “Điện Biên Phủ”, Q.3',
      });
      await add('Phở Ẩn', 10.7769, 106.7009, { status: 'PENDING' });
      expect(await search(q)).toEqual(expected);
    });

    it('filters the map as well', async () => {
      await add('Phở Hòa', 10.75, 106.7, { averageRating: 4.5 });
      await add('Phở Đen', 10.75, 106.7, { averageRating: 3 });
      await add('Cơm Tấm', 10.75, 106.7, { averageRating: 5 });
      const { body } = await get('/map', {
        north: 10.8,
        south: 10.7,
        east: 106.8,
        west: 106.6,
        q: 'pho',
        minRating: 4,
      }).expect(200);
      expect(names(body)).toEqual(['Phở Hòa']);
    });

    it('normalizes an address like a name', async () => {
      const text = 'Số 12/3B Đường Nguyễn Đình Chiểu (Hẻm 5), P.Đa Kao — Q.1';
      const [{ found }] = await prisma.$queryRaw<{ found: string }[]>`
        SELECT place_search_text('', ${text.replace('—', '-')}) AS found`;
      expect(found.trim()).toBe(normalizeName(text));
    });
  });

  describe('media cleanup', () => {
    it('continues after a file that cannot be deleted', async () => {
      const expired = (index: number) => ({
        ownerId: userId,
        purpose: 'PLACE_IMAGE' as const,
        storageKey: `uploads/${userId}-${index}`,
        contentType: 'image/jpeg',
        fileSize: 1,
        expiresAt: new Date(index),
      });
      const where = { ownerId: userId };
      await prisma.media.createMany({
        data: Array.from({ length: 120 }, (_, index) => expired(index)),
      });
      const remove = vi
        .spyOn(app.get(StorageService), 'delete')
        .mockImplementation((key) =>
          key.endsWith('-0')
            ? Promise.reject(new Error('Refused'))
            : Promise.resolve(),
        );
      await app.get(MediaCleanupService).run();
      remove.mockRestore();
      expect(
        (await prisma.media.findMany({ where })).map((m) => m.storageKey),
      ).toEqual([`uploads/${userId}-0`]);
      await prisma.media.deleteMany({ where });
    });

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
