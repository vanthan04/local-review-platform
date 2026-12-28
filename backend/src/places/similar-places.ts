import { Prisma } from '../generated/prisma/client.js';

export const DUPLICATE_RADIUS_METERS = 150;

/** SQL condition: the name of a row in `places` resembles `name`. */
export const hasSimilarName = (name: Prisma.Sql, categoryId: Prisma.Sql) =>
  Prisma.sql`(
    similarity(normalized_name, ${name})
      >= CASE WHEN category_id = ${categoryId} THEN 0.3 ELSE 0.5 END
    OR ' ' || normalized_name || ' ' LIKE '% ' || ${name} || ' %'
    OR ' ' || ${name} || ' ' LIKE '% ' || normalized_name || ' %'
  )`;
