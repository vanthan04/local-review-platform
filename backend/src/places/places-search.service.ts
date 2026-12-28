import {
  BadRequestException,
  Injectable,
  UnprocessableEntityException,
} from '@nestjs/common';
import { isNumber, isUUID } from 'class-validator';
import { categorySelect } from '../categories/categories.controller.js';
import { PrismaService } from '../database/prisma.service.js';
import { Prisma } from '../generated/prisma/client.js';
import {
  MapPlacesDto,
  MapQueryDto,
  MAX_MAP_SPAN_DEGREES,
  NearbyPlacesDto,
  NearbyQueryDto,
} from './dto/search.dto.js';

interface Position {
  distance: number;
  id: string;
}

/** Finds published places. Nothing else is ever returned here. */
@Injectable()
export class PlacesSearchService {
  constructor(private readonly prisma: PrismaService) {}

  async inViewport(query: MapQueryDto): Promise<MapPlacesDto> {
    const { north, south, east, west, categoryId, limit } = query;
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
    const items = await this.prisma.place.findMany({
      where: {
        status: 'PUBLISHED',
        deletedAt: null,
        categoryId,
        latitude: { gte: south, lte: north },
        ...(crossesDateLine
          ? { OR: [{ longitude: { gte: west } }, { longitude: { lte: east } }] }
          : { longitude: { gte: west, lte: east } }),
      },
      // The most reviewed places stay visible when there are too many.
      orderBy: [{ reviewCount: 'desc' }, { id: 'asc' }],
      take: limit + 1,
      select: { id: true, name: true, latitude: true, longitude: true },
    });
    return { items: items.slice(0, limit), truncated: items.length > limit };
  }

  async nearby(query: NearbyQueryDto): Promise<NearbyPlacesDto> {
    const { latitude, longitude, radius, categoryId, minRating, limit } = query;
    const after = query.cursor ? decodeCursor(query.cursor) : null;
    const rows = await this.prisma.$queryRaw<Position[]>`
      SELECT id, distance FROM (
        SELECT id, ST_Distance(location, origin) AS distance
        FROM places,
          (SELECT ST_SetSRID(ST_MakePoint(${longitude}::float8, ${latitude}::float8), 4326)::geography AS origin) AS o
        WHERE status = 'PUBLISHED'
          AND deleted_at IS NULL
          AND ST_DWithin(location, origin, ${radius}::float8)
          ${categoryId ? Prisma.sql`AND category_id = ${categoryId}::uuid` : Prisma.empty}
          ${minRating ? Prisma.sql`AND average_rating >= ${minRating}::numeric` : Prisma.empty}
      ) AS found
      ${after ? Prisma.sql`WHERE (distance, id) > (${after.distance}::float8, ${after.id}::uuid)` : Prisma.empty}
      ORDER BY distance, id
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
      },
    });
    const byId = new Map(places.map((place) => [place.id, place]));
    return {
      items: page.flatMap(({ id, distance }) => {
        const place = byId.get(id);
        if (!place) return [];
        return {
          ...place,
          averageRating: place.averageRating.toNumber(),
          distanceMeters: Math.round(distance),
        };
      }),
      nextCursor: rows.length > limit ? encodeCursor(page[limit - 1]) : null,
    };
  }
}

function encodeCursor({ distance, id }: Position): string {
  return Buffer.from(JSON.stringify([distance, id])).toString('base64url');
}

function decodeCursor(cursor: string): Position {
  try {
    const value: unknown = JSON.parse(
      Buffer.from(cursor, 'base64url').toString(),
    );
    if (Array.isArray(value)) {
      const [distance, id] = value as unknown[];
      if (isNumber(distance) && isUUID(id)) {
        return { distance: distance as number, id: id as string };
      }
    }
  } catch {
    // Reported below.
  }
  throw new BadRequestException({
    code: 'VALIDATION_ERROR',
    message: 'The submitted data is invalid.',
    details: [{ field: 'cursor', reason: 'cursor is not valid' }],
  });
}
