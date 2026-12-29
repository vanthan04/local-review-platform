# 20 — Release & Beta Checklist

A tick means verified on 2026-12-29 by automated tests or locally. Nothing has been tested on a physical phone or a deployed server yet.

## 1. Product
- [ ] MVP scope frozen and P0 acceptance criteria met.
- [x] Core flows tested: sign up → explore → view place → add place → review → favorite.
- [x] Empty, loading, offline and permission-denied states implemented.
- [ ] Community guidelines and support contact available. The app has the contact, but needs an address (`SUPPORT_EMAIL`); guidelines are drafted in `legal/`.

## 2. Backend and database
- [ ] Production configuration validated.
- [ ] Migrations reviewed and applied through controlled release step.
- [x] PostGIS extension and spatial indexes verified.
- [ ] Backups enabled and restore tested. The scripts in `deploy/` work locally; repeat on the server.
- [x] Rate limits and authorization tests pass.
- [ ] Swagger reflects deployed API.

## 3. Mobile
- [ ] Android release build tested on physical devices.
- [ ] App signing and versioning configured. The build reads `key.properties`; the key and the final app ID are still to be chosen.
- [ ] API base URL and map keys use correct environment.
- [x] Location, camera and photo permissions have clear explanations.
- [x] Crash/error reporting enabled.
- [x] App handles token expiry and network interruption.

## 4. Storage and external services
- [ ] S3 bucket permissions are least-privilege.
- [x] Upload size/type restrictions enforced server-side.
- [ ] Image delivery and cache behavior tested.
- [ ] Map API keys restricted and quotas/budget alerts configured.
- [ ] Email credentials verified for password reset; notification credentials verified if used.

## 5. Security and privacy
- [x] No secrets in repository or mobile source.
- [x] No sensitive data in logs.
- [x] User ownership and moderator authorization verified.
- [ ] Privacy notice and terms published. Drafted in `legal/`; they need a legal review.
- [ ] Account deletion tested; data retention process documented.
- [x] Report and content-removal workflow tested, including the moderation audit log.

## 6. Beta operations
- [x] Launch area selected: the centre of Ho Chi Minh City.
- [ ] Initial place data is permitted, accurate and reviewed.
- [ ] 30–50 testers recruited if feasible.
- [ ] Feedback channel established.
- [ ] Critical issue triage owner assigned.
- [ ] Rollback and incident contact documented. Rollback is in `deploy/README.md`.

## 7. Go/no-go
Do not launch publicly if there are unresolved critical security/privacy issues, broken core contribution flows, untested database restore, or no way to report and moderate harmful content.
