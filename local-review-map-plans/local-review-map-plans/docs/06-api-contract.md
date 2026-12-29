# 06 — API Contract

Base URL: `/api/v1`

## 1. Conventions
- JSON request/response.
- UUID identifiers.
- ISO 8601 UTC timestamps.
- Bearer access token for protected endpoints.
- `limit` capped (for example, maximum 50).
- Coordinates are decimal degrees; `radius` is meters.
- Return consistent errors: `{ "statusCode": 400, "code": "VALIDATION_ERROR", "message": "...", "requestId": "..." }`.

## 2. Authentication
### POST `/auth/register`
Request:
```json
{ "email": "user@example.com", "password": "StrongPassword1!", "username": "local_explorer", "displayName": "Local Explorer" }
```
Returns 201 with the same shape as login. Passwords have 8–128 characters. Usernames are stored in lower case and match `^[a-z0-9_]{3,30}$`. Returns 409 `EMAIL_ALREADY_USED` or `USERNAME_ALREADY_USED`.
### POST `/auth/login`
Request:
```json
{ "email": "user@example.com", "password": "StrongPassword1!" }
```
Response (representative):
```json
{ "accessToken": "...", "refreshToken": "...", "user": { "id": "uuid", "email": "user@example.com", "username": "local_explorer", "displayName": "Local Explorer", "bio": null, "role": "USER", "createdAt": "2026-12-28T00:00:00Z" } }
```
`user` has the same shape as `GET /users/me`. Returns 401 `INVALID_CREDENTIALS`. Access tokens last 15 minutes and refresh tokens 30 days.
### POST `/auth/google`
Available only when Google OAuth is configured. Request:
```json
{ "idToken": "..." }
```
Returns the same shape as login, creating an account on first sign-in. Returns 409 `ACCOUNT_EXISTS` if the email already belongs to a password account; the user signs in with their password instead.
### POST `/auth/forgot-password`
Request:
```json
{ "email": "user@example.com" }
```
Always returns 202 with the same body, whether or not the account exists. The email contains a single-use code, valid for 30 minutes, that the user enters in the app.
### POST `/auth/reset-password`
Request:
```json
{ "token": "...", "newPassword": "StrongPassword2!" }
```
Returns 204 and revokes all existing sessions. Returns 422 `RESET_TOKEN_INVALID` if the token is invalid, used or expired.
### POST `/auth/refresh`
Request:
```json
{ "refreshToken": "..." }
```
Returns a new `accessToken` and `refreshToken`. Each refresh token works once: reusing one revokes the whole session, and returns 401 `REFRESH_TOKEN_INVALID`.
### POST `/auth/logout`
Send the `refreshToken` in the body; no access token is needed. Revokes that session and returns 204, also for an unknown token.

## 3. Categories
### GET `/categories`
Returns active categories sorted by `sortOrder`.

## 4. Places
### GET `/places`
Lists published places around a position. Public. This replaced GET `/places/nearby` in week 5.

Query:
- `latitude`, `longitude`: required; distances are measured from here.
- `radius`: meters, at most 20000. Everywhere when left out.
- `q`: at most 100 characters. Every word must start a word of the name or address; accents, case and punctuation do not matter. Words after the tenth are ignored.
- `categoryId`, `minRating`.
- `sort`: `nearest` (default) or `newest`.
- `limit` (default 20, at most 50) and `cursor`, with the same other values as the previous page.

Returns `{ "items": [...], "nextCursor": "..." }`. Each item has `id`, `name`, `address`, `latitude`, `longitude`, `category`, `averageRating`, `reviewCount`, `distanceMeters` and `thumbnailUrl` (the first image, expiring, or null). `nextCursor` is null on the last page.
### GET `/places/map`
Query: `north`, `south`, `east`, `west`, optional `q`, `categoryId`, `minRating` as in GET `/places`, `limit` (default and maximum 300). Public. Returns published places as `{ "items": [{ "id", "name", "latitude", "longitude" }], "truncated": false }`. When there are too many, the most reviewed places are returned and `truncated` is true. `west` is greater than `east` when the area crosses the 180th meridian. An area over 5 degrees high or wide returns 422 `LOCATION_QUERY_INVALID`.
### GET `/places/:placeId`
Returns place details, images with expiring URLs, and rating summary. Unpublished places return 404, except to their creator and to moderators.
### POST `/places`
Request:
```json
{ "name": "Example Cafe", "categoryId": "uuid", "description": "A quiet cafe", "address": "District 1, Ho Chi Minh City", "latitude": 10.7769, "longitude": 106.7009, "mediaIds": [] }
```
Returns the created place with status `PENDING`. `mediaIds` is optional and accepts at most 5 confirmed media owned by the caller. `clientRequestId` is an optional UUID chosen by the client: repeating a request with the same value returns the place it created. An unknown or inactive category returns 422 `CATEGORY_NOT_AVAILABLE`.

