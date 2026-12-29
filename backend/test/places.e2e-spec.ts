import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import sharp from 'sharp';
import request from 'supertest';
import { PrismaService } from '../src/database/prisma.service.js';
import type { PlaceStatus, UserRole } from '../src/generated/prisma/client.js';
import { StorageService } from '../src/media/storage.service.js';
import { MAX_UNATTACHED } from '../src/media/media.service.js';
import { createApp } from './create-app.js';

interface Session {
  id: string;
  accessToken: string;
}

describe('Categories, media and places (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let owner: Session;
  let other: Session;
  let cafe: string;
  let shopping: string;

  const http = () => request(app.getHttpServer());
  const as = (session: Session) => `Bearer ${session.accessToken}`;
  const post = (path: string, session: Session, body: object) =>
    http().post(`/api/v1/${path}`).set('Authorization', as(session)).send(body);
  const patch = (path: string, session: Session, body: object) =>
    http()
      .patch(`/api/v1/${path}`)
      .set('Authorization', as(session))
      .send(body);

  async function register(role?: UserRole): Promise<Session> {
    const username = `u${randomUUID().replaceAll('-', '').slice(0, 20)}`;
    const { body } = await http()
      .post('/api/v1/auth/register')
      .send({
        email: `${username}@example.com`,
        password: 'correct horse 1',
        username,
        displayName: 'Người thử',
      })
      .expect(201);
    const { id } = body.user as { id: string };
    if (role) await prisma.user.update({ where: { id }, data: { role } });
    return { id, accessToken: body.accessToken as string };
  }

  beforeAll(async () => {
    ({ app } = await createApp());
    prisma = app.get(PrismaService);
    [owner, other] = await Promise.all([register(), register()]);
    const { body } = await http().get('/api/v1/categories').expect(200);
    const idOf = (slug: string) =>
      (body as { id: string; slug: string }[]).find((c) => c.slug === slug)!.id;
    cafe = idOf('cafe');
    shopping = idOf('shopping');
  });
  afterAll(() => app.close());

  const picture = (color = 'red') =>
    sharp({ create: { width: 40, height: 30, channels: 3, background: color } })
      .png()
      .toBuffer();

  async function requestUpload(
    session: Session,
    file: Buffer,
    purpose: string,
  ) {
    const { body } = await post('media/presigned-url', session, {
      fileName: 'a.png',
      contentType: 'image/png',
      fileSize: file.length,
      purpose,
    }).expect(201);
    return body as { mediaId: string; uploadUrl: string };
  }

  const put = (url: string, file: Buffer, contentType = 'image/png') =>
    fetch(url, {
      method: 'PUT',
      headers: { 'Content-Type': contentType },
      body: new Uint8Array(file),
    });

  async function upload(session = owner, purpose = 'PLACE_IMAGE') {
    const file = await picture();
    const { mediaId, uploadUrl } = await requestUpload(session, file, purpose);
    expect((await put(uploadUrl, file)).status).toBe(200);
    await post('media/confirm', session, { mediaId }).expect(200);
    return mediaId;
  }

  /** Each test uses its own spot, because places near each other interact. */
  function spot() {
    return {
      latitude: Math.random() * 120 - 60,
      longitude: Math.random() * 300 - 150,
    };
  }
  const place = (changes: object = {}) => ({
    name: 'Cà Phê Đen Đá',
    categoryId: cafe,
    address: '1 Đường Ví Dụ, Quận 1',
    ...spot(),
    ...changes,
  });
  const setStatus = (id: string, status: PlaceStatus) =>
    prisma.place.update({ where: { id }, data: { status } });

  async function published(changes: object = {}) {
    const { body } = await post('places', owner, place(changes)).expect(201);
    await setStatus(body.id as string, 'PUBLISHED');
    return body as {
      id: string;
      name: string;
      address: string;
      latitude: number;
      longitude: number;
    };
  }

  describe('categories', () => {
    it('lists active categories in order without signing in', async () => {
      const hidden = await prisma.category.create({
        data: { name: 'Ẩn', slug: randomUUID(), isActive: false },
      });
      const { body } = await http().get('/api/v1/categories').expect(200);
      expect(body).toHaveLength(8);
      expect(body[0]).toEqual({
        id: expect.any(String),
        name: 'Ăn uống',
        slug: 'food-drink',
        iconKey: 'restaurant',
      });
      await prisma.category.delete({ where: { id: hidden.id } });
    });
  });

  describe('media', () => {
    it('stores a clean JPEG that only a signed URL can read', async () => {
      const mediaId = await upload();
      const media = await prisma.media.findUniqueOrThrow({
        where: { id: mediaId },
      });
      expect(media).toMatchObject({
        status: 'CONFIRMED',
        storageKey: `places/${mediaId}.jpg`,
        contentType: 'image/jpeg',
      });
      const url = await app.get(StorageService).signRead(media.storageKey);
      const response = await fetch(url);
      expect(response.headers.get('content-type')).toBe('image/jpeg');
      const stored = Buffer.from(await response.arrayBuffer());
      expect((await sharp(stored).metadata()).format).toBe('jpeg');
      expect((await fetch(url.split('?')[0])).status).toBe(403);
      expect(
        await app.get(StorageService).read(`uploads/${mediaId}`, 1e6),
      ).toBeNull();
    });

    it('can repeat a confirmation', async () => {
      const mediaId = await upload();
      await post('media/confirm', owner, { mediaId }).expect(200);
    });

    it('can confirm twice at once', async () => {
      const file = await picture();
      const { mediaId, uploadUrl } = await requestUpload(
        owner,
        file,
        'PLACE_IMAGE',
      );
      await put(uploadUrl, file);
      const answers = await Promise.all(
        [1, 2, 3].map(() => post('media/confirm', owner, { mediaId })),
      );
      expect(answers.map(({ status }) => status)).toEqual([200, 200, 200]);
    });

    it('limits how many unused uploads one user can have', async () => {
      const user = await register();
      const media = (index: number, data: object = {}) => ({
        ownerId: user.id,
        purpose: 'AVATAR' as const,
        storageKey: `uploads/${user.id}-${index}`,
        contentType: 'image/png',
        fileSize: 1,
        expiresAt: new Date(Date.now() + 60_000),
        ...data,
      });
      await prisma.media.createMany({
        data: [
          ...Array.from({ length: MAX_UNATTACHED - 1 }, (_, i) => media(i)),
          media(100, { status: 'ATTACHED' }),
          media(101, { expiresAt: new Date(0) }),
        ],
      });
      const file = await picture();
      await requestUpload(user, file, 'AVATAR');
      const { body } = await post('media/presigned-url', user, {
        fileName: 'a.png',
        contentType: 'image/png',
        fileSize: file.length,
        purpose: 'AVATAR',
      }).expect(429);
      expect(body.code).toBe('RATE_LIMITED');
      await prisma.media.deleteMany({ where: { ownerId: user.id } });
    });

    it('rejects an upload with another size or type', async () => {
      const file = await picture();
      const { uploadUrl } = await requestUpload(owner, file, 'PLACE_IMAGE');
      const larger = Buffer.concat([file, Buffer.alloc(1000)]);
      expect((await put(uploadUrl, larger)).status).toBe(403);
      expect((await put(uploadUrl, file, 'text/html')).status).toBe(403);
    });

    it.each([
      ['contentType', 'image/svg+xml'],
      ['fileSize', 5 * 1024 * 1024 + 1],
      ['fileSize', 0],
      ['purpose', 'OTHER'],
    ])('rejects %s %s', async (field, value) => {
      const { body } = await post('media/presigned-url', owner, {
        fileName: 'a.png',
        contentType: 'image/png',
        fileSize: 10,
        purpose: 'PLACE_IMAGE',
        [field]: value,
      });
      expect(body.details[0].field).toBe(field);
    });

    it('does not confirm a missing file, a fake image or a foreign upload', async () => {
      const file = Buffer.from('<script>alert(1)</script>');
      const { mediaId, uploadUrl } = await requestUpload(
        owner,
        file,
        'PLACE_IMAGE',
      );
      const missing = await post('media/confirm', owner, { mediaId });
      expect([missing.status, missing.body.code]).toEqual([
        422,
        'UPLOAD_NOT_FOUND',
      ]);
      expect((await put(uploadUrl, file)).status).toBe(200);
      const fake = await post('media/confirm', owner, { mediaId });
      expect([fake.status, fake.body.code]).toEqual([422, 'UPLOAD_INVALID']);
      await post('media/confirm', other, { mediaId }).expect(404);
    });

    it('requires a signed-in user', () =>
      http().post('/api/v1/media/presigned-url').send({}).expect(401));
  });

  describe('avatar', () => {
    it('sets, replaces and removes the avatar', async () => {
      const user = await register();
      const [first, second] = [
        await upload(user, 'AVATAR'),
        await upload(user, 'AVATAR'),
      ];
      const { body } = await patch('users/me', user, {
        avatarMediaId: first,
      }).expect(200);
      expect((await fetch(body.avatarUrl as string)).status).toBe(200);

      await patch('users/me', user, { avatarMediaId: second }).expect(200);
      const released = await prisma.media.findUniqueOrThrow({
        where: { id: first },
      });
      expect(released.expiresAt.getTime()).toBeLessThanOrEqual(Date.now());

      const removed = await patch('users/me', user, { avatarMediaId: null });
      expect(removed.body.avatarUrl).toBeNull();
    });

    it('rejects media of another purpose or owner', async () => {
      for (const avatarMediaId of [
        await upload(owner, 'PLACE_IMAGE'),
        await upload(other, 'AVATAR'),
      ]) {
        const { status, body } = await patch('users/me', owner, {
          avatarMediaId,
        });
        expect([status, body.code]).toEqual([422, 'UPLOAD_NOT_CONFIRMED']);
      }
    });
  });

  describe('create a place', () => {
    it('creates a pending place with images in order', async () => {
      const mediaIds = [await upload(), await upload()];
      const { body } = await post(
        'places',
        owner,
        place({ mediaIds, description: '' }),
      ).expect(201);
      expect(body).toMatchObject({
        name: 'Cà Phê Đen Đá',
        description: null,
        status: 'PENDING',
        averageRating: 0,
        reviewCount: 0,
        category: { slug: 'cafe' },
      });
      expect(body).not.toHaveProperty('createdById');
      expect(body.images).toHaveLength(2);
      expect(body.images[0].url).toContain(mediaIds[0]);
      expect((await fetch(body.images[0].url as string)).status).toBe(200);
      const stored = await prisma.place.findUniqueOrThrow({
        where: { id: body.id },
      });
      expect(stored.normalizedName).toBe('ca phe den da');
    });

    it('does not reuse an image, and then creates nothing', async () => {
      const mediaIds = [await upload()];
      await post('places', owner, place({ mediaIds })).expect(201);
      const name = `Lần hai ${randomUUID()}`;
      const { status, body } = await post(
        'places',
        owner,
        place({ mediaIds, name }),
      );
      expect([status, body.code]).toEqual([422, 'UPLOAD_NOT_CONFIRMED']);
      expect(await prisma.place.count({ where: { name } })).toBe(0);
    });

    it('creates one place when the same request is sent twice at once', async () => {
      const body = place({
        clientRequestId: randomUUID(),
        mediaIds: [await upload()],
      });
      const responses = await Promise.all([
        post('places', owner, body),
        post('places', owner, body),
      ]);
      expect(responses.map(({ status }) => status)).toEqual([201, 201]);
      expect(responses[0].body.id).toBe(responses[1].body.id);
    });

    it.each([
      ['name', ' '],
      ['name', '!!!'],
      ['address', 'abc'],
      ['latitude', 91],
      ['longitude', '106'],
      ['categoryId', 'cafe'],
      ['status', 'PUBLISHED'],
      ['mediaIds', Array.from({ length: 6 }, () => randomUUID())],
    ])('rejects invalid %s', async (field, value) => {
      const { status, body } = await post(
        'places',
        owner,
        place({ [field]: value }),
      );
      expect(status).toBe(400);
      expect(body.details[0].field).toBe(field);
    });

    it('rejects an unknown category', async () => {
      const { status, body } = await post(
        'places',
        owner,
        place({ categoryId: randomUUID() }),
      );
      expect([status, body.code]).toEqual([422, 'CATEGORY_NOT_AVAILABLE']);
    });

    it('requires a signed-in user', () =>
      http().post('/api/v1/places').send(place()).expect(401));
  });

  describe('duplicates', () => {
    it('warns about a similar place nearby until it is acknowledged', async () => {
      const existing = await published();
      const similar = place({
        name: 'ca phe den',
        latitude: existing.latitude + 0.0005, // about 55 m
        longitude: existing.longitude,
      });
      const warning = await post('places', other, similar).expect(409);
      expect(warning.body.code).toBe('PLACE_POSSIBLE_DUPLICATE');
      expect(warning.body.candidates).toEqual([
        {
          id: existing.id,
          name: existing.name,
          address: existing.address,
          distanceMeters: expect.any(Number),
        },
      ]);
      expect(warning.body.candidates[0].distanceMeters).toBeGreaterThan(40);
      expect(warning.body.candidates[0].distanceMeters).toBeLessThan(70);

      await post('places', other, {
        ...similar,
        duplicateAcknowledgement: {
          candidateIds: [randomUUID()],
          reason: 'Không phải quán đó',
        },
      }).expect(409);
      const { body } = await post('places', other, {
        ...similar,
        duplicateAcknowledgement: {
          candidateIds: [existing.id],
          reason: 'Quán khác ở tầng hai',
        },
      }).expect(201);
      const stored = await prisma.place.findUniqueOrThrow({
        where: { id: body.id },
      });
      expect(stored.duplicateJustification).toBe('Quán khác ở tầng hai');
    });

    it('ignores other names, distant places and pending places', async () => {
      const existing = await published();
      const near = {
        latitude: existing.latitude,
        longitude: existing.longitude,
      };
      await post(
        'places',
        other,
        place({ ...near, name: 'Hiệu sách Bình Minh' }),
      ).expect(201);
      await post(
        'places',
        other,
        place({ ...near, latitude: near.latitude + 0.002 }), // about 220 m
      ).expect(201);
      await setStatus(existing.id, 'PENDING');
      await post('places', other, place(near)).expect(201);
    });
  });

  describe('read a place', () => {
    it('hides an unpublished place from everyone but its creator and moderators', async () => {
      const { body } = await post('places', owner, place()).expect(201);
      const get = (session?: Session) => {
        const call = http().get(`/api/v1/places/${body.id}`);
        return session ? call.set('Authorization', as(session)) : call;
      };
      await get().expect(404);
      await get(other).expect(404);
      await get(owner).expect(200);
      await get(await register('MODERATOR')).expect(200);

      await setStatus(body.id as string, 'PUBLISHED');
      await get().expect(200);
      await get({ id: '', accessToken: 'invalid' }).expect(401);
    });

    it('answers 404 for an unknown place and 400 for an invalid id', async () => {
      await http().get(`/api/v1/places/${randomUUID()}`).expect(404);
      await http().get('/api/v1/places/abc').expect(400);
    });
  });

  describe('update a place', () => {
    it('lets the creator change every field while it is pending', async () => {
      const { body } = await post('places', owner, place()).expect(201);
      const updated = await patch(`places/${body.id}`, owner, {
        name: 'Tên Mới',
        categoryId: shopping,
        latitude: 10.5,
      }).expect(200);
      expect(updated.body).toMatchObject({
        name: 'Tên Mới',
        latitude: 10.5,
        category: { slug: 'shopping' },
      });
      await patch(`places/${body.id}`, owner, { name: null }).expect(400);
      await patch(`places/${body.id}`, other, { name: 'Chiếm' }).expect(404);
    });

    it('protects the name, address and position of a published place', async () => {
      const { id, name } = await published();
      const { status, body } = await patch(`places/${id}`, owner, {
        name: 'Tên Khác',
      });
      expect([status, body.code]).toEqual([422, 'EDIT_SUGGESTION_REQUIRED']);
      await patch(`places/${id}`, owner, {
        name,
        description: 'Mô tả mới',
      }).expect(200);
      await patch(`places/${id}`, other, { description: 'x' }).expect(403);
    });

    it('does not undo a rename at the same moment', async () => {
      const created = await published();
      const { change } = await prisma.$transaction(async (tx) => {
        await tx.place.update({
          where: { id: created.id },
          data: { name: 'Tên Mới' },
        });
        const change = patch(`places/${created.id}`, owner, {
          name: created.name,
          description: 'Mô tả',
        }).then(({ status }) => status);
        await new Promise((resolve) => setTimeout(resolve, 300));
        return { change };
      });
      expect(await change).toBe(409);
      expect(
        await prisma.place.findUniqueOrThrow({ where: { id: created.id } }),
      ).toMatchObject({ name: 'Tên Mới' });
    });

    it('does not change a rejected place', async () => {
      const { body } = await post('places', owner, place()).expect(201);
      await setStatus(body.id as string, 'REJECTED');
      await patch(`places/${body.id}`, owner, { description: 'x' }).expect(403);
    });
  });
});
