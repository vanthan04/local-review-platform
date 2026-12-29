import { randomUUID } from 'node:crypto';
import { MediaCleanupService } from '../src/media/media-cleanup.service.js';
import { StorageService } from '../src/media/storage.service.js';
import { TelemetryService } from '../src/telemetry/telemetry.service.js';
import { createHarness, type Harness } from './harness.js';

describe('Account deletion, stats, activity and telemetry (e2e)', () => {
  let h: Harness;
  const password = 'correct horse 1';
  const reason = 'Vi phạm quy định';

  beforeAll(async () => {
    h = await createHarness();
  });
  afterEach(() => h.clean());
  afterAll(() => h.app.close());

  describe('account deletion', () => {
    it('is not undone by a profile change at the same moment', async () => {
      const user = await h.register();
      const { change } = await h.prisma.$transaction(async (tx) => {
        await tx.user.update({
          where: { id: user.id },
          data: { displayName: 'Đã xóa', deletedAt: new Date() },
        });
        const change = h
          .call('patch', 'users/me', user, { displayName: 'Tên thật' })
          .then(({ status }) => status);
        await new Promise((resolve) => setTimeout(resolve, 300));
        return { change };
      });
      expect(await change).toBe(401);
      expect(
        await h.prisma.user.findUniqueOrThrow({ where: { id: user.id } }),
      ).toMatchObject({ displayName: 'Đã xóa' });
    });

    it('removes personal data and keeps contributions', async () => {
      const [user, other] = await Promise.all([
        h.register('MODERATOR'),
        h.register(),
      ]);
      const { email, username } = await h.prisma.user.findUniqueOrThrow({
        where: { id: user.id },
      });
      const media = (status: 'ATTACHED' | 'CONFIRMED') =>
        h.prisma.media.create({
          data: {
            ownerId: user.id,
            purpose: 'AVATAR',
            storageKey: `avatars/${randomUUID()}.jpg`,
            contentType: 'image/jpeg',
            fileSize: 3,
            status,
            expiresAt: new Date(Date.now() + 3_600_000),
          },
        });
      const [avatar, unused] = [
        await media('ATTACHED'),
        await media('CONFIRMED'),
      ];
      const storage = h.app.get(StorageService);
      await storage.write(avatar.storageKey, Buffer.from('abc'), 'image/jpeg');
      await h.prisma.user.update({
        where: { id: user.id },
        data: { avatarMediaId: avatar.id, bio: 'Bí mật' },
      });
      await h.prisma.passwordResetToken.create({
        data: {
          userId: user.id,
          tokenHash: randomUUID(),
          expiresAt: new Date(),
        },
      });
      const own = await h.addPlace(user);
      const place = await h.addPlace(other);
      await h.addReview(user, place.id, { content: 'Ngon' });
      await h.call('post', `places/${place.id}/favorite`, user).expect(204);

      const wrong = await h
        .call('delete', 'users/me', user, { password: 'wrong password' })
        .expect(422);
      expect(wrong.body.code).toBe('PASSWORD_INCORRECT');
      await h.call('get', 'users/me', user).expect(200);

      await h.call('delete', 'users/me', user, { password }).expect(204);

      await h.call('get', 'users/me', user).expect(401);
      await h
        .call('post', 'auth/login', undefined, { email, password })
        .expect(401);
      const row = await h.prisma.user.findUniqueOrThrow({
        where: { id: user.id },
        include: {
          favorites: true,
          refreshSessions: true,
          passwordResets: true,
          oauthAccounts: true,
        },
      });
      expect(row).toMatchObject({
        email: null,
        passwordHash: null,
        username: expect.stringMatching(/^deleted_[0-9a-f]{16}$/),
        displayName: 'Người dùng đã xóa',
        bio: null,
        avatarMediaId: null,
        role: 'USER',
        deletedAt: expect.any(Date),
        favorites: [],
        refreshSessions: [],
        passwordResets: [],
        oauthAccounts: [],
      });
      await h.call('get', `places/${own.id}`).expect(200);
      const reviews = await h.call('get', `places/${place.id}/reviews`);
      expect(reviews.body.items).toEqual([
        expect.objectContaining({
          content: 'Ngon',
          author: expect.objectContaining({
            displayName: 'Người dùng đã xóa',
            avatarUrl: null,
          }),
        }),
      ]);
      expect(JSON.stringify(reviews.body)).not.toContain(username);

      const cleanup = h.app.get(MediaCleanupService);
      while ((await cleanup.run()) > 0);
      expect(
        await h.prisma.media.count({
          where: { id: { in: [avatar.id, unused.id] } },
        }),
      ).toBe(0);
      expect(await storage.read(avatar.storageKey, 10)).toBeNull();

      await h
        .call('post', 'auth/register', undefined, {
          email,
          password,
          username,
          displayName: 'Lại là tôi',
        })
        .expect(201);
    });

    it('needs a session and a password', async () => {
      const user = await h.register();
      await h.call('delete', 'users/me').expect(401);
      await h.call('delete', 'users/me', user, {}).expect(400);
    });
  });

  it('counts contributions by outcome', async () => {
    const [user, other] = await Promise.all([h.register(), h.register()]);
    const stats = async () =>
      (await h.call('get', 'users/me/stats', user).expect(200)).body;
    expect(await stats()).toEqual({
      submittedPlaces: 0,
      publishedPlaces: 0,
      rejectedPlaces: 0,
      reviews: 0,
    });
    for (const status of [
      'PENDING',
      'PUBLISHED',
      'PUBLISHED',
      'REJECTED',
      'ARCHIVED',
    ] as const) {
      await h.addPlace(user, { status });
    }
    const [a, b] = [await h.addPlace(other), await h.addPlace(other)];
    await h.addReview(user, a.id);
    await h.addReview(user, b.id, { status: 'HIDDEN' });
    await h.addReview(other, a.id);
    expect(await stats()).toEqual({
      submittedPlaces: 5,
      publishedPlaces: 2,
      rejectedPlaces: 1,
      reviews: 1,
    });
  });

  describe('activity', () => {
    it('tells what happened to own contributions, newest first', async () => {
      const [user, other, moderator] = await Promise.all([
        h.register(),
        h.register(),
        h.register('MODERATOR'),
      ]);
      const patch = (path: string, body: object) =>
        h.call('patch', `moderation/${path}`, moderator, body).expect(200);
      const mine = await h.addPlace(user, { status: 'PENDING' });
      const theirs = await h.addPlace(other, { name: 'Quán Khác' });
      const report = await h
        .call('post', `places/${theirs.id}/report`, user, { reason: 'SPAM' })
        .expect(201);
      const suggestion = await h
        .call('post', `places/${theirs.id}/edit-suggestions`, user, {
          changes: { name: 'Quán Mới' },
        })
        .expect(201);
      const review = await h.addReview(user, theirs.id);

      await patch(`places/${mine.id}/status`, {
        status: 'PUBLISHED',
        updatedAt: mine.updatedAt,
      });
      await h.addReview(other, mine.id, { rating: 3 });
      await patch(`reviews/${review.id}/status`, { status: 'HIDDEN', reason });
      await patch(`reports/${report.body.id}`, { status: 'UNDER_REVIEW' });
      await patch(`reports/${report.body.id}`, { status: 'DISMISSED', reason });
      await patch(`edit-suggestions/${suggestion.body.id}`, {
        status: 'REJECTED',
        reason,
      });

      const expected = [
        ['SUGGESTION_REJECTED', theirs.id, null],
        ['REPORT_DISMISSED', theirs.id, null],
        ['REVIEW_HIDE', theirs.id, null],
        ['REVIEW_RECEIVED', mine.id, 3],
        ['PLACE_APPROVE', mine.id, null],
      ];
      const found: unknown[] = [];
      let cursor: string | null = '';
      while (cursor !== null) {
        const { body } = (await h
          .call(
            'get',
            `users/me/activity?limit=2${cursor && `&cursor=${cursor}`}`,
            user,
          )
          .expect(200)) as {
          body: { items: unknown[]; nextCursor: string | null };
        };
        found.push(...body.items);
        cursor = body.nextCursor;
      }
      expect(
        (found as { type: string; placeId: string; rating: number }[]).map(
          (item) => [item.type, item.placeId, item.rating],
        ),
      ).toEqual(expected);
      expect(JSON.stringify(found)).not.toContain(reason);
      expect(JSON.stringify(found)).not.toContain(moderator.id);

      const others = await h.call('get', 'users/me/activity', other);
      // The review of their place is hidden, so they learn nothing about it.
      expect(others.body.items).toEqual([]);
      await h.call('get', 'users/me/activity').expect(401);
    });
  });

  describe('telemetry', () => {
    const source = () => ({
      installId: randomUUID(),
      platform: 'android',
      appVersion: '1.0.0+1',
    });
    const send = (path: string, body: object) =>
      h.call('post', `telemetry/${path}`, undefined, body);

    it('stores events once, without an account', async () => {
      const body = {
        ...source(),
        events: [
          { id: randomUUID(), name: 'app_opened' },
          {
            id: randomUUID(),
            name: 'place_detail_viewed',
            properties: { placeId: randomUUID() },
          },
        ],
      };
      await send('events', body).expect(204);
      await send('events', body).expect(204);
      const rows = await h.prisma.analyticsEvent.findMany({
        where: { installId: body.installId },
        orderBy: { name: 'asc' },
      });
      expect(rows).toEqual([
        expect.objectContaining({ name: 'app_opened', properties: null }),
        expect.objectContaining({
          name: 'place_detail_viewed',
          properties: body.events[1].properties,
        }),
      ]);
    });

    it.each([
      { name: 'unknown' },
      { name: 'app_opened', userId: 'x' },
      { name: 'app_opened', properties: { email: 'a@example.com' } },
      { name: 'app_opened', properties: { latitude: 10.7 } },
      { name: 'place_detail_viewed', properties: { placeId: 'free text' } },
    ])('refuses %j', async (event) => {
      await send('events', {
        ...source(),
        events: [{ id: randomUUID(), ...event }],
      }).expect(400);
    });

    it('stores the type and stack of an error, but no message', async () => {
      const error = {
        ...source(),
        id: randomUUID(),
        type: 'StateError',
        stack: '#0 main (package:local_review_map/main.dart:1:1)',
      };
      await send('errors', error).expect(204);
      await send('errors', error).expect(204);
      expect(
        await h.prisma.errorReport.findMany({
          where: { installId: error.installId },
        }),
      ).toEqual([expect.objectContaining(error)]);
      await send('errors', { ...error, message: 'a@example.com' }).expect(400);
      await send('errors', { ...error, stack: 'x'.repeat(8001) }).expect(400);
    });

    it('deletes what is older than 180 days', async () => {
      const installId = randomUUID();
      for (const days of [179, 181]) {
        await h.prisma.analyticsEvent.create({
          data: {
            ...source(),
            installId,
            id: randomUUID(),
            name: 'app_opened',
            createdAt: new Date(Date.now() - days * 86_400_000),
          },
        });
      }
      await h.app.get(TelemetryService).run();
      expect(
        await h.prisma.analyticsEvent.count({ where: { installId } }),
      ).toBe(1);
    });
  });
});
