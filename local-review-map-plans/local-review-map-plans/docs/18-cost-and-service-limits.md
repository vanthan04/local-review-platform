# 18 — Cost & External Service Limits

## 1. Services to budget
- Backend compute and outbound bandwidth.
- PostgreSQL storage, compute, backups and connections.
- Object storage and image delivery.
- Map SDK loads, geocoding, autocomplete and place search.
- Email delivery for verification/reset.
- Push notification service.
- Error tracking and analytics.

## 2. Budget approach
Do not promise a fixed monthly cost before estimating actual usage and checking current provider pricing. Create low/expected/high scenarios using:
- Monthly active users.
- Map sessions per user.
- Map loads per session.
- Search/autocomplete requests.
- Place and review photo uploads.
- Average image size and retention.
- API requests and database size.

## 3. Usage controls
- Set provider quotas and budget alerts.
- Restrict API keys.
- Resize/compress images.
- Use thumbnails and caching where permitted.
- Paginate every list endpoint.
- Cap map viewport result counts.
- Debounce search and map requests.
- Add rate limits to expensive endpoints.
- Monitor database connections and slow spatial queries.

## 4. Operational limits to define
- Maximum image size and images per place/review.
- Maximum page size.
- Maximum nearby radius.
- Maximum map viewport area/result count.
- Search minimum query length and rate.
- Presigned URL lifetime.
- Request timeout and retry policy.

## 5. Review cadence
Recheck current pricing, free-tier limits, SDK terms and quotas before beta launch and whenever usage grows materially.
