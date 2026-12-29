import { Injectable, NotFoundException } from '@nestjs/common';
import { pageByCreation, toPage } from '../common/paging.js';
import { PrismaService } from '../database/prisma.service.js';
import type { SuggestedChangesDto } from '../edit-suggestions/edit-suggestions.dto.js';
import type { Prisma } from '../generated/prisma/client.js';
import { normalizeName } from '../places/normalize-name.js';
import { ReviewsService } from '../reviews/reviews.service.js';
import { invalidTransition } from './content-moderation.service.js';
import {
  DecideSuggestionDto,
  ModerationSuggestionDto,
  ModerationSuggestionsDto,
  ModerationSuggestionsQueryDto,
} from './moderation.dto.js';
import {
  moderationSelect,
  ModerationService,
  personSelect,
  placeChanged,
} from './moderation.service.js';

const suggestionSelect = {
  id: true,
  status: true,
  proposedChanges: true,
  previousValues: true,
  note: true,
  decisionReason: true,
  createdAt: true,
  handledAt: true,
  submittedBy: personSelect,
  handledBy: personSelect,
  place: { select: moderationSelect },
} satisfies Prisma.PlaceEditSuggestionSelect;

type SuggestionRecord = Prisma.PlaceEditSuggestionGetPayload<{
  select: typeof suggestionSelect;
}>;

@Injectable()
export class SuggestionModerationService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly reviews: ReviewsService,
    private readonly moderation: ModerationService,
  ) {}

  /** Oldest first, so that nobody waits forever. */
  async list(
    query: ModerationSuggestionsQueryDto,
  ): Promise<ModerationSuggestionsDto> {
    const { after, ...paging } = pageByCreation(query, 'asc');
    const rows = await this.prisma.placeEditSuggestion.findMany({
      where: { status: query.status, ...after },
      ...paging,
      select: suggestionSelect,
    });
    const { page, nextCursor } = toPage(rows, query.limit);
    return {
      items: await Promise.all(page.map((record) => this.toDto(record))),
      nextCursor,
    };
  }

  /** Approving also changes the place, with an audit row for each. */
  async decide(
    actorId: string,
    id: string,
    { status, reason }: DecideSuggestionDto,
  ): Promise<ModerationSuggestionDto> {
    const suggestion = await this.prisma.$transaction(async (tx) => {
      const found = await tx.placeEditSuggestion.findUnique({
        where: { id },
        select: { status: true, placeId: true },
      });
      if (!found) throw new NotFoundException('The suggestion does not exist.');
      // Other decisions about this place wait until this one is done.
      await this.reviews.lockPlace(tx, found.placeId);
      const { count } = await tx.placeEditSuggestion.updateMany({
        where: { id, status: 'PENDING' },
        data: {
          status,
          decisionReason: reason,
          handledById: actorId,
          handledAt: new Date(),
        },
      });
      if (count === 0) {
        throw invalidTransition('suggestion', found.status, status);
      }
      await tx.moderationAction.create({
        data: {
          actorId,
          targetType: 'EDIT_SUGGESTION',
          targetId: id,
          action: status === 'APPROVED' ? 'APPROVE' : 'REJECT',
          before: { status: 'PENDING' },
          after: { status },
          reason,
        },
      });
      if (status === 'APPROVED') await this.apply(tx, actorId, id, reason);
      return tx.placeEditSuggestion.findUniqueOrThrow({
        where: { id },
        select: suggestionSelect,
      });
    });
    return this.toDto(suggestion);
  }

  /** Only when the moderator saw the values that would be replaced. */
  private async apply(
    tx: Prisma.TransactionClient,
    actorId: string,
    id: string,
    reason?: string | null,
  ): Promise<void> {
    const { place, proposedChanges, previousValues } =
      await tx.placeEditSuggestion.findUniqueOrThrow({
        where: { id },
        include: { place: true },
      });
    const changes = proposedChanges as SuggestedChangesDto;
    const previous = previousValues as SuggestedChangesDto;
    const unchanged = (Object.keys(changes) as (keyof typeof changes)[]).every(
      (key) => place[key] === previous[key],
    );
    if (place.status !== 'PUBLISHED' || place.deletedAt || !unchanged) {
      throw placeChanged();
    }
    await tx.place.update({
      where: { id: place.id },
      data: {
        ...changes,
        normalizedName: changes.name && normalizeName(changes.name),
      },
    });
    await tx.moderationAction.create({
      data: {
        actorId,
        targetType: 'PLACE',
        targetId: place.id,
        action: 'EDIT',
        before: previousValues as Prisma.InputJsonObject,
        after: proposedChanges as Prisma.InputJsonObject,
        reason: reason || `Edit suggestion ${id}`,
      },
    });
  }

  private async toDto({
    proposedChanges,
    previousValues,
    place,
    ...suggestion
  }: SuggestionRecord): Promise<ModerationSuggestionDto> {
    return {
      ...suggestion,
      changes: proposedChanges as SuggestedChangesDto,
      previousValues: previousValues as SuggestedChangesDto,
      place: (await this.moderation.toDtos([place]))[0],
    };
  }
}
