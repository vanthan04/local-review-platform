import { randomBytes } from 'node:crypto';
import { Injectable, UnprocessableEntityException } from '@nestjs/common';
import { verifyPassword } from '../auth/password.js';
import { PrismaService } from '../database/prisma.service.js';
import { MediaService } from '../media/media.service.js';
import {
  CurrentUserDto,
  type CurrentUserRecord,
  currentUserSelect,
} from './dto/current-user.dto.js';
import { UpdateUserDto } from './dto/update-user.dto.js';

/** Shown as the author of what a deleted account leaves behind. */
export const DELETED_USER_NAME = 'Người dùng đã xóa';

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly media: MediaService,
  ) {}

  async toDto({ avatar, ...user }: CurrentUserRecord): Promise<CurrentUserDto> {
    return {
      ...user,
      avatarUrl: avatar && (await this.media.urlFor(avatar.storageKey)),
    };
  }

  async get(id: string): Promise<CurrentUserDto> {
    return this.toDto(
      await this.prisma.user.findUniqueOrThrow({
        where: { id },
        select: currentUserSelect,
      }),
    );
  }

  /** Removes the personal data but keeps the row, which contributions need. */
  async delete(id: string, password: string): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${id}::uuid FOR UPDATE`;
      const { passwordHash, avatarMediaId } = await tx.user.findUniqueOrThrow({
        where: { id },
        select: { passwordHash: true, avatarMediaId: true },
      });
      if (!passwordHash || !(await verifyPassword(passwordHash, password))) {
        throw new UnprocessableEntityException({
          code: 'PASSWORD_INCORRECT',
          message: 'The password is incorrect.',
        });
      }
      await tx.user.update({
        where: { id },
        data: {
          email: null,
          passwordHash: null,
          username: `deleted_${randomBytes(8).toString('hex')}`,
          displayName: DELETED_USER_NAME,
          bio: null,
          avatarMediaId: null,
          role: 'USER',
          deletedAt: new Date(),
        },
      });
      if (avatarMediaId) await this.media.release(tx, avatarMediaId);
      // The hourly cleanup deletes the files.
      await tx.media.updateMany({
        where: { ownerId: id, status: { not: 'ATTACHED' } },
        data: { expiresAt: new Date() },
      });
      const where = { userId: id };
      await tx.favorite.deleteMany({ where });
      await tx.refreshSession.deleteMany({ where });
      await tx.passwordResetToken.deleteMany({ where });
      await tx.oAuthAccount.deleteMany({ where });
    });
  }

  async update(id: string, dto: UpdateUserDto): Promise<CurrentUserDto> {
    const user = await this.prisma.$transaction(async (tx) => {
      if (dto.avatarMediaId !== undefined) {
        // Locks the row, so two avatar changes cannot release the same file.
        await tx.$queryRaw`SELECT id FROM users WHERE id = ${id}::uuid FOR UPDATE`;
        const { avatarMediaId: previous } = await tx.user.findUniqueOrThrow({
          where: { id },
          select: { avatarMediaId: true },
        });
        if (dto.avatarMediaId !== previous) {
          if (dto.avatarMediaId) {
            await this.media.attach(tx, id, 'AVATAR', [dto.avatarMediaId]);
          }
          await tx.user.update({
            where: { id },
            data: { avatarMediaId: dto.avatarMediaId },
          });
          if (previous) await this.media.release(tx, previous);
        }
      }
      return tx.user.update({
        where: { id },
        data: {
          displayName: dto.displayName,
          bio: dto.bio === '' ? null : dto.bio,
        },
        select: currentUserSelect,
      });
    });
    return this.toDto(user);
  }
}
