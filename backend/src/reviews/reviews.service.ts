import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { isInt, isISO8601, isUUID } from 'class-validator';
import { decodeCursor, encodeCursor } from '../common/cursor.js';
import { PrismaService } from '../database/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';
import { MediaService } from '../media/media.service.js';
import {
  CreateReviewDto,
  MyReviewDto,
  type ReviewBlock,
  ReviewDto,
  ReviewsDto,
  type ReviewSort,
  ReviewsQueryDto,
  UpdateReviewDto,
} from './reviews.dto.js';

export const reviewSelect = {
  id: true,
  rating: true,
  content: true,
  status: true,
  createdAt: true,
  user: {
    select: {
      id: true,
      username: true,
      displayName: true,
      avatar: { select: { storageKey: true } },
    },
  },
  images: {
    orderBy: { sortOrder: 'asc' },
    select: { mediaId: true, media: { select: { storageKey: true } } },
  },
} satisfies Prisma.ReviewSelect;

type ReviewRecord = Prisma.ReviewGetPayload<{ select: typeof reviewSelect }>;
type Transaction = Prisma.TransactionClient;

@Injectable()
export class ReviewsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly media: MediaService,
  ) {}

  async list(placeId: string, query: ReviewsQueryDto): Promise<ReviewsDto> {
    const { sort, limit, cursor } = query;
    await this.requirePublishedPlace(this.prisma, placeId);
    const { orderBy, after } = SORTS[sort];
    const rows = await this.prisma.review.findMany({
      where: {
        placeId,
        status: 'PUBLISHED',
        deletedAt: null,
        ...(cursor && { OR: decodeCursor(cursor, parseCursor(after)) }),
      },
      orderBy: [...orderBy, { createdAt: 'desc' }, { id: 'desc' }],
      take: limit + 1,
      select: reviewSelect,
    });
    const page = rows.slice(0, limit);
    const last = page.at(-1);
    return {
      items: await Promise.all(page.map((review) => this.toDto(review))),
      nextCursor:
        last && rows.length > limit
          ? encodeCursor([last.rating, last.createdAt.toISOString(), last.id])
          : null,
    };
  }

  async getMine(userId: string, placeId: string): Promise<MyReviewDto> {
    const place = await this.requirePublishedPlace(this.prisma, placeId);
    const review = await this.prisma.review.findFirst({
      where: { userId, placeId, deletedAt: null },
      select: reviewSelect,
    });
    return {
      review: review && (await this.toDto(review)),
      blockedBy: await this.findBlock(this.prisma, userId, place),
    };
  }

  async create(
    userId: string,
    placeId: string,
    { rating, content, mediaIds }: CreateReviewDto,
  ): Promise<ReviewDto> {
    const review = await this.prisma.$transaction(async (tx) => {
      await this.lockPlace(tx, placeId);
      const place = await this.requirePublishedPlace(tx, placeId);
      const block = await this.findBlock(tx, userId, place);
      if (block === 'SELF_REVIEW_NOT_ALLOWED') {
        throw new ForbiddenException({
          code: block,
          message: 'You cannot review a place that you added.',
        });
      }
      if (block) {
        throw new ConflictException({
          code: block,
          message: 'You have already reviewed this place.',
        });
      }
      const { id } = await tx.review.create({
        data: { placeId, userId, rating, content: content || null },
        select: { id: true },
      });
      await this.setImages(tx, userId, id, mediaIds ?? []);
      await this.updateRating(tx, placeId);
      return this.load(tx, id);
    });
    return this.toDto(review);
  }

  async update(
    userId: string,
    id: string,
    { rating, content, mediaIds }: UpdateReviewDto,
  ): Promise<ReviewDto> {
    const review = await this.prisma.$transaction(async (tx) => {
      const { placeId, status } = await this.lockOwn(tx, userId, id);
      if (status !== 'PUBLISHED') throw new ForbiddenException();
      await tx.review.update({
        where: { id },
        data: { rating, content: content === '' ? null : content },
      });
      if (mediaIds) await this.setImages(tx, userId, id, mediaIds);
      await this.updateRating(tx, placeId);
      return this.load(tx, id);
    });
    return this.toDto(review);
  }

  async delete(userId: string, id: string): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      const { placeId, status } = await this.lockOwn(tx, userId, id);
      await tx.review.update({
        where: { id },
        data: { deletedAt: new Date() },
      });
      // What a moderator acted on stays complete for the record.
      if (status === 'PUBLISHED') await this.setImages(tx, userId, id, []);
      await this.updateRating(tx, placeId);
    });
  }

  /**
   * Every change locks the place first. Reviews of one place are therefore
   * written one after another, and its rating always counts all of them.
   */
  async lockPlace(tx: Transaction, id: string): Promise<void> {
    await tx.$queryRaw`SELECT id FROM places WHERE id = ${id}::uuid FOR UPDATE`;
  }

  /** Returns null when the review does not exist or its author deleted it. */
  async lockReview(tx: Transaction, id: string) {
    const find = () =>
      tx.review.findFirst({
        where: { id, deletedAt: null },
        select: { placeId: true, userId: true, status: true },
      });
    const found = await find();
    if (found) await this.lockPlace(tx, found.placeId);
    // Read again: it may have changed while waiting for the lock.
    return found && (await find());
  }

  private async lockOwn(tx: Transaction, userId: string, id: string) {
    const review = await this.lockReview(tx, id);
    if (
      !review ||
      (review.userId !== userId && review.status !== 'PUBLISHED')
    ) {
      throw new NotFoundException('The review does not exist.');
    }
    if (review.userId !== userId) throw new ForbiddenException();
    return review;
  }

  private async requirePublishedPlace(tx: Transaction, id: string) {
    const place = await tx.place.findFirst({
      where: { id, status: 'PUBLISHED', deletedAt: null },
      select: { id: true, createdById: true },
    });
    if (!place) throw new NotFoundException('The place does not exist.');
    return place;
  }

  /** Deleting a review that a moderator hid does not allow a new one. */
  private async findBlock(
    tx: Transaction,
    userId: string,
    place: { id: string; createdById: string },
  ): Promise<ReviewBlock | null> {
    if (place.createdById === userId) return 'SELF_REVIEW_NOT_ALLOWED';
    const existing = await tx.review.findFirst({
      where: {
        userId,
        placeId: place.id,
        OR: [{ deletedAt: null }, { status: { not: 'PUBLISHED' } }],
      },
      select: { id: true },
    });
    return existing && 'REVIEW_ALREADY_EXISTS';
  }

  /** Makes these the images of the review, and gives up the ones left out. */
  private async setImages(
    tx: Transaction,
    userId: string,
    reviewId: string,
    mediaIds: string[],
  ): Promise<void> {
    const current = (
      await tx.reviewImage.findMany({
        where: { reviewId },
        select: { mediaId: true },
      })
    ).map(({ mediaId }) => mediaId);
    await this.media.attach(
      tx,
      userId,
      'REVIEW_IMAGE',
      mediaIds.filter((id) => !current.includes(id)),
    );
    await tx.reviewImage.deleteMany({ where: { reviewId } });
    await tx.reviewImage.createMany({
      data: mediaIds.map((mediaId, sortOrder) => ({
        reviewId,
        mediaId,
        sortOrder,
      })),
    });
    for (const id of current) {
      if (!mediaIds.includes(id)) await this.media.release(tx, id);
    }
  }

  /** `updated_at` stays the same, because the place itself did not change. */
  async updateRating(tx: Transaction, placeId: string): Promise<void> {
    await tx.$executeRaw`
      UPDATE places SET (average_rating, review_count) = (
        SELECT coalesce(round(avg(rating), 2), 0), count(*)
        FROM reviews
        WHERE place_id = ${placeId}::uuid
          AND status = 'PUBLISHED'
          AND deleted_at IS NULL
      )
      WHERE id = ${placeId}::uuid`;
  }

  private load(tx: Transaction, id: string): Promise<ReviewRecord> {
    return tx.review.findUniqueOrThrow({
      where: { id },
      select: reviewSelect,
    });
  }

  async toDto({
    user: { avatar, ...user },
    images,
    ...review
  }: ReviewRecord): Promise<ReviewDto> {
    return {
      ...review,
      author: {
        ...user,
        avatarUrl: avatar && (await this.media.urlFor(avatar.storageKey)),
      },
      images: await Promise.all(
        images.map(async ({ mediaId, media }) => ({
          mediaId,
          url: await this.media.urlFor(media.storageKey),
        })),
      ),
    };
  }
}

