import { randomUUID } from 'node:crypto';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import { PrismaService } from '../src/database/prisma.service.js';
import type {
  PlaceStatus,
  Prisma,
  ReviewStatus,
} from '../src/generated/prisma/client.js';
import { createApp } from './create-app.js';

interface Session {
  id: string;
  accessToken: string;
}

describe('Reviews (e2e)', () => {
  let app: NestExpressApplication;
  let prisma: PrismaService;
  let creator: Session;
  let author: Session;
  let other: Session;
  let categoryId: string;

  const http = () => request(app.getHttpServer());
  const call = (
    method: 'get' | 'post' | 'patch' | 'delete',
    path: string,
    session: Session,
    body?: object,
  ) => {
    const agent = http();
    return agent[method](`/api/v1/${path}`)
      .set('Authorization', `Bearer ${session.accessToken}`)
      .send(body);
  };
  const list = (placeId: string, query = '') =>
    http().get(`/api/v1/places/${placeId}/reviews${query}`);

  async function register(): Promise<Session> {
    const username = `r${randomUUID().replaceAll('-', '').slice(0, 20)}`;
    const { body } = await http()
      .post('/api/v1/auth/register')
      .send({
        email: `${username}@example.com`,
        password: 'correct horse 1',
        username,
        displayName: 'Người thử',
      })
      .expect(201);
    return { id: body.user.id as string, accessToken: body.accessToken };
  }

  beforeAll(async () => {
    ({ app } = await createApp());
    prisma = app.get(PrismaService);
    [creator, author, other] = await Promise.all([
      register(),
      register(),
      register(),
    ]);
    ({ id: categoryId } = await prisma.category.findFirstOrThrow({
      where: { slug: 'cafe' },
    }));
  });
  afterEach(async () => {
    const place = { createdById: creator.id };
    await prisma.reviewImage.deleteMany({ where: { review: { place } } });
    await prisma.media.deleteMany({
      where: { ownerId: { in: [author.id, other.id] } },
    });
    await prisma.review.deleteMany({ where: { place } });
    await prisma.place.deleteMany({ where: place });
  });
  afterAll(() => app.close());

  const addPlace = async (status: PlaceStatus = 'PUBLISHED') =>
    (
      await prisma.place.create({
        data: {
          name: 'Cà Phê Đen',
          normalizedName: 'ca phe den',
          address: '1 Đường Ví Dụ, Quận 1',
          latitude: Math.random() * 120 - 60,
          longitude: Math.random() * 300 - 150,
          categoryId,
          createdById: creator.id,
          status,
        },
      })
    ).id;
  const addReview = (
    placeId: string,
    data: Partial<Prisma.ReviewUncheckedCreateInput> = {},
  ) =>
    prisma.review.create({
      data: { placeId, userId: author.id, rating: 4, ...data },
    });
  const addMedia = async (
    session = author,
    data: Partial<Prisma.MediaUncheckedCreateInput> = {},
  ) =>
    (
      await prisma.media.create({
        data: {
          ownerId: session.id,
          purpose: 'REVIEW_IMAGE',
          storageKey: `reviews/${randomUUID()}.jpg`,
          contentType: 'image/jpeg',
          fileSize: 1,
          status: 'CONFIRMED',
          expiresAt: new Date(Date.now() + 60_000),
          ...data,
        },
      })
    ).id;
  const mediaStatus = async (id: string) =>
    (await prisma.media.findUniqueOrThrow({ where: { id } })).status;
  const ratingOf = async (id: string) => {
    const { body } = await http().get(`/api/v1/places/${id}`).expect(200);
    return [body.averageRating, body.reviewCount];
  };
  const review = (placeId: string, session: Session, body: object) =>
    call('post', `places/${placeId}/reviews`, session, body);

  describe('create', () => {
    it('publishes a review and shows it to everyone', async () => {
      const placeId = await addPlace();
      const mediaIds = [await addMedia(), await addMedia()];
      const { body } = await review(placeId, author, {
        rating: 5,
        content: '  Rất ngon  ',
        mediaIds,
      }).expect(201);
      expect(body).toMatchObject({
        rating: 5,
        content: 'Rất ngon',
        status: 'PUBLISHED',
        author: { id: author.id, displayName: 'Người thử', avatarUrl: null },
      });
      expect(body.author).not.toHaveProperty('email');
      expect(body.images.map((i: { mediaId: string }) => i.mediaId)).toEqual(
        mediaIds,
      );
      expect(body.images[0].url).toContain('X-Amz-Signature');
      expect(await mediaStatus(mediaIds[0])).toBe('ATTACHED');
      const listed = await list(placeId).expect(200);
      expect(listed.body.items.map((r: { id: string }) => r.id)).toEqual([
        body.id,
      ]);
    });

    it('needs only a rating', async () => {
      const placeId = await addPlace();
      const { body } = await review(placeId, author, {
        rating: 1,
        content: ' ',
        mediaIds: null,
      }).expect(201);
      expect(body).toMatchObject({ rating: 1, content: null, images: [] });
    });

    it.each([
      {},
      { rating: 0 },
      { rating: 6 },
      { rating: 4.5 },
      { rating: '5' },
      { rating: null },
      { rating: 5, content: 'x'.repeat(2001) },
      { rating: 5, status: 'HIDDEN' },
      { rating: 5, mediaIds: Array.from({ length: 6 }, () => randomUUID()) },
    ])('rejects invalid data %#', async (body) => {
      const placeId = await addPlace();
      await review(placeId, author, body).expect(400);
      expect(await ratingOf(placeId)).toEqual([0, 0]);
    });

    it('needs an account and a published place', async () => {
      const placeId = await addPlace();
      await http()
        .post(`/api/v1/places/${placeId}/reviews`)
        .send({ rating: 5 })
        .expect(401);
      await review(randomUUID(), author, { rating: 5 }).expect(404);
      await review(await addPlace('PENDING'), author, { rating: 5 }).expect(
        404,
      );
    });

    it('refuses the creator of the place', async () => {
      const placeId = await addPlace();
      const { body } = await review(placeId, creator, { rating: 5 }).expect(
        403,
      );
      expect(body.code).toBe('SELF_REVIEW_NOT_ALLOWED');
    });

    it('accepts one review per user, also when sent at once', async () => {
      const placeId = await addPlace();
      const answers = await Promise.all(
        [1, 2, 3].map((rating) => review(placeId, author, { rating })),
      );
      expect(answers.map(({ status }) => status).sort()).toEqual([
        201, 409, 409,
      ]);
      expect(answers.find(({ status }) => status === 409)?.body.code).toBe(
        'REVIEW_ALREADY_EXISTS',
      );
      expect((await ratingOf(placeId))[1]).toBe(1);
    });

    it.each(['HIDDEN', 'REMOVED'] as ReviewStatus[])(
      'does not replace a %s review, even a deleted one',
      async (status) => {
        const placeId = await addPlace();
        const { id } = await addReview(placeId, { status });
        await review(placeId, author, { rating: 5 }).expect(409);
        await call('delete', `reviews/${id}`, author).expect(204);
        await review(placeId, author, { rating: 5 }).expect(409);
        const { body } = await call(
          'get',
          `places/${placeId}/reviews/mine`,
          author,
        );
        expect(body).toEqual({
          review: null,
          blockedBy: 'REVIEW_ALREADY_EXISTS',
        });
      },
    );

    it('rejects foreign, unconfirmed and other media, and saves nothing', async () => {
      const placeId = await addPlace();
      for (const id of [
        await addMedia(other),
        await addMedia(author, { status: 'PENDING' }),
        await addMedia(author, { purpose: 'PLACE_IMAGE' }),
        randomUUID(),
      ]) {
        const { body } = await review(placeId, author, {
          rating: 5,
          mediaIds: [id],
        }).expect(422);
        expect(body.code).toBe('UPLOAD_NOT_CONFIRMED');
      }
      expect(await prisma.review.count({ where: { placeId } })).toBe(0);
    });
  });

  describe('rating', () => {
    it('follows every change', async () => {
      const placeId = await addPlace();
      const before = await prisma.place.findUniqueOrThrow({
        where: { id: placeId },
      });
      const first = await review(placeId, author, { rating: 5 }).expect(201);
      const second = await review(placeId, other, { rating: 2 }).expect(201);
      expect(await ratingOf(placeId)).toEqual([3.5, 2]);
      await call('patch', `reviews/${second.body.id}`, other, {
        rating: 4,
      }).expect(200);
      expect(await ratingOf(placeId)).toEqual([4.5, 2]);
      await call('delete', `reviews/${first.body.id}`, author).expect(204);
      expect(await ratingOf(placeId)).toEqual([4, 1]);
      await call('delete', `reviews/${second.body.id}`, other).expect(204);
      expect(await ratingOf(placeId)).toEqual([0, 0]);
      const after = await prisma.place.findUniqueOrThrow({
        where: { id: placeId },
      });
      expect(after.updatedAt).toEqual(before.updatedAt);
    });

    it('counts reviews written at the same time, but not hidden ones', async () => {
      const placeId = await addPlace();
      const hidden = await register();
      await addReview(placeId, {
        userId: hidden.id,
        rating: 1,
        status: 'HIDDEN',
      });
      const users = await Promise.all(Array.from({ length: 5 }, register));
      const answers = await Promise.all(
        users.map((user, i) =>
          review(placeId, user, { rating: i < 2 ? 5 : 4 }),
        ),
      );
      expect(answers.map(({ status }) => status)).toEqual(Array(5).fill(201));
      expect(await ratingOf(placeId)).toEqual([4.4, 5]);
    });
  });

  describe('update and delete', () => {
    it('changes only the submitted fields', async () => {
      const placeId = await addPlace();
      const { id } = await addReview(placeId, { content: 'Cũ' });
      const path = `reviews/${id}`;
      const rated = await call('patch', path, author, { rating: 2 });
      expect(rated.body).toMatchObject({ rating: 2, content: 'Cũ' });
      const cleared = await call('patch', path, author, { content: null });
      expect(cleared.body).toMatchObject({ rating: 2, content: null });
      await call('patch', path, author, { rating: null }).expect(400);
    });

    it('keeps, adds, reorders and gives up images', async () => {
      const placeId = await addPlace();
      const [a, b, c] = [await addMedia(), await addMedia(), await addMedia()];
      const { body } = await review(placeId, author, {
        rating: 5,
        mediaIds: [a, b],
      }).expect(201);
      const updated = await call('patch', `reviews/${body.id}`, author, {
        mediaIds: [c, a],
      }).expect(200);
      expect(
        updated.body.images.map((i: { mediaId: string }) => i.mediaId),
      ).toEqual([c, a]);
      const released = await prisma.media.findUniqueOrThrow({
        where: { id: b },
      });
      expect(released.status).toBe('CONFIRMED');
      expect(released.expiresAt!.getTime()).toBeLessThanOrEqual(Date.now());
      // An image in use by another review cannot be taken.
      const taken = await review(await addPlace(), author, {
        rating: 5,
        mediaIds: [a],
      });
      expect(taken.status).toBe(422);
    });

    it('deletes the review with its images and allows a new one', async () => {
      const placeId = await addPlace();
      const mediaId = await addMedia();
      const { body } = await review(placeId, author, {
        rating: 5,
        mediaIds: [mediaId],
      }).expect(201);
      await call('delete', `reviews/${body.id}`, author).expect(204);
      await call('delete', `reviews/${body.id}`, author).expect(404);
      await call('patch', `reviews/${body.id}`, author, {}).expect(404);
      expect(await mediaStatus(mediaId)).toBe('CONFIRMED');
      expect((await list(placeId)).body.items).toEqual([]);
      const kept = await prisma.review.findUniqueOrThrow({
        where: { id: body.id as string },
      });
      expect(kept.deletedAt).not.toBeNull();
      await review(placeId, author, { rating: 3 }).expect(201);
    });

    it('is refused to anyone else', async () => {
      const placeId = await addPlace();
      const { id } = await addReview(placeId);
      for (const method of ['patch', 'delete'] as const) {
        await http()[method](`/api/v1/reviews/${id}`).send({}).expect(401);
        await call(method, `reviews/${id}`, other, { rating: 1 }).expect(403);
      }
      const saved = await prisma.review.findUniqueOrThrow({ where: { id } });
      expect(saved).toMatchObject({ rating: 4, deletedAt: null });
    });

    it('does not edit a hidden review or reveal it to others', async () => {
      const placeId = await addPlace();
      const { id } = await addReview(placeId, { status: 'HIDDEN' });
      await call('patch', `reviews/${id}`, author, { rating: 1 }).expect(403);
      await call('patch', `reviews/${id}`, other, { rating: 1 }).expect(404);
    });
  });

  describe('mine', () => {
    const mine = (placeId: string, session: Session) =>
      call('get', `places/${placeId}/reviews/mine`, session);

    it('says whether the user can write a review', async () => {
      const placeId = await addPlace();
      expect((await mine(placeId, author).expect(200)).body).toEqual({
        review: null,
        blockedBy: null,
      });
      expect((await mine(placeId, creator).expect(200)).body).toEqual({
        review: null,
        blockedBy: 'SELF_REVIEW_NOT_ALLOWED',
      });
      await http().get(`/api/v1/places/${placeId}/reviews/mine`).expect(401);
      await mine(randomUUID(), author).expect(404);
    });

    it('shows a hidden review to its author only', async () => {
      const placeId = await addPlace();
      const { id } = await addReview(placeId, { status: 'HIDDEN' });
      const { body } = await mine(placeId, author).expect(200);
      expect(body.review).toMatchObject({ id, status: 'HIDDEN' });
      expect(body.blockedBy).toBe('REVIEW_ALREADY_EXISTS');
      expect((await list(placeId)).body.items).toEqual([]);
    });
  });

  describe('list', () => {
    it('sorts and pages without gaps or repeats', async () => {
      const placeId = await addPlace();
      const users = await Promise.all(Array.from({ length: 5 }, register));
      const day = (n: number) => new Date(Date.UTC(2020, 0, n));
      const ratings = [3, 5, 1, 5, 3];
      // Two reviews from the same moment.
      const days = [1, 2, 3, 4, 1];
      const reviews: Awaited<ReturnType<typeof addReview>>[] = [];
      for (const [i, { id: userId }] of users.entries()) {
        reviews.push(
          await addReview(placeId, {
            userId,
            rating: ratings[i],
            createdAt: day(days[i]),
          }),
        );
      }
      const newest = (a: (typeof reviews)[0], b: (typeof reviews)[0]) =>
        +b.createdAt - +a.createdAt || (a.id < b.id ? 1 : -1);
      const expected = {
        newest: [...reviews].sort(newest),
        highest: [...reviews].sort(
          (a, b) => b.rating - a.rating || newest(a, b),
        ),
        lowest: [...reviews].sort(
          (a, b) => a.rating - b.rating || newest(a, b),
        ),
      };
      for (const [sort, order] of Object.entries(expected)) {
        const found: string[] = [];
        let cursor: string | null = null;
        do {
          const { body }: request.Response = await list(
            placeId,
            `?sort=${sort}&limit=2${cursor ? `&cursor=${cursor}` : ''}`,
          ).expect(200);
          found.push(...body.items.map((r: { id: string }) => r.id));
          cursor = body.nextCursor;
        } while (cursor);
        expect(found).toEqual(order.map(({ id }) => id));
      }
    });

    it('rejects unknown sorts and cursors, and hides unpublished places', async () => {
      const placeId = await addPlace();
      const bad = Buffer.from('[9,"x","y"]').toString('base64url');
      for (const query of [
        '?sort=best',
        '?limit=0',
        '?cursor=x',
        `?cursor=${bad}`,
      ]) {
        await list(placeId, query).expect(400);
      }
      await list(await addPlace('PENDING')).expect(404);
      await list('x').expect(400);
    });
  });
});
