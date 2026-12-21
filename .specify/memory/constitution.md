<!--
Sync Impact Report
==================
Version change: (unversioned template) → 1.0.0
Bump rationale: first ratification; every placeholder replaced with concrete governance.

Modified principles (template placeholder → new title):
- [PRINCIPLE_1_NAME] → I. Incomplete Information Is Acceptable
- [PRINCIPLE_2_NAME] → II. The Real Service Is the Source of Truth
- [PRINCIPLE_3_NAME] → III. Design Fidelity Is Mandatory
- [PRINCIPLE_4_NAME] → IV. Layer First Architecture
- [PRINCIPLE_5_NAME] → V. Dependency Injection, State and Navigation
Added principles:
- VI. Networking and Defensive Backend Integration
- VII. Testing Is Mandatory (NON-NEGOTIABLE)
- VIII. Documented Decisions
Added sections:
- Technology Stack and Engineering Standards (was [SECTION_2_NAME])
- Development Workflow and Definition of Done (was [SECTION_3_NAME])
- Governance (filled)
Removed sections: none

Repository mapping applied (user input refers to `api.md` and Figma):
- `api.md` → `backend/API.md` (the actual file name in this repository)
- Approved designs → `designs/Route Builder - Screens.html`, plus any Figma files provided later
- Flutter app root → `frontend/route_builder/` (the `lib/` layout in Principle IV is relative to it)

Templates: not modified (scope guard). plan/spec/tasks templates read this file at runtime.
Deferred TODOs: none.
-->

# Route Builder Constitution

## Core Principles

### I. Incomplete Information Is Acceptable

Incomplete, ambiguous or contradictory requirements are an expected part of development, and they
MUST NOT block implementation.

- Do not block implementation by asking about every missing detail. A short documented decision
  with a clear justification is preferred over an unnecessary clarification request.
- When designs, API documentation, business requirements or actual backend behavior contradict
  each other, make a reasonable engineering decision and record it (see Principle VIII).
- Every meaningful assumption and decision MUST be recorded with its rationale.
- Business rules, API contracts and UI behavior MUST NOT be silently invented.
- When information is missing, choose the most conservative solution that is consistent with
  existing project conventions and business logic.
- Assumptions MUST be isolated so they can be changed without extensive refactoring.

### II. The Real Service Is the Source of Truth

The backend running in the actual development/staging environment is the primary source of truth
for API behavior.

- `backend/API.md` (referred to as `api.md`) is a reference copy of the staging API contract, not
  an unquestionable specification.
- API assumptions MUST be verified against the actual backend whenever access is available.
- If `api.md` contradicts actual backend behavior, the application MUST handle the behavior of the
  real service, and the discrepancy MUST be documented.
- Never assume the backend strictly follows its documentation. Account for actual response
  structures, nullable and missing fields, unexpected values, HTTP status codes, error formats,
  pagination and authorization behavior.
- Successful responses MUST NOT be fabricated, and unexpected backend data MUST NOT be silently
  replaced with invented defaults.
- Parsing MUST be defensive and error handling graceful, without hiding contract violations.

### III. Design Fidelity Is Mandatory

Approved designs (currently `designs/Route Builder - Screens.html`, plus any Figma files,
screenshots and assets provided later) are the source of truth for visual appearance and
interaction behavior. Visual correctness is a requirement, not an optional improvement.

- Follow typography, spacing, colors, dimensions, assets and component states as accurately as
  possible.
- Do not introduce creative visual interpretations or redesign existing screens without explicit
  approval.
- Do not replace designed components with generic Flutter widgets when the design requires a
  custom implementation.
- Preserve layout proportions, alignment, hierarchy, visual states and responsive behavior.
- Implement loading, empty, error, disabled, selected, focused and other relevant states
  consistently with the design system.
- Reuse shared design tokens and components. Arbitrary colors, font sizes, spacing values, border
  radii, shadows or iconography MUST NOT be introduced.
- If a design is incomplete, make the smallest consistent assumption and document it.
- Verify the implementation against the original designs, not only against functional
  requirements.

### IV. Layer First Architecture

The Flutter application (`frontend/route_builder/`) MUST follow a Layer First architecture: code is
organized primarily by architectural responsibility, not by a top-level folder per feature.

Reference structure (adapt to the existing repository without compromising boundaries):

```text
lib/
├── app/            # app.dart, router/, di/, providers/
├── core/           # network/, error/, utils/, constants/, theme/
├── data/           # models/, datasources/, repositories/
├── domain/         # entities/, repositories/, usecases/
├── presentation/   # screens/, widgets/, providers/, components/
└── main.dart
```

- **Presentation** renders state, handles user interactions, holds Provider-based state and
  navigates through GoRouter. It MUST NOT make HTTP requests, access Dio, depend on data-layer
  implementation details, contain domain business logic, or parse raw backend JSON.
