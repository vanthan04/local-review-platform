# 05 — Flutter Implementation Plan

## 1. Stack
- Flutter stable channel and Dart.
- Riverpod for state management and dependency injection.
- GoRouter for navigation and route guards.
- Dio for HTTP.
- Freezed + json_serializable for immutable models/serialization.
- Google Maps Flutter initially; evaluate Mapbox if customization or pricing requires it.
- Geolocator for device location.
- Image picker for photo selection.
- Secure storage for refresh/access token handling.
- Cached network image for remote photos. Signed URLs change every half hour, so use the storage key or image ID as the cache key.

## 2. Suggested structure
```text
lib/
  app/
    app.dart
    router.dart
    theme/
  core/
    config/
    errors/
    network/
    storage/
    permissions/
    location/
  features/
    auth/
      data/
      domain/
      presentation/
    explore/
    places/
    reviews/
    favorites/
    profile/
    reports/
  shared/
    models/
    widgets/
  main.dart
```
Use feature-first organization. Add domain/repository layers where they provide testability; avoid unnecessary abstraction for trivial screens.

## 3. Feature implementation order
1. App bootstrap, flavors/config, theme, router, Dio and error handling.
2. Authentication screens, password reset and token lifecycle.
3. Profile, account deletion and protected navigation.
4. Explore map shell, location permission and manual map fallback.
5. Categories, nearby API and viewport-based place loading.
6. Place list, marker selection, bottom sheet and place detail.
7. Add-place flow, duplicate acknowledgement, photo upload and edit suggestions; reuse the upload flow for avatars.
8. Review create/edit/list and image upload.
9. Favorites and profile contributions.
10. Reports, empty/error states, accessibility and polish.
11. Analytics events and crash reporting.

## 4. State management
- Keep server state and UI state distinct.
- Use Riverpod providers/notifiers for feature state.
- Do not put all app state in one global provider.
- Cancel or ignore stale map/search requests.
- Debounce search and map camera changes.
- Keep selected map marker and selected place card synchronized.
- Handle pagination and refresh consistently.

## 5. Map performance
- Query only current viewport or bounded radius.
- Debounce camera idle events.
- Use marker clustering for dense areas.
- Avoid rebuilding the entire map for unrelated UI changes.
- Cache recent results with a clear freshness policy.
- Provide list fallback if map SDK fails.
- Do not request GPS continuously; request current position when needed.

## 6. Upload UX
- Resize/compress images before upload where appropriate.
- Show per-image progress and retry.
- Enforce client-side limits for usability, but backend remains authoritative.
- Prevent duplicate submissions while upload is in progress.
- Allow removing selected images before submit.

## 7. Error and permission handling
- Location denied: allow manual map browsing.
- Location permanently denied: explain how to enable in settings.
- Network failure: show retry and preserve draft form data.
- Upload failure: allow retry without re-entering review/place details.
- Expired session: refresh token once, then route to login if refresh fails.
- Empty search: suggest broader query or contribute a missing place.

## 8. Flutter quality gates
- Unit tests for providers, validators and repositories.
- Widget tests for key forms and screen states.
- Integration tests for login, discovery, add place, review and favorite.
- Android release build verified on a physical device.
- iOS build tested when Apple developer environment/account is available.
