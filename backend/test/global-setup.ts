import { execFileSync } from 'node:child_process';
import { testEnv } from './test-env.js';

/** Creates and migrates the test database, which is separate from development data. */
export default function setup(): void {
  const { DATABASE_URL } = testEnv;
  if (!new URL(DATABASE_URL).pathname.endsWith('_test')) {
    throw new Error('TEST_DATABASE_URL must name a database ending in _test');
  }
  execFileSync(
    process.execPath,
    ['node_modules/prisma/build/index.js', 'migrate', 'deploy'],
    { env: { ...process.env, DATABASE_URL }, stdio: 'pipe' },
  );
}
