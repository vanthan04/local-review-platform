# 16 — Error Handling & API Conventions

## 1. Error response
Use a consistent response shape:
```json
{
  "statusCode": 400,
  "code": "VALIDATION_ERROR",
  "message": "The submitted data is invalid.",
  "details": [{ "field": "rating", "reason": "Must be between 1 and 5." }],
  "requestId": "request-id"
}
```
Do not expose stack traces, SQL errors, secrets or internal implementation details in production.

## 2. HTTP status guidance
- 200: successful read/update.
- 201: resource created.
- 204: successful delete with no response body.
- 400: malformed request.
- 401: missing/invalid authentication.
- 403: authenticated but not allowed.
- 404: resource not found or intentionally undisclosed.
- 409: duplicate/conflicting state.
- 422: valid syntax but invalid business data.
- 429: rate limit exceeded.
- 500: unexpected server failure.

## 3. Stable error codes
Define machine-readable codes such as:
- `VALIDATION_ERROR`
- `INVALID_CREDENTIALS`
- `PASSWORD_INCORRECT`
- `TOKEN_EXPIRED`
- `FORBIDDEN`
- `RESOURCE_NOT_FOUND`
- `PLACE_POSSIBLE_DUPLICATE` (also returns `candidates`; see `06-api-contract.md`)
- `EDIT_SUGGESTION_REQUIRED`
- `SELF_REVIEW_NOT_ALLOWED`
- `INVALID_STATUS_TRANSITION`
- `ACCOUNT_EXISTS`
- `UNAUTHENTICATED`
- `REFRESH_TOKEN_INVALID`
- `EMAIL_ALREADY_USED`
- `USERNAME_ALREADY_USED`
- `RESET_TOKEN_INVALID`
- `REVIEW_ALREADY_EXISTS`
- `REPORT_ALREADY_EXISTS`
- `EDIT_SUGGESTION_PENDING`
- `PLACE_CHANGED`
- `NO_CHANGES`
- `UPLOAD_NOT_CONFIRMED`
- `UPLOAD_NOT_FOUND`
- `UPLOAD_INVALID`
- `CATEGORY_NOT_AVAILABLE`
- `RATE_LIMITED`
- `LOCATION_QUERY_INVALID`

## 4. Flutter behavior
- Map API errors to friendly messages.
- Preserve form drafts after recoverable network/upload failures.
- Provide retry where safe.
- Avoid blindly retrying non-idempotent create requests.
- Use request idempotency or duplicate-submit protection for critical create flows.
- Handle token refresh once; if it fails, clear session and route to login.
- Distinguish permission errors from network errors.

## 5. Logging
- Include request ID, route, status and latency.
- Redact credentials, tokens, private user data and precise user coordinates.
- Log actionable context without copying full user-generated content unnecessarily.
