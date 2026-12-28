import { Injectable } from '@nestjs/common';
import { PrismaService } from '../database/prisma.service.js';
import { MediaService } from '../media/media.service.js';
import {
  CurrentUserDto,
  type CurrentUserRecord,
  currentUserSelect,
} from './dto/current-user.dto.js';
import { UpdateUserDto } from './dto/update-user.dto.js';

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
