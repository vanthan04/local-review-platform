import { Injectable } from '@nestjs/common';
import { type PageQueryDto, pageByCreation, toPage } from '../common/paging.js';
import { PrismaService } from '../database/prisma.service.js';
import type { PlaceStatus } from '../generated/prisma/client.js';
import { placeCardSelect, PlacesService } from '../places/places.service.js';
import { reviewSelect, ReviewsService } from '../reviews/reviews.service.js';
import {
  ContributionStatsDto,
  MyPlacesDto,
  MyReviewsDto,
} from './contributions.dto.js';

/** What the signed-in user added, whatever its status. Newest first. */
@Injectable()
export class ContributionsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly places: PlacesService,
    private readonly reviews: ReviewsService,
  ) {}

  async stats(userId: string): Promise<ContributionStatsDto> {
    const [groups, reviews] = await Promise.all([
      this.prisma.place.groupBy({
        by: ['status'],
        where: { createdById: userId, deletedAt: null },
        _count: true,
      }),
      this.prisma.review.count({
        where: { userId, status: 'PUBLISHED', deletedAt: null },
      }),
    ]);
    const count = (status?: PlaceStatus) =>
      groups
        .filter((group) => !status || group.status === status)
        .reduce((sum, group) => sum + group._count, 0);
    return {
      submittedPlaces: count(),
      publishedPlaces: count('PUBLISHED'),
      rejectedPlaces: count('REJECTED'),
      reviews,
    };
  }

  async listPlaces(userId: string, query: PageQueryDto): Promise<MyPlacesDto> {
    const { after, ...paging } = pageByCreation(query, 'desc');
    const rows = await this.prisma.place.findMany({
      where: { createdById: userId, deletedAt: null, ...after },
      ...paging,
      select: { ...placeCardSelect, status: true, createdAt: true },
    });
    const { page, nextCursor } = toPage(rows, query.limit);
    return {
      items: await Promise.all(
        page.map(async ({ status, createdAt, ...place }) => ({
          ...(await this.places.toCard(place)),
          status,
          createdAt,
        })),
      ),
      nextCursor,
    };
  }

  async listReviews(
    userId: string,
    query: PageQueryDto,
  ): Promise<MyReviewsDto> {
    const { after, ...paging } = pageByCreation(query, 'desc');
    const rows = await this.prisma.review.findMany({
      where: { userId, deletedAt: null, ...after },
      ...paging,
      select: { ...reviewSelect, place: { select: { id: true, name: true } } },
    });
    const { page, nextCursor } = toPage(rows, query.limit);
    return {
      items: await Promise.all(
        page.map(async ({ place, ...review }) => ({
          ...(await this.reviews.toDto(review)),
          place,
        })),
      ),
      nextCursor,
    };
  }
}
