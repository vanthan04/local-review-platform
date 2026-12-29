import { randomUUID } from 'node:crypto';
import { createHarness, type Harness } from './harness.js';

/** The core flow of docs/20-release-checklist.md, only through the API. */
describe('Core journey (e2e)', () => {
  let h: Harness;

  beforeAll(async () => {
    h = await createHarness();
  });

  afterAll(async () => {
    await h.clean();
    await h.app.close();
  });

  it('goes from a submitted place to a moderated review', async () => {
    const [creator, visitor, moderator] = await Promise.all([
      h.register(),
      h.register(),
      h.register('MODERATOR'),
    ]);
    const latitude = Math.random() * 120 - 60;
    const longitude = Math.random() * 300 - 150;
    const name = `Quán ${randomUUID().slice(0, 8)}`;
    const search = `places?latitude=${latitude}&longitude=${longitude}&radius=100`;
    const area = `places/map?south=${latitude - 0.01}&north=${latitude + 0.01}&west=${longitude - 0.01}&east=${longitude + 0.01}`;
    const idsIn = async (path: string) => {
      const { body } = await h.call('get', path).expect(200);
      return (body.items as { id: string }[]).map(({ id }) => id);
    };

    const { body: place } = await h
      .call('post', 'places', creator, {
        name,
        categoryId: h.categoryId,
        address: '1 Đường Ví Dụ',
        latitude,
        longitude,
      })
      .expect(201);
    expect(await idsIn(search)).toEqual([]);
    expect(await idsIn(area)).toEqual([]);

    const { body: pending } = await h
      .call('get', `places/${place.id}`, moderator)
      .expect(200);
    expect(pending.status).toBe('PENDING');
    const { updatedAt } = await h.prisma.place.findUniqueOrThrow({
      where: { id: place.id as string },
    });
    await h
      .call('patch', `moderation/places/${place.id}/status`, moderator, {
        status: 'PUBLISHED',
        updatedAt,
      })
      .expect(200);
    expect(await idsIn(search)).toEqual([place.id]);
    expect(await idsIn(area)).toEqual([place.id]);

    const { body: review } = await h
      .call('post', `places/${place.id}/reviews`, visitor, {
        rating: 5,
        content: 'Ngon',
      })
      .expect(201);
    await h.call('post', `places/${place.id}/favorite`, visitor).expect(204);
    const rating = async () => {
      const { body } = await h.call('get', `places/${place.id}`).expect(200);
      return [body.averageRating, body.reviewCount] as unknown[];
    };
    expect(await rating()).toEqual([5, 1]);
    const { body: saved } = await h
      .call('get', 'users/me/favorites', visitor)
      .expect(200);
    expect(saved.items).toMatchObject([{ id: place.id }]);

    const { body: report } = await h
      .call('post', `reviews/${review.id}/report`, creator, { reason: 'SPAM' })
      .expect(201);
    await h
      .call('patch', `moderation/reviews/${review.id}/status`, moderator, {
        status: 'HIDDEN',
        reason: 'Quảng cáo',
      })
      .expect(200);
    await h
      .call('patch', `moderation/reports/${report.id}`, moderator, {
        status: 'RESOLVED',
        reason: 'Đã ẩn',
      })
      .expect(200);
    expect(await rating()).toEqual([0, 0]);
    expect(await idsIn(`places/${place.id}/reviews`)).toEqual([]);

    const { body: activity } = await h
      .call('get', 'users/me/activity', visitor)
      .expect(200);
    expect(activity.items).toMatchObject([
      { type: 'REVIEW_HIDE', placeId: place.id },
    ]);
  });
});
