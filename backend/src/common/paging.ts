import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsInt,
  IsOptional,
  IsString,
  isISO8601,
  isUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { decodeCursor, encodeCursor } from './cursor.js';
import { ToNumber } from './transforms.js';

export class PageQueryDto {
  @ApiPropertyOptional({ default: 20, maximum: 50 })
  @IsOptional()
  @ToNumber()
  @IsInt()
  @Min(1)
  @Max(50)
  limit: number = 20;

  @ApiPropertyOptional({
    description: 'nextCursor of the previous page, with the same other values',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  cursor?: string;
}

interface Row {
  createdAt: Date;
  id: string;
}

/** The last row of the previous page, if there is one. */
export const decodePageCursor = (cursor?: string): Row | undefined =>
  cursor
    ? decodeCursor(cursor, ([createdAt, id]) =>
        isISO8601(createdAt, { strict: true }) && isUUID(id)
          ? { createdAt: new Date(createdAt as string), id: id as string }
          : null,
      )
    : undefined;

/** Prisma arguments for one page in order of creation. */
export function pageByCreation(
  { limit, cursor }: PageQueryDto,
  direction: 'asc' | 'desc',
) {
  const after = decodePageCursor(cursor);
  const beyond = <T>(value: T) =>
    direction === 'asc' ? { gt: value } : { lt: value };
  return {
    after: after
      ? {
          OR: [
            { createdAt: beyond(after.createdAt) },
            { createdAt: after.createdAt, id: beyond(after.id) },
          ],
        }
      : {},
    orderBy: [{ createdAt: direction }, { id: direction }],
    // One more row tells whether another page exists.
    take: limit + 1,
  };
}

export function toPage<T extends Row>(rows: T[], limit: number) {
  const page = rows.slice(0, limit);
  const last = page.at(-1);
  return {
    page,
    nextCursor:
      last && rows.length > limit
        ? encodeCursor([last.createdAt.toISOString(), last.id])
        : null,
  };
}
