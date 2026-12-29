import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { pageByCreation, toPage } from '../common/paging.js';
import { PrismaService } from '../database/prisma.service.js';
import type {
  Prisma,
  ReportStatus,
  ReviewStatus,
} from '../generated/prisma/client.js';
import { ReviewWithPlaceDto } from '../contributions/contributions.dto.js';
import { reviewSelect, ReviewsService } from '../reviews/reviews.service.js';
import {
  DecideReportDto,
  DecideReviewDto,
  ModerationActionsDto,
  ModerationActionsQueryDto,
  ModerationReportDto,
  ModerationReportsDto,
  ModerationReportsQueryDto,
  type ReportDecision,
} from './moderation.dto.js';
import {
  moderationSelect,
  ModerationService,
  personSelect,
} from './moderation.service.js';

const reviewWithPlaceSelect = {
  ...reviewSelect,
  place: { select: { id: true, name: true } },
} satisfies Prisma.ReviewSelect;

const reportSelect = {
  id: true,
  targetType: true,
  reason: true,
  description: true,
  status: true,
  createdAt: true,
  handledAt: true,
  reporter: personSelect,
  handledBy: personSelect,
  place: { select: moderationSelect },
  review: { select: { ...reviewWithPlaceSelect, deletedAt: true } },
} satisfies Prisma.ReportSelect;

type ReportRecord = Prisma.ReportGetPayload<{ select: typeof reportSelect }>;

/** The action for each allowed change. Removing a review is final. */
const REVIEW_ACTIONS: Record<
  ReviewStatus,
  Partial<Record<ReviewStatus, string>>
> = {
  PUBLISHED: { HIDDEN: 'HIDE', REMOVED: 'REMOVE' },
  HIDDEN: { PUBLISHED: 'RESTORE', REMOVED: 'REMOVE' },
  REMOVED: {},
};

const REPORT_ACTIONS: Record<
  ReportDecision,
  { from: ReportStatus[]; action: string }
> = {
  UNDER_REVIEW: { from: ['OPEN'], action: 'START_REVIEW' },
  RESOLVED: { from: ['OPEN', 'UNDER_REVIEW'], action: 'RESOLVE' },
  DISMISSED: { from: ['OPEN', 'UNDER_REVIEW'], action: 'DISMISS' },
};

/** Decisions about reviews and reports, and the audit log. */
@Injectable()
export class ContentModerationService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly reviews: ReviewsService,
    private readonly moderation: ModerationService,
  ) {}

  async decideReview(
    actorId: string,
    id: string,
    { status, reason }: DecideReviewDto,
  ): Promise<ReviewWithPlaceDto> {
    const { place, ...review } = await this.prisma.$transaction(async (tx) => {
      const current = await this.reviews.lockReview(tx, id);
      if (!current) throw new NotFoundException('The review does not exist.');
      const action = REVIEW_ACTIONS[current.status][status];
      if (!action) throw invalidTransition('review', current.status, status);
      const updated = await tx.review.update({
        where: { id },
        data: { status },
        select: reviewWithPlaceSelect,
      });
      await this.reviews.updateRating(tx, current.placeId);
      await tx.moderationAction.create({
        data: {
          actorId,
          targetType: 'REVIEW',
          targetId: id,
          action,
          before: { status: current.status },
          after: { status },
          reason,
        },
      });
      return updated;
    });
    return { ...(await this.reviews.toDto(review)), place };
  }

  /** Oldest first, so that nobody waits forever. */
  async listReports(
    query: ModerationReportsQueryDto,
  ): Promise<ModerationReportsDto> {
    const { after, ...paging } = pageByCreation(query, 'asc');
    const rows = await this.prisma.report.findMany({
      where: { status: query.status, ...after },
      ...paging,
      select: reportSelect,
    });
    const { page, nextCursor } = toPage(rows, query.limit);
    return { items: await this.toReportDtos(page), nextCursor };
  }

  /** Does not change the reported content: that is a decision of its own. */
  async decideReport(
    actorId: string,
    id: string,
    { status, reason }: DecideReportDto,
  ): Promise<ModerationReportDto> {
    const report = await this.prisma.$transaction(async (tx) => {
      const current = await tx.report.findUnique({
        where: { id },
        select: { status: true },
      });
      if (!current) throw new NotFoundException('The report does not exist.');
      const { from, action } = REPORT_ACTIONS[status];
      // The status condition catches a decision made in the meantime.
      const { count } = from.includes(current.status)
        ? await tx.report.updateMany({
            where: { id, status: current.status },
            data: { status, handledById: actorId, handledAt: new Date() },
          })
        : { count: 0 };
      if (count === 0)
        throw invalidTransition('report', current.status, status);
      await tx.moderationAction.create({
        data: {
          actorId,
          targetType: 'REPORT',
          targetId: id,
          action,
          before: { status: current.status },
          after: { status },
          reason,
        },
      });
      return tx.report.findUniqueOrThrow({
        where: { id },
        select: reportSelect,
      });
    });
    return (await this.toReportDtos([report]))[0];
  }

  /** Newest first. */
  async listActions(
    query: ModerationActionsQueryDto,
  ): Promise<ModerationActionsDto> {
    const { targetType, targetId, actorId, limit } = query;
    const { after, ...paging } = pageByCreation(query, 'desc');
    const rows = await this.prisma.moderationAction.findMany({
      where: { targetType, targetId, actorId, ...after },
      ...paging,
      select: {
        id: true,
        actor: personSelect,
        targetType: true,
        targetId: true,
        action: true,
        before: true,
        after: true,
        reason: true,
        createdAt: true,
      },
    });
    const { page, nextCursor } = toPage(rows, limit);
    return { items: page, nextCursor };
  }

  private async toReportDtos(
    records: ReportRecord[],
  ): Promise<ModerationReportDto[]> {
    const places = new Map(
      records.flatMap(({ place }) => (place ? [[place.id, place]] : [])),
    );
    const placeDtos = new Map(
      (await this.moderation.toDtos([...places.values()])).map((place) => [
        place.id,
        place,
      ]),
    );
    return Promise.all(
      records.map(async ({ place, review, ...report }) => ({
        ...report,
        place: place && placeDtos.get(place.id)!,
        review: review && (await this.toReportedReview(review)),
      })),
    );
  }

  private async toReportedReview({
    place,
    deletedAt,
    ...review
  }: NonNullable<ReportRecord['review']>) {
    return {
      ...(await this.reviews.toDto(review)),
      place,
      isDeleted: deletedAt !== null,
    };
  }
}

export const invalidTransition = (what: string, from: string, to: string) =>
  new ConflictException({
    code: 'INVALID_STATUS_TRANSITION',
    message: `A ${from} ${what} cannot become ${to}.`,
  });
