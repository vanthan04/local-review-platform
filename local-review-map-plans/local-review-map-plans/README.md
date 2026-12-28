# Local Review Map — Project Plans

Bộ tài liệu lập kế hoạch cho ứng dụng Flutter khám phá và đánh giá địa điểm bằng cộng đồng.

## Định hướng
- Sản phẩm: community-driven local discovery and review map.
- Thị trường khởi đầu: một khu vực nhỏ tại TP.HCM.
- Mobile: Flutter + Dart.
- Backend: NestJS + TypeScript.
- Database: PostgreSQL + PostGIS, Prisma.
- Storage: AWS S3.
- Architecture: Modular Monolith, REST API.
- MVP dự kiến: 10 tuần cho một developer chính; thời gian là ước lượng.

## Tài liệu
1. `docs/01-product-requirements.md` — Product vision, personas, scope, user stories, acceptance criteria.
2. `docs/02-ui-ux-specification.md` — Navigation, screen requirements, user flows, design guidance.
3. `docs/03-database-design.md` — Entities, relationships, constraints, indexes, geospatial data.
4. `docs/04-backend-implementation-plan.md` — NestJS modules, business rules, security, implementation order.
5. `docs/05-flutter-implementation-plan.md` — App architecture, state management, screens, integration.
6. `docs/06-api-contract.md` — REST endpoint contract and representative payloads.
7. `docs/07-testing-plan.md` — Test strategy, scenarios, release gates.
8. `docs/08-deployment-devops.md` — Environments, Docker, CI/CD, operations.
9. `docs/09-roadmap-and-milestones.md` — Delivery plan, milestones, risks and priorities.
10. `docs/10-ai-agent-development-rules.md` — Instructions for AI coding agents working in the repository.


## Supplemental notes (requirements and constraints)
11. `docs/11-business-rules.md` — ownership, place lifecycle, review and rating rules.
12. `docs/12-security-and-privacy.md` — auth, authorization, GPS privacy and media security.
13. `docs/13-map-and-location-strategy.md` — map provider, PostGIS, permissions and performance.
14. `docs/14-data-quality-and-moderation.md` — duplicates, spam, content quality and moderation.
15. `docs/15-product-constraints-and-non-goals.md` — explicit MVP boundaries and technical constraints.
16. `docs/16-error-handling-and-api-conventions.md` — consistent errors and client behavior.
17. `docs/17-analytics-and-product-metrics.md` — event tracking and product KPIs.
18. `docs/18-cost-and-service-limits.md` — usage limits and cost controls.
19. `docs/19-legal-and-content-compliance.md` — content rights, privacy and provider terms.
20. `docs/20-release-checklist.md` — beta and production release gates.

## Recommended implementation order
Read 01–03 first and resolve product/database decisions. Then implement backend and Flutter in vertical slices. Keep API contract synchronized with Swagger. Do not start Phase 2 features until MVP release criteria are met.

## Scope guardrails
MVP does not include chat, complex social feed, AI recommendations, AI moderation, business-owner dashboards, payment, route navigation, or a custom CV-like profile builder. External map SDK handles map rendering; community-owned records and reviews remain the product's core data.
