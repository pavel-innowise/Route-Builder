# Implementation Plan: Instructions — Driver Instructions per Stop (Screen 2)

**Branch**: `002-stop-instructions` (spec directory; work is currently on `main`) | **Date**: 2026-12-21 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/002-stop-instructions/spec.md`

## Summary

Replace the Instructions placeholder with Screen 2. The screen shows a vertical, snapping feed of stop cards. Each card shows:
- the stop name, its package count and its address
- photos from the last delivery, loaded lazily
- a field for driver instructions (at most 200 characters), with a counter and Clear all
- a "coming soon" entry for the drop-off photo

The left-hand indicator shows the position in the feed. Swiping a card right removes the stop from
the route. Finish instructions checks that every stop has instructions. It then creates the route
and notifies the driver about each stop, retrying only stops that failed. On success it returns to
an empty Stops screen with a confirmation.

The technical approach follows the constitution's Layer First architecture and Feature 001's
patterns:
- **Shared session** (R3): a GoRouter `ShellRoute` lifts `SelectionProvider` above both screens and
  adds an `InstructionsDraftProvider`. Removal, Back and return, and the reset after Finish then
  stay consistent across screens.
- **Domain**: `InstructionsPolicy` (the 200 limit, measured in UTF-16 code units, R2), an
  immutable `InstructionsDraft`, and a `RouteSubmission` state machine. The state machine holds the
  create-once and notify-per-stop rules, including when to reuse an idempotency key (R9).
- **Data**: tolerant DTOs for photos, create route and notify. The real service differs from
  `API.md` in 11 ways (D14–D24). The main ones:
  - instructions cut to 200 characters (D16)
  - `200` with `status: "failed"` (D20)
  - a reused idempotency key replays a cached failure (D21)
  - a new key re-notifies a stop that was already sent (D22)
  - photos are slow and some have no URL (D14, D15)
- **Presentation**: a vertical `PageView` with neighbour transforms (R4), `Dismissible` for removal
  (R6), and design tokens for states 5–7 (R11).

## Technical Context

**Language/Version**: Dart bundled with Flutter 3.50.3 (pubspec `sdk: ^3.14.3`)

**Primary Dependencies**:
- already present: `material_ui`, `dio`, `provider`, `get_it`, `go_router`; dev: `mocktail`,
  `fake_async`, `integration_test`
- added as a direct dependency: `characters` (ships with Flutter, SDK-pinned; for grapheme-safe
  cutting, R13). No other new packages

**Storage**: None. Instructions and the route submission are held in memory for the session (R3)

**Testing**: `flutter_test` + `mocktail` + the existing `FakeHttpAdapter` (unit, data, widget).
`integration_test` against `node backend/server.js`

**Target Platform**: iOS and Android phones (design frame 390 × 844). Web for local checks

**Project Type**: Mobile app (Flutter) on an existing HTTP backend. The backend is not changed

**Performance Goals**:
- feed paging and the swipe run at 60 fps
- at most two blurred neighbour cards at a time
- the counter updates within the same frame as the keystroke (SC-005)
- 5 stops can be written up and finished in under 3 minutes (SC-001)

**Constraints**:
- 30 requests per minute per client, counting every request (D24). Photos are lazy and cached,
  notify calls run one at a time, and a `429` stops the run until the user retries (R10)
- `POST /v1/routes` is never retried automatically (D18)
- instructions are at most 200 UTF-16 code units (R2)

**Scale/Scope**:
- 1 screen replacing the placeholder, a shell route, and 3 endpoints
- staging has 24 stops; typical routes have 1–15 stops

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status (pre-research) | Status (post-design) |
|-----------|------|-----------------------|----------------------|
| I. Incomplete info is acceptable | Gaps settled by documented decisions | PASS: 2 clarifications in the spec; undesigned details listed | PASS: R2–R12 record each decision with rationale. One product decision (200 vs 250) was asked and answered |
| II. Real service is the source of truth | Actual backend checked, discrepancies documented | PASS: `server.js` read | PASS: D14–D24 checked live on 2026-12-21. They go into `docs/api-notes.md`. The 200 limit follows the real service |
| III. Design fidelity | Tokens, sizes and strings from states 5–7; all states covered | PASS | PASS: R4–R6 and R11 give measurements and tokens. The undesigned states (photo empty/error, banners, messages) use existing tokens and are listed for `docs/decisions.md`. The deliberate deviation "/250" → "/200" is recorded in ADR 0002 |
| IV. Layer First | `Presentation → Domain ← Data`, no Dio/JSON in UI | PASS | PASS: the structure below. The state machine and policy are pure Dart |
| V. GetIt / Provider / GoRouter | One container, ChangeNotifier, central routes | PASS | PASS: new registrations in `app/di/injection.dart`; `ShellRoute` in `app/router/app_router.dart`; navigation through `AppNavigator` |
| VI. Networking and defensive integration | One Dio, central error mapping, defensive parsing, retry | PASS | PASS: same Dio and `FailureMapper` for every call, photo image bytes included (R8, fixed after `/speckit-analyze`); contracts/instructions-api.md parsing tables; idempotency rules in R9; no POST auto-retry |
| VII. Testing (non-negotiable) | Unit, data, widget and integration tests planned | PASS | PASS: R15 and the 20 data cases in contracts/instructions-api.md; quickstart integration flow |
| VIII. Documented decisions | ADRs for significant decisions | PASS | PASS: ADR 0002 (instructions limit 200 vs 250) and ADR 0003 (Finish flow: create once, notify per stop, idempotency keys, Back blocked during a partial state) planned |

**Spec alignment** (applied to spec.md during this plan):
- **200 limit.** FR-016, FR-017, FR-019, SC-005 and the edge cases now say 200 (clarification,
  planning session).
- **Keyboard.** US2 scenario 4 and FR-038 now say the keyboard covers Finish, as design state 6
  shows.
- **Emoji edge case.** It now says the counter and the limit use the same measure (R2).
- **Back during a partial state.** Research R9 also blocks Back while a created route has stops the
  driver wasn't notified about. After `/speckit-analyze`, FR-041 and the "Back during hand-over"
  edge case state this exception explicitly.
- **Character measure.** After `/speckit-analyze`, FR-016 and SC-005 define how characters are
  counted (research R2).

## Project Structure

### Documentation (this feature)

```text
specs/002-stop-instructions/
├── plan.md              # This file
├── research.md          # Phase 0: decisions R1–R15, backend discrepancies D14–D24
├── data-model.md        # Phase 1: domain, DTO and UI-state models
├── quickstart.md        # Phase 1: how to run and check the feature
├── contracts/
│   ├── instructions-api.md        # photos, create route, notify (actual behavior) + data test cases
│   └── instructions-screen-ui.md  # shell route, hand-over, widget keys, strings
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks), not created here
```

### Source Code (repository root)

New files are marked `+`; changed files are marked `~`.

```text
frontend/route_builder/
├── pubspec.yaml                                   ~ + characters (SDK-pinned)
├── lib/
│   ├── app/
│   │   ├── app.dart                               ~ app-level ScaffoldMessenger key
│   │   ├── router/app_router.dart                 ~ ShellRoute (selection + draft), instructions route → real screen
│   │   └── di/injection.dart                      ~ photos/routes data sources, repos, use cases, providers, keys
│   ├── core/
│   │   ├── network/api_config.dart                ~ photos, routes, notify paths
│   │   ├── constants/app_strings.dart             ~ Screen 2 strings (R11)
│   │   ├── theme/app_colors.dart                  ~ feed/card/warning/remove/indicator/photo tokens
│   │   ├── theme/app_typography.dart              ~ card, counter, caption, warning, photo label styles
│   │   ├── theme/app_spacing.dart                 ~ card, tile, field, indicator sizes
│   │   └── utils/idempotency_keys.dart            + 128-bit hex keys (Random.secure)
│   ├── domain/
│   │   ├── entities/                              + instructions_draft.dart, delivery_photo.dart, photo_tag.dart,
│   │   │                                            route_submission.dart, created_route.dart, notify_outcome.dart
│   │   ├── services/instructions_policy.dart      + limit, fit, hasInstructions
│   │   ├── repositories/                          + photos_repository.dart, routes_repository.dart, photo_image_repository.dart
│   │   └── usecases/                              + get_last_delivery_photos.dart, load_photo_image.dart, create_route.dart, notify_driver.dart
│   ├── data/
│   │   ├── models/                                + photos_dto.dart, route_dto.dart, notify_dto.dart
│   │   ├── mappers/                               + photo_mapper.dart, route_mapper.dart
│   │   ├── datasources/                           + photos_remote_data_source.dart, photo_image_remote_data_source.dart,
│   │   │                                            routes_remote_data_source.dart
│   │   └── repositories/                          + photos_repository_impl.dart, photo_image_repository_impl.dart,
│   │                                                routes_repository_impl.dart
│   └── presentation/
│       ├── navigation/app_navigator.dart          ~ backToStops(), showMessage()
│       ├── providers/                             ~ selection_provider.dart (clear, shell scope)
│       │                                          + instructions_draft_provider.dart, instructions_provider.dart,
│       │                                            last_delivery_photos_provider.dart
│       ├── screens/                               + instructions_screen.dart
│       │                                          - instructions_placeholder_screen.dart (removed)
│       ├── widgets/                               + instruction_card.dart, card_header.dart, last_delivery_photos.dart,
│       │                                            photo_tile.dart, instructions_field.dart, drop_off_photo_entry.dart,
│       │                                            feed_position_indicator.dart, remove_from_route_background.dart,
│       │                                            instructions_banner.dart, finish_button_bar.dart
│       └── components/                            + dashed_border.dart, striped_placeholder.dart, warning_note.dart
├── test/
│   ├── domain/                                    + instructions_policy_test, instructions_draft_test, route_submission_test
│   ├── data/                                      + photos_dto_test, photos_remote_data_source_test,
│   │                                                routes_remote_data_source_test, routes_repository_impl_test
│   ├── presentation/providers/                    + instructions_provider_test, instructions_draft_provider_test,
│   │                                                last_delivery_photos_provider_test; ~ selection_provider_test
│   ├── presentation/widgets|screens/              + instruction_card_test, instructions_field_test, last_delivery_photos_test,
│   │                                                feed_position_indicator_test, instructions_screen_test
│   │                                                (states 5–7, sending, partial, frozen, back), instructions_layout_test
│   └── support/                                   ~ fakes for new repositories, in-memory PhotoImageFactory
└── integration_test/instructions_flow_test.dart   + Stops → Instructions → Finish against the local server
docs/
├── api-notes.md                                   ~ D14–D24 with reproduction steps
├── decisions.md                                   ~ Screen 2 rows (undesigned states, "/200", photo tile width)
└── adr/0002-instructions-length.md                + ; adr/0003-finish-flow-and-idempotency.md +
specs/001-stops-selection/contracts/stops-screen-ui.md   ~ selection lives in the shell; placeholder replaced
```

**Structure Decision**: Layer First under `frontend/route_builder/lib/`, extending Feature 001's
folders without new top-level layers. Tests mirror the layers. Decision records stay in `docs/` at
the repository root.

## Key Design Decisions (summary; full rationale in research.md)

1. **Limit** (R2): 200 UTF-16 code units, set by one constant, cut on grapheme boundaries. The
   counter shows "n/200". ADR 0002 records how to switch back to 250.
2. **Shared session** (R3): `ShellRoute` provides `SelectionProvider` and
   `InstructionsDraftProvider`. Instructions stay with their stop while it stays selected.
3. **Feed** (R4): a vertical `PageView` with a design step of 438 px and neighbours drawn at
   0.8 × 0.94 scale, blurred and at 65 % opacity. The indicator shrinks to fit long routes.
4. **Keyboard** (R5): the screen doesn't resize. The keyboard covers Finish, and the active field is
   kept visible above the keyboard.
5. **Removal** (R6): `Dismissible` swipe to the right with a 0.5 threshold, a semantics action, no
   undo. It is disabled once a route exists.
6. **Validation** (R7): text with only whitespace counts as missing. Warnings appear only after a
   Finish attempt, and the feed jumps to the first missing stop.
7. **Photos** (R8): fetched lazily for the active and next card, cached per stop. Loading, empty and
   error states are defined, and the design's "no image" tile is used for a null or broken image.
   Image bytes are downloaded through the shared Dio and decoded by a small `ImageProvider`, so
   all HTTP stays on one client.
8. **Finish** (R9):
   - The route is created once and never auto-retried.
   - Stops are notified one at a time.
   - A definite `failed` is retried once automatically with a new key. An unknown result is retried
     once with the same key. A `sent` stop is never notified again.
   - `429` stops the run until the retry time passes. `404 route_not_found` drops the route so the
     next Finish creates it again.
   - Once the route exists, the content is frozen. If some stops weren't notified, Back is blocked
     and Finish retries only those stops.
9. **Messages** (R12): the coming-soon and success messages are snackbars, styled with tokens. The
   success message is shown on Stops after the pop. Error banners reuse the warning style.

## Complexity Tracking

No constitution violations. The one deliberate deviation from the design (the counter shows "/200"
where the design shows "/250") follows Principle II, is the user's decision, and is recorded in
ADR 0002 and the spec's Clarifications.
