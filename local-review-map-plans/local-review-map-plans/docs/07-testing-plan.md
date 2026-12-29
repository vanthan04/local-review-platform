# 07 — Testing Plan

## 1. Test levels
- Unit: pure functions, validators, service business rules, providers/notifiers.
- Integration: NestJS modules with PostgreSQL/PostGIS and storage adapter mocks or test bucket.
- API/E2E: complete HTTP workflows.
- Flutter widget: forms, cards, loading/empty/error states.
- Device testing: GPS permissions, camera/gallery, map rendering and upload.
- Manual exploratory: usability and real-world location accuracy.

## 2. Backend test matrix
### Auth
- Valid/invalid credentials.
- Duplicate email/username.
- Expired and revoked refresh token.
- Refresh-token rotation; replay revokes the token family.
- Password reset token is single-use, expires and revokes sessions.
- Forgot-password response does not reveal whether an account exists.
- Google sign-in rejects invalid ID tokens and does not link to an existing password account.
- Account deletion requires re-authentication, revokes sessions and anonymizes personal data while keeping places and reviews.
- Protected endpoint without token.
### Places
- Valid create.
- Invalid coordinates/category.
- Duplicate candidate detection returns 409; resubmission with an acknowledgement succeeds.
- A new candidate missing from the acknowledgement returns 409 again.
- Pending matches are not revealed to the submitter.
- Pending place not visible publicly.
- User cannot edit another user's place.
- Creator can edit a pending place but not the name, address or coordinates of a published one.
- Approved edit suggestion updates the place; rejected suggestion leaves it unchanged.
- Moderator can process pending submission.
### Geospatial
- Nearby returns only records within radius.
- Distance ordering is correct.
- Viewport bounds are respected.
- Invalid bounds and excessive limits rejected.
- Spatial index is used for representative query plans.
### Reviews
- Rating boundaries 1 and 5 accepted; 0 and 6 rejected.
- Duplicate active review prevented.
- Rating-only review accepted.
- Review of a place created by the same user rejected.
- User cannot edit another user's review.
- Aggregate recalculated after create/edit/delete/hide.
- Hidden or removed review excluded from public list and aggregate; restoring a hidden review includes it again.
- Moderator cannot edit another user's rating or text.
- Author cannot edit a hidden or removed review, or replace it by deleting it and posting again.
- Removed review cannot be restored.
### Media
- Unsupported MIME rejected.
- Oversized file rejected.
- Expired presigned URL handled.
- User cannot attach another user's media.
- Unconfirmed or already attached media rejected.
- Expired, unattached media is eligible for cleanup.
- Media with the wrong purpose rejected.
- Avatar can be set, replaced and removed; the old file becomes eligible for cleanup.
### Reports/moderation
- Duplicate/report rate limit.
- Valid report accepted.
- Unauthorized user cannot moderate.
- Every moderation change writes one audit row with actor, target, before/after values and reason.
- A failed audit write rolls back the change.
- Only admins can read the audit log, and no endpoint can change it.

## 3. Flutter test matrix
- Login validation and API error.
- Token refresh and logout.
- Location permission granted/denied/permanently denied.
- Map with no results and map load failure.
- Search debounce and stale response handling.
- Marker/card synchronization.
- Add place draft survives upload failure.
- Duplicate warning lets the user open a candidate or continue with a reason.
- Analytics events fire once and contain no prohibited properties.
- Review validation and photo retry.
- Favorite optimistic update rollback on API failure.

## 4. Performance and security checks
- Map endpoints tested with realistic place density.
- Pagination enforced.
- Rate limits on sensitive endpoints.
- No tokens, passwords or exact private user coordinates in logs.
- Upload limits enforced server-side.
- Database backups and restore tested before public beta.

Measured on 2026-12-29 on a development PC, through the API, with 100,000 places (60 % around one city) and 10 requests at a time. 95 % of the answers took at most:

| Request | Time |
|---|---|
| List, nearest first | 47 ms |
| List with a text search | 60 ms |
| List within 2 km | 113 ms |
| Map of a few streets | 47 ms |
| Map of a whole city | 175 ms |

`test/places-search.e2e-spec.ts` checks that these queries can use the spatial indexes, and `test/robustness.e2e-spec.ts` that unusual input never causes a server error.

## 5. Release gates
- All P0 acceptance criteria pass.
- No unresolved critical/high security defects.
- Database migration succeeds from clean state.
- Android release build installs and completes smoke tests.
- Crash/error reporting configured.
- Privacy policy and location/photo permission explanations available.
- Beta feedback channel established.
