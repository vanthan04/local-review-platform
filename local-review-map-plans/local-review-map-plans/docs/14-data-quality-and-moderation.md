# 14 — Data Quality & Moderation

## 1. Quality objectives
The map should prioritize useful, current and trustworthy place information rather than raw record count.

## 2. Duplicate place prevention
At submission:
1. Normalize place name.
2. Validate category and coordinates.
3. Search for nearby published and pending places. Show pending matches only to moderators.
4. Compare normalized name and distance.
5. Return possible published matches to the user.
6. Let user open an existing place or continue with a justification, which is stored for moderators.
7. Route uncertain cases to moderation.

Do not merge automatically based only on distance; neighboring businesses can be close together.

## 3. Content rules
Define community guidelines covering:
- Relevant first-hand experience.
- No harassment, hate, threats or doxxing.
- No spam, impersonation or undisclosed promotion.
- No private personal information.
- No copyrighted images without permission.
- No knowingly false or malicious location claims.

## 4. Review quality
- Require a rating; text is optional.
- Apply sensible text length limits.
- Rate-limit review creation and edits.
- Detect repeated identical content with simple heuristics.
- Do not label a review “verified” without evidence.
- Make review recency visible.

## 5. Image quality and safety
- Limit number and size of images per submission.
- Accept a defined set of image formats.
- Strip EXIF GPS metadata before public serving where feasible.
- Provide report/removal workflow for inappropriate images.
- Use thumbnails and optimized variants for mobile performance.

## 6. Moderation workflow
- Queue pending places, edit suggestions and reported content.
- Moderator can approve, reject, hide, restore or archive according to permissions.
- Require a reason for consequential actions.
- Record moderator, timestamp, target, action, before/after values and reason in `ModerationAction`.
- The audit log is append-only; nobody can edit or delete entries through the application.
- Provide user-facing status where appropriate.

## 7. MVP moderation operations
- The operator assigns the moderator and admin roles with the `set-role` command on the server, so no endpoint can grant a role. The audit row names the changed user as the actor and gives the command line as the reason.
- Moderator can view pending places, pending edit suggestions and open reports.
- Moderator can change status and add internal reason.
- Normal users cannot access moderation endpoints.
- The app has a moderation screen in the profile of moderators and admins: decide pending places and suggestions, close reports, archive reported places and hide reported reviews. Restoring content, removing reviews, editing places directly and reading the audit log use Swagger.

## 8. Abuse and escalation
Define escalation for threats, personal data exposure, illegal content and repeated abuse. Provide a support contact and response process before public beta.
