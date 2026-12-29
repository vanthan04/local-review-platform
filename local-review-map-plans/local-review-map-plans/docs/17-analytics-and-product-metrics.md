# 17 — Analytics & Product Metrics

## 1. Purpose
Use analytics to understand whether users discover useful places and contribute quality information. Analytics must not collect unnecessary personal or precise location data.

## 2. MVP events
- `app_opened`
- `sign_up_completed`
- `login_completed`
- `map_opened`
- `category_filter_selected`
- `place_search_submitted`
- `place_detail_viewed`
- `place_submission_started`
- `place_submission_completed`
- `review_submission_started`
- `review_submission_completed`
- `place_favorited`
- `place_report_submitted`

## 3. Event properties
Allowed examples:
- App version/platform.
- Category ID.
- Search result count.
- Place ID (pseudonymous internal identifier).
- Submission outcome/status.
Avoid:
- Email or phone.
- Raw review text.
- Access/refresh tokens.
- Exact current GPS coordinates.
- Sensitive personal profile fields.
- The message of an error. It can quote what the user typed.

## 4. Product metrics
- DAU/WAU and D7 retention.
- Weekly active contributors.
- Published places created per week.
- Reviews per active contributor.
- Percentage of places with at least one review/photo.
- Search-to-detail conversion.
- Detail-to-review conversion.
- Report rate and moderation resolution time.

## 5. Instrumentation rules
- Document event names and properties.
- Avoid duplicate event firing during widget rebuilds.
- Respect consent and applicable privacy requirements.
- The app sends events and errors to the project's own API, not to a third party. Queries for the metrics are in `backend/prisma/metrics.sql`.
- Nothing is sent until the user agrees. The app asks once, and the privacy screen changes the answer. One switch covers events and errors.
- Events carry a random installation ID, never an account or an access token. Refusing deletes the ID; agreeing again creates a new one.
- The API deletes the data after 180 days.
- Only errors in the app's Dart code are reported. A crash of the native platform is not; it appears in App Store Connect and Google Play once the app is distributed there.
- Keep analytics provider replaceable.
- Do not use analytics as the source of truth for business data.
