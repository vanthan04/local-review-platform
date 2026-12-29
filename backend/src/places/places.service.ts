import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  UnprocessableEntityException,
} from '@nestjs/common';
import type { AuthenticatedUser } from '../auth/current-user.decorator.js';
import { categorySelect } from '../categories/categories.controller.js';
import { PrismaService } from '../database/prisma.service.js';
import { Prisma } from '../generated/prisma/client.js';
import { MediaService } from '../media/media.service.js';
import {
  CreatePlaceDto,
  DuplicateCandidateDto,
  PlaceCardDto,
  PlaceDto,
  UpdatePlaceDto,
} from './dto/place.dto.js';
import { normalizeName } from './normalize-name.js';
import { DUPLICATE_RADIUS_METERS, hasSimilarName } from './similar-places.js';

export const placeSelect = {
  id: true,
  name: true,
  description: true,
  address: true,
  latitude: true,
  longitude: true,
  status: true,
  averageRating: true,
  reviewCount: true,
  createdAt: true,
  category: { select: categorySelect },
  images: {
    orderBy: { sortOrder: 'asc' },
    select: { id: true, media: { select: { storageKey: true } } },
  },
} satisfies Prisma.PlaceSelect;

/** For lists, which show only the first image. */
export const placeCardSelect = {
  id: true,
  name: true,
  address: true,
  latitude: true,
  longitude: true,
  averageRating: true,
  reviewCount: true,
  category: { select: categorySelect },
  images: {
    orderBy: { sortOrder: 'asc' },
    take: 1,
    select: { media: { select: { storageKey: true } } },
  },
} satisfies Prisma.PlaceSelect;

type PlaceCardRecord = Prisma.PlaceGetPayload<{
  select: typeof placeCardSelect;
}>;
type PlaceRecord = Prisma.PlaceGetPayload<{ select: typeof placeSelect }>;

