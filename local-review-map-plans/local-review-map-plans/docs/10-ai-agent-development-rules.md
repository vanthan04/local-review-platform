# 10 — AI Agent Development Rules

These rules apply to coding agents implementing Local Review Map.

## 1. Work process
1. Read the root README and relevant docs before changing code.
2. Inspect the existing repository structure and current implementation.
3. Identify the smallest vertical slice that satisfies the task.
4. State assumptions only when they materially affect implementation; do not ask avoidable questions.
5. Implement, test, inspect the diff and update relevant documentation.
6. Report changed files, behavior, commands/tests run, failures and remaining risks.

## 2. General engineering rules
- Follow existing project conventions unless they conflict with these requirements.
- Use TypeScript strict mode and Dart sound null safety.
- Avoid `any`, unsafe casts and unnecessary abstractions.
- Do not introduce microservices for MVP.
- Do not add dependencies without explaining why they are needed.
- Keep business logic out of controllers and widgets.
- Validate all external input.
- Keep API request/response contracts synchronized with Swagger and Flutter models.
- Prefer small, reviewable changes.

## 3. Backend rules
- Use NestJS modules and dependency injection.
- Use DTO validation for every write endpoint.
- Derive actor identity from authentication, never from request body.
- Enforce ownership and role checks in backend services.
- Use Prisma transactions for multi-record business operations.
- Use parameterized SQL for PostGIS queries.
- Do not expose secrets, private storage keys or sensitive location data.
- Preserve report/moderation history.
- Add tests for authorization, duplicate prevention and rating aggregation.

## 4. Flutter rules
- Use feature-first structure and Riverpod.
- Keep server state separate from ephemeral UI state.
- Use repositories/data sources for API access.
- Handle loading, empty, error and retry states.
- Debounce map/search requests and prevent stale responses overwriting newer state.
- Keep location permission denial from blocking manual discovery.
- Do not hard-code API URLs, keys, category lists or business data.

## 5. Data and migration rules
- Review schema impact before changing Prisma models.
- Add forward migrations; never edit an already-applied migration casually.
- Do not run destructive database commands against shared or production environments.
- Preserve user-generated content and moderation records.
- Test migrations from an empty database and, when possible, from the previous schema.

## 6. Security rules
- Never read, print, copy or commit secret files or credentials.
- Do not weaken authentication, authorization, validation or upload restrictions to make tests pass.
- Do not log passwords, tokens or private user coordinates.
- Treat uploaded content and user-generated text as untrusted input.

## 7. Testing and verification
- Run focused tests for the changed feature.
- Run lint/type checks where available.
- Add regression tests for bug fixes.
- Do not claim tests passed unless commands were actually run.
- If a check cannot run, explain why and provide the exact command for follow-up.

## 8. Scope control
- Implement only requested scope and necessary supporting work.
- Keep AI recommendations, complex social features, chat, payments and advanced gamification out of MVP unless explicitly assigned.
- Do not replace working architecture or rewrite unrelated modules.
- Prefer a TODO with a clear reason over speculative infrastructure.

## 9. Completion report
Include:
- Summary of implementation.
- Files/modules changed.
- API/database changes.
- Tests and commands run with results.
- Known limitations and follow-up tasks.
