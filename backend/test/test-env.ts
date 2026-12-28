export const testEnv = {
  NODE_ENV: 'test',
  DATABASE_URL:
    process.env.TEST_DATABASE_URL ??
    'postgresql://local:local@localhost:5432/local_review_map_test',
  JWT_ACCESS_SECRET: 'test-only-secret-with-enough-characters',
  SMTP_URL: 'smtp://localhost:1',
  MAIL_FROM: 'noreply@example.com',
  S3_ENDPOINT: process.env.TEST_S3_ENDPOINT ?? 'http://localhost:8333',
  S3_REGION: 'us-east-1',
  S3_BUCKET: 'local-review-map-test',
  S3_ACCESS_KEY_ID: 'local',
  S3_SECRET_ACCESS_KEY: 'local-secret',
};
