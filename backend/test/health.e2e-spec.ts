import type { NestExpressApplication } from '@nestjs/platform-express';
import request from 'supertest';
import { createApp } from './create-app.js';

describe('HTTP foundation (e2e)', () => {
  let app: NestExpressApplication;

  beforeAll(async () => {
    ({ app } = await createApp());
  });

  afterAll(() => app.close());

  it('reports liveness', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/v1/health')
      .expect(200, { status: 'ok' });
    expect(res.headers['x-request-id']).toBeTruthy();
  });

  it('reports readiness with PostGIS', () =>
    request(app.getHttpServer())
      .get('/api/v1/health/ready')
      .expect(200, { status: 'ok' }));

  it('returns the documented error shape', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/v1/missing')
      .expect(404);
    expect(res.body).toEqual({
      statusCode: 404,
      code: 'RESOURCE_NOT_FOUND',
      message: expect.any(String),
      requestId: res.headers['x-request-id'],
    });
  });

  it.each([
    ['malformed JSON', '{"broken"', 400, 'VALIDATION_ERROR'],
    [
      'an oversized body',
      JSON.stringify({ text: 'x'.repeat(200_000) }),
      413,
      'PAYLOAD_TOO_LARGE',
    ],
  ])(
    'returns the documented error shape for %s',
    async (_name, body, status, code) => {
      const res = await request(app.getHttpServer())
        .post('/api/v1/health')
        .set('Content-Type', 'application/json')
        .send(body)
        .expect(status);
      expect(res.body).toEqual({
        statusCode: status,
        code,
        message: expect.any(String),
        requestId: res.headers['x-request-id'],
      });
    },
  );

  it('serves the OpenAPI document', async () => {
    const res = await request(app.getHttpServer())
      .get('/api/docs-json')
      .expect(200);
    expect(res.body.paths).toHaveProperty('/api/v1/health');
  });
});
