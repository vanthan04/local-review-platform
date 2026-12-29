# 02 — UI/UX Specification

## 1. UX principles
- Map-first discovery, with a clear list alternative.
- Keep contribution flows short; ask only for information needed to identify a place.
- Show review recency and context, not just an average score.
- Make loading, empty, permission-denied and error states explicit.
- Avoid cluttering the map with too many markers; use clustering and viewport-based loading.
- Use accessible contrast, readable typography and touch targets.

## 2. Main navigation
Bottom navigation:
1. Explore — map, search and discovery.
2. Saved — favorited places.
3. Contribute — add a place or write a review from a place detail.
4. Community — MVP can be a lightweight activity view or a placeholder until P1.
5. Profile — user profile, contributions and settings.

For a leaner MVP, Community can be hidden behind a feature flag and shipped in P1.

## 3. Screen specifications
### Splash / onboarding
- Explain community place discovery in 2–3 screens maximum, once, with a way to skip them.
- Ask for location permission only when user enters map discovery.
- Allow manual map exploration if permission is denied.

### Authentication
- Login, registration, forgot password.
- Google sign-in only after OAuth configuration is complete.
- Show validation errors near fields and generic safe authentication errors.

### Explore map
- Search bar at top.
- Horizontal category chips.
- Current-location control.
- Map markers and clusters.
- Bottom sheet with selected place preview.
- Toggle map/list.
- Filters: category, minimum rating, distance; keep advanced filters out of first MVP if they complicate UX.

### Search results
- Search input, recent searches (optional), result list.
- Result card: thumbnail, name, category, rating/review count, distance.
- Empty state with suggestion to contribute a missing place.

### Place detail
- Photo gallery.
- Name, category, rating and review count.
- Address and open-in-external-maps action: Apple Maps on iOS, a choice of installed apps on Android, otherwise Google Maps in the browser.
- Description.
- Save, share, suggest-an-edit and report actions. Shared text has the name, address and a map link, until places have a public page.
- Review summary and review list.
- Clear “Write a review” call to action; hidden or disabled with an explanation on places the user created.

### Add place
- Name and category.
- Address text.
- Map pin selector; allow drag/drop or tap to set coordinates.
- Optional description and photos.
- Similar-place warning before final submission: open an existing place (coming back keeps the form), or continue after entering a reason.
- Confirmation screen with status.

### Suggest an edit
- Available on published places for name, address and map pin.
- Show current and proposed values, with an optional note.
- Confirm that the change is awaiting moderator review.

### Write/edit review
- Star rating (1–5).
- Optional text review.
- Optional photo attachments.
- Character limits and upload progress.
- Edit existing review instead of creating duplicates.

### Saved
- List of saved places.
- Sort by recently saved or name if needed.
- Empty state linking back to Explore.

### Profile
- Avatar, display name, bio.
- Contribution counts.
- Tabs for places and reviews.
- Edit profile (including upload, replace or remove avatar) and logout.
- On the user's own hidden or removed review, show its status and a contact path; editing is disabled.
- Counts of the user's contributions, and an activity list of decisions about them.
- Privacy, with the switch for usage data and error reports. Also reachable from the sign-in screen.
- Moderation, only for moderators and admins.
- Delete account, with an explanation of what is removed and what is kept, and re-authentication before confirming.

### Report
- Select reason: incorrect information, duplicate, closed/removed, inappropriate content, spam, other.
- Optional explanation.
- Confirmation and duplicate-report handling.

## 4. Key interaction states
For every network-backed screen, design:
- Initial loading.
- Pull-to-refresh where relevant.
- Empty state.
- Error with retry.
- Offline/poor network state.
- Permission denied state for location/camera/photos.
- Upload progress and failure recovery.

## 5. Design system
Define tokens before screen implementation:
- Color palette: primary, secondary, background, surface, text, muted, success, warning, error.
- Typography scale: display, title, body, caption.
- Spacing scale: 4/8/12/16/24/32.
- Radius scale and elevation.
- Buttons, inputs, chips, place cards, rating stars, avatars, bottom sheets, dialogs and snackbars.

## 6. UX acceptance checklist
- User can explore without granting GPS permission.
- Selected marker and selected card stay synchronized.
- Map does not fetch on every tiny camera movement; debounce and use viewport changes.
- Add-place pin can be corrected manually.
- Review form clearly shows rating selection and upload progress.
- All critical actions provide success/failure feedback.
- Text and controls remain usable on smaller Android devices.