If similar published places exist, returns 409:
```json
{ "statusCode": 409, "code": "PLACE_POSSIBLE_DUPLICATE", "message": "...", "candidates": [{ "id": "uuid", "name": "Example Cafe", "address": "...", "distanceMeters": 18 }], "requestId": "..." }
```
To continue, resend the same request with:
```json
{ "duplicateAcknowledgement": { "candidateIds": ["uuid"], "reason": "Different cafe on the second floor" } }
```
The server repeats the check and returns 409 again if it finds a candidate not listed in `candidateIds`. Candidates are published places within 150 m whose normalized name is similar; the name must match more closely when the category differs.
### PATCH `/places/:placeId`
Only the creator. The creator can change any submitted field while the place is `PENDING`. Once it is `PUBLISHED`, a creator request that changes `name`, `address`, `latitude` or `longitude` returns 422 `EDIT_SUGGESTION_REQUIRED`. Creators cannot edit `REJECTED` or `ARCHIVED` places. Moderators use the moderation endpoint in section 9.
### POST `/places/:placeId/edit-suggestions`
Any authenticated user, for `PUBLISHED` places only. Request, with at least one changed field:
```json
{ "changes": { "name": "Example Cafe & Books" }, "note": "The sign changed last month" }
```
`changes` accepts `name`, `address`, `latitude` and `longitude`; coordinates must be sent together. Returns 201 with `id`, `status` (`PENDING`) and `changes`, reduced to the fields that differ from the place. Returns 422 `NO_CHANGES` when nothing differs and 409 `EDIT_SUGGESTION_PENDING` while the user's earlier suggestion for this place is undecided. `note` has at most 500 characters. Rate limited.
### POST `/places/:placeId/report`
Request:
```json
{ "reason": "INCORRECT_INFORMATION", "description": "The location pin is inaccurate" }
```
`reason` is `INCORRECT_INFORMATION`, `DUPLICATE`, `CLOSED_OR_REMOVED`, `INAPPROPRIATE_CONTENT`, `SPAM` or `OTHER`. `description` (5 to 500 characters) is required only for `OTHER`. Returns 201 with `id` and `status`, and 409 `REPORT_ALREADY_EXISTS` while the user's earlier report of the same content is `OPEN` or `UNDER_REVIEW`. Only published content can be reported. Rate limited.

## 5. Reviews
### GET `/places/:placeId/reviews`
Published reviews of a published place. Public.

Query: `sort` (`newest` by default, `highest`, `lowest`; newer reviews come first among equal ratings), `limit` (default 20, at most 50) and `cursor`, with the same `sort` as the previous page.

Returns `{ "items": [...], "nextCursor": "..." }`. Each item has `id`, `rating`, `content`, `status`, `createdAt`, `author` (`id`, `username`, `displayName`, `avatarUrl`) and `images` (`mediaId`, `url`). Image links expire.

### GET `/places/:placeId/reviews/mine`
Returns `{ "review": {...}, "blockedBy": null }` for the signed-in user. `review` is null when there is none, and includes a review that a moderator hid. `blockedBy` is the error code that a new review would get (`SELF_REVIEW_NOT_ALLOWED` or `REVIEW_ALREADY_EXISTS`), or null.

### POST `/places/:placeId/reviews`
Request:
```json
{ "rating": 5, "content": "Friendly staff and a comfortable space.", "mediaIds": [] }
```
`rating` is required; `content` (at most 2000 characters) and `mediaIds` (at most 5) are optional. Returns 403 `SELF_REVIEW_NOT_ALLOWED` if the caller created the place, and 409 `REVIEW_ALREADY_EXISTS` if they already have an active review or a moderator hid or removed their earlier one, even if they deleted it since.
### PATCH `/reviews/:reviewId`
Only the review author. Takes the same fields, all optional. `mediaIds` is the complete list in order: images left out are deleted. Returns 403 if the review is `HIDDEN` or `REMOVED`. Moderators use the moderation endpoint in section 9.
### DELETE `/reviews/:reviewId`
Only the review author. Returns 204. Soft-deletes the review by setting `deletedAt` and deletes its images, except when a moderator hid or removed it.
### POST `/reviews/:reviewId/report`
Request:
```json
{ "reason": "SPAM", "description": "Repeated promotional content" }
```
Works like reporting a place. Returns 403 for the user's own review.