@Injectable()
export class PlacesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly media: MediaService,
  ) {}

  async create(userId: string, dto: CreatePlaceDto): Promise<PlaceDto> {
    const repeated = await this.findRepeated(userId, dto.clientRequestId);
    if (repeated) return repeated;

    const { duplicateAcknowledgement, ...rest } = dto;
    const { mediaIds: givenIds, ...fields } = rest;
    const mediaIds = givenIds ?? [];
    await this.requireActiveCategory(fields.categoryId);
    const normalizedName = normalizeName(fields.name);
    const candidates = await this.findDuplicates(normalizedName, fields);
    const acknowledged = new Set(duplicateAcknowledgement?.candidateIds);
    if (candidates.some(({ id }) => !acknowledged.has(id))) {
      throw new ConflictException({
        code: 'PLACE_POSSIBLE_DUPLICATE',
        message: 'Similar places already exist nearby.',
        candidates,
      });
    }

    try {
      const place = await this.prisma.$transaction(async (tx) => {
        await this.media.attach(tx, userId, 'PLACE_IMAGE', mediaIds);
        return tx.place.create({
          data: {
            ...fields,
            description: fields.description || null,
            normalizedName,
            createdById: userId,
            duplicateJustification:
              candidates.length > 0 ? duplicateAcknowledgement?.reason : null,
            images: {
              create: mediaIds.map((mediaId, sortOrder) => ({
                mediaId,
                sortOrder,
                createdById: userId,
              })),
            },
          },
          select: placeSelect,
        });
      });
      return await this.toDto(place);
    } catch (error) {
      // The same request may have finished in the meantime.
      const concurrent = await this.findRepeated(userId, dto.clientRequestId);
      if (concurrent) return concurrent;
      throw error;
    }
  }

  /** Unpublished places are visible only to their creator and to moderators. */
  async get(id: string, user?: AuthenticatedUser): Promise<PlaceDto> {
    const place = await this.prisma.place.findFirst({
      where: { id, deletedAt: null },
      select: { ...placeSelect, createdById: true },
    });
    const visible =
      place &&
      (place.status === 'PUBLISHED' ||
        (user && (user.role !== 'USER' || user.id === place.createdById)));
    if (!visible) throw this.notFound();
    const { createdById: _, ...record } = place;
    return this.toDto(record);
  }

  async update(
    userId: string,
    id: string,
    dto: UpdatePlaceDto,
  ): Promise<PlaceDto> {
    const place = await this.prisma.place.findFirst({
      where: { id, deletedAt: null },
    });
    if (
      !place ||
      (place.createdById !== userId && place.status !== 'PUBLISHED')
    ) {
      throw this.notFound();
    }
    if (
      place.createdById !== userId ||
      place.status === 'REJECTED' ||
      place.status === 'ARCHIVED'
    ) {
      throw new ForbiddenException();
    }
    const changesProtected = (
      ['name', 'address', 'latitude', 'longitude'] as const
    ).some((key) => dto[key] !== undefined && dto[key] !== place[key]);
    if (place.status === 'PUBLISHED' && changesProtected) {
      throw new UnprocessableEntityException({
        code: 'EDIT_SUGGESTION_REQUIRED',
        message:
          'The name, address and position of a published place change through an edit suggestion.',
      });
    }
    if (dto.categoryId && dto.categoryId !== place.categoryId) {
      await this.requireActiveCategory(dto.categoryId);
    }

    // Catches a moderator decision or an approved suggestion in the meantime.
    const { count } = await this.prisma.place.updateMany({
      where: { id, updatedAt: place.updatedAt, deletedAt: null },
      data: {
        ...dto,
        description: dto.description === '' ? null : dto.description,
        normalizedName:
          dto.name === undefined ? undefined : normalizeName(dto.name),
      },
    });
    if (count === 0) {
      throw new ConflictException('The place changed. Load it again.');
    }
    return this.toDto(
      await this.prisma.place.findUniqueOrThrow({
        where: { id },
        select: placeSelect,
      }),
    );
  }

  /** Published places nearby with a similar name. Pending ones are not revealed. */
  private findDuplicates(
    normalizedName: string,
    position: { latitude: number; longitude: number; categoryId: string },
  ): Promise<DuplicateCandidateDto[]> {
    const { latitude, longitude, categoryId } = position;
    return this.prisma.$queryRaw<DuplicateCandidateDto[]>`
      SELECT id, name, address,
        round(ST_Distance(location, origin))::int AS "distanceMeters"
      FROM places,
        (SELECT ST_SetSRID(ST_MakePoint(${longitude}::float8, ${latitude}::float8), 4326)::geography AS origin) AS o
      WHERE status = 'PUBLISHED'
        AND deleted_at IS NULL
        AND ST_DWithin(location, origin, ${DUPLICATE_RADIUS_METERS}::float8)
        AND ${hasSimilarName(
          Prisma.sql`${normalizedName}`,
          Prisma.sql`${categoryId}::uuid`,
        )}
      ORDER BY similarity(normalized_name, ${normalizedName}) DESC, "distanceMeters", id
      LIMIT 5`;
  }

  private async findRepeated(
    createdById: string,
    clientRequestId?: string,
  ): Promise<PlaceDto | null> {
    if (!clientRequestId) return null;
    const place = await this.prisma.place.findUnique({
      where: {
        createdById_clientRequestId: { createdById, clientRequestId },
      },
      select: placeSelect,
    });
    return place && this.toDto(place);
  }

  async requireActiveCategory(id: string): Promise<void> {
    const category = await this.prisma.category.findFirst({
      where: { id, isActive: true },
      select: { id: true },
    });
    if (!category) {
      throw new UnprocessableEntityException({
        code: 'CATEGORY_NOT_AVAILABLE',
        message: 'The category does not exist.',
      });
    }
  }

  async toCard({ images, ...place }: PlaceCardRecord): Promise<PlaceCardDto> {
    return {
      ...place,
      averageRating: place.averageRating.toNumber(),
      thumbnailUrl: images[0]
        ? await this.media.urlFor(images[0].media.storageKey)
        : null,
    };
  }

  async toDto(place: PlaceRecord): Promise<PlaceDto> {
    return {
      ...place,
      averageRating: place.averageRating.toNumber(),
      images: await Promise.all(
        place.images.map(async ({ id, media }) => ({
          id,
          url: await this.media.urlFor(media.storageKey),
        })),
      ),
    };
  }

  private notFound() {
    return new NotFoundException('The place does not exist.');
  }
}
