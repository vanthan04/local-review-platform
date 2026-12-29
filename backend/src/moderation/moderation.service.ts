import {
  ConflictException,
  Injectable,
  NotFoundException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { pageByCreation, toPage } from '../common/paging.js';
import { PrismaService } from '../database/prisma.service.js';
import { type PlaceStatus, Prisma } from '../generated/prisma/client.js';
import { normalizeName } from '../places/normalize-name.js';
import { placeSelect, PlacesService } from '../places/places.service.js';
import {
  DUPLICATE_RADIUS_METERS,
  hasSimilarName,
} from '../places/similar-places.js';
import {
  DecidePlaceDto,
  EditPlaceDto,
  ModerationPlaceDto,
  ModerationPlacesDto,
  ModerationPlacesQueryDto,
  type PlaceDecision,
  SimilarPlaceDto,
} from './moderation.dto.js';

export const personSelect = {
  select: { id: true, username: true, displayName: true },
} satisfies { select: Prisma.UserSelect };

export const moderationSelect = {
  ...placeSelect,
  updatedAt: true,
  duplicateJustification: true,
  createdBy: personSelect,
} satisfies Prisma.PlaceSelect;

type ModerationRecord = Prisma.PlaceGetPayload<{
  select: typeof moderationSelect;
}>;

/** A rejected or archived place can return, for example after an appeal. */
const DECIDABLE: Record<PlaceDecision, Partial<Record<PlaceStatus, string>>> = {
  PUBLISHED: { PENDING: 'APPROVE', REJECTED: 'APPROVE', ARCHIVED: 'RESTORE' },
  REJECTED: { PENDING: 'REJECT' },
  ARCHIVED: { PUBLISHED: 'ARCHIVE' },
};

const EDITABLE = [
  'name',
  'categoryId',
  'description',
  'address',
  'latitude',
  'longitude',
] as const;
type EditableField = (typeof EDITABLE)[number];

export const placeChanged = () =>
  new ConflictException({
    code: 'PLACE_CHANGED',
    message: 'The place changed after it was loaded. Review it again.',
  });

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
    const { after, ...paging } = pageByCreation(query, 'asc');
    const rows = await this.prisma.place.findMany({
      where: { status: query.status, deletedAt: null, ...after },
      ...paging,
      select: moderationSelect,
    });
    const { page, nextCursor } = toPage(rows, query.limit);
    return { items: await this.toDtos(page), nextCursor };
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
      const action = DECIDABLE[status][current.status];
      if (!action) {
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
        throw placeChanged();
      }
      await tx.moderationAction.create({
        data: {
          actorId,
          targetType: 'PLACE',
          targetId: id,
          action,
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

  /** Unlike the creator, a moderator may change a published place directly. */
  async editPlace(
    actorId: string,
    id: string,
    { reason, updatedAt, ...fields }: EditPlaceDto,
  ): Promise<ModerationPlaceDto> {
    const place = await this.prisma.$transaction(async (tx) => {
      const current = await tx.place.findFirst({
        where: { id, deletedAt: null },
      });
      if (!current) throw new NotFoundException('The place does not exist.');
      const changes = {
        ...fields,
        description: fields.description === '' ? null : fields.description,
      };
      const changed = EDITABLE.filter(
        (key) => changes[key] !== undefined && changes[key] !== current[key],
      );
      if (changed.length === 0) {
        throw new UnprocessableEntityException({
          code: 'NO_CHANGES',
          message: 'The place already has these values.',
        });
      }
      if (changed.includes('categoryId')) {
        await this.places.requireActiveCategory(changes.categoryId!);
      }
      const { count } = await tx.place.updateMany({
        where: { id, updatedAt, deletedAt: null },
        data: {
          ...changes,
          normalizedName: changes.name && normalizeName(changes.name),
        },
      });
      if (count === 0) throw placeChanged();
      const pick = (source: Partial<Record<EditableField, unknown>>) =>
        Object.fromEntries(
          changed.map((key) => [key, source[key]]),
        ) as Prisma.InputJsonObject;
      await tx.moderationAction.create({
        data: {
          actorId,
          targetType: 'PLACE',
          targetId: id,
          action: 'EDIT',
          before: pick(current),
          after: pick(changes),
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

  async toDtos(records: ModerationRecord[]): Promise<ModerationPlaceDto[]> {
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