- **Domain** holds business entities, repository contracts, use cases, business rules and
  domain-level validation. It MUST NOT depend on Flutter UI, Dio, Provider, GetIt or data-layer
  implementations, and SHOULD be pure Dart.
- **Data** holds API communication, data sources, DTOs and serialization, DTO-to-domain mapping,
  repository implementations and backend-specific error handling. It MUST implement domain
  repository contracts. Raw JSON and API-specific models MUST NOT leak into presentation or domain.
- Dependencies MUST follow `Presentation → Domain ← Data`. The composition root wires
  implementations to abstractions. Circular dependencies between layers are forbidden.

### V. Dependency Injection, State and Navigation

- **GetIt** is the single dependency injection container. Dependencies are registered in dedicated,
  centralized registration modules with explicit singleton, lazy-singleton or factory lifetimes.
  Constructor injection is preferred; business logic MUST NOT call GetIt directly. Every
  dependency MUST be replaceable in tests.
- **Provider** with `ChangeNotifier` is the presentation state solution. Providers coordinate use
  cases and expose immutable or controlled state to widgets. They MUST NOT contain networking,
  serialization or repository implementation logic. Loading, success, empty and error states MUST
  be explicit. Unnecessary rebuilds MUST be avoided, and resources and subscriptions MUST be
  disposed.
- **GoRouter** is the only navigation solution. Route definitions are centralized, named routes are
  used where appropriate, and authentication redirects and protected routes are handled
  consistently. Navigation logic MUST NOT be scattered through widgets or mixed with business
  logic. Deep links are supported where required.

### VI. Networking and Defensive Backend Integration

- All HTTP communication MUST go through a single, centrally configured Dio setup (base URL,
  timeouts, headers, interceptors). Independent Dio instances MUST NOT be created around the app.
  Endpoints are centralized or grouped by data source. Requests are cancelled where appropriate.
- Authentication and token refresh MUST follow the actual backend contract.
- Passwords, access tokens, refresh tokens and other sensitive data MUST NOT be logged.
- Every endpoint integration MUST be checked against both `api.md` and the actual backend for:
  HTTP method, URL and path parameters, query parameters, headers, authentication, request body,
  field types and nullability, response structure, status codes, error structure, pagination and
  filtering, and which fields are actually optional or missing. Generated schemas or examples alone
  are not sufficient evidence.
- The application MUST survive realistic unexpected responses: nullable and missing fields,
  unknown enum values, empty collections, malformed optional data, unexpected status codes and
  inconsistent error payloads. Unsafe casts and uncontrolled null assertions are forbidden.
  Missing, null, empty and invalid values MUST be distinguished where business semantics require
  it. Invalid required data MUST NOT be converted into plausible but incorrect business values.
  DTO-to-domain mapping MUST be explicit.
- Error handling MUST be centralized and MUST cover at least: connectivity errors, connection and
  receive timeouts, 401/403, validation errors, not found, server errors, unexpected response
  formats and serialization failures. Infrastructure errors are converted into meaningful domain
  errors. The UI MUST show an appropriate error state and offer retry where applicable.

### VII. Testing Is Mandatory (NON-NEGOTIABLE)

Testing is part of every implementation, not a final optional step. Tests cover positive,
negative, boundary and unexpected scenarios, and verify behavior, not implementation details.

- **Unit tests**: entities and business rules, use cases, repository implementations, DTO
  serialization and mapping, providers and state transitions, error mapping, validation and edge
  cases.
- **Data/API tests** (with mocked HTTP adapters for determinism): methods and paths, query
  parameters and headers, request serialization, success, empty responses, missing/nullable
  fields, unexpected types, unknown enum values, varied status codes, backend error formats,
  timeouts and connectivity failures, malformed JSON, pagination and authentication. Where staging
  access and test credentials exist, integration checks against the real service are performed
  without depending on mutable production data.
- **Widget tests**: initial render, loading, success, empty and error states, interactions, form
  validation, navigation, conditional UI and state transitions.
- **Integration tests**: startup, authentication where applicable, navigation, core business
  flows, API-driven screens, error and recovery scenarios.
- Coverage rules: every new business rule has unit tests; every new API integration has data-layer
  tests; every new provider has state-transition tests; every new screen has widget tests; every
  critical journey has integration coverage; every bug fix has a regression test.
- Test quality MUST NOT be sacrificed for a coverage percentage. Uncovered critical logic is
  unfinished work.

### VIII. Documented Decisions

When requirements are ambiguous or contradictory, follow this procedure:

