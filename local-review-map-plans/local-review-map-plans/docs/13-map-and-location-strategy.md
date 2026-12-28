# 13 — Map & Location Strategy

## 1. Provider decision
Evaluate Google Maps SDK and Mapbox based on:
- Flutter SDK stability and platform support.
- Map styling and marker customization.
- Search/geocoding needs.
- Pricing model and usage quotas.
- Attribution and data-use terms.
- Offline behavior requirements.
- Operational complexity.

Do not choose a provider solely because its map tiles look good. Prototype map rendering, marker interaction, search and one nearby query before committing.

**Decision (2026-12-28):** MapLibre (`maplibre_gl`) with OpenFreeMap tiles, which use OpenStreetMap data.
- Free, commercial use allowed, no account or API key. Attribution is required and shown on the map.
- No uptime guarantee: the service may stop without notice. The app reads the style URL from `MAP_STYLE_URL`, so switching provider needs a new app build but no code change. Before public launch, choose a provider with a service level or host the tiles.
- Street data in Vietnam may be less detailed than Google Maps. Check it in the launch area.
- No geocoding: users type the address and place the pin.

## 2. Separate map rendering from community data
- Map SDK renders the map and may provide geocoding/search services.
- Local Review Map owns its user-contributed place records and reviews.
- Do not assume provider place data can be copied into the platform database.
- Review provider terms before storing, caching or displaying provider-sourced content.
- Track source/provenance for imported or externally enriched fields.

## 3. Location permission behavior
- Request permission in context when user taps “near me” or current-location control.
- If denied, show the map centered on a sensible default/last manually selected area.
- If permanently denied, explain how to enable permission in device settings.
- Do not block search or manual map navigation.
- Handle approximate location and GPS accuracy.

## 4. Geospatial query design
- Store canonical place point in PostGIS geography or geometry with SRID 4326.
- Add GiST spatial index.
- Nearby query uses distance in meters.
- Viewport query uses map bounds and a strict result limit.
- Return distance only when a user location is supplied.
- Validate radius and bounding-box size to prevent expensive queries.
- Use deterministic sorting and pagination.

## 5. Map loading and performance
- Fetch after camera movement settles, not on every frame.
- Debounce camera idle events.
- Cancel or ignore stale requests.
- Use marker clustering at higher density.
- Avoid returning every place in a city.
- Use a capped viewport result and consider server-side clustering later.
- Keep map marker payloads lightweight; fetch full detail separately.
- Provide list view as an accessible fallback.

## 6. Accuracy and duplicate handling
- GPS position is a suggestion, not guaranteed place entrance.
- Let user adjust the pin manually.
- Show a confirmation preview before submission.
- Duplicate check should combine normalized name, category and geographic proximity.
- Similarity results should be suggestions; do not auto-merge without review.

## 7. Provider cost controls
- Restrict API keys.
- Set quotas/budget alerts where available.
- Monitor map loads, geocoding/search calls and autocomplete sessions separately.
- Avoid repeated geocoding for the same input.
- Cache only where provider terms allow it.
- Recheck pricing and terms before beta and before scaling.
