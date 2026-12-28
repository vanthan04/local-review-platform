# 01 — Product Requirements Document

## 1. Product summary
Local Review Map is a community-powered mobile application for discovering places on a map and sharing first-hand experiences. Users can find nearby places, view community reviews and photos, contribute missing places, write reviews, and save places.

The product is not intended to replace Google Maps. The map is the primary discovery interface; the differentiated value is locally contributed place information and useful community experiences.

## 2. Problem statement
People often struggle to discover lesser-known or context-specific places, judge whether a place suits their needs, and find recent first-hand experiences. Existing map/search services may contain listings but do not always surface the kind of community context a user is looking for.

## 3. Goals
- Make nearby place discovery quick and understandable.
- Let users contribute a place with accurate coordinates and basic information.
- Let users publish useful ratings, text and photos.
- Establish baseline trust through reporting and moderation.
- Validate whether a focused local community will contribute and return.

## 4. Non-goals for MVP
- Replacing turn-by-turn navigation.
- Building a business management/booking platform.
- Direct messages, group chat or a full social network.
- AI recommendation or AI review moderation.
- Payments, ads or monetization.
- Complex loyalty, points marketplace or leaderboards.
- Nationwide data ingestion.

## 5. Target users
### Local explorers
Want to discover places nearby, including less-known locations.
### Students and remote workers
Look for cafes, study-friendly places and affordable food.
### Local contributors
Know their neighborhood and want to share useful places and experiences.
### Visitors
Need community context before visiting an unfamiliar area.

## 6. MVP scope
### P0 — required
- Email registration/login, logout, token refresh.
- Google sign-in if credentials and platform setup are available.
- User profile and profile editing, including an avatar.
- Account deletion from within the app.
- Explore map, current location, category filters and place markers.
- Nearby places query using geographic radius or map bounds.
- Search places by name and relevant text.
- Place detail with address, category, images, rating summary and reviews.
- Submit a place with name, category, coordinates, address and optional photos.
- Duplicate-place warning/check; the user can continue after giving a reason.
- Suggest a correction to a published place.
- Create, edit and delete own review.
- One active review per user per place.
- Favorite/unfavorite and saved places list.
- Report a place or review.
- Basic admin/moderator moderation workflow.
- Basic analytics events and crash/error reporting.
### P1 — after core MVP
- Review reactions/likes.
- Lightweight activity feed.
- Push notifications.
- Contribution statistics and badges.
- Follow users and curated collections.
### P2 — later
- Personalized recommendations.
- AI spam/anomaly detection.
- Check-in verification.
- Web administration portal and richer analytics.

## 7. Core user journeys
### Discover a place
Open Explore → grant location permission or choose map area → browse markers/list → apply category/filter → open place detail → inspect reviews/photos.
### Add a place
Tap Contribute → enter name/category/address → select pin on map → add optional photos → submit → backend validates and sets moderation status → user sees submission state.
### Review a place
Open place detail → choose a 1–5 star rating → optionally add text → add optional photos → submit → review appears according to moderation policy → rating summary updates.
### Save a place
Open place detail → tap Save → place appears in Saved tab → user can remove it later.
### Report content
Open place/review menu → choose reason and optional details → submit report → moderator reviews it.

## 8. Business rules
- Coordinates must be valid latitude/longitude.
- A place must have a category and a user creator.
- Duplicate detection should warn, not automatically merge records without moderator/user confirmation.
- A user can have at most one active review per place; editing updates that review.
- Rating is an integer from 1 to 5.
- Review text is optional; rating is required.
- A user cannot review a place they created.
- New places always start as `PENDING` during the initial beta.
- Changes to the name, address or coordinates of a published place go through an edit suggestion.
- Only the author can edit or delete their review. Moderators/admins can hide, restore or remove it, but never change its rating or text.
- Only the creator or an authorized moderator/admin can edit a place, subject to the published-place rule above.
- Place visibility depends on status. `PUBLISHED` is visible to normal users.
- Reports do not automatically prove content is invalid.
- Preserve moderation and report history; avoid destructive cascading deletes.
- Do not expose exact user location publicly. Store place coordinates separately from transient user location.

## 9. Suggested place categories
Food & Drink, Cafe, Travel & Attraction, Entertainment, Study & Workspace, Shopping, Public Place, Other. Category list should be database-driven so it can evolve without a mobile release.

## 10. MVP success metrics
- Number of published places in the launch area.
- Percentage of places with at least one useful photo/review.
- Weekly active contributors.
- Reviews created per active contributor.
- Search-to-place-detail conversion.
- Place-detail-to-review conversion.
- D7 retention.
Track quality and retention, not downloads alone.

## 11. Acceptance criteria
- A user can register/login and access protected screens.
- A user can see places within the visible map area or selected radius.
- A user can open a place and see valid details and review summary.
- A user can submit a place and see its moderation status.
- A user can suggest a correction to a published place, and a moderator can approve or reject it.
- A user can create/edit/delete their own review, but not another user's review.
- A user can save and unsave a place.
- A user can report inappropriate or inaccurate content.
- A moderator can hide, restore or remove a review, and every moderation decision is recorded.
- A user can delete their account, which removes their personal data from the service.
- API validation, authorization and error responses are consistent.
- Android release build can be installed and tested.