## 6. Favorites
- GET `/places/:placeId/favorite`: `{ "saved": true }`.
- POST `/places/:placeId/favorite`: returns 204, also when the place is already saved.
- DELETE `/places/:placeId/favorite`: returns 204, also when the place is not saved.
- GET `/users/me/favorites`: the last saved first, with `limit` (default 20, at most 50) and `cursor`. Items have the fields of the place list without `distanceMeters`, plus `savedAt`. Archived places are left out until they are published again.

## 7. Media
### POST `/media/presigned-url`
Request:
```json
{ "fileName": "place.jpg", "contentType": "image/jpeg", "fileSize": 1200000, "purpose": "PLACE_IMAGE" }
```
Response:
```json
{ "mediaId": "uuid", "uploadUrl": "https://...", "expiresAt": "2026-12-16T10:00:00Z" }
```
`contentType` is `image/jpeg`, `image/png` or `image/webp`; `fileSize` is at most 5 MB. PUT the file to `uploadUrl` with exactly this type and size within 10 minutes.
One user can have 50 uploads that are not attached to anything; more return 429 `RATE_LIMITED`. Unused uploads expire after 24 hours.
### POST `/media/confirm`
Request:
```json
{ "mediaId": "uuid" }
```
`purpose` is `PLACE_IMAGE`, `REVIEW_IMAGE` or `AVATAR`, and must match where the media is attached. Only confirmed, owned media can be attached to content, and only once; otherwise the API returns 422 `UPLOAD_NOT_CONFIRMED`. Confirming returns 422 `UPLOAD_NOT_FOUND` if the file is missing and `UPLOAD_INVALID` if it is not a supported image.

## 8. User
- GET `/users/me`
- PATCH `/users/me`
- DELETE `/users/me`
- GET `/users/me/places`
- GET `/users/me/reviews`
- GET `/users/me/stats`
- GET `/users/me/activity`

The lists of places and reviews contain what the signed-in user added, whatever its status, newest first, with `limit` and `cursor`. Places have the fields of the place list without `distanceMeters`, plus `status` and `createdAt`. Reviews have the fields in section 5 plus `place` (`id`, `name`). Deleted reviews are left out. The contributions of other users are not available.

### GET `/users/me/stats`
```json
{ "submittedPlaces": 7, "publishedPlaces": 4, "rejectedPlaces": 2, "reviews": 12 }
```
### GET `/users/me/activity`
What happened to the user's contributions, newest first, with `limit` and `cursor`. Each item has `id`, `type`, `createdAt`, `placeId`, `placeName` and `rating` (only for `REVIEW_RECEIVED`). `type` is `PLACE_APPROVE`, `PLACE_REJECT`, `PLACE_ARCHIVE`, `PLACE_RESTORE`, `PLACE_EDIT`, `REVIEW_HIDE`, `REVIEW_RESTORE`, `REVIEW_REMOVE`, `REVIEW_RECEIVED`, `SUGGESTION_APPROVED`, `SUGGESTION_REJECTED`, `REPORT_RESOLVED` or `REPORT_DISMISSED`. It never names the moderator or gives the internal reason. Clients must accept unknown types.
### PATCH `/users/me`
All fields are optional. Request:
```json
{ "displayName": "Local Explorer", "bio": "Coffee and quiet places", "avatarMediaId": "uuid" }
```
`avatarMediaId` must be confirmed, owned media with purpose `AVATAR`. Send `null` to remove the avatar.

### DELETE `/users/me`
Requires the current password. When Google sign-in is added, Google-only accounts will send a fresh `idToken` instead. Request:
```json
{ "password": "StrongPassword1!" }
```
Returns 204, or 422 `PASSWORD_INCORRECT`. At most 5 requests a minute. Effects are defined in `11-business-rules.md` section 9.

## 9. Moderation
Moderator/admin endpoints should be defined separately and guarded by role/permission:
- GET `/moderation/places?status=PENDING`
- PATCH `/moderation/places/:placeId/status`
- PATCH `/moderation/places/:placeId`
- GET `/moderation/edit-suggestions?status=PENDING`
- PATCH `/moderation/edit-suggestions/:suggestionId` (approve or reject; a reason is required to reject)
- GET `/moderation/reports?status=OPEN`
- PATCH `/moderation/reports/:reportId`
- PATCH `/moderation/reviews/:reviewId/status`
- GET `/moderation/actions?targetType=REVIEW&targetId=uuid` (admin only, paginated, read-only)

