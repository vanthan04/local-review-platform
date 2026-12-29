import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { PrismaService } from '../src/database/prisma.service.js';
import type { Prisma, UserRole } from '../src/generated/prisma/client.js';
import { createApp } from './create-app.js';

export interface Session {
  id: string;
  accessToken: string;
}

/** Starts the API with helpers for users and content. */
export async function createHarness() {
  const { app } = await createApp();
  const prisma = app.get(PrismaService);
  const userIds: string[] = [];
  const { id: categoryId } = await prisma.category.findFirstOrThrow({
    where: { slug: 'cafe' },
  });
  const http = () => request(app.getHttpServer());

  return {
    app,
    prisma,
    http,
    categoryId,

    call(
      method: 'get' | 'post' | 'patch' | 'delete',
      path: string,
      session?: Session,
      body?: object,
    ) {
      const agent = http();
      const sent = agent[method](`/api/v1/${path}`);
      if (session) {
        sent.set('Authorization', `Bearer ${session.accessToken}`);
      }
      return sent.send(body);
    },

    async register(role: UserRole = 'USER'): Promise<Session> {
      const username = `h${randomUUID().replaceAll('-', '').slice(0, 20)}`;
      const { body } = await http()
        .post('/api/v1/auth/register')
        .send({
          email: `${username}@example.com`,
          password: 'correct horse 1',
          username,
          displayName: 'Người thử',
        })
        .expect(201);
      const id = body.user.id as string;
      userIds.push(id);
      if (role !== 'USER') {
        await prisma.user.update({ where: { id }, data: { role } });
      }
      return { id, accessToken: body.accessToken as string };
    },

    addPlace: (
      creator: Session,
      data: Partial<Prisma.PlaceUncheckedCreateInput> = {},
    ) =>
      prisma.place.create({
        data: {
          name: 'Cà Phê Đen',
          normalizedName: 'ca phe den',
          address: '1 Đường Ví Dụ, Quận 1',
          latitude: Math.random() * 120 - 60,
          longitude: Math.random() * 300 - 150,
          categoryId,
          createdById: creator.id,
          status: 'PUBLISHED',
          ...data,
        },
      }),

    addReview: (
      author: Session,
      placeId: string,
      data: Partial<Prisma.ReviewUncheckedCreateInput> = {},
    ) =>
      prisma.review.create({
        data: { placeId, userId: author.id, rating: 4, ...data },
      }),

    auditOf: (targetId: string) =>
      prisma.moderationAction.findMany({
        where: { targetId },
        orderBy: { createdAt: 'asc' },
      }),

    /** Deletes what these users made. The audit log stays. */
    async clean() {
      const mine = { in: userIds };
      const place = { createdById: mine };
      await prisma.report.deleteMany({ where: { reporterId: mine } });
      await prisma.favorite.deleteMany({ where: { userId: mine } });
      await prisma.placeEditSuggestion.deleteMany({ where: { place } });
      await prisma.review.deleteMany({ where: { place } });
      await prisma.place.deleteMany({ where: place });
    },
  };
}

export type Harness = Awaited<ReturnType<typeof createHarness>>;
