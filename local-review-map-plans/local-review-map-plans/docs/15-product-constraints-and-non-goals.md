# 15 — Product Constraints & Non-Goals

## 1. Product identity
Local Review Map is a community discovery and review product. It is not a general-purpose navigation app, business CRM, booking marketplace or full social network.

## 2. MVP must-have
- Flutter mobile app.
- Authentication, profile and account deletion.
- Map/list place discovery.
- Search and category filters.
- Place detail.
- Community place submission and edit suggestions.
- Place photos.
- Reviews and rating summary.
- Favorites.
- Reporting and basic moderation.
- Basic analytics and crash/error monitoring.

## 3. Explicitly out of scope for MVP
- Turn-by-turn navigation engine.
- Chat or direct messages.
- Payments, reservations or delivery.
- Business-owner dashboard and claim-place workflow.
- Full social feed, comments and follow graph.
- AI recommendations or AI moderation.
- Complex gamification and reward marketplace.
- Offline map downloads.
- Web application for end users.
- Microservices, Kafka, Elasticsearch/OpenSearch or Kubernetes unless a demonstrated requirement emerges.

## 4. Technical constraints
- Use a modular monolith backend.
- Keep PostgreSQL as the source of truth for community places and reviews.
- Use PostGIS for geospatial queries.
- Keep uploaded binary media in object storage, not database blobs.
- Use REST API and maintain OpenAPI contract.
- Keep provider-specific map code behind a small integration boundary where practical.
- Do not hard-code API keys, categories, base URLs or user-facing content.

## 5. Delivery constraints
- Build one complete vertical slice at a time.
- Prioritize Android beta; support iOS architecture but do not block MVP on unavailable Apple tooling.
- Launch in one focused geographic area.
- Do not seed data by scraping/copying third-party platforms without permission.
- Do not add Phase 2 features while P0 acceptance criteria are incomplete.

## 6. Change control
A new feature should be accepted into MVP only if:
- It is necessary for a core user journey, safety, privacy or launch readiness; and
- Its cost and impact on the timeline are understood; and
- Product requirements, API contract and tests are updated.
