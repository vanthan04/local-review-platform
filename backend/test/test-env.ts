export const testEnv = {
  NODE_ENV: 'test',
  DATABASE_URL:
    process.env.TEST_DATABASE_URL ??
    'postgresql://local:local@localhost:5432/local_review_map_test',
  JWT_ACCESS_SECRET: 'test-only-secret-with-enough-characters',
  SMTP_URL: 'smtp://localhost:1',
  MAIL_FROM: 'noreply@example.com',
};
