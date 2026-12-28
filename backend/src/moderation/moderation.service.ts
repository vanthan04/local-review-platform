import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { isISO8601, isUUID } from 'class-validator';
import { decodeCursor, encodeCursor } from '../common/cursor.js';
import { PrismaService } from '../database/prisma.service.js';
import { type PlaceStatus, Prisma } from '../generated/prisma/client.js';
import { placeSelect, PlacesService } from '../places/places.service.js';
import {
  DUPLICATE_RADIUS_METERS,
  hasSimilarName,
} from '../places/similar-places.js';
import {
  DecidePlaceDto,
  ModerationPlaceDto,
  ModerationPlacesDto,
  ModerationPlacesQueryDto,
  type PlaceDecision,
  SimilarPlaceDto,
} from './moderation.dto.js';

const moderationSelect = {
  ...placeSelect,
  updatedAt: true,
  duplicateJustification: true,
  createdBy: { select: { id: true, username: true, displayName: true } },
} satisfies Prisma.PlaceSelect;

type ModerationRecord = Prisma.PlaceGetPayload<{
  select: typeof moderationSelect;
}>;

/** A rejected place can still be approved, for example after an appeal. */
const DECIDABLE: Record<PlaceDecision, readonly PlaceStatus[]> = {
  PUBLISHED: ['PENDING', 'REJECTED'],
  REJECTED: ['PENDING'],
};

@Injectable()
export class ModerationService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly places: PlacesService,
  ) {}

  /** Oldest first, so that nobody waits forever. */
  async listPlaces(
    query: ModerationPlacesQueryDto,
  ): Promise<ModerationPlacesDto> {
    const { status, limit, cursor } = query;
    const after = cursor
      ? decodeCursor(cursor, ([createdAt, id]) =>
          isISO8601(createdAt, { strict: true }) && isUUID(id)
            ? { createdAt: new Date(createdAt as string), id: id as string }
            : null,
        )
      : null;
    const rows = await this.prisma.place.findMany({
      where: {
        status,
        deletedAt: null,
        ...(after && {
          OR: [
            { createdAt: { gt: after.createdAt } },
            { createdAt: after.createdAt, id: { gt: after.id } },
          ],
        }),
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      take: limit + 1,
      select: moderationSelect,
    });
    const page = rows.slice(0, limit);
    const last = page.at(-1);
    return {
      items: await this.toDtos(page),
      nextCursor:
        last && rows.length > limit
          ? encodeCursor([last.createdAt.toISOString(), last.id])
          : null,
    };
  }

  /** Changes the status and writes the audit row together, or neither. */
  async decidePlace(
    actorId: string,
    id: string,
    { status, reason, updatedAt }: DecidePlaceDto,
  ): Promise<ModerationPlaceDto> {
    const place = await this.prisma.$transaction(async (tx) => {
      const current = await tx.place.findFirst({
        where: { id, deletedAt: null },
        select: { status: true },
      });
      if (!current) throw new NotFoundException('The place does not exist.');
      if (!DECIDABLE[status].includes(current.status)) {
        throw new ConflictException({
          code: 'INVALID_STATUS_TRANSITION',
          message: `A ${current.status} place cannot become ${status}.`,
        });
      }
      // The conditions catch an edit or another decision made in the meantime.
      const { count } = await tx.place.updateMany({
        where: { id, status: current.status, updatedAt, deletedAt: null },
        data: { status },
      });
      if (count === 0) {
        throw new ConflictException({
          code: 'PLACE_CHANGED',
          message: 'The place changed after it was loaded. Review it again.',
        });
      }
      await tx.moderationAction.create({
        data: {
          actorId,
          targetType: 'PLACE',
          targetId: id,
          action: status === 'PUBLISHED' ? 'APPROVE' : 'REJECT',
          before: { status: current.status },
          after: { status },
          reason,
        },
      });
      return tx.place.findUniqueOrThrow({
        where: { id },
        select: moderationSelect,
      });
    });
    return (await this.toDtos([place]))[0];
  }

  private async toDtos(
    records: ModerationRecord[],
  ): Promise<ModerationPlaceDto[]> {
    const similar = await this.findSimilar(records.map(({ id }) => id));
    return Promise.all(
      records.map(
        async ({ updatedAt, duplicateJustification, createdBy, ...place }) => ({
          ...(await this.places.toDto(place)),
          updatedAt,
          duplicateJustification,
          createdBy,
          similarPlaces: similar.get(place.id) ?? [],
        }),
      ),
    );
  }

  /** Unlike the warning for submitters, this includes pending places. */
  private async findSimilar(
    ids: string[],
  ): Promise<Map<string, SimilarPlaceDto[]>> {
    const result = new Map<string, SimilarPlaceDto[]>();
    if (ids.length === 0) return result;
    const rows = await this.prisma.$queryRaw<
      (SimilarPlaceDto & { placeId: string })[]
    >`
      SELECT target.id AS "placeId", candidate.*
      FROM places AS target
      CROSS JOIN LATERAL (
        SELECT id, name, address, status::text AS status,
          round(ST_Distance(location, target.location))::int AS "distanceMeters"
        FROM places
        WHERE id <> target.id
          AND status IN ('PUBLISHED', 'PENDING')
          AND deleted_at IS NULL
          AND ST_DWithin(location, target.location, ${DUPLICATE_RADIUS_METERS}::float8)
          AND ${hasSimilarName(
            Prisma.sql`target.normalized_name`,
            Prisma.sql`target.category_id`,
          )}
        ORDER BY similarity(normalized_name, target.normalized_name) DESC, "distanceMeters", id
        LIMIT 5
      ) AS candidate
      WHERE target.id = ANY(${ids}::uuid[])`;
    for (const { placeId, ...place } of rows) {
      result.set(placeId, [...(result.get(placeId) ?? []), place]);
    }
    return result;
  }
}