1. Identify the conflicting or missing information.
2. Check existing project conventions.
3. For API issues, check actual backend behavior; for UI issues, check the approved designs.
4. Choose the most consistent and least surprising solution.
5. Document the decision and its rationale.
6. Implement it and add tests covering the chosen behavior.

Significant architectural or business decisions MUST be captured in an Architecture Decision
Record (ADR) containing: context, problem, decision, rationale, consequences, and the related API
or design discrepancy if any. Confirmed backend behavior MUST be distinguished from assumptions.

## Technology Stack and Engineering Standards

**Mandatory stack**

- Flutter `3.50.3`, with the Dart version bundled with that SDK.
- Architecture: Layer First (Principle IV).
- HTTP: Dio. State management: Provider. DI: GetIt. Routing: GoRouter.
- Testing: `flutter_test` and Mocktail (or the existing project-standard mocking library).
- Alternative state management, routing, HTTP or DI frameworks MUST NOT be introduced without
  explicit approval.
- Existing dependency versions and `pubspec.lock` MUST be respected; no unnecessary upgrades.

**API documentation maintenance**

- `api.md` is a living contract reference. Check it before implementing an endpoint, verify the
  endpoint against the real backend, and record discrepancies in project API notes with enough
  detail to reproduce and investigate them.
- API documentation MUST NOT be silently rewritten to match an assumption.
- An API task is not complete until documented and actual contracts have been compared.

**UI implementation**

- Follow approved designs precisely, reuse shared components, and use theme tokens for typography,
  color and spacing; avoid hardcoded layout values outside the design system.
- Support relevant device sizes and safe areas; handle text overflow and long content; implement
  keyboard behavior and form interactions correctly.
- Use semantic widgets and accessibility labels where appropriate.
- Keep widgets focused and avoid unnecessary rebuilds.
- A screen that works functionally but significantly differs from the design is NOT complete.

**Code quality**

- Code MUST follow Dart and Flutter conventions, pass `flutter analyze`, and avoid analyzer
  warnings where reasonably possible.
- Sound null safety, clear naming, focused methods and widgets, safe asynchronous code, no
  unhandled exceptions, no leaks or undisposed resources.
- No duplicated business logic and no abstractions without a clear benefit; prefer simple,
  maintainable solutions.
- Non-obvious decisions and complex behavior MUST be documented in code or ADRs.

## Development Workflow and Definition of Done

A task is complete ONLY when every applicable item holds:

- [ ] Implementation follows Layer First architecture and its dependency boundaries.
- [ ] Existing project conventions are respected.
- [ ] API behavior is checked against `api.md` and verified against the real backend where access
      is available.
- [ ] API discrepancies and assumptions are documented.
- [ ] Actual backend response structures are handled safely.
- [ ] UI matches the approved design, including loading, empty, error and success states.
- [ ] Unit, data/API and widget tests are written and passing.
- [ ] Relevant integration tests are passing.
- [ ] Regression tests are added for bug fixes.
- [ ] `flutter analyze` passes.
- [ ] No known critical errors or unhandled cases remain.
- [ ] Architectural decisions and significant assumptions are documented.

If a verification cannot be performed because staging access, credentials, designs or
infrastructure are unavailable, the limitation MUST be stated explicitly. An unperformed
verification MUST NEVER be reported as passed.

**Non-negotiable rules**

1. The actual backend takes precedence over inaccurate API documentation.
2. Approved designs are followed precisely.
3. Incomplete requirements are not a reason to stop implementation.
4. Significant assumptions and discrepancies are documented.
5. API integrations are verified against the actual service whenever possible.
6. All new business logic is tested.
7. All API integrations have data-layer tests.
8. All new UI functionality has widget tests.
9. Architectural boundaries are never bypassed for convenience.
10. No feature is complete merely because it compiles.
11. No feature is complete without applicable tests.
12. Successful verification is never reported without actually performing it.

## Governance

**Primary engineering principle**: build an application that correctly reflects the approved
designs, survives the real backend's behavior, and remains testable and maintainable, even when the
available documentation is incomplete or inaccurate.

- This constitution supersedes other project practices. Where a guideline conflicts with it, the
  constitution wins until it is amended.
- Amendments are made by editing this file (via `/speckit-constitution`), with a Sync Impact Report
  describing the change, and MUST be reviewed and approved by the project maintainer before merge.
- Versioning follows semantic versioning: MAJOR for removing or redefining a principle in a
  backward-incompatible way; MINOR for adding a principle or section or materially expanding
  guidance; PATCH for clarifications and wording fixes.
- Every spec, plan, task list and code review MUST check compliance with these principles,
  including the Constitution Check gate in implementation plans. Any deviation MUST be justified
  in the plan's complexity tracking or in an ADR.

**Version**: 1.0.0 | **Ratified**: 2026-12-20 | **Last Amended**: 2026-12-20
