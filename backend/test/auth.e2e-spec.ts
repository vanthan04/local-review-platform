import { randomUUID } from 'node:crypto';
import { JwtService } from '@nestjs/jwt';
import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import { SessionCleanupService } from '../src/auth/session-cleanup.service.js';
import { hashOpaqueToken } from '../src/auth/token.service.js';
import { PrismaService } from '../src/database/prisma.service.js';
import { createApp, type FakeMail } from './create-app.js';

const PASSWORD = 'correct horse 1';

function newAccount() {
  const username = `u${randomUUID().replaceAll('-', '').slice(0, 20)}`;
  return {
    email: `${username}@example.com`,
    password: PASSWORD,
    username,
    displayName: 'Người thử',
  };
}

describe('Authentication (e2e)', () => {
  let app: NestExpressApplication;
  let mail: FakeMail;
  let prisma: PrismaService;

  beforeAll(async () => {
    ({ app, mail } = await createApp());
    prisma = app.get(PrismaService);
  });
  afterAll(() => app.close());

  const post = (path: string, body: object) =>
    request(app.getHttpServer()).post(`/api/v1/auth/${path}`).send(body);
  const me = (accessToken: string) =>
    request(app.getHttpServer())
      .get('/api/v1/users/me')
      .set('Authorization', `Bearer ${accessToken}`);

  async function register() {
    const account = newAccount();
    const { body } = await post('register', account).expect(201);
    return { account, ...body } as {
      account: ReturnType<typeof newAccount>;
      accessToken: string;
      refreshToken: string;
      user: { id: string };
    };
  }

  async function resetTokenFor(email: string) {
    await post('forgot-password', { email }).expect(202);
    return vi.waitFor(() => {
      const message = mail.sent.findLast(({ to }) => to === email);
      if (!message) throw new Error('No email yet');
      return message.token;
    });
  }

  describe('register', () => {
    it('creates an account and a session without exposing the password', async () => {
      const account = newAccount();
      const { body } = await post('register', {
        ...account,
        email: ` ${account.email.toUpperCase()} `,
      }).expect(201);
      expect(body.user).toEqual({
        id: expect.any(String),
        email: account.email,
        username: account.username,
        displayName: account.displayName,
        bio: null,
        avatarUrl: null,
        role: 'USER',
        createdAt: expect.any(String),
      });
      await me(body.accessToken).expect(200);

      const stored = await prisma.user.findUniqueOrThrow({
        where: { id: body.user.id },
        include: { refreshSessions: true },
      });
      expect(stored.passwordHash).toMatch(/^\$argon2id\$/);
      expect(stored.refreshSessions[0].tokenHash).not.toBe(body.refreshToken);
    });

    it('rejects a duplicate email or username', async () => {
      const { account } = await register();
      const other = newAccount();
      const email = await post('register', {
        ...other,
        email: account.email,
      }).expect(409);
      expect(email.body.code).toBe('EMAIL_ALREADY_USED');
      const username = await post('register', {
        ...other,
        username: account.username,
      }).expect(409);
      expect(username.body.code).toBe('USERNAME_ALREADY_USED');
    });

    it.each([
      ['email', 'not-an-email'],
      ['password', 'short'],
      ['username', 'có dấu'],
      ['displayName', '   '],
      ['role', 'ADMIN'],
    ])('rejects invalid %s', async (field, value) => {
      const { body } = await post('register', {
        ...newAccount(),
        [field]: value,
      }).expect(400);
      expect(body.details[0].field).toBe(field);
    });
  });

  describe('login', () => {
    it('accepts the right password', async () => {
      const { account } = await register();
      const { body } = await post('login', {
        email: account.email,
        password: PASSWORD,
      }).expect(200);
      expect(body.user.username).toBe(account.username);
      expect(JSON.stringify(body)).not.toContain('passwordHash');
    });

    it('answers the same for a wrong password and an unknown email', async () => {
      const { account } = await register();
      const wrong = await post('login', {
        email: account.email,
        password: 'wrong password',
      }).expect(401);
      const unknown = await post('login', {
        email: newAccount().email,
        password: PASSWORD,
      }).expect(401);
      expect(wrong.body.code).toBe('INVALID_CREDENTIALS');
      expect(unknown.body).toEqual({
        ...wrong.body,
        requestId: expect.any(String),
      });
    });
  });

  describe('refresh and logout', () => {
    it('rotates the token, and reuse revokes the family', async () => {
      const first = await register();
      const { body: second } = await post('refresh', {
        refreshToken: first.refreshToken,
      }).expect(200);
      expect(second.refreshToken).not.toBe(first.refreshToken);
      await me(second.accessToken).expect(200);

      const replay = await post('refresh', {
        refreshToken: first.refreshToken,
      }).expect(401);
      expect(replay.body.code).toBe('REFRESH_TOKEN_INVALID');
      await post('refresh', { refreshToken: second.refreshToken }).expect(401);
    });

    it('lets only one of several concurrent refreshes succeed', async () => {
      const { refreshToken } = await register();
      const results = await Promise.all(
        Array.from({ length: 4 }, () => post('refresh', { refreshToken })),
      );
      expect(results.filter(({ status }) => status === 200)).toHaveLength(1);
    });

    it('keeps other logins when one family is revoked', async () => {
      const { account, refreshToken } = await register();
      const { body: other } = await post('login', {
        email: account.email,
        password: PASSWORD,
      });
      await post('logout', { refreshToken }).expect(204);
      await post('refresh', { refreshToken }).expect(401);
      await post('refresh', { refreshToken: other.refreshToken }).expect(200);
    });

    it('rejects an expired refresh token', async () => {
      const { refreshToken } = await register();
      await prisma.refreshSession.update({
        where: { tokenHash: hashOpaqueToken(refreshToken) },
        data: { expiresAt: new Date(0) },
      });
      await post('refresh', { refreshToken }).expect(401);
    });

    it('ignores an unknown token on logout', () =>
      post('logout', { refreshToken: 'unknown' }).expect(204));
  });

  describe('password reset', () => {
    it('changes the password once and ends every session', async () => {
      const { account, refreshToken } = await register();
      const token = await resetTokenFor(account.email);
      const newPassword = 'another horse 2';
      await post('reset-password', { token, newPassword }).expect(204);

      await post('refresh', { refreshToken }).expect(401);
      const login = { email: account.email };
      await post('login', { ...login, password: PASSWORD }).expect(401);
      await post('login', { ...login, password: newPassword }).expect(200);

      const again = await post('reset-password', { token, newPassword }).expect(
        422,
      );
      expect(again.body.code).toBe('RESET_TOKEN_INVALID');
    });

    it('rejects an expired code', async () => {
      const { account } = await register();
      const token = await resetTokenFor(account.email);
      await prisma.passwordResetToken.update({
        where: { tokenHash: hashOpaqueToken(token) },
        data: { expiresAt: new Date(0) },
      });
      await post('reset-password', { token, newPassword: PASSWORD }).expect(
        422,
      );
    });

    it('answers the same whether or not the account exists', async () => {
      const { account } = await register();
      const known = await post('forgot-password', { email: account.email });
      const unknown = await post('forgot-password', {
        email: newAccount().email,
      });
      expect([unknown.status, unknown.body]).toEqual([
        known.status,
        known.body,
      ]);
    });
  });

  describe('requests at the same moment', () => {
    const activeSessions = (email: string) =>
      prisma.refreshSession.count({
        where: { user: { email }, revokedAt: null },
      });

    it('leave no session after a logout or a password reset', async () => {
      const users = await Promise.all(Array.from({ length: 8 }, register));
      await Promise.all(
        users.map(async ({ account, refreshToken }, index) => {
          if (index % 2 === 0) {
            await Promise.all([
              post('refresh', { refreshToken }),
              post('logout', { refreshToken }).expect(204),
            ]);
            return;
          }
          const token = randomUUID();
          await prisma.passwordResetToken.create({
            data: {
              tokenHash: hashOpaqueToken(token),
              expiresAt: new Date(Date.now() + 60_000),
              user: { connect: { email: account.email } },
            },
          });
          await Promise.all([
            post('reset-password', { token, newPassword: 'another one 2' }),
            post('refresh', { refreshToken }),
            post('login', { email: account.email, password: PASSWORD }),
          ]);
        }),
      );
      for (const { account } of users) {
        expect(await activeSessions(account.email)).toBe(0);
      }
    });

    it('do not sign in with a password that was just replaced', async () => {
      const { account } = await register();
      const { email } = account;
      const answer = await prisma.$transaction(async (tx) => {
        await tx.user.update({ where: { email }, data: { passwordHash: 'x' } });
        const login = post('login', { email, password: PASSWORD }).then(
          (r) => r.status,
        );
        await new Promise((resolve) => setTimeout(resolve, 500));
        return { login };
      });
      expect(await answer.login).toBe(401);
    });
  });

  it('deletes expired sessions but keeps revoked ones', async () => {
    const { account, refreshToken } = await register();
    await post('refresh', { refreshToken }).expect(200);
    const where = { user: { email: account.email } };
    await prisma.refreshSession.updateMany({
      where: { ...where, revokedAt: null },
      data: { expiresAt: new Date(0) },
    });
    await app.get(SessionCleanupService).run();
    const left = await prisma.refreshSession.findMany({ where });
    expect(left).toHaveLength(1);
    expect(left[0].revokedAt).not.toBeNull();
  });

  describe('access tokens', () => {
    it('are required', async () => {
      const { body } = await request(app.getHttpServer())
        .get('/api/v1/users/me')
        .expect(401);
      expect(body.code).toBe('UNAUTHENTICATED');
    });

    it('are rejected when expired, forged or unsigned', async () => {
      const { user } = await register();
      const jwt = app.get(JwtService, { strict: false });
      const expired = await me(
        jwt.sign({ sub: user.id }, { expiresIn: -1 }),
      ).expect(401);
      expect(expired.body.code).toBe('TOKEN_EXPIRED');
      await me(
        new JwtService({ secret: 'another secret' }).sign({ sub: user.id }),
      ).expect(401);
      const encode = (value: object) =>
        Buffer.from(JSON.stringify(value)).toString('base64url');
      await me(
        `${encode({ alg: 'none' })}.${encode({ sub: user.id })}.`,
      ).expect(401);
    });

    it('stop working when the account is deleted', async () => {
      const { user, accessToken, refreshToken } = await register();
      await prisma.user.update({
        where: { id: user.id },
        data: { deletedAt: new Date() },
      });
      await me(accessToken).expect(401);
      await post('refresh', { refreshToken }).expect(401);
    });
  });

  describe('profile', () => {
    const patch = (accessToken: string, body: object) =>
      request(app.getHttpServer())
        .patch('/api/v1/users/me')
        .set('Authorization', `Bearer ${accessToken}`)
        .send(body);

    it('updates only the fields that are sent', async () => {
      const { accessToken } = await register();
      const first = await patch(accessToken, { bio: ' Cà phê ' }).expect(200);
      expect(first.body).toMatchObject({
        bio: 'Cà phê',
        displayName: 'Người thử',
      });
      const second = await patch(accessToken, { displayName: 'Tên mới' });
      expect(second.body).toMatchObject({
        bio: 'Cà phê',
        displayName: 'Tên mới',
      });
      const third = await patch(accessToken, { bio: null }).expect(200);
      expect(third.body.bio).toBeNull();
    });

    it.each([
      { displayName: '' },
      { displayName: null },
      { bio: 'x'.repeat(301) },
      { role: 'ADMIN' },
      { email: 'other@example.com' },
    ])('rejects %j', async (body) => {
      const { accessToken } = await register();
      await patch(accessToken, body).expect(400);
    });
  });
});

describe('Rate limits (e2e)', () => {
  it('limits repeated login attempts', async () => {
    const { app } = await createApp({ rateLimits: true });
    const attempt = () =>
      request(app.getHttpServer())
        .post('/api/v1/auth/login')
        .send({ email: newAccount().email, password: PASSWORD });
    for (let i = 0; i < 10; i++) await attempt().expect(401);
    const { body } = await attempt().expect(429);
    expect(body.code).toBe('RATE_LIMITED');
    await request(app.getHttpServer()).get('/api/v1/health').expect(200);
    await app.close();
  });
});
