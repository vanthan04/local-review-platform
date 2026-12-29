import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import { PrismaService } from '../src/database/prisma.service.js';
import type { PlaceStatus, UserRole } from '../src/generated/prisma/client.js';
import { ModerationService } from '../src/moderation/moderation.service.js';
import { setRole } from '../src/moderation/set-role.js';
import { createApp } from './create-app.js';

interface Session {
  id: string;
  username: string;
  accessToken: string;
}

describe('Moderation (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let owner: Session;
  let moderator: Session;
  let categoryId: string;

  const http = () => request(app.getHttpServer());
  const get = (path: string, session: Session) =>
    http()
      .get(`/api/v1/${path}`)
      .set('Authorization', `Bearer ${session.accessToken}`);
  const patch = (path: string, session: Session, body: object) =>
    http()
      .patch(`/api/v1/${path}`)
      .set('Authorization', `Bearer ${session.accessToken}`)
      .send(body);

  async function register(role?: UserRole): Promise<Session> {
    const username = `m${randomUUID().replaceAll('-', '').slice(0, 20)}`;
    const { body } = await http()
      .post('/api/v1/auth/register')
      .send({
        email: `${username}@example.com`,
        password: 'correct horse 1',
        username,
        displayName: 'Người thử',
      })
      .expect(201);
    if (role) await setRole(prisma, username, role);
    return {
      id: body.user.id as string,
      username,
      accessToken: body.accessToken as string,
    };
  }

  beforeAll(async () => {
    ({ app } = await createApp());
    prisma = app.get(PrismaService);
    [owner, moderator] = await Promise.all([register(), register('MODERATOR')]);
    ({ id: categoryId } = await prisma.category.findFirstOrThrow({
      where: { slug: 'cafe' },
    }));
  });
  afterEach(() =>
    prisma.place.deleteMany({ where: { createdById: owner.id } }),
  );
  afterAll(() => app.close());

  /** Each test uses its own spot, because places near each other interact. */
  const add = (
    data: {
      name?: string;
      normalizedName?: string;
      latitude?: number;
      longitude?: number;
      status?: PlaceStatus;
      createdAt?: Date;
      duplicateJustification?: string;
    } = {},
  ) =>
    prisma.place.create({
      data: {
        name: 'Cà Phê Đen',
        normalizedName: 'ca phe den',
        address: '1 Đường Ví Dụ, Quận 1',
        latitude: Math.random() * 120 - 60,
        longitude: Math.random() * 300 - 150,
        categoryId,
        createdById: owner.id,
        ...data,
      },
    });
  type Added = Awaited<ReturnType<typeof add>>;

  const decide = (
    place: Pick<Added, 'id' | 'updatedAt'>,
    body: object,
    session = moderator,
  ) =>
    patch(`moderation/places/${place.id}/status`, session, {
      updatedAt: place.updatedAt.toISOString(),
      ...body,
    });
  const statusOf = async ({ id }: Added) =>
    (await prisma.place.findUniqueOrThrow({ where: { id } })).status;
  const auditOf = (targetId: string) =>
    prisma.moderationAction.findMany({
      where: { targetId },
      orderBy: { createdAt: 'asc' },
    });

  describe('access', () => {
    it('refuses visitors and normal users, and changes nothing', async () => {
      const place = await add();
      const path = `/api/v1/moderation/places`;
      await http().get(path).expect(401);
      await http().patch(`${path}/${place.id}/status`).send({}).expect(401);
      await get('moderation/places', owner).expect(403);
      const { body } = await decide(
        place,
        { status: 'PUBLISHED' },
        owner,
      ).expect(403);
      expect(body.code).toBe('FORBIDDEN');
      expect(await statusOf(place)).toBe('PENDING');
      expect(await auditOf(place.id)).toEqual([]);
    });

    it('admits admins, and applies a removed role at once', async () => {
      const user = await register('ADMIN');
      await get('moderation/places?limit=1', user).expect(200);
      await setRole(prisma, user.username, 'USER');
      await get('moderation/places?limit=1', user).expect(403);
    });
  });

  describe('queue', () => {
    it('lists pending places oldest first, page by page', async () => {
      // Older than everything that other tests leave in the queue.
      const created = new Date(Date.UTC(1990, 0, 1));
      const places = [
        await add({ createdAt: created }),
        await add({ createdAt: created }),
        await add({ createdAt: new Date(created.getTime() + 1) }),
      ];
      const published = await add({ createdAt: created, status: 'PUBLISHED' });
      const expected = [
        ...places
          .slice(0, 2)
          .map(({ id }) => id)
          .sort(),
        places[2].id,
      ];
      const seen: string[] = [];
      let cursor = '';
      for (let i = 0; i < 3; i++) {
        const { body } = await get(
          `moderation/places?limit=1${cursor && `&cursor=${cursor}`}`,
          moderator,
        ).expect(200);
        seen.push(body.items[0].id as string);
        cursor = body.nextCursor as string;
      }
      expect(seen).toEqual(expected);
      const { body } = await get(
        'moderation/places?status=PUBLISHED&limit=1',
        moderator,
      ).expect(200);
      expect(body.items[0].id).toBe(published.id);
    });

    it('shows the submitter and similar published and pending places', async () => {
      const place = await add({
        createdAt: new Date(Date.UTC(1980, 0, 1)),
        duplicateJustification: 'Quán khác ở tầng hai',
      });
      const near = {
        latitude: place.latitude + 0.0005, // about 55 m
        longitude: place.longitude,
      };
      const [published, pending] = [
        await add({ ...near, status: 'PUBLISHED' }),
        await add({ ...near, normalizedName: 'ca phe den da' }),
      ];
      await add({ ...near, status: 'REJECTED' });
      await add({ ...near, normalizedName: 'hieu sach binh minh' });
      await add({ latitude: place.latitude + 0.01, longitude: near.longitude });

      const { body } = await get('moderation/places?limit=1', moderator);
      expect(body.items[0]).toMatchObject({
        id: place.id,
        status: 'PENDING',
        updatedAt: place.updatedAt.toISOString(),
        duplicateJustification: 'Quán khác ở tầng hai',
        createdBy: {
          id: owner.id,
          username: owner.username,
          displayName: 'Người thử',
        },
        images: [],
      });
      expect(body.items[0].createdBy).not.toHaveProperty('email');
      expect(body.items[0].similarPlaces).toEqual([
        {
          id: published.id,
          name: published.name,
          address: published.address,
          status: 'PUBLISHED',
          distanceMeters: expect.any(Number),
        },
        expect.objectContaining({ id: pending.id, status: 'PENDING' }),
      ]);
    });

    it.each(['status=OPEN', 'limit=0', 'limit=51', 'cursor=abc'])(
      'rejects %s',
      async (query) => {
        const { body } = await get(
          `moderation/places?${query}`,
          moderator,
        ).expect(400);
        expect(body.details[0].field).toBe(query.split('=')[0]);
      },
    );
  });

  describe('decision', () => {
    it('approves a place, which then appears on the map', async () => {
      const place = await add();
      const onMap = async () => {
        const { latitude, longitude } = place;
        const { body } = await http()
          .get('/api/v1/places/map')
          .query({
            north: latitude + 0.001,
            south: latitude - 0.001,
            east: longitude + 0.001,
            west: longitude - 0.001,
          })
          .expect(200);
        return (body.items as { id: string }[]).some((p) => p.id === place.id);
      };
      expect(await onMap()).toBe(false);
      const { body } = await decide(place, { status: 'PUBLISHED' }).expect(200);
      expect(body).toMatchObject({ id: place.id, status: 'PUBLISHED' });
      expect(await onMap()).toBe(true);
      expect(await auditOf(place.id)).toEqual([
        expect.objectContaining({
          actorId: moderator.id,
          targetType: 'PLACE',
          action: 'APPROVE',
          before: { status: 'PENDING' },
          after: { status: 'PUBLISHED' },
          reason: null,
        }),
      ]);
    });

    it('rejects a place with a reason that its creator does not see', async () => {
      const place = await add();
      const reason = 'Ảnh chụp nhà riêng';
      await decide(place, { status: 'REJECTED', reason }).expect(200);
      const { body, text } = await get(`places/${place.id}`, owner).expect(200);
      expect(body.status).toBe('REJECTED');
      expect(text).not.toContain(reason);
      await http().get(`/api/v1/places/${place.id}`).expect(404);
      expect(await auditOf(place.id)).toEqual([
        expect.objectContaining({ action: 'REJECT', reason }),
      ]);
    });

    it('can approve a rejected place, but not reject a published one', async () => {
      const place = await add({ status: 'REJECTED' });
      const { body } = await decide(place, { status: 'PUBLISHED' }).expect(200);
      const again = await decide(
        { id: place.id, updatedAt: new Date(body.updatedAt as string) },
        { status: 'REJECTED', reason: 'Đổi ý rồi' },
      ).expect(409);
      expect(again.body.code).toBe('INVALID_STATUS_TRANSITION');
      expect(await statusOf(place)).toBe('PUBLISHED');
    });

    it('does not approve an edit that the moderator has not seen', async () => {
      const place = await add();
      await patch(`places/${place.id}`, owner, { name: 'Tên Khác' }).expect(
        200,
      );
      const { body } = await decide(place, { status: 'PUBLISHED' }).expect(409);
      expect(body.code).toBe('PLACE_CHANGED');
      expect(await statusOf(place)).toBe('PENDING');
      expect(await auditOf(place.id)).toEqual([]);
    });

    it('accepts one of two decisions made at once', async () => {
      const place = await add();
      const responses = await Promise.all([
        decide(place, { status: 'PUBLISHED' }),
        decide(place, { status: 'REJECTED', reason: 'Trùng địa điểm' }),
      ]);
      expect(responses.map(({ status }) => status).sort()).toEqual([200, 409]);
      expect(await auditOf(place.id)).toHaveLength(1);
    });

    it('undoes the change when the audit row cannot be written', async () => {
      const place = await add();
      await expect(
        app.get(ModerationService).decidePlace(randomUUID(), place.id, {
          status: 'PUBLISHED',
          updatedAt: place.updatedAt,
        }),
      ).rejects.toMatchObject({ code: 'P2003' });
      expect(await statusOf(place)).toBe('PENDING');
    });

    it.each([
      ['reason', { status: 'REJECTED' }],
      ['reason', { status: 'REJECTED', reason: '     ' }],
      ['status', { status: 'PENDING' }],
      ['reason', { status: 'ARCHIVED' }],
      ['updatedAt', { status: 'PUBLISHED', updatedAt: undefined }],
      ['updatedAt', { status: 'PUBLISHED', updatedAt: 'yesterday' }],
      ['actorId', { status: 'PUBLISHED', actorId: randomUUID() }],
    ])('requires a valid %s: %j', async (field, body) => {
      const place = await add();
      const response = await decide(place, body).expect(400);
      expect(response.body.details[0].field).toBe(field);
    });

    it('answers 404 for an unknown place', () =>
      decide(
        { id: randomUUID(), updatedAt: new Date() },
        { status: 'PUBLISHED' },
      ).expect(404));
  });

  describe('roles', () => {
    it('sets a role by email or username and records it once', async () => {
      const user = await register();
      expect(
        await setRole(
          prisma,
          ` ${user.username.toUpperCase()}@example.com`,
          'MODERATOR',
        ),
      ).toEqual({ username: user.username, before: 'USER' });
      await setRole(prisma, user.username, 'MODERATOR');
      expect(await auditOf(user.id)).toEqual([
        expect.objectContaining({
          targetType: 'USER',
          action: 'CHANGE_ROLE',
          before: { role: 'USER' },
          after: { role: 'MODERATOR' },
          reason: 'Set from the server command line',
        }),
      ]);
    });

    it('refuses an unknown or deleted user', async () => {
      const user = await register();
      await prisma.user.update({
        where: { id: user.id },
        data: { deletedAt: new Date() },
      });
      for (const login of [user.username, randomUUID()]) {
        await expect(setRole(prisma, login, 'ADMIN')).rejects.toThrow(
          'No active user',
        );
      }
    });
  });
});
