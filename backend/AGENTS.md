# Backend notes for coding agents

Read `../local-review-map-plans/local-review-map-plans/docs/10-ai-agent-development-rules.md` first.

- NestJS 12, Prisma 7 and Vitest. The project is ESM: relative imports end in `.js`, and mocks use `vi.fn()`.
- `src/app.setup.ts` holds the HTTP configuration shared by the server and the e2e tests.
- Throw Nest HTTP exceptions with `{ code, message }` when a stable error code is needed; `AllExceptionsFilter` adds the rest.
- Every route needs an access token unless it is marked `@Public()`. Read the actor with `@CurrentUser()`. Limit a route to roles with `@Roles()`.
- Extend `PeriodicTask` for repeated work. Close clients in `onApplicationShutdown`, which runs after the last request; `onModuleDestroy` runs before.
- Write a `ModerationAction` in the same transaction as every change by a moderator or admin.
- `ReviewsService` recalculates `average_rating` and `review_count` from the reviews, with the place row locked. Do the same in every change to a review or its status.
- `src/generated/` is Prisma output: run `npm run db:generate`, never edit it.
- `places.location` is set by a database trigger from `latitude` and `longitude`. CHECK constraints, the partial unique review index, and `place_search_text` with its index exist only in the SQL migrations, so keep them when changing those tables.
- Prisma is pinned to 7.10.1 because `@prisma/client` 8 was not published as stable when the project started. The `overrides` in `package.json` replace vulnerable transitive packages of the Prisma CLI.