interface Position {
  rating: number;
  createdAt: Date;
  id: string;
}

/** Newer reviews come first among equal ones. */
const older = ({ createdAt, id }: Position): Prisma.ReviewWhereInput[] => [
  { createdAt: { lt: createdAt } },
  { createdAt, id: { lt: id } },
];

/** How each sort order orders reviews and continues after the last one. */
const SORTS: Record<
  ReviewSort,
  {
    orderBy: Prisma.ReviewOrderByWithRelationInput[];
    after: (last: Position) => Prisma.ReviewWhereInput[];
  }
> = {
  newest: { orderBy: [], after: older },
  highest: {
    orderBy: [{ rating: 'desc' }],
    after: (last) => [
      { rating: { lt: last.rating } },
      { rating: last.rating, OR: older(last) },
    ],
  },
  lowest: {
    orderBy: [{ rating: 'asc' }],
    after: (last) => [
      { rating: { gt: last.rating } },
      { rating: last.rating, OR: older(last) },
    ],
  },
};

const parseCursor =
  (after: (last: Position) => Prisma.ReviewWhereInput[]) =>
  ([rating, createdAt, id]: unknown[]) =>
    isInt(rating) &&
    (rating as number) >= 1 &&
    (rating as number) <= 5 &&
    isISO8601(createdAt, { strict: true }) &&
    isUUID(id)
      ? after({
          rating: rating as number,
          createdAt: new Date(createdAt as string),
          id: id as string,
        })
      : null;
