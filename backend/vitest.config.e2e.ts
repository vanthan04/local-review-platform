import { defineConfig } from 'vitest/config';
import { testEnv } from './test/test-env.js';

export default defineConfig({
  resolve: { tsconfigPaths: true },
  test: {
    globals: true,
    globalSetup: ['./test/global-setup.ts'],
    setupFiles: ['reflect-metadata'],
    env: testEnv,
    root: './',
    include: ['**/*.e2e-spec.ts'],
  },
});
