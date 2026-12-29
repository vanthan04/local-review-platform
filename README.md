# Local Review Map

[![CI](https://github.com/vanthan04/local-review-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/vanthan04/local-review-platform/actions/workflows/ci.yml)

Community-driven discovery and review of local places.

- `backend/` — NestJS API
- [`mobile/`](mobile/README.md) — Flutter app
- [`deploy/`](deploy/README.md) — beta server
- [`legal/`](legal/README.md) — drafts of the terms and privacy notice
- [`local-review-map-plans/`](local-review-map-plans/local-review-map-plans/README.md) — product and technical plans

## Run locally

Requires Node.js 24 and Docker.

```sh
docker compose up -d --wait db
docker compose run --rm migrate
docker compose up -d --build --wait backend
```

- API: http://localhost:3000/api/v1
- Swagger: http://localhost:3000/api/docs
- Local mailbox (password reset email): http://localhost:8025
- Photo storage (S3-compatible, SeaweedFS): http://localhost:8333
- Readiness: http://localhost:3000/api/v1/health/ready

To run the API outside Docker, run `docker compose up -d --wait db mail storage`, stop the `backend` container, copy `backend/.env.example` to `backend/.env`, then in `backend/` run `npm ci`, `npm run db:generate` and `npm run start:dev`.

Upload and image links point to `localhost:8333`. For the Android emulator, start the API with `S3_PUBLIC_ENDPOINT=http://10.0.2.2:8333` in the environment.

To try the map, add 80 made-up places around Ho Chi Minh City to the local database:

```sh
docker compose exec -T db psql -U local local_review < backend/prisma/sample-places.sql
```

New places stay hidden until a moderator approves them. Make a registered account a moderator with:

```sh
docker compose exec backend node dist/cli/set-role.js <username or email> MODERATOR
```

Then open Profile → Moderation in the app, or use the `moderation` endpoints in Swagger.

After pulling new migrations, run `docker compose build migrate` before `docker compose run --rm migrate`.

## CI

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push to `main` and on pull requests. It checks and tests the API with a real database and photo storage, tests the app, runs the app's data layer against the API, and builds an Android debug app.
