# Local Review Map API

NestJS + Prisma + PostgreSQL/PostGIS. See the [root README](../README.md) for setup.

| Command | Purpose |
|---|---|
| `npm run start:dev` | Run with reload |
| `npm test` | Unit tests |
| `npm run test:e2e` | Tests against a real database and photo storage (`docker compose up -d --wait db storage`), using the database `local_review_map_test` by default. It is created and migrated automatically; set `TEST_DATABASE_URL` to use another one ending in `_test` |
| `npm run lint`, `npm run typecheck`, `npm run format:check` | Static checks |
| `npm run user:set-role -- <username or email> MODERATOR` | Set a role: `USER`, `MODERATOR` or `ADMIN` |
| `docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < prisma/metrics.sql` | Show active users, retention, events, app errors and contributions (in Git Bash) |
| `npm run db:migrate:dev` | Create and apply a migration in development |
| `npm run db:migrate:deploy` | Apply existing migrations |
