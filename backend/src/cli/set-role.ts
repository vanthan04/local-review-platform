// Usage: node dist/cli/set-role.js <username or email> <USER|MODERATOR|ADMIN>
import { existsSync } from 'node:fs';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../database/prisma.service.js';
import { UserRole } from '../generated/prisma/client.js';
import { setRole } from '../moderation/set-role.js';

const [login, roleName] = process.argv.slice(2);
const role = Object.values(UserRole).find((value) => value === roleName);
if (!login || !role) {
  console.error(
    `Usage: set-role <username or email> <${Object.values(UserRole).join('|')}>`,
  );
  process.exit(2);
}

if (existsSync('.env')) process.loadEnvFile('.env');
const prisma = new PrismaService(
  new ConfigService({ DATABASE_URL: process.env.DATABASE_URL }),
);
try {
  const { username, before } = await setRole(prisma, login, role);
  console.log(`${username}: ${before} -> ${role}`);
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
} finally {
  await prisma.$disconnect();
}
