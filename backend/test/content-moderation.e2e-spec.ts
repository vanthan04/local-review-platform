import { randomUUID } from 'node:crypto';
import { createHarness, type Harness, type Session } from './harness.js';

describe('Content moderation (e2e)', () => {
  let h: Harness;
  let creator: Session;
  let user: Session;
  let moderator: Session;
  let admin: Session;
  const reason = 'Vi phạm quy định';

  beforeAll(async () => {
    h = await createHarness();
    [creator, user, moderator, admin] = await Promise.all([
      h.register(),
      h.register(),
      h.register('MODERATOR'),
      h.register('ADMIN'),
    ]);
  });
  afterEach(() => h.clean());
  afterAll(() => h.app.close());

  const patch = (path: string, body: object, session = moderator) =>
    h.call('patch', `moderation/${path}`, session, body);

  /** The queue is oldest first, so an ancient row comes at the start. */
  const ancient = () => new Date(Date.UTC(1970, 0, 1) + Math.random() * 1e9);

  it('is closed to visitors and normal users', async () => {
    const id = randomUUID();
    const routes = [
      ['get', 'reports'],
      ['get', 'edit-suggestions'],
      ['get', 'actions'],
      ['patch', `places/${id}`],
      ['patch', `reports/${id}`],
      ['patch', `reviews/${id}/status`],
      ['patch', `edit-suggestions/${id}`],
    ] as const;
    for (const [method, path] of routes) {
      await h.call(method, `moderation/${path}`).expect(401);
      await h.call(method, `moderation/${path}`, user).expect(403);
    }
  });

  describe('places', () => {
    const decide = (
      { id, updatedAt }: { id: string; updatedAt: Date },
      body: object,
    ) => patch(`places/${id}/status`, { updatedAt, ...body });

    it('archives a published place and restores it', async () => {
      const place = await h.addPlace(creator);
      const { body } = await decide(place, {
        status: 'ARCHIVED',
        reason,
      }).expect(200);
      expect(body.status).toBe('ARCHIVED');
      await h.call('get', `places/${place.id}`).expect(404);
      await h.call('get', `places/${place.id}`, creator).expect(200);
      await decide(
        { id: place.id, updatedAt: body.updatedAt },
        { status: 'PUBLISHED' },
      ).expect(200);
      await h.call('get', `places/${place.id}`).expect(200);
      expect((await h.auditOf(place.id)).map((a) => a.action)).toEqual([
        'ARCHIVE',
        'RESTORE',
      ]);
    });

    it('archives only published places', async () => {
      const place = await h.addPlace(creator, { status: 'PENDING' });
      await decide(place, { status: 'ARCHIVED', reason }).expect(409);
    });

    it('edits any field and records only what changed', async () => {
      const place = await h.addPlace(creator, { description: 'Cũ' });
      const { updatedAt } = place;
      const { body } = await patch(`places/${place.id}`, {
        name: 'Trà Sữa Mới',
        address: place.address,
        description: '',
        updatedAt,
        reason,
      }).expect(200);
      expect(body).toMatchObject({ name: 'Trà Sữa Mới', description: null });
      const found = await h.call(
        'get',
        `places?q=tra sua moi&latitude=${place.latitude}&longitude=${place.longitude}&radius=10`,
      );
      expect(found.body.items).toHaveLength(1);
      expect(await h.auditOf(place.id)).toEqual([
        expect.objectContaining({
          actorId: moderator.id,
          action: 'EDIT',
          before: { name: 'Cà Phê Đen', description: 'Cũ' },
          after: { name: 'Trà Sữa Mới', description: null },
          reason,
        }),
      ]);
      const stale = await patch(`places/${place.id}`, {
        name: 'Khác Nữa',
        updatedAt,
        reason,
      }).expect(409);
      expect(stale.body.code).toBe('PLACE_CHANGED');
    });

    it('refuses an edit without a reason, a change or a valid category', async () => {
      const { id, updatedAt } = await h.addPlace(creator);
      const edit = (body: object) => patch(`places/${id}`, body);
      await edit({ name: 'Tên Mới', updatedAt }).expect(400);
      await edit({ name: 'Tên Mới', reason }).expect(400);
      await edit({ name: 'Cà Phê Đen', updatedAt, reason }).expect(422);
      await edit({ categoryId: randomUUID(), updatedAt, reason }).expect(422);
      await edit({ status: 'PUBLISHED', updatedAt, reason }).expect(400);
      expect(await h.auditOf(id)).toEqual([]);
    });
  });

  describe('reviews', () => {
    const decide = (id: string, status: string, session?: Session) =>
      patch(`reviews/${id}/status`, { status, reason }, session);

    it('hides, restores and removes a review, and updates the rating', async () => {
      const place = await h.addPlace(creator);
      const review = await h
        .call('post', `places/${place.id}/reviews`, user, { rating: 5 })
        .expect(201);
      const id = review.body.id as string;
      const rating = async () => {
        const { body } = await h.call('get', `places/${place.id}`);
        return [body.averageRating, body.reviewCount];
      };
      const { body } = await decide(id, 'HIDDEN').expect(200);
      expect(body).toMatchObject({ status: 'HIDDEN', place: { id: place.id } });
      expect(await rating()).toEqual([0, 0]);
      await decide(id, 'PUBLISHED').expect(200);
      expect(await rating()).toEqual([5, 1]);
      await decide(id, 'REMOVED').expect(200);
      expect(await rating()).toEqual([0, 0]);
      const final = await decide(id, 'PUBLISHED').expect(409);
      expect(final.body.code).toBe('INVALID_STATUS_TRANSITION');
      const audit = await h.auditOf(id);
      expect(audit.map((a) => a.action)).toEqual(['HIDE', 'RESTORE', 'REMOVE']);
      expect(audit[0]).toMatchObject({
        actorId: moderator.id,
        targetType: 'REVIEW',
        before: { status: 'PUBLISHED' },
        after: { status: 'HIDDEN' },
        reason,
      });
    });

    it('accepts one of two equal decisions made at once', async () => {
      const place = await h.addPlace(creator);
      const { id } = await h.addReview(user, place.id);
      const answers = await Promise.all([
        decide(id, 'HIDDEN'),
        decide(id, 'HIDDEN', admin),
      ]);
      expect(answers.map(({ status }) => status).sort()).toEqual([200, 409]);
      expect(await h.auditOf(id)).toHaveLength(1);
    });

    it('needs a reason, a known status and an existing review', async () => {
      const place = await h.addPlace(creator);
      const { id } = await h.addReview(user, place.id, {
        deletedAt: new Date(),
      });
      await decide(id, 'HIDDEN').expect(404);
      await decide(id, 'DELETED').expect(400);
      await patch(`reviews/${id}/status`, { status: 'HIDDEN' }).expect(400);
      await patch(`reviews/${id}/status`, {
        status: 'HIDDEN',
        reason,
        rating: 1,
      }).expect(400);
    });
  });

  describe('reports', () => {
    const list = async (status = 'OPEN') =>
      (
        await h
          .call(
            'get',
            `moderation/reports?status=${status}&limit=50`,
            moderator,
          )
          .expect(200)
      ).body.items as Record<string, unknown>[];

    it('shows what was reported, oldest first', async () => {
      const place = await h.addPlace(creator);
      const review = await h.addReview(creator, place.id, {
        content: 'Mua ngay',
        deletedAt: new Date(),
      });
      const start = ancient().getTime();
      const add = (data: object, offset: number) =>
        h.prisma.report.create({
          data: {
            reporterId: user.id,
            targetType: 'PLACE',
            reason: 'SPAM',
            createdAt: new Date(start + offset),
            ...data,
          },
        });
      const second = await add(
        { targetType: 'REVIEW', reviewId: review.id },
        1,
      );
      const first = await add({ placeId: place.id, description: 'Sai chỗ' }, 0);
      const items = (await list()).filter(({ id }) =>
        [first.id, second.id].includes(id as string),
      );
      expect(items).toEqual([
        expect.objectContaining({
          id: first.id,
          description: 'Sai chỗ',
          review: null,
          handledBy: null,
        }),
        expect.objectContaining({ id: second.id, place: null }),
      ]);
      expect(items[0]).toMatchObject({
        reporter: { id: user.id },
        place: { id: place.id, updatedAt: place.updatedAt.toISOString() },
      });
      expect(items[1]).toMatchObject({
        review: {
          id: review.id,
          content: 'Mua ngay',
          isDeleted: true,
          author: { id: creator.id },
          place: { id: place.id },
        },
      });
      expect(JSON.stringify(items)).not.toContain('@example.com');
    });

    it('moves a report from open to a final decision, with a record', async () => {
      const place = await h.addPlace(creator);
      const { body } = await h
        .call('post', `places/${place.id}/report`, user, { reason: 'SPAM' })
        .expect(201);
      const id = body.id as string;
      const decide = (status: string, text?: string) =>
        patch(`reports/${id}`, { status, reason: text });
      await decide('RESOLVED').expect(400);
      await decide('OPEN', reason).expect(400);
      await decide('UNDER_REVIEW').expect(200);
      await decide('UNDER_REVIEW').expect(409);
      const resolved = await decide('RESOLVED', reason).expect(200);
      expect(resolved.body).toMatchObject({
        status: 'RESOLVED',
        handledBy: { id: moderator.id },
        handledAt: expect.any(String),
      });
      const again = await decide('DISMISSED', reason).expect(409);
      expect(again.body.code).toBe('INVALID_STATUS_TRANSITION');
      expect((await list('RESOLVED')).map((r) => r.id)).toContain(id);
      expect((await h.auditOf(id)).map((a) => [a.action, a.reason])).toEqual([
        ['START_REVIEW', null],
        ['RESOLVE', reason],
      ]);
      await h.call('get', `places/${place.id}`).expect(200);
      await patch(`reports/${randomUUID()}`, {
        status: 'RESOLVED',
        reason,
      }).expect(404);
    });
  });

  describe('edit suggestions', () => {
    const suggest = async (placeId: string, changes: object) =>
      (
        await h
          .call('post', `places/${placeId}/edit-suggestions`, user, { changes })
          .expect(201)
      ).body.id as string;
    const decide = (id: string, status: string, text?: string) =>
      patch(`edit-suggestions/${id}`, { status, reason: text });

    it('lists pending suggestions with the current place', async () => {
      const place = await h.addPlace(creator);
      const id = await suggest(place.id, { name: 'Tên Mới' });
      await h.prisma.placeEditSuggestion.update({
        where: { id },
        data: { createdAt: ancient() },
      });
      const { body } = await h
        .call('get', 'moderation/edit-suggestions?limit=50', moderator)
        .expect(200);
      const item = (body.items as { id: string }[]).find((s) => s.id === id);
      expect(item).toMatchObject({
        status: 'PENDING',
        changes: { name: 'Tên Mới' },
        previousValues: { name: 'Cà Phê Đen' },
        submittedBy: { id: user.id },
        handledBy: null,
        place: { id: place.id, name: 'Cà Phê Đen' },
      });
    });

    it('applies an approved suggestion and records both changes', async () => {
      const place = await h.addPlace(creator);
      const changes = { name: 'Trà Sữa Mới', latitude: 10.5, longitude: 106.5 };
      const id = await suggest(place.id, changes);
      const { body } = await decide(id, 'APPROVED').expect(200);
      expect(body).toMatchObject({
        status: 'APPROVED',
        handledBy: { id: moderator.id },
        place: changes,
      });
      const near = await h.call(
        'get',
        'places?q=tra sua moi&latitude=10.5&longitude=106.5&radius=10',
      );
      expect(near.body.items).toHaveLength(1);
      expect(await h.auditOf(id)).toEqual([
        expect.objectContaining({
          targetType: 'EDIT_SUGGESTION',
          action: 'APPROVE',
        }),
      ]);
      expect(await h.auditOf(place.id)).toEqual([
        expect.objectContaining({
          action: 'EDIT',
          before: {
            name: 'Cà Phê Đen',
            latitude: place.latitude,
            longitude: place.longitude,
          },
          after: changes,
          reason: `Edit suggestion ${id}`,
        }),
      ]);
      await decide(id, 'REJECTED', reason).expect(409);
    });

    it('rejects with a reason and changes nothing', async () => {
      const place = await h.addPlace(creator);
      const id = await suggest(place.id, { name: 'Tên Mới' });
      await decide(id, 'REJECTED').expect(400);
      const { body } = await decide(id, 'REJECTED', reason).expect(200);
      expect(body).toMatchObject({
        decisionReason: reason,
        place: { name: 'Cà Phê Đen' },
      });
      expect(await h.auditOf(place.id)).toEqual([]);
      await suggest(place.id, { name: 'Tên Khác' });
    });

    it('does not overwrite a value that changed since', async () => {
      const place = await h.addPlace(creator);
      const id = await suggest(place.id, { name: 'Tên Mới' });
      await h.prisma.place.update({
        where: { id: place.id },
        data: { name: 'Đã Đổi' },
      });
      const { body } = await decide(id, 'APPROVED').expect(409);
      expect(body.code).toBe('PLACE_CHANGED');
      const stored = await h.prisma.placeEditSuggestion.findUniqueOrThrow({
        where: { id },
      });
      expect(stored.status).toBe('PENDING');
      expect(await h.auditOf(id)).toEqual([]);
    });

    it('accepts one of two decisions made at once', async () => {
      const place = await h.addPlace(creator);
      const id = await suggest(place.id, { name: 'Tên Mới' });
      const answers = await Promise.all([
        decide(id, 'APPROVED'),
        decide(id, 'REJECTED', reason),
      ]);
      expect(answers.map(({ status }) => status).sort()).toEqual([200, 409]);
      expect(await h.auditOf(id)).toHaveLength(1);
    });
  });

  describe('audit log', () => {
    it('is for admins, newest first, and can be filtered', async () => {
      const place = await h.addPlace(creator);
      const { id } = await h.addReview(user, place.id);
      for (const status of ['HIDDEN', 'PUBLISHED']) {
        await patch(`reviews/${id}/status`, { status, reason }).expect(200);
      }
      await h.call('get', 'moderation/actions', moderator).expect(403);
      const path = `moderation/actions?targetType=REVIEW&targetId=${id}&actorId=${moderator.id}&limit=1`;
      const first = await h.call('get', path, admin).expect(200);
      expect(first.body.items).toEqual([
        expect.objectContaining({
          action: 'RESTORE',
          targetId: id,
          actor: expect.objectContaining({ id: moderator.id }),
          before: { status: 'HIDDEN' },
          after: { status: 'PUBLISHED' },
          reason,
        }),
      ]);
      const second = await h
        .call('get', `${path}&cursor=${first.body.nextCursor}`, admin)
        .expect(200);
      expect(second.body.items[0].action).toBe('HIDE');
      expect(second.body.nextCursor).toBeNull();
      await h
        .call('get', 'moderation/actions?targetType=OTHER', admin)
        .expect(400);
    });
  });
});
