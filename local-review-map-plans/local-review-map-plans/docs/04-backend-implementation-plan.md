# 04 — Backend Implementation Plan

## 1. Stack and architecture
- NestJS + TypeScript.
- Prisma ORM.
- PostgreSQL + PostGIS.
- REST API under `/api/v1`.
- Modular monolith; no microservices for MVP.
- Swagger/OpenAPI generated from DTOs and decorators.
- Configuration validated at startup.

## 2. Suggested modules
- `auth`: registration, login, OAuth, refresh, logout, password reset.
- `users`: profile, current-user endpoints and account deletion.
- `categories`: public category listing.
- `places`: CRUD, status, duplicate checks, place images, edit suggestions.
- `map`: nearby and viewport queries.
- `reviews`: create/update/delete/list and rating summary.
- `favorites`: save/unsave/list.
- `media`: presigned upload, confirmation and deletion.
- `reports`: submit and list reports.
- `moderation`: moderator/admin actions and audit trail.
- `database`: Prisma service and migrations.
- `common`: guards, decorators, filters, pipes and shared utilities.

## 3. Module implementation order
1. Foundation: config, Prisma, health endpoint, Swagger, exception format.
2. Auth and users.
3. Categories.
4. Places and media.
5. Map queries with PostGIS.
6. Reviews and rating aggregation.
7. Favorites.
8. Reports and moderation, including the audit log.
9. Rate limiting and operational hardening.

## 4. Security requirements
- Hash passwords using Argon2id or bcrypt with an appropriate work factor.
- Short-lived access tokens and rotating refresh tokens stored hashed in `RefreshSession`; reuse of a rotated token revokes its whole family.
- Store password reset tokens hashed, single-use and short-lived; a successful reset revokes all sessions.
- Verify Google ID tokens on the backend. Do not automatically link a Google identity to an existing password account.
- Validate all DTOs; reject unknown fields where appropriate.
- Apply authentication and ownership checks at service level.
- Never trust `userId` from request body; derive actor from JWT.
- Restrict place updates to the creator or moderator/admin, and review updates to the author; only moderators/admins can change a review's status.
- Rate-limit authentication, review creation, reports and media presigning.
- Validate uploaded file type, size and ownership.
- Keep secrets in environment/secret manager; never commit `.env`.
- Avoid exposing private storage keys or sensitive user location.
- Use safe error messages and structured logs without tokens or passwords.

## 5. Place rules
- New submissions are always PENDING during the initial beta; there is no trusted-user bypass.
- Check for likely duplicates by nearby coordinates and normalized name.
- Return similar published candidates with 409; accept the submission when the client resends it with a duplicate acknowledgement. Do not auto-merge.
- Do not reveal pending places to the submitter; show pending matches to moderators instead.
- Only PUBLISHED places are visible in public discovery.
- The creator can edit a PENDING place directly.
- Name, address and coordinate changes to a PUBLISHED place require an edit suggestion. Its creator can edit other fields directly.
- Approving a suggestion updates the place, `normalizedName` and `location` in one transaction.

## 6. Review rules
- Rating integer 1–5; text is optional.
- Reject reviews from the place's creator.
- One active review per user/place.
- Only author can edit/delete their review; moderators can hide, restore or remove it through the moderation endpoint, not edit it.
- Apply the status transitions in `11-business-rules.md` section 5 and update the rating aggregate in the same transaction.
- Only eligible published reviews affect aggregate rating.
- Add pagination and sorting (`newest`, `highest`, `lowest`) first; `helpful` can wait until reactions exist.

## 7. Media flow
1. Authenticated client requests presigned upload URL with intended media type and size.
2. Backend validates policy, creates a PENDING `Media` row and returns its ID with a short-lived URL.
3. Client uploads directly to S3.
4. Client calls confirmation endpoint.
5. Backend verifies object metadata and ownership, then marks the media CONFIRMED.
6. Client sends `mediaIds` when creating the place or review; backend links them and marks them ATTACHED in the same transaction.
7. Avatars use the same flow with purpose `AVATAR` and are linked through `PATCH /users/me`. Replacing or removing an avatar releases the old media for cleanup.
8. Cleanup expired, unattached media with a scheduled job later.

## 8. Moderation audit
- Write a `ModerationAction` row in the same transaction as every moderator/admin change; if the audit write fails, the change fails.
- Expose no endpoint that updates or deletes audit rows.

## 9. API conventions
- Consistent success response and error format.
- Use DTO validation and explicit response DTOs.
- Pagination: `page`, `limit` or cursor pagination; cap maximum page size.
- Dates in ISO 8601 UTC.
- Coordinates use decimal degrees; radius uses meters.
- Include request IDs in logs and error responses.
- Document authorization requirements in Swagger.

## 10. Backend quality gates
- Unit tests for service business rules.
- Integration tests against a real PostgreSQL/PostGIS test database.
- Migration tested from empty database.
- Swagger generated and reviewed.
- No secrets in repository.
- Ownership and role checks tested.
