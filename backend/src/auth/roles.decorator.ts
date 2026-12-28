import { SetMetadata } from '@nestjs/common';
import type { UserRole } from '../generated/prisma/client.js';

export const ROLES = 'roles';

/** Limits a route to these roles. Others get 403. */
export const Roles = (...roles: UserRole[]) => SetMetadata(ROLES, roles);
