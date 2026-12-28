import type { PrismaClient, UserRole } from '../generated/prisma/client.js';

/**
 * Changes a role and records it. The command line has no signed-in admin, so
 * the audit row names the changed user as the actor and gives the real source.
 */
export async function setRole(
  prisma: PrismaClient,
  login: string,
  role: UserRole,
): Promise<{ username: string; before: UserRole }> {
  const name = login.trim().toLowerCase();
  return prisma.$transaction(async (tx) => {
    const user = await tx.user.findFirst({
      where: { deletedAt: null, OR: [{ username: name }, { email: name }] },
      select: { id: true, username: true, role: true },
    });
    if (!user) throw new Error('No active user has this username or email.');
    if (user.role !== role) {
      await tx.user.update({ where: { id: user.id }, data: { role } });
      await tx.moderationAction.create({
        data: {
          actorId: user.id,
          targetType: 'USER',
          targetId: user.id,
          action: 'CHANGE_ROLE',
          before: { role: user.role },
          after: { role },
          reason: 'Set from the server command line',
        },
      });
    }
    return { username: user.username, before: user.role };
  });
}
