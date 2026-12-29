# 08 — Deployment & DevOps Plan

## 1. Environments
- Local: Docker Compose with PostgreSQL/PostGIS and backend.
- Development: shared test backend/database and test S3 bucket.
- Staging: production-like configuration for QA.
- Production: isolated database, storage and secrets.

The first server is described in `deploy/README.md`. No provider is chosen yet.

## 2. Docker
Provide:
- Backend Dockerfile (multi-stage build).
- Docker Compose for local PostgreSQL with PostGIS and backend.
- Health checks.
- Persistent local database volume.
- Separate migration command; do not silently run destructive migrations on app startup.

## 3. CI pipeline
On pull request:
1. Install dependencies with lockfile.
2. Lint and format check.
3. Type check.
4. Unit tests.
5. Build backend.
6. Validate Prisma schema and migration.
7. Flutter analyze and tests.
8. Build Android debug artifact or run configured build checks.

On main/release:
- Build immutable artifact/image.
- Deploy to staging.
- Run smoke tests.
- Require approval before production deployment.

## 4. Secrets and configuration
Examples:
- `DATABASE_URL`
- `JWT_ACCESS_SECRET`
- OAuth client IDs/secrets
- `SMTP_URL` and `MAIL_FROM` for password reset email
- `TRUSTED_PROXY_HOPS`, so rate limits see the real client IP
- S3 bucket/region/credentials or workload identity (`S3_*`). Keep the bucket private, and add a lifecycle rule that deletes `uploads/` after one day
- Map SDK/API keys
- CORS origins
- App environment and public API base URL

Never commit secrets. Use platform secret storage. Restrict map keys by app/package/bundle ID and API usage where supported.

## 5. Database operations
- Automated backups.
- Test restore procedure. Tried locally with PostGIS and all migrations, into an empty database without extra steps:
  ```sh
  pg_dump -Fc "$DATABASE_URL" > backup.dump
  pg_restore --exit-on-error -d "$EMPTY_DATABASE_URL" backup.dump
  ```
  Photos are not part of it: use versioning or replication of the bucket.
- Apply migrations as a controlled release step.
- Monitor connection pool and slow queries.
- Ensure PostGIS extension exists before spatial migrations.

## 6. Storage operations
- Separate development and production buckets.
- Restrict write access. The API needs to read, write and delete objects and to list the bucket: without `s3:ListBucket`, S3 reports a missing upload as a permission error.
- Validate upload content server-side.
- Define object lifecycle and orphan cleanup.
- Configure image delivery and cache headers.
- Avoid exposing private objects through unrestricted public ACLs.

## 7. Observability
- Structured application logs with request ID.
- Error tracking for backend and Flutter.
- Health/readiness endpoints.
- Metrics: request latency, error rate, database latency, upload failures.
- Alert on repeated failures and database/storage availability.

## 8. Release checklist
- Environment variables configured.
- Migrations reviewed and backed up.
- S3 permissions verified.
- Map keys restricted.
- CORS and rate limits configured.
- Smoke tests pass.
- Rollback procedure documented.
- Privacy policy and support contact available.
