# 09 — Roadmap & Milestones

Estimated plan: 10 weeks for one primary developer. Adjust based on experience, UI complexity, iOS availability and external service setup.

## Week 1 — Foundation
- Confirm requirements and user flows.
- Finalize wireframes and ERD.
- Create monorepo and development conventions.
- Bootstrap Flutter and NestJS.
- Configure Docker, PostgreSQL/PostGIS, Prisma and Swagger.
**Exit:** both apps start locally; database migration works.

## Week 2 — Authentication
- Register/login/logout/refresh.
- Password reset by email.
- Google OAuth if configured.
- User profile endpoints and screens.
- Route guards and secure token storage.
**Exit:** authenticated user can access profile and protected API.

## Week 3 — Place management
- Categories and place CRUD.
- Add-place form.
- S3 upload flow, including avatars.
- Place status, duplicate candidate response and acknowledgement.
**Exit:** user can submit a place with optional photos.

## Week 4 — Map integration
- Map SDK, location permissions and manual browsing.
- Map pin selection in the add-place form.
- Scheduled cleanup of media that was never attached or was replaced.
- Nearby and viewport APIs.
- Markers, selected-place preview and clustering.
**Exit:** map displays relevant community places without loading the whole dataset.

## Week 5 — Search and discovery
- Search, category filters and sorting.
- List/map toggle.
- Simple place detail page with photos, description and address; reviews join it in week 6.
- Loading, empty and error states.
**Exit:** user can discover places by query, category and location.

## Week 6 — Reviews
- Review create/edit/delete/list.
- Photo attachments.
- Rating aggregation and sorting.
**Exit:** user can publish and manage their own review.

## Week 7 — Contributions and trust
- Favorites.
- User contribution lists.
- Reports and the remaining moderation: archiving places, review hide/restore/remove and reading the audit log. Approving and rejecting places was done after week 4.
- Edit suggestions for published places.
- Ownership and permission hardening.
**Exit:** core contribution lifecycle works and content can be reported.

## Week 8 — Launch readiness and community polish
- Account deletion.
- Basic analytics events and crash/error reporting.
- Lightweight activity view if time permits.
- Contribution stats.
- Push notification foundation only if core scope is stable.
**Exit:** account deletion, analytics and crash reporting work; no P0 feature depends on unfinished community extras.

## Week 9 — Testing and optimization
- Unit/integration/widget/E2E tests.
- Geospatial query performance.
- Upload reliability and security review.
- Fix high-priority defects.
**Exit:** release candidate passes acceptance checklist.

## Week 10 — Beta release
- Deploy staging/production.
- Android beta build.
- Seed a small, verified launch-area dataset.
- Recruit 30–50 testers.
- Collect feedback and prioritize fixes.
**Exit:** beta users can complete discover → view → contribute → review flows.

## Priority rules
- P0: authentication, account deletion, map discovery, place detail, add place, edit suggestions, review, favorite, report, moderation basics, basic analytics and crash reporting.
- P1: reactions, feed, push notifications, badges.
- P2: AI, personalized recommendations, advanced reputation and web portal.

## Main risks
| Risk | Mitigation |
|---|---|
| Empty map at launch | Focus on a small launch area and seed permitted data |
| Duplicate places | Nearby/name similarity warning and moderation |
| Low-quality reviews | Reporting, rate limits and moderation |
| Map API cost | Restrict keys, monitor usage, viewport queries |
| Geospatial complexity | Prototype PostGIS query in Week 1 |
| Scope creep | Keep P1/P2 out of MVP |
| Slow image loading | Resize images, thumbnails and caching |

## Beta launch definition
- Core P0 flows work end-to-end.
- At least one focused launch area has useful place coverage.
- Users understand how to add and review places.
- Reports can be reviewed by an authorized moderator.
- Crashes and critical errors are monitored.
