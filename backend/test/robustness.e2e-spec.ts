import { randomUUID } from 'node:crypto';
import { encodeCursor } from '../src/common/cursor.js';
import { createHarness, type Harness, type Session } from './harness.js';

/** Values that clients should never send. */
const BAD_VALUES: unknown[] = [
  null,
  '',
  '   ',
  'zero\u0000byte',
  'half \ud800 character',
  'x'.repeat(5000),
  '2026-W01-1',
  -1,
  1e308,
  true,
  {},
  [],
  [null],
  ['zero\u0000byte'],
];

const BAD_CURSORS = [
  'x',
  '\u0000',
  ...[
    null,
    {},
    [],
    [null, null],
    [1e308, randomUUID()],
    [-1e308, randomUUID()],
    ...[
      '0000-01-01',
      '2026-W01-1',
      '2026-001',
      '20260101',
      '9999-12-31T23:59:60Z',
    ].map((date) => [date, randomUUID()]),
  ].map((values) => encodeCursor(values as string[])),
];

type Case = [
  method: 'get' | 'post' | 'patch' | 'delete',
  path: string,
  valid: Record<string, unknown>,
];

describe('Unusual input (e2e)', () => {
  let h: Harness;
  let user: Session;
  let moderator: Session;
  let failures: string[];

  beforeAll(async () => {
    h = await createHarness();
    [user, moderator] = await Promise.all([h.register(), h.register('ADMIN')]);
  });

  beforeEach(() => {
    failures = [];
  });

  afterAll(async () => {
    await h.clean();
    await h.app.close();
  });

  async function check(
    method: Case[0],
    path: string,
    body: object | undefined,
    note: string,
  ) {
    const { status } = await h.call(
      method,
      path,
      path.startsWith('moderation') ? moderator : user,
      body,
    );
    if (status >= 500) failures.push(`${method} ${path} ${note}: ${status}`);
  }

  it('is refused in every body field, but never breaks the API', async () => {
    const place = await h.addPlace(moderator);
    const own = await h.addPlace(user, { status: 'PENDING' });
    const review = await h.addReview(user, place.id);
    const other = await h.addReview(moderator, own.id);
    const updatedAt = place.updatedAt.toISOString();
    const source = {
      installId: randomUUID(),
      platform: 'ios',
      appVersion: '1.0.0',
    };
    const fields = {
      name: 'Quán Lạ',
      categoryId: h.categoryId,
      description: 'Mô tả',
      address: '1 Đường Ví Dụ',
      latitude: 1.5,
      longitude: 2.5,
    };
    const cases: Case[] = [
      [
        'post',
        'auth/register',
        {
          email: 'a@example.com',
          password: 'long enough 1',
          username: 'abcdef',
          displayName: 'An',
        },
      ],
      ['post', 'auth/login', { email: 'a@example.com', password: 'x' }],
      ['post', 'auth/refresh', { refreshToken: 'x' }],
      ['post', 'auth/logout', { refreshToken: 'x' }],
      ['post', 'auth/forgot-password', { email: 'a@example.com' }],
      [
        'post',
        'auth/reset-password',
        { token: 'x', newPassword: 'long enough' },
      ],
      [
        'patch',
        'users/me',
        { displayName: 'An', bio: 'x', avatarMediaId: null },
      ],
      ['delete', 'users/me', { password: 'wrong' }],
      [
        'post',
        'media/presigned-url',
        {
          fileName: 'a.jpg',
          contentType: 'image/jpeg',
          fileSize: 10,
          purpose: 'AVATAR',
        },
      ],
      ['post', 'media/confirm', { mediaId: randomUUID() }],
      [
        'post',
        'places',
        {
          ...fields,
          mediaIds: [],
          duplicateAcknowledgement: {
            candidateIds: [randomUUID()],
            reason: 'Khác tầng',
          },
          clientRequestId: randomUUID(),
        },
      ],
      ['patch', `places/${own.id}`, fields],
      [
        'post',
        `places/${place.id}/reviews`,
        { rating: 5, content: 'x', mediaIds: [] },
      ],
      [
        'patch',
        `reviews/${review.id}`,
        { rating: 5, content: 'x', mediaIds: [] },
      ],
      [
        'post',
        `places/${place.id}/report`,
        { reason: 'OTHER', description: 'Mô tả' },
      ],
      [
        'post',
        `reviews/${other.id}/report`,
        { reason: 'OTHER', description: 'Mô tả' },
      ],
      [
        'post',
        `places/${place.id}/edit-suggestions`,
        { changes: { name: 'Tên Mới' }, note: 'Ghi chú' },
      ],
      [
        'patch',
        `moderation/places/${place.id}/status`,
        { status: 'ARCHIVED', reason: 'Lý do', updatedAt },
      ],
      [
        'patch',
        `moderation/places/${place.id}`,
        { ...fields, reason: 'Lý do', updatedAt },
      ],
      [
        'patch',
        `moderation/reviews/${review.id}/status`,
        { status: 'PUBLISHED', reason: 'Lý do' },
      ],
      [
        'patch',
        `moderation/reports/${randomUUID()}`,
        { status: 'RESOLVED', reason: 'Lý do' },
      ],
      [
        'patch',
        `moderation/edit-suggestions/${randomUUID()}`,
        { status: 'REJECTED', reason: 'Lý do' },
      ],
      [
        'post',
        'telemetry/events',
        {
          ...source,
          events: [{ id: randomUUID(), name: 'app_opened', properties: {} }],
        },
      ],
      [
        'post',
        'telemetry/errors',
        { ...source, id: randomUUID(), type: 'StateError', stack: '#0' },
      ],
    ];
    for (const [method, path, valid] of cases) {
      for (const field of Object.keys(valid)) {
        await Promise.all(
          BAD_VALUES.map((value) =>
            check(
              method,
              path,
              {
                ...valid,
                // Otherwise the API returns the place of an earlier request.
                ...('clientRequestId' in valid && {
                  clientRequestId: randomUUID(),
                }),
                [field]: value,
              },
              `${field}=${JSON.stringify(value)?.slice(0, 30)}`,
            ),
          ),
        );
      }
    }
    for (const key of ['name', 'address', 'latitude', 'longitude']) {
      for (const value of BAD_VALUES) {
        await check(
          'post',
          `places/${place.id}/edit-suggestions`,
          { changes: { [key]: value } },
          `changes.${key}=${JSON.stringify(value)?.slice(0, 30)}`,
        );
      }
    }
    expect(failures).toEqual([]);
  }, 60_000);

  it('is refused in queries, cursors and paths', async () => {
    const place = await h.addPlace(moderator);
    const position = 'latitude=1&longitude=2';
    const queries: [path: string, keys: string[]][] = [
      [
        `places?${position}`,
        ['q', 'categoryId', 'minRating', 'radius', 'limit'],
      ],
      ['places/map?north=1&south=0&east=1&west=0', ['q', 'minRating', 'limit']],
      [`places/${place.id}/reviews?`, ['sort', 'limit']],
      ['moderation/places?', ['status', 'limit']],
      ['moderation/actions?', ['targetType', 'targetId', 'actorId']],
    ];
    const values = [
      '',
      '%00',
      '%ED%A0%80',
      '%FF',
      'NaN',
      '1e999',
      '-1',
      '%25_',
    ];
    for (const [path, keys] of queries) {
      for (const key of keys) {
        for (const value of values) {
          await check('get', `${path}&${key}=${value}`, undefined, '');
          await check('get', `${path}&${key}[]=${value}`, undefined, '');
          await check('get', `${path}&${key}[a]=${value}`, undefined, '');
        }
      }
    }
    for (const path of [
      `places?${position}`,
      `places?${position}&sort=newest`,
      `places/${place.id}/reviews?sort=newest`,
      `places/${place.id}/reviews?sort=highest`,
      'users/me/favorites?',
      'users/me/places?',
      'users/me/reviews?',
      'users/me/activity?',
      'moderation/places?',
      'moderation/reports?',
      'moderation/edit-suggestions?',
      'moderation/actions?',
    ]) {
      for (const cursor of BAD_CURSORS) {
        await check(
          'get',
          `${path}&cursor=${encodeURIComponent(cursor)}`,
          undefined,
          Buffer.from(cursor, 'base64url').toString(),
        );
      }
    }
    for (const id of ['x', '%00', '%ED%A0%80', '%', '..%2f..']) {
      await check('get', `places/${id}`, undefined, '');
      await check('get', `places/${id}/reviews`, undefined, '');
    }
    expect(failures).toEqual([]);
  }, 60_000);
});
