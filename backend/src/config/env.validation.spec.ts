import { validateEnv } from './env.validation.js';

const valid = {
  DATABASE_URL: 'postgresql://localhost:5432/example',
  JWT_ACCESS_SECRET: 'x'.repeat(32),
  SMTP_URL: 'smtp://localhost:1025',
  MAIL_FROM: 'noreply@example.com',
  S3_REGION: 'us-east-1',
  S3_BUCKET: 'example',
};

describe('validateEnv', () => {
  it('applies defaults and converts numbers', () => {
    expect(validateEnv(valid)).toMatchObject({
      NODE_ENV: 'development',
      PORT: 3000,
      CORS_ORIGINS: '',
    });
    expect(validateEnv({ ...valid, PORT: '4000' }).PORT).toBe(4000);
  });

  it.each([
    [{}],
    [{ ...valid, DATABASE_URL: 'mysql://localhost/example' }],
    [{ ...valid, PORT: '70000' }],
    [{ ...valid, NODE_ENV: 'unknown' }],
    [{ ...valid, JWT_ACCESS_SECRET: 'short' }],
    [{ ...valid, SMTP_URL: 'http://localhost' }],
  ])('rejects invalid configuration %#', (config) => {
    expect(() => validateEnv(config)).toThrow('Invalid environment');
  });

  it('rejects the example secret in production only', () => {
    const example = { ...valid, JWT_ACCESS_SECRET: 'change-me-'.repeat(4) };
    expect(() => validateEnv(example)).not.toThrow();
    expect(() => validateEnv({ ...example, NODE_ENV: 'production' })).toThrow(
      'Invalid environment',
    );
  });

  it('does not include rejected values in the error', () => {
    expect(() =>
      validateEnv({ ...valid, DATABASE_URL: 'mysql://hidden-value' }),
    ).toThrow(
      expect.not.objectContaining({
        message: expect.stringContaining('hidden-value'),
      }),
    );
  });
});
