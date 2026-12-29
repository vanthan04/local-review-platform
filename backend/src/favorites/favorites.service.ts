import { Injectable, NotFoundException } from '@nestjs/common';
import { type PageQueryDto, pageByCreation, toPage } from '../common/paging.js';
import { PrismaService } from '../database/prisma.service.js';
import { placeCardSelect, PlacesService } from '../places/places.service.js';
import { FavoriteDto, FavoritesDto } from './favorites.dto.js';

@Injectable()
export class FavoritesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly places: PlacesService,
  ) {}

  async list(userId: string, query: PageQueryDto): Promise<FavoritesDto> {
    const { after, ...paging } = pageByCreation(query, 'desc');
    const rows = await this.prisma.favorite.findMany({
      // Archived places come back when they are published again.
      where: {
        userId,
        place: { status: 'PUBLISHED', deletedAt: null },
        ...after,
      },
      ...paging,
      select: { id: true, createdAt: true, place: { select: placeCardSelect } },
    });
    const { page, nextCursor } = toPage(rows, query.limit);
    return {
      items: await Promise.all(
        page.map(async ({ createdAt, place }) => ({
          ...(await this.places.toCard(place)),
          savedAt: createdAt,
        })),
      ),
      nextCursor,
    };
  }

  async get(userId: string, placeId: string): Promise<FavoriteDto> {
    const count = await this.prisma.favorite.count({
      where: { userId, placeId },
    });
    return { saved: count > 0 };
  }

  async add(userId: string, placeId: string): Promise<void> {
    const place = await this.prisma.place.findFirst({
      where: { id: placeId, status: 'PUBLISHED', deletedAt: null },
      select: { id: true },
    });
    if (!place) throw new NotFoundException('The place does not exist.');
    await this.prisma.favorite.createMany({
      data: { userId, placeId },
      skipDuplicates: true,
    });
  }

  async remove(userId: string, placeId: string): Promise<void> {
    await this.prisma.favorite.deleteMany({ where: { userId, placeId } });
  }
}
