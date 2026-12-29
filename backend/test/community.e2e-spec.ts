import { randomUUID } from 'node:crypto';
import { createHarness, type Harness, type Session } from './harness.js';

describe('Favorites, contributions, reports and edit suggestions (e2e)', () => {
  let h: Harness;
  let creator: Session;
  let user: Session;

  beforeAll(async () => {
    h = await createHarness();
    [creator, user] = await Promise.all([h.register(), h.register()]);
  });
  afterEach(() => h.clean());
  afterAll(() => h.app.close());

  const ids = (body: { items: { id: string }[] }) =>
    body.items.map(({ id }) => id);

  /** Reads every page. */
  async function readAll(path: string, session: Session) {
    const found: string[] = [];
    let cursor: string | null = '';
    while (cursor !== null) {
      const response = await h
        .call('get', `${path}?limit=1${cursor && `&cursor=${cursor}`}`, session)
        .expect(200);
      found.push(...ids(response.body));
      cursor = response.body.nextCursor as string | null;
    }
    return found;
  }

  describe('favorites', () => {
    const saved = async (id: string, session = user) =>
      (await h.call('get', `places/${id}/favorite`, session).expect(200)).body;

    it('saves and removes a place, and repeating changes nothing', async () => {
      const { id } = await h.addPlace(creator);
      const path = `places/${id}/favorite`;
      expect(await saved(id)).toEqual({ saved: false });
      await Promise.all(
        [1, 2, 3].map(() => h.call('post', path, user).expect(204)),
      );
      expect(await saved(id)).toEqual({ saved: true });
      expect(await saved(id, creator)).toEqual({ saved: false });
      const { body } = await h.call('get', 'users/me/favorites', user);
      expect(body.items).toEqual([
        expect.objectContaining({
          id,
          name: 'Cà Phê Đen',
          averageRating: 0,
          reviewCount: 0,
          thumbnailUrl: null,
          savedAt: expect.any(String),
        }),
      ]);
      await h.call('delete', path, user).expect(204);
      await h.call('delete', path, user).expect(204);
      expect(await saved(id)).toEqual({ saved: false });
      await h.call('get', `places/${id}`).expect(200);
    });

    it('lists the last saved first, page by page, without archived places', async () => {
      const places = [
        await h.addPlace(creator),
        await h.addPlace(creator),
        await h.addPlace(creator, { status: 'ARCHIVED' }),
        await h.addPlace(creator),
      ];
      for (const [i, { id }] of places.entries()) {
        await h.prisma.favorite.create({
          data: {
            userId: user.id,
            placeId: id,
            createdAt: new Date(Date.UTC(2020, 0, i + 1)),
          },
        });
      }
      expect(await readAll('users/me/favorites', user)).toEqual([
        places[3].id,
        places[1].id,
        places[0].id,
      ]);
    });

    it('needs an account and a published place', async () => {
      const { id } = await h.addPlace(creator, { status: 'PENDING' });
      await h.call('post', `places/${id}/favorite`, user).expect(404);
      await h.call('post', `places/${randomUUID()}/favorite`, user).expect(404);
      await h.call('post', `places/${id}/favorite`).expect(401);
      await h.call('get', 'users/me/favorites').expect(401);
    });
  });

  describe('contributions', () => {
    it('lists own places of every status, newest first', async () => {
      const day = (n: number) => new Date(Date.UTC(2020, 0, n));
      const statuses = ['PENDING', 'REJECTED', 'PUBLISHED'] as const;
      const mine = [];
      for (const [i, status] of statuses.entries()) {
        mine.push(await h.addPlace(user, { status, createdAt: day(i + 1) }));
      }
      await h.addPlace(creator);
      expect(await readAll('users/me/places', user)).toEqual(
        mine.map(({ id }) => id).reverse(),
      );
      const { body } = await h.call('get', 'users/me/places', user);
      expect(body.items[1]).toMatchObject({
        status: 'REJECTED',
        createdAt: day(2).toISOString(),
        thumbnailUrl: null,
      });
      await h.call('get', 'users/me/places').expect(401);
    });

    it('lists own reviews with their place, except deleted ones', async () => {
      const [first, second, third] = [
        await h.addPlace(creator),
        await h.addPlace(creator),
        await h.addPlace(creator),
      ];
      const createdAt = new Date(Date.UTC(2020, 0, 1));
      const old = await h.addReview(user, first.id, {
        status: 'HIDDEN',
        createdAt,
      });
      const recent = await h.addReview(user, second.id);
      await h.addReview(user, third.id, { deletedAt: new Date() });
      await h.addReview(creator, first.id);
      expect(await readAll('users/me/reviews', user)).toEqual([
        recent.id,
        old.id,
      ]);
      const { body } = await h.call('get', 'users/me/reviews', user);
      expect(body.items[1]).toMatchObject({
        status: 'HIDDEN',
        place: { id: first.id, name: 'Cà Phê Đen' },
      });
    });
  });

  describe('reports', () => {
    const report = (path: string, body: object, session = user) =>
      h.call('post', `${path}/report`, session, body);

    it('accepts one open report per user and target', async () => {
      const place = await h.addPlace(creator);
      const review = await h.addReview(creator, place.id);
      for (const path of [`places/${place.id}`, `reviews/${review.id}`]) {
        const answers = await Promise.all(
          [1, 2].map(() => report(path, { reason: 'SPAM', description: '' })),
        );
        expect(answers.map(({ status }) => status).sort()).toEqual([201, 409]);
        const refused = answers.find(({ status }) => status === 409);
        expect(refused?.body.code).toBe('REPORT_ALREADY_EXISTS');
      }
      await report(`places/${place.id}`, { reason: 'SPAM' }, creator).expect(
        201,
      );
      await h.prisma.report.updateMany({
        where: { placeId: place.id, reporterId: user.id },
        data: { status: 'DISMISSED' },
      });
      await report(`places/${place.id}`, { reason: 'DUPLICATE' }).expect(201);
    });

    it.each([
      {},
      { reason: 'UNKNOWN' },
      { reason: 'OTHER' },
      { reason: 'OTHER', description: ' abc ' },
      { reason: 'SPAM', description: 'x'.repeat(501) },
      { reason: 'SPAM', status: 'RESOLVED' },
    ])('rejects %j', async (body) => {
      const { id } = await h.addPlace(creator);
      await report(`places/${id}`, body).expect(400);
    });

    it('is only for visible content of others', async () => {
      const place = await h.addPlace(creator);
      const own = await h.addReview(user, place.id);
      const hidden = await h.addReview(creator, place.id, { status: 'HIDDEN' });
      const pending = await h.addPlace(creator, { status: 'PENDING' });
      const body = { reason: 'SPAM' };
      await report(`reviews/${own.id}`, body).expect(403);
      await report(`reviews/${hidden.id}`, body).expect(404);
      await report(`places/${pending.id}`, body).expect(404);
      await h
        .call('post', `places/${place.id}/report`, undefined, body)
        .expect(401);
    });
  });

  describe('edit suggestions', () => {
    const suggest = (placeId: string, body: object, session = user) =>
      h.call('post', `places/${placeId}/edit-suggestions`, session, body);

    it('stores only what differs, and leaves the place alone', async () => {
      const place = await h.addPlace(creator);
      const { body } = await suggest(place.id, {
        changes: { name: ' Cà Phê Trắng ', address: place.address },
        note: 'Bảng hiệu mới',
      }).expect(201);
      expect(body).toEqual({
        id: expect.any(String),
        status: 'PENDING',
        changes: { name: 'Cà Phê Trắng' },
      });
      const stored = await h.prisma.placeEditSuggestion.findUniqueOrThrow({
        where: { id: body.id as string },
      });
      expect(stored).toMatchObject({
        proposedChanges: { name: 'Cà Phê Trắng' },
        previousValues: { name: 'Cà Phê Đen' },
        note: 'Bảng hiệu mới',
        submittedById: user.id,
      });
      const after = await h.call('get', `places/${place.id}`).expect(200);
      expect(after.body.name).toBe('Cà Phê Đen');

      const again = await suggest(place.id, {
        changes: { address: '2 Đường Ví Dụ' },
      }).expect(409);
      expect(again.body.code).toBe('EDIT_SUGGESTION_PENDING');
      await suggest(
        place.id,
        { changes: { latitude: 1, longitude: 2 } },
        creator,
      ).expect(201);
    });

    it.each([
      [400, {}],
      [400, { changes: { name: null } }],
      [400, { changes: { name: 'x' } }],
      [400, { changes: { latitude: 91, longitude: 0 } }],
      [400, { changes: { description: 'Mới' } }],
      [422, { changes: { latitude: 1 } }],
      [422, { changes: {} }],
      [422, { changes: { name: 'Cà Phê Đen' } }],
    ])('answers %i to %j', async (status, body) => {
      const { id } = await h.addPlace(creator);
      await suggest(id, body).expect(status);
    });

    it('needs an account and a published place', async () => {
      const { id } = await h.addPlace(creator, { status: 'ARCHIVED' });
      const body = { changes: { name: 'Tên Mới' } };
      await suggest(id, body).expect(404);
      await h
        .call('post', `places/${id}/edit-suggestions`, undefined, body)
        .expect(401);
    });
  });
});
