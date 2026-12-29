import { Injectable } from '@nestjs/common';
import {
  decodePageCursor,
  type PageQueryDto,
  toPage,
} from '../common/paging.js';
import { PrismaService } from '../database/prisma.service.js';
import { Prisma } from '../generated/prisma/client.js';
import { ActivitiesDto, ActivityDto } from './activity.dto.js';

/** What happened to the user's contributions. Derived, so nothing is stored. */
@Injectable()
export class ActivityService {
  constructor(private readonly prisma: PrismaService) {}

  /** Newest first. Never includes who decided, or the internal reason. */
  async list(userId: string, query: PageQueryDto): Promise<ActivitiesDto> {
    const after = decodePageCursor(query.cursor);
    const rows = await this.prisma.$queryRaw<ActivityDto[]>`
      SELECT id, type, "createdAt", "placeId", "placeName", rating
      FROM (
        SELECT a.id, 'PLACE_' || a.action AS type, a.created_at AS "createdAt",
          p.id AS "placeId", p.name AS "placeName", NULL::int AS rating
        FROM moderation_actions a
        JOIN places p ON p.id = a.target_id
        WHERE a.target_type = 'PLACE'
          AND a.action IN ('APPROVE', 'REJECT', 'ARCHIVE', 'RESTORE', 'EDIT')
          AND p.created_by_id = ${userId}::uuid AND p.deleted_at IS NULL
        UNION ALL
        SELECT a.id, 'REVIEW_' || a.action, a.created_at, p.id, p.name, NULL
        FROM moderation_actions a
        JOIN reviews r ON r.id = a.target_id
        JOIN places p ON p.id = r.place_id
        WHERE a.target_type = 'REVIEW'
          AND a.action IN ('HIDE', 'RESTORE', 'REMOVE')
          AND r.user_id = ${userId}::uuid
        UNION ALL
        SELECT r.id, 'REVIEW_RECEIVED', r.created_at, p.id, p.name, r.rating
        FROM reviews r
        JOIN places p ON p.id = r.place_id
        WHERE p.created_by_id = ${userId}::uuid AND p.deleted_at IS NULL
          AND r.status = 'PUBLISHED' AND r.deleted_at IS NULL
        UNION ALL
        SELECT s.id, 'SUGGESTION_' || s.status, s.handled_at, p.id, p.name, NULL
        FROM place_edit_suggestions s
        JOIN places p ON p.id = s.place_id
        WHERE s.submitted_by_id = ${userId}::uuid
          AND s.status <> 'PENDING' AND s.handled_at IS NOT NULL
        UNION ALL
        SELECT t.id, 'REPORT_' || t.status, t.handled_at, p.id, p.name, NULL
        FROM reports t
        LEFT JOIN reviews r ON r.id = t.review_id
        JOIN places p ON p.id = COALESCE(t.place_id, r.place_id)
        WHERE t.reporter_id = ${userId}::uuid
          AND t.status IN ('RESOLVED', 'DISMISSED') AND t.handled_at IS NOT NULL
      ) activity
      ${
        after
          ? Prisma.sql`WHERE ("createdAt", id) < (${after.createdAt}, ${after.id}::uuid)`
          : Prisma.empty
      }
      ORDER BY "createdAt" DESC, id DESC
      LIMIT ${query.limit + 1}`;
    const { page, nextCursor } = toPage(rows, query.limit);
    return { items: page, nextCursor };
  }
}
