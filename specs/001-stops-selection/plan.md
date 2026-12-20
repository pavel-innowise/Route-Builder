# Implementation Plan: Stops — Selecting Stops for a Route (Screen 1)

**Branch**: `001-stops-selection` | **Date**: 2026-12-20 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-stops-selection/spec.md`

## Summary

Build the first screen of the Route Builder Flutter app. The dispatcher browses the address book
(loaded page by page), searches it with a debounced, stale-safe query and highlighted matches,
selects stops in One stop or Multi-stop mode, edits each stop's package count in a popover, reviews
the selection in a panel, and hands `{stopId, packages}` to an Instructions placeholder through
Continue or the Instructions tab.

The technical approach follows the constitution's Layer First architecture:
- **Domain**: pure Dart `Selection` rules, sorting and grouping, and highlight ranges.
- **Data**: a tolerant data layer over the real staging service. The backend contradicts `API.md` in
  13 confirmed ways (research R1). The main ones: it does not sort by name, `total` is too high by
  one, `has_more` is wrong, page 2 repeats a record, `packages_max` can be text, and failures recur
  on a fixed schedule.
- **Presentation**: `ChangeNotifier` providers, wired with GetIt and routed with GoRouter.

## Technical Context

**Language/Version**: Dart bundled with Flutter 3.50.3 (pubspec `sdk: ^3.14.3`)

**Primary Dependencies**:
- already present: `material_ui` (Flutter 3.50's separate Material package), `cupertino_icons`
- to add: `dio`, `provider`, `get_it`, `go_router`; dev: `mocktail` (research R12)

**Storage**: None. The selection is in memory only and lasts as long as the screen (spec Assumptions)

**Testing**: `flutter_test` + `mocktail` (unit, data, widget). `integration_test` (SDK), run against
the local server `node backend/server.js`

**Target Platform**: iOS and Android phones (design frame 390 px wide). Web works for local checks
because CORS is open

**Project Type**: Mobile app (Flutter) talking to an existing HTTP backend. The backend is not
changed by this feature

**Performance Goals**: Select, deselect and Save show their result in the next frame (SC-003).
Results appear within 1 s of the user pausing typing (SC-006). An alphabet jump takes ≤0.5 s
(SC-009). Scrolling runs at 60 fps with lazily built rows

**Constraints**:
- 30 requests per minute per client, shared across all endpoints (D11). Plan: debounce 350 ms,
  `page_size` 50, one page request in flight per query, at most 1 automatic retry
- Real-service failures (D10): handled by the retry policy in R6
- No new framework dependencies beyond the constitution's stack

**Scale/Scope**:
- 1 screen, plus a placeholder Instructions route
- staging address book: 24 real records (`total` says 25)
- page size 50, so today one page holds everything, while the code supports any number of pages

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status (pre-research) | Status (post-design) |
|-----------|------|-----------------------|----------------------|
| I. Incomplete info is acceptable | Ambiguities settled by documented decisions, not by blocking | PASS: 4 clarifications recorded in the spec | PASS: R1–R12 record every remaining decision, each with its rationale |
| II. Real service is the source of truth | Actual backend checked, discrepancies documented | PASS: `server.js` read | PASS: D1–D13 handled. `docs/api-notes.md` and ADR 0001 are implementation tasks |
| III. Design fidelity | Tokens, fonts and strings taken from the design. All states designed | PASS | PASS: R11 tokens and fonts. UI contract text strings. FR-043 state map in data-model |
| IV. Layer First | `Presentation → Domain ← Data`, no Dio or JSON in the UI | PASS | PASS: structure below. Domain is pure Dart |
| V. GetIt / Provider / GoRouter | Single DI container, ChangeNotifier state, centralized routes | PASS | PASS: `app/di`, `presentation/providers`, `app/router` |
| VI. Networking and defensive integration | One Dio instance, central error mapping, defensive parsing, retry option in the UI | PASS | PASS: R5, R6, contracts/stops-api.md |
| VII. Testing (non-negotiable) | Unit, data, widget and integration tests planned | PASS | PASS: the test case lists in the contracts and quickstart |
| VIII. Documented decisions | ADR for significant decisions | PASS | PASS: ADR 0001 (totals and paging versus D2–D5) planned |

**Spec alignment**: FR-002 was updated after `/speckit-analyze` to match research R4. The stop count is the number of unique stops loaded once the end of the list is reached, and the backend's `total` (known to be one too high, D2) is used only as a provisional figure before that. Recorded in ADR 0001.

## Project Structure

### Documentation (this feature)

```text
specs/001-stops-selection/
├── plan.md              # This file
├── research.md          # Phase 0: decisions R1–R12, backend discrepancies D1–D13
├── data-model.md        # Phase 1: domain, DTO and UI-state models
├── quickstart.md        # Phase 1: how to run and check the feature
├── contracts/
│   ├── stops-api.md     # How the app uses GET /v1/stops (actual behavior) + data test cases
│   └── stops-screen-ui.md  # Routes, hand-off payload, widget keys, text strings
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks), not created here
```

### Source Code (repository root)

```text
frontend/route_builder/
├── pubspec.yaml                     # + dio, provider, get_it, go_router, mocktail; fonts
├── assets/fonts/                    # Heebo 400/500/700/800, IBM Plex Mono 400/500 (TTF, OFL)
├── lib/
│   ├── main.dart                    # bootstraps DI, runs App
│   ├── app/
│   │   ├── app.dart                 # MaterialApp.router + theme
│   │   ├── router/app_router.dart   # routes 'stops', 'instructions'
│   │   └── di/injection.dart        # GetIt registrations (core, data, domain, providers)
│   ├── core/
│   │   ├── network/                 # dio_client.dart (base URL, timeouts), retry_interceptor.dart
│   │   ├── error/                   # failure mapping DioException → StopsFailure
│   │   ├── constants/               # route name, page size, debounce, text strings
│   │   ├── theme/                   # app_colors.dart, app_typography.dart, app_spacing.dart, app_theme.dart
│   │   └── utils/                   # result type, clock abstraction
│   ├── domain/
│   │   ├── entities/                # stop.dart, stops_page.dart, selection.dart, selected_stop.dart,
│   │   │                            # selection_mode.dart, instructions_args.dart, stops_failure.dart
│   │   ├── repositories/stops_repository.dart
│   │   ├── usecases/get_stops_page.dart
│   │   └── services/                # stop_sorting.dart (compare/group), match_ranges.dart
│   ├── data/
│   │   ├── models/                  # stop_dto.dart, stops_page_dto.dart
│   │   ├── mappers/stop_mapper.dart
│   │   ├── datasources/stops_remote_data_source.dart
│   │   └── repositories/stops_repository_impl.dart
│   └── presentation/
│       ├── providers/               # stops_provider.dart, selection_provider.dart, package_editor_controller.dart
│       ├── screens/                 # stops_screen.dart, instructions_placeholder_screen.dart
│       ├── widgets/                 # route_header.dart, stops_tabs.dart, mode_switch.dart, stops_search_field.dart,
│       │                            # stop_row.dart, highlighted_text.dart, alphabet_bar.dart,
│       │                            # package_popover.dart, selected_stops_panel.dart, continue_button.dart,
│       │                            # stops_empty_state.dart, stops_error_state.dart
│       └── components/              # shared design-system pieces (badges, primary button)
├── test/
│   ├── domain/                      # selection_test, stop_sorting_test, match_ranges_test
│   ├── data/                        # stop_dto_test, stops_remote_data_source_test (mocked Dio adapter),
│   │                                # stops_repository_impl_test, retry_interceptor_test
│   ├── presentation/providers/      # stops_provider_test (debounce, stale, paging), selection_provider_test
│   └── presentation/widgets|screens/  # one test per widget + stops_screen_test (every FR-043 state)
└── integration_test/stops_flow_test.dart   # main flow against the local server
docs/
├── api-notes.md                     # D1–D13 with reproduction steps
└── adr/0001-stops-totals-and-paging.md
```

**Structure Decision**: Layer First under `frontend/route_builder/lib/`, exactly as Constitution
Principle IV describes. The default counter-app `lib/main.dart` and `test/widget_test.dart` are
replaced. Tests mirror the layers. Project-level decision records live in `docs/` at the repository
root, next to `backend/` and `designs/`.

## Key Design Decisions (summary; full rationale in research.md)

1. **Paging** (R2): `page_size=50`. A page is the last one when it holds fewer than `page_size`
   items. Duplicates are removed by `id`. `has_more` and `total_pages` are ignored.
2. **Sorting and letter groups** (R3): the client sorts loaded stops by name, ignoring case. Names not
   starting with A–Z go into a `#` group after Z. The letter bar is calculated from the loaded stops.
3. **Header totals** (R4, clarifications Q1/Q2):
   - packages = Σ `packages_max` of loaded stops
   - stops = unique loaded count once the end is reached, otherwise the backend `total`
   - The Default figures are kept from browse mode, so a search does not change them.
4. **Errors** (R6): one automatic retry for GET on 500, 503, timeout and connection errors. 429
   is shown with a retry button disabled until `Retry-After` passes. Errors on the first page show a
   full-screen state, errors on later pages show an inline retry. The selection is always kept.
5. **Search** (R7, R8): 350 ms debounce. Leading and trailing spaces trimmed, otherwise sent unchanged.
   A generation counter plus `CancelToken` makes sure only the latest query's results are shown.
   Highlighting ignores case, and phones fall back to matching digits only.
6. **Selection** (R9): an immutable domain value object. Each selected stop keeps a snapshot of its
   data, so it survives searches and paging resets. The popover edits a draft that only Save commits.
7. **Hand-off** (R10): one `continueToInstructions()` shared by Continue and the Instructions tab.
   It passes `InstructionsArgs` through `extra` to the Instructions placeholder route.

## Complexity Tracking

No constitution violations. Nothing to justify.