Lists take `limit` (default 20, at most 50) and `cursor`, and return `{ "items": [...], "nextCursor": "..." }`. Queues are oldest first. A `reason` is internal and has 5 to 500 characters.

### GET `/moderation/places`
Query: `status` (default `PENDING`). Each item has the fields of GET `/places/:placeId` plus `updatedAt`, `createdBy` (`id`, `username`, `displayName`), `duplicateJustification` and `similarPlaces`: up to 5 published or pending places within 150 m with a similar name, each with `status` and `distanceMeters`.
### PATCH `/moderation/places/:placeId/status`
Request:
```json
{ "status": "REJECTED", "reason": "Shows a private home", "updatedAt": "2026-12-28T08:00:00.000Z" }
```
`status` is `PUBLISHED` (from `PENDING`, `REJECTED` or `ARCHIVED`), `REJECTED` (from `PENDING`) or `ARCHIVED` (from `PUBLISHED`). `reason` is required unless the status is `PUBLISHED`. `updatedAt` is the value from the reviewed item. Returns 409 `PLACE_CHANGED` if the place was edited since then, and 409 `INVALID_STATUS_TRANSITION` if the current status does not allow the change.
### PATCH `/moderation/places/:placeId`
Changes `name`, `categoryId`, `description`, `address`, `latitude` or `longitude` of a place with any status. `reason` and `updatedAt` are required. Returns 409 `PLACE_CHANGED` as above and 422 `NO_CHANGES` when nothing differs.
### GET `/moderation/edit-suggestions`
Query: `status` (default `PENDING`). Each item has `changes`, `previousValues` (the same fields when it was submitted), `note`, `submittedBy`, `handledBy`, `handledAt`, `decisionReason` and `place` as it is now.
### PATCH `/moderation/edit-suggestions/:suggestionId`
Request: `{ "status": "APPROVED" }` or `{ "status": "REJECTED", "reason": "The sign still shows the old name" }`. Approving changes the place. Returns 409 `PLACE_CHANGED` if a suggested field of the place changed since the suggestion, or the place is no longer published, and 409 `INVALID_STATUS_TRANSITION` if the suggestion is already decided.
### GET `/moderation/reports`
Query: `status` (default `OPEN`). Each item has `targetType`, `reason`, `description`, `reporter`, `handledBy`, `handledAt` and the reported `place` or `review`. A reported review has its `place` and `isDeleted`.
### PATCH `/moderation/reports/:reportId`
Request: `{ "status": "RESOLVED", "reason": "Hid the review" }`. `status` is `UNDER_REVIEW` (from `OPEN`), `RESOLVED` or `DISMISSED` (from `OPEN` or `UNDER_REVIEW`; `reason` required). This does not change the reported content.
### GET `/moderation/actions`
Query: `targetType`, `targetId`, `actorId`, all optional. Newest first.
### PATCH `/moderation/reviews/:reviewId/status`
Request:
```json
{ "status": "HIDDEN", "reason": "Contains a private phone number" }
```
`status` is `PUBLISHED`, `HIDDEN` or `REMOVED`; `reason` is required. Returns 409 `INVALID_STATUS_TRANSITION` if the transition is not allowed by `11-business-rules.md` section 5.

Every moderation write records a `ModerationAction`.

## 10. Telemetry
Public: the app sends no access token. Both return 204 and ignore an `id` that they already have. At most 30 requests a minute.
### POST `/telemetry/events`
```json
{ "installId": "uuid", "platform": "ios", "appVersion": "1.0.0", "events": [{ "id": "uuid", "name": "place_detail_viewed", "properties": { "placeId": "uuid" } }] }
```
1 to 50 events. `platform` is `android`, `ios` or `other`. `name` is one of the events in `17-analytics-and-product-metrics.md`; `properties` may have `placeId`, `categoryId` and `resultCount`.
### POST `/telemetry/errors`
```json
{ "installId": "uuid", "platform": "ios", "appVersion": "1.0.0", "id": "uuid", "type": "StateError", "stack": "#0 ..." }
```

## 11. Contract rules
- Text with a zero byte or half a surrogate pair returns 400 `VALIDATION_ERROR` in every field.
- Final DTOs and response shapes must be reflected in Swagger.
- Do not expose storage secrets or permanent private object URLs.
- Do not accept actor user IDs from client payloads.
- Return 401 for unauthenticated, 403 for unauthorized, 404 for inaccessible/missing resources where appropriate, 409 for uniqueness/duplicate conflicts, 422 for semantically invalid submissions.
