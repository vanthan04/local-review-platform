# 12 — Security & Privacy Requirements

## 1. Authentication and sessions
- Use short-lived access tokens and rotating refresh tokens.
- Store refresh tokens hashed server-side and support revocation.
- Revoke sessions on logout and account security events.
- Protect password reset and login endpoints with rate limits.
- Avoid revealing whether an email address exists in sensitive auth flows.

## 2. Authorization
- Roles: `USER`, `MODERATOR`, `ADMIN`.
- Enforce authorization on the backend, not only by hiding Flutter controls.
- Derive user identity from the verified access token.
- Check ownership for profile, place, review and media operations.
- Use least privilege for moderator/admin actions.
- Log every moderation and administrative action in the append-only `ModerationAction` table; only admins can read it.

## 3. Location privacy
- Request location permission only when needed and explain the purpose.
- Allow manual map exploration when permission is denied.
- Do not publish a user's current GPS position.
- Do not retain location history in MVP.
- Do not log precise user coordinates or attach them to analytics events.
- Store place coordinates separately from transient device location.
- If location is stored for a future feature, define purpose, retention, access and deletion rules first.

## 4. Personal data
- Collect only fields needed for the product.
- Provide a clear privacy notice before collecting personal data.
- Send usage data and error reports only after the user agrees, and let anyone change this at any time, also without an account.
- Implement account deletion as defined in `11-business-rules.md` section 9.
- Define data export and retention behavior before public launch.
- Do not expose email, private profile fields or private favorites through public APIs.
- Review applicable Vietnam personal-data and consumer-protection requirements with qualified counsel before launch; this document is engineering guidance, not legal advice.

## 5. Media security
- Validate file size, extension and MIME type on the server.
- Do not trust client-supplied content type alone.
- Generate storage keys on the server.
- Restrict presigned URL lifetime and allowed content type/size.
- Confirm uploaded object ownership before linking it to content.
- Consider image metadata stripping, especially EXIF GPS metadata, before public display.
- Prevent one user from attaching another user's uploaded media.
- Limit how many unused uploads one user can have.

## 6. API and infrastructure security
- Validate all request DTOs.
- Apply rate limits to auth, search, review, report and upload endpoints.
- Configure CORS narrowly.
- Use HTTPS in deployed environments.
- Keep secrets out of source control, logs and mobile binaries.
- Restrict map provider keys by app identifier and allowed APIs where supported.
- Patch dependencies and scan for known vulnerabilities.
- Use safe error responses; do not leak stack traces in production.
- Log only the code and the stack frames of database errors. Their messages quote what users wrote.

## 7. Abuse scenarios to test
- User changes another user's review ID in a request.
- User attaches an image uploaded by another account.
- User submits repeated reports or reviews.
- User manipulates coordinates to create misleading place entries.
- User attempts to access pending/rejected places.
- User calls moderator endpoints with a normal account.
