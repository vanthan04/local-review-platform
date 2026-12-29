# 11 — Business Rules & Domain Decisions

## 1. Place ownership and lifecycle
- A place is a platform/community record, not the private property of its creator.
- `createdById` records provenance, not exclusive ownership.
- Users may suggest edits; no user, including the creator, can directly overwrite the name, address or coordinates of a published place.
- Place deletion should normally be archival/moderation, not hard deletion.
- Deleting a creator account must not automatically delete a published place or its community reviews.
- Keep an audit trail for moderator decisions and important place changes.

## 2. Place types
A place is not necessarily a business. Support categories such as food/drink, cafe, public space, attraction, library/study, entertainment, shopping and other.
- Do not require phone, website, opening hours or business owner fields.
- Keep optional attributes optional.
- Do not create a separate business-management domain in MVP.

## 3. Place status
Suggested lifecycle:
- `PENDING`: submitted and awaiting moderation. Every new place starts here during the initial beta.
- `PUBLISHED`: visible in public discovery.
- `REJECTED`: rejected with an internal reason; user may be informed safely.
- `ARCHIVED`: no longer active/visible in ordinary discovery.
Only authorized moderators/admins may change moderation status:
- `PENDING` → `PUBLISHED` (approve) or `REJECTED` (a reason is required).
- `REJECTED` → `PUBLISHED`, for example after an appeal.
- `PUBLISHED` → `ARCHIVED` (a reason is required) and `ARCHIVED` → `PUBLISHED` (restore).

## 4. Place edits
- The creator can edit their submission directly while it is `PENDING`.
- For `PUBLISHED` places, name, address and coordinate changes require an edit suggestion, which any authenticated user can submit.
- The creator can still edit the description and category of a published place directly.
- A user has at most one undecided suggestion per place. Approving it changes the place, unless a suggested field changed in the meantime.
- Moderators can edit any place directly, with a reason.
- Moderator decisions should record actor, timestamp, fields changed and reason.
- A place with many reviews should not be silently merged or deleted.

## 5. Review rules
- One active review per user per place.
- Review text and photos are optional/independent; rating is required.
- Rating must be an integer from 1 to 5.
- Users can edit or remove their own review.
- Moderators can change a review's status but not its rating or text:
  - `PUBLISHED` → `HIDDEN` or `REMOVED`.
  - `HIDDEN` → `PUBLISHED` (restore) or `REMOVED`.
  - `REMOVED` is final in the MVP.
- The author can still see and delete a hidden or removed review, but cannot edit it. It still counts as their one review for that place, even after they delete it.
- Hidden, removed or deleted reviews do not contribute to public rating aggregates.
- A user cannot review a place they created. Enforce this in the backend.
- Do not claim a review is verified unless there is a real verification mechanism.

## 6. Rating display
- Display average rating together with review count.
- Do not overstate confidence when there are very few reviews.
- Consider showing a “New” or “Not enough reviews” state when review count is low.
- Define rounding consistently (for example, one decimal place).
- Keep aggregate calculation and review status transitions transactionally consistent.

## 7. Favorites and contributions
- Favorite is private to the user unless explicitly made public in a future feature.
- Removing a favorite must not affect the place.
- Contribution statistics should distinguish submitted, published and rejected contributions.

## 8. Reports and moderation
- A report is a moderation signal, not proof of wrongdoing.
- Prevent report flooding with rate limits and duplicate handling.
- Moderators should see enough context to make a decision.
- Keep a record of resolution and reason.
- Record every moderator/admin action in the append-only `ModerationAction` log: actor, target, before/after values, reason and time.
- Provide an appeal/contact path if content is rejected or removed.

## 9. Account deletion
- Require re-authentication, then revoke all sessions.
- Remove email, password hash, linked OAuth identities, reset tokens, display name, avatar and bio. Replace the username with a generated value.
- Delete favorites, the avatar file and unattached media.
- Keep places, reviews, their photos and moderation history, shown as contributed by “Người dùng đã xóa” (deleted user).
- Deletion cannot be undone. The same email can register again as a new account.
- Confirm keeping anonymized contributions with legal review before public launch.

## 10. Confirmed decisions
Confirmed on 2026-12-28:
- Self-reviews are prohibited.
- New places are always `PENDING` during the initial beta; no user can publish directly.
- Edit suggestions are required for name, address and coordinate changes to published places.
- Place owners and business representatives have no special role in the MVP.
