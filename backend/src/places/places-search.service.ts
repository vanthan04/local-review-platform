import { Injectable, UnprocessableEntityException } from '@nestjs/common';
import { isISO8601, isNumber, isUUID } from 'class-validator';
import { categorySelect } from '../categories/categories.controller.js';
import { decodeCursor, encodeCursor } from '../common/cursor.js';
import { PrismaService } from '../database/prisma.service.js';
import { Prisma } from '../generated/prisma/client.js';
import { MediaService } from '../media/media.service.js';
import {
  MapPlaceDto,
  MapPlacesDto,
  MapQueryDto,
  MAX_MAP_SPAN_DEGREES,
  PlaceFiltersDto,
  type PlaceSort,
  PlacesQueryDto,
  PlaceSummariesDto,
} from './dto/search.dto.js';
import { normalizeName } from './normalize-name.js';

interface Position {
  id: string;
  distance: number;
  createdAt: Date;
}

/** Finds published places. Nothing else is ever returned here. */
@Injectable()
export class PlacesSearchService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly media: MediaService,
  ) {}

  async inViewport(query: MapQueryDto): Promise<MapPlacesDto> {
    const { north, south, east, west, limit } = query;
    const crossesDateLine = west > east;
    const width = east - west + (crossesDateLine ? 360 : 0);
    if (
      south > north ||
      Math.max(north - south, width) > MAX_MAP_SPAN_DEGREES
    ) {
      throw new UnprocessableEntityException({
        code: 'LOCATION_QUERY_INVALID',
        message: `The area must be at most ${MAX_MAP_SPAN_DEGREES} degrees high and wide.`,
      });
    }
    const items = await this.prisma.$queryRaw<MapPlaceDto[]>`
      SELECT id, name, latitude, longitude
      FROM places
      WHERE ${matches(query)}
        AND latitude BETWEEN ${south}::float8 AND ${north}::float8
        AND ${
          crossesDateLine
            ? Prisma.sql`(longitude >= ${west}::float8 OR longitude <= ${east}::float8)`
            : Prisma.sql`longitude BETWEEN ${west}::float8 AND ${east}::float8`
        }
      -- The most reviewed places stay visible when there are too many.
      ORDER BY review_count DESC, id
      LIMIT ${limit + 1}`;
    return { items: items.slice(0, limit), truncated: items.length > limit };
  }

  async list(query: PlacesQueryDto): Promise<PlaceSummariesDto> {
    const { latitude, longitude, radius, sort, limit } = query;
    const { order, after, cursorOf } = SORTS[sort];
    const rows = await this.prisma.$queryRaw<Position[]>`
      SELECT id, distance, created_at AS "createdAt" FROM (
        SELECT id, created_at, ST_Distance(location, origin) AS distance
        FROM places,
          (SELECT ST_SetSRID(ST_MakePoint(${longitude}::float8, ${latitude}::float8), 4326)::geography AS origin) AS o
        WHERE ${matches(query)}
          ${radius ? Prisma.sql`AND ST_DWithin(location, origin, ${radius}::float8)` : Prisma.empty}
      ) AS found
      ${query.cursor ? Prisma.sql`WHERE ${decodeCursor(query.cursor, after)}` : Prisma.empty}
      ORDER BY ${order}
      LIMIT ${limit + 1}`;
    const page = rows.slice(0, limit);
    const places = await this.prisma.place.findMany({
      where: { id: { in: page.map(({ id }) => id) } },
      select: {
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
      },
    });
    const byId = new Map(places.map((place) => [place.id, place]));
    const items = await Promise.all(
      page.map(async ({ id, distance }) => {
        const found = byId.get(id);
        if (!found) return [];
        const { images, ...place } = found;
        return [
          {
            ...place,
            averageRating: place.averageRating.toNumber(),
            distanceMeters: Math.round(distance),
            thumbnailUrl: images[0]
              ? await this.media.urlFor(images[0].media.storageKey)
              : null,
          },
        ];
      }),
    );
    return {
      items: items.flat(),
      nextCursor:
        rows.length > limit ? encodeCursor(cursorOf(page[limit - 1])) : null,
    };
  }
}

/** How each sort order orders rows and continues after the last one. */
const SORTS: Record<
  PlaceSort,
  {
    order: Prisma.Sql;
    cursorOf: (last: Position) => (string | number)[];
    after: (cursor: unknown[]) => Prisma.Sql | null;
  }
> = {
  nearest: {
    order: Prisma.sql`distance, id`,
    cursorOf: ({ distance, id }) => [distance, id],
    after: ([distance, id]) =>
      isNumber(distance) && isUUID(id)
        ? Prisma.sql`(distance, id) > (${distance}::float8, ${id}::uuid)`
        : null,
  },
  newest: {
    order: Prisma.sql`created_at DESC, id DESC`,
    cursorOf: ({ createdAt, id }) => [createdAt.toISOString(), id],
    after: ([createdAt, id]) =>
      isISO8601(createdAt, { strict: true }) && isUUID(id)
        ? Prisma.sql`(created_at, id) < (${createdAt}::timestamptz, ${id}::uuid)`
        : null,
  },
};

const MAX_WORDS = 10;

/** SQL condition for published places that match the filters. */
function matches({ q, categoryId, minRating }: PlaceFiltersDto): Prisma.Sql {
  const conditions = [
    Prisma.sql`status = 'PUBLISHED'`,
    Prisma.sql`deleted_at IS NULL`,
  ];
  if (q?.trim()) {
    // Only letters, digits and spaces are left, so LIKE needs no escaping.
    const words = normalizeName(q).split(' ').filter(Boolean);
    if (words.length === 0) return Prisma.sql`FALSE`;
    for (const word of words.slice(0, MAX_WORDS)) {
      conditions.push(
        Prisma.sql`place_search_text(normalized_name, address) LIKE ${`% ${word}%`}`,
      );
    }
  }
  if (categoryId) {
    conditions.push(Prisma.sql`category_id = ${categoryId}::uuid`);
  }
  if (minRating) {
    conditions.push(Prisma.sql`average_rating >= ${minRating}::numeric`);
  }
  return Prisma.join(conditions, ' AND ');
}
