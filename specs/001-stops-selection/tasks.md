---
description: "Task list for Stops — Selecting Stops for a Route (Screen 1)"
---

# Tasks: Stops — Selecting Stops for a Route (Screen 1)

**Input**: Design documents from `/specs/001-stops-selection/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/stops-api.md, contracts/stops-screen-ui.md, quickstart.md

**Tests**: REQUIRED. Constitution Principle VII (non-negotiable) needs unit, data/API, provider, widget and integration tests. Within each phase, write the test tasks first and make sure they FAIL before implementing.

**Organization**: Tasks are grouped by user story, so each story can be built and tested on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependency on unfinished tasks)
- **[Story]**: The user story the task belongs to (US1–US5 from spec.md)

## Path Conventions

- App root: `frontend/route_builder/`. In the tasks, `lib/`, `test/` and `integration_test/` are relative to it.
- Project docs: `docs/` at the repository root.
- Widgets import `package:material_ui/material_ui.dart`, following the existing convention (research R11).
- Widget keys and text strings come from contracts/stops-screen-ui.md. Visual details come from `designs/Route Builder - Screens.html`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Dependencies, assets and the folder layout.

- [X] T001 Add runtime deps `dio`, `provider`, `get_it`, `go_router` and dev dep `mocktail` with `flutter pub add`, run from `frontend/route_builder/` (do not upgrade existing locked versions, research R12). Add `integration_test` (sdk: flutter) to dev_dependencies in frontend/route_builder/pubspec.yaml
- [X] T002 [P] Bundle the static TTF fonts Heebo 400/500/700/800 and IBM Plex Mono 400/500 (SIL OFL, with license files) in frontend/route_builder/assets/fonts/, and declare the `Heebo` and `IBMPlexMono` families in frontend/route_builder/pubspec.yaml (research R11)
- [X] T003 [P] Create the Layer First folders (`lib/app/{router,di}`, `lib/core/{network,error,constants,theme,utils}`, `lib/domain/{entities,repositories,usecases,services}`, `lib/data/{models,mappers,datasources,repositories}`, `lib/presentation/{providers,screens,widgets,components}`, matching `test/` mirrors, `integration_test/`). Delete the counter-app test frontend/route_builder/test/widget_test.dart
- [X] T004 [P] Create docs/api-notes.md with discrepancies D1–D13 from specs/001-stops-selection/research.md (documented vs actual behavior, how to reproduce with `curl` against `node backend/server.js`, how it is handled), marking each as Confirmed or Assumption
- [X] T005 Extract the app icon and the Route Builder logo from designs/Route Builder - Screens.html into frontend/route_builder/assets/images/ (SVG or PNG at 1x/2x/3x), and declare them in frontend/route_builder/pubspec.yaml (spec FR-001)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Theme, networking, error mapping, domain entities, the data layer, browsing the list page by page, and the screen frame. Every story builds on these.

**⚠️ CRITICAL**: No user story work can start until this phase is complete.

### Tests for Foundation ⚠️

- [X] T006 [P] Unit tests for name sorting and grouping (ignore case then compare original text to break ties; `#` group for "24/7 Pharmacy" and "Zen Nails ✨" sorted correctly; badge letter) in frontend/route_builder/test/domain/stop_sorting_test.dart
- [X] T007 [P] DTO and mapper tests covering every StopDto and StopsPageDto row in data-model.md, including `packages_max` as `7`, `"7"`, `null`, `"abc"`, `0`, `-3`, `2.5`, `true`, missing; records without `id`/`name` left out and counted in StopsPage.droppedInvalid; `items: null` → empty; `items: {}` → failure. File: frontend/route_builder/test/data/stop_dto_test.dart
- [X] T008 [P] Data source tests with a mocked Dio `HttpClientAdapter`: path, `page`, `page_size=50`, `q` left out when empty. File: frontend/route_builder/test/data/stops_remote_data_source_test.dart
- [X] T009 [P] Retry interceptor tests (fake clock): 500→200 succeeds after one retry; 500 twice fails; 503 waits `min(Retry-After, 3s)` then retries once; 429 never retried; POST never retried; timeout and connection error retried once. File: frontend/route_builder/test/core/network/retry_interceptor_test.dart
- [X] T010 [P] Repository tests: DioException/parse error → each `StopsFailure` subtype (contracts/stops-api.md error table, incl. `request_id` and the `Retry-After` duration; 401 → `UnauthorizedFailure`, 403 → `ForbiddenFailure`, 404 → `NotFoundFailure`, 400/422 → `ValidationFailure` with `fields` present, missing and of the wrong type); StopsPage.isLastPage true for a short page even when `has_more: true`; StopsPage.reportedTotal taken from `total`. File: frontend/route_builder/test/data/stops_repository_impl_test.dart
- [X] T011 [P] Provider tests for browsing page by page: first load → `ready`/`empty`/`error`; load more near the end; duplicate removal across pages (page 2 repeats the last item); stop at a short page; one request in flight; later-page failure keeps the loaded stops and sets `loadMoreFailure`; 429 sets `retryAvailableAt`; browse totals per research R4 (`reportedTotal` until the end, then the unique count; Σ `packagesMax ?? 0`). File: frontend/route_builder/test/presentation/providers/stops_provider_test.dart
- [X] T012 [P] Widget tests for the screen frame: loading state (the header shows no packages or stops figures while the first page loads, never "0 packages | 0 stops"), full-screen error with `stops.error.retry`, Default header with the app icon, the Route Builder logo, "{p} packages | {s} stops" and `stops.header.title` = "Morning route — Central area", unselected rows show the letter badge, name, address and phone (a row with no phone leaves it out; the long name is cut off with an ellipsis), the loading indicator and inline retry at the end of the list. File: frontend/route_builder/test/presentation/screens/stops_screen_frame_test.dart

### Implementation for Foundation

- [X] T013 [P] Design tokens `AppColors`, `AppTypography` (Heebo / IBM Plex Mono), `AppSpacing`/radii, and `buildAppTheme()` from the values in research R11, checked against the design file, in frontend/route_builder/lib/core/theme/
- [X] T014 [P] Constants: route name for RouteSummary.name (data-model.md), `kPageSize = 50`, `kSearchDebounce = 350ms`, retry limits, every UI string from contracts/stops-screen-ui.md, in frontend/route_builder/lib/core/constants/
- [X] T015 [P] `Result<T, F>` type and an injectable `Clock` abstraction in frontend/route_builder/lib/core/utils/
- [X] T016 [P] Domain entities: Stop (Stop.id, Stop.name, Stop.address, Stop.phone, Stop.zone, Stop.packagesMax per data-model.md), StopsPage (StopsPage.items, StopsPage.reportedTotal, StopsPage.isLastPage, StopsPage.droppedInvalid per data-model.md), and sealed `StopsFailure`. Files: frontend/route_builder/lib/domain/entities/stop.dart, stops_page.dart, stops_failure.dart
- [X] T017 [P] Domain service `compareByName`, `groupKey`, `badgeLetter` (data-model.md Stop derived values, research R3) in frontend/route_builder/lib/domain/services/stop_sorting.dart
- [X] T018 Repository contract `StopsRepository.fetchStops` and use case `GetStopsPage` in frontend/route_builder/lib/domain/repositories/stops_repository.dart and frontend/route_builder/lib/domain/usecases/get_stops_page.dart (depends on T016)
- [X] T019 [P] `StopDto` and `StopsPageDto` with tolerant `fromJson` and no unsafe casts. Follow the field rules for StopDto.id, StopDto.name, StopDto.address, StopDto.phone, StopDto.zone, StopDto.packages_max, StopDto.last_delivery_at, StopsPageDto.items and StopsPageDto.total in data-model.md. Files: frontend/route_builder/lib/data/models/stop_dto.dart, stops_page_dto.dart
- [X] T020 Mapper DTO → domain, field by field: count invalid records in StopsPage.droppedInvalid, compute StopsPage.isLastPage from the raw item count (data-model.md), log invalid records without personal details. File: frontend/route_builder/lib/data/mappers/stop_mapper.dart (depends on T016, T019)
- [X] T021 [P] Shared Dio client (base URL from `--dart-define=API_BASE_URL`, default `http://localhost:4000`; connect 10 s / receive 15 s) in frontend/route_builder/lib/core/network/dio_client.dart
- [X] T022 [P] GET-only `RetryInterceptor` (research R6) in frontend/route_builder/lib/core/network/retry_interceptor.dart
- [X] T023 [P] Central error mapper `DioException`/`FormatException` → `StopsFailure`, covering every row of the contracts/stops-api.md error table, including 401/403/404/400/422 (Constitution §VI; error types in data-model.md StopsFailure) in frontend/route_builder/lib/core/error/failure_mapper.dart
- [X] T024 `StopsRemoteDataSource` (`GET /v1/stops`, `CancelToken`, `q` sent unchanged and only when not empty) in frontend/route_builder/lib/data/datasources/stops_remote_data_source.dart (depends on T019, T021)
- [X] T025 `StopsRepositoryImpl` in frontend/route_builder/lib/data/repositories/stops_repository_impl.dart (depends on T018, T020, T023, T024)
- [X] T026 `StopsProvider`, browse mode only: `StopsListState` from data-model.md (status, sorted unique `stops`, `isLoadingMore`, `loadMoreFailure`, `reachedEnd`, `failure`, `retryAvailableAt`, `reportedTotal`, `browseTotals`, `generation`), `loadFirstPage`, `loadMore`, `retry`, and merging that keeps the scroll anchored (research R2–R4). File: frontend/route_builder/lib/presentation/providers/stops_provider.dart (depends on T017, T018)
- [X] T027 GetIt registrations (core → data → domain → providers, with explicit lifetimes) in frontend/route_builder/lib/app/di/injection.dart (depends on T021–T026)
- [X] T028 GoRouter with named routes `stops` (initial) and `instructions` (needs `InstructionsArgs` in `extra`; otherwise redirects to `/stops`), plus an injectable navigator abstraction, in frontend/route_builder/lib/app/router/app_router.dart
- [X] T029 App shell `MaterialApp.router` + theme in frontend/route_builder/lib/app/app.dart, and replace the counter app in frontend/route_builder/lib/main.dart (DI bootstrap → `runApp`) (depends on T013, T027, T028)
- [X] T030 [P] `RouteHeader` widget in its Default variant (app icon and Route Builder logo from the assets added in T005, "{p} packages | {s} stops", no figures while loading, singular for 1, keys `stops.header.title`/`stops.header.stats`) in frontend/route_builder/lib/presentation/widgets/route_header.dart
- [X] T031 [P] `StopRow` widget in its unselected variant (letter badge, name, address, phone with missing fields left out, ellipsis, key `stops.row.{id}`) in frontend/route_builder/lib/presentation/widgets/stop_row.dart
- [X] T032 [P] `StopsErrorState` (message per failure type, including unauthorized, forbidden, not found and validation, retry disabled until `retryAvailableAt`) in frontend/route_builder/lib/presentation/widgets/stops_error_state.dart
- [X] T033 `StopsScreen` frame: header, lazy `stops.list` with a load-more trigger near the end, loading indicator and inline retry at the end of the list (`stops.loadMore.retry`), full-screen loading and error states, in frontend/route_builder/lib/presentation/screens/stops_screen.dart (depends on T026, T030–T032)

**Checkpoint**: The app opens on the Stops screen and shows the sorted, de-duplicated address book with Default totals, loading more page by page, with error and retry states. T006–T012 pass.

---

## Phase 3: User Story 1 - Select stops and continue to Instructions (Priority: P1) 🎯 MVP

**Goal**: Select stops in One stop or Multi-stop mode, with the header, row badges, tabs and Continue kept in sync, and hand the selection to Instructions.

**Independent Test**: Select stops in each mode and press Continue or the Instructions tab. The Instructions placeholder receives exactly the selected `{stopId, packages}` in selection order, and both entry points give identical results (spec US1 scenarios 1–8, quickstart checks 1, 3–5, 15).

### Tests for User Story 1 ⚠️

- [X] T034 [P] [US1] Unit tests for `Selection`: One stop replaces the current stop; Multi-stop appends; toggling a selected stop removes it; a new SelectedStop.packages is 1 (data-model.md); Selection.items stays unique and in selection order; Selection.mode defaults to `oneStop`; `setMode` while not empty → `ModeLocked`; `remove` on an absent id does nothing; derived `count`/`totalPackages`. File: frontend/route_builder/test/domain/selection_test.dart
- [X] T035 [P] [US1] Provider tests for `SelectionProvider`: toggle/setMode/clear notifications; `continueToInstructions()` does nothing when empty; otherwise it calls the navigator once with InstructionsArgs.stops built from saved RouteStopDraft.packages (data-model.md) in selection order. File: frontend/route_builder/test/presentation/providers/selection_provider_test.dart
- [X] T036 [P] [US1] Widget tests: Default (mode block visible, One stop active, "Continue (0 stops)" disabled, Instructions tab inert); tap a row → "1×" badge, mode block hidden, header "1 package", "Continue (1 stop)"; One stop replacement; Multi-stop with 3 stops → "Continue (3 stops)"; deselecting the last stop returns to Default; Continue and the Instructions tab both navigate with the same args; a fast double tap on a row leaves it deselected and never adds a duplicate to the selection. File: frontend/route_builder/test/presentation/screens/stops_selection_test.dart

### Implementation for User Story 1

- [X] T037 [P] [US1] Domain `SelectionMode`, `SelectedStop` (SelectedStop.stop is a snapshot; SelectedStop.packages per data-model.md) and immutable `Selection` with `toggle`/`remove`/`setMode`/`clear` (Selection.mode, Selection.items per data-model.md; `updatePackages` is added in US3). Files: frontend/route_builder/lib/domain/entities/selection_mode.dart, selected_stop.dart, selection.dart
- [X] T038 [P] [US1] `InstructionsArgs` / `RouteStopDraft` (InstructionsArgs.stops, RouteStopDraft.stopId, RouteStopDraft.packages, RouteStopDraft.name per data-model.md) in frontend/route_builder/lib/domain/entities/instructions_args.dart
- [X] T039 [US1] `SelectionProvider` (toggle, setMode, remove, single `continueToInstructions()` through the navigator abstraction) in frontend/route_builder/lib/presentation/providers/selection_provider.dart, registered in frontend/route_builder/lib/app/di/injection.dart (depends on T037, T038)
- [X] T040 [P] [US1] `ModeSwitch` widget ("One stop / Single delivery", "Multi-stop route / Several stops" plus the badge shown in the design, keys `stops.mode.*`) in frontend/route_builder/lib/presentation/widgets/mode_switch.dart
- [X] T041 [P] [US1] `StopsTabs` widget (Stops active; Instructions enabled only with a selection, keys `stops.tab.*`) in frontend/route_builder/lib/presentation/widgets/stops_tabs.dart
- [X] T042 [P] [US1] `ContinueButton` ("Continue ({n} stop/stops)", disabled and enabled styles from the design, key `stops.continue`) in frontend/route_builder/lib/presentation/widgets/continue_button.dart
- [X] T043 [US1] Extend `StopRow` with the selected variant (package badge "{n}×" in IBM Plex Mono, selected styling, key `stops.row.{id}.badge`) in frontend/route_builder/lib/presentation/widgets/stop_row.dart
- [X] T044 [US1] Extend `RouteHeader` with the selection variant ("{p} packages" from `Selection.totalPackages`) in frontend/route_builder/lib/presentation/widgets/route_header.dart
- [X] T045 [P] [US1] `InstructionsPlaceholderScreen` (shows the received stop count; out of scope beyond the hand-off) in frontend/route_builder/lib/presentation/screens/instructions_placeholder_screen.dart, wired to the `instructions` route in frontend/route_builder/lib/app/router/app_router.dart
- [X] T046 [US1] Wire selection into `StopsScreen`: row tap → toggle; mode block shown only when the selection is empty; tabs and Continue call `continueToInstructions()`; rebuilds limited with `Selector`/`context.select`. File: frontend/route_builder/lib/presentation/screens/stops_screen.dart (depends on T039–T045)

**Checkpoint**: The MVP works: browse, select in both modes, Continue or the Instructions tab hand off the selection. T034–T036 pass.

---

## Phase 4: User Story 2 - Find stops by search (Priority: P2)

**Goal**: Debounced, trimmed search that ignores stale responses, with highlighted matches, the empty state, and returning to browse when cleared.

**Independent Test**: Type queries (name fragment, "  King St  ", phone digits "7946 0477", "xyz", fast typing, out-of-order responses). Check the requests sent, the highlighting, the empty state and that clearing restores the list, while the selection and the Default header totals stay unchanged (spec US2 scenarios 1–8, quickstart checks 9–12).

### Tests for User Story 2 ⚠️

- [X] T047 [P] [US2] Unit tests for `matchRanges`: ignores case, multiple matches, empty query → no ranges, phone digits-only fallback mapped across the formatting characters ("7946 0477" in "02079460477" and "020 7946 0220"), fewer than 3 digits → no phone fallback. File: frontend/route_builder/test/domain/match_ranges_test.dart
- [X] T048 [P] [US2] Provider search tests (fake timers): a 10-character burst → 1 request (SC-004); the trimmed query is sent unchanged ("King St", lowercase "sov"); a whitespace-only query → browse with no request; clearing skips the debounce; a stale response arriving after a newer one is thrown away (SC-005); the previous `CancelToken` is cancelled; search paging resets per query; `browseTotals` are not changed by search results. Add to frontend/route_builder/test/presentation/providers/stops_provider_test.dart
- [X] T049 [P] [US2] Widget tests: the placeholder text; "Sov" highlighted in "Sova Studio Gallery"; the empty state with key `stops.empty` and both strings; the clear button restores the list; selected stops keep their "{n}×" badge in the results; Search active (debounce pending or request in flight) keeps the previous results visible and shows the loading indicator in the search field (spec FR-043). File: frontend/route_builder/test/presentation/screens/stops_search_test.dart

### Implementation for User Story 2

- [X] T050 [P] [US2] Domain `matchRanges(text, query, {phone})` (research R7, data-model.md MatchRange) in frontend/route_builder/lib/domain/services/match_ranges.dart
- [X] T051 [US2] Add search to `StopsProvider`: `rawQuery`/`activeQuery`, a 350 ms `Timer` debounce, the `generation` guard, cancelling the previous request, resetting paging per query, and keeping `browseTotals` separate (research R8). File: frontend/route_builder/lib/presentation/providers/stops_provider.dart
- [X] T052 [P] [US2] `HighlightedText` widget (draws the ranges with the design's highlight style, keeps ellipsis behavior) in frontend/route_builder/lib/presentation/widgets/highlighted_text.dart
- [X] T053 [P] [US2] `StopsSearchField` (placeholder, search icon and clear button from the design, keys `stops.search.field`/`stops.search.clear`, keyboard action closes the keyboard, small loading indicator shown while Search active per spec FR-043) in frontend/route_builder/lib/presentation/widgets/stops_search_field.dart
- [X] T054 [P] [US2] `StopsEmptyState` ("No stop found" / "Try another street or enter an address manually", key `stops.empty`) in frontend/route_builder/lib/presentation/widgets/stops_empty_state.dart
- [X] T055 [US2] Use `HighlightedText` for name, address and phone in `StopRow` (phone mode for the phone field) in frontend/route_builder/lib/presentation/widgets/stop_row.dart, and wire the search field and the empty state into frontend/route_builder/lib/presentation/screens/stops_screen.dart (depends on T050–T054)

**Checkpoint**: Search works on its own and with US1. T047–T049 pass.

---

## Phase 5: User Story 3 - Adjust package count per stop (Priority: P2)

**Goal**: A popover on the package badge to edit one stop's package count within its limits, committed only on Save.

**Independent Test**: Select a stop, open the popover, change the value, then Save or dismiss. The row, the header (and the panel, if US4 is present) update only on Save, the limits are enforced, and other stops are unchanged (spec US3 scenarios 1–6, quickstart checks 6–8).

### Tests for User Story 3 ⚠️

- [X] T056 [P] [US3] Unit tests for `Selection.updatePackages`: a valid value updates only the target; below 1 or above a known max → `InvalidPackageCount`; with an unknown max (Stop.packagesMax is null, data-model.md) there is no upper limit; an unselected id → error. Add to frontend/route_builder/test/domain/selection_test.dart
- [X] T057 [P] [US3] Unit tests for `PackageEditorController`: the draft starts at the saved value; `canDecrement` is false at 1; `canIncrement` is false at the max; increment and decrement never go past the limits. File: frontend/route_builder/test/presentation/providers/package_editor_controller_test.dart
- [X] T058 [P] [US3] Widget tests: tapping the badge opens `stops.popover` with the name, address, "Number of packages", the value, −/+, and Save; changes before Save leave the header and row unchanged; Save updates the row and header and closes the popover; tapping outside discards the change; deselecting the stop while the popover is open closes it. File: frontend/route_builder/test/presentation/widgets/package_popover_test.dart

### Implementation for User Story 3

- [X] T059 [US3] Add `updatePackages(id, n)` with `InvalidPackageCount`, enforcing SelectedStop.packages against Stop.packagesMax (data-model.md), in frontend/route_builder/lib/domain/entities/selection.dart, and `savePackages` in frontend/route_builder/lib/presentation/providers/selection_provider.dart
- [X] T060 [P] [US3] `PackageEditorController` (draft, min 1, max from Stop.packagesMax per data-model.md) in frontend/route_builder/lib/presentation/providers/package_editor_controller.dart
- [X] T061 [US3] `PackagePopover` anchored to the badge, matching the design (keys `stops.popover`, `.minus`, `.plus`, `.value`, `.save`; disabled − and + styles), in frontend/route_builder/lib/presentation/widgets/package_popover.dart (depends on T060)
- [X] T062 [US3] Open the popover from the selected badge in `StopRow`, and close it automatically when its stop is deselected, in frontend/route_builder/lib/presentation/widgets/stop_row.dart and frontend/route_builder/lib/presentation/screens/stops_screen.dart (depends on T059, T061)

**Checkpoint**: Editing package counts works, and Continue carries the saved counts. T056–T058 pass.

---

## Phase 6: User Story 4 - Review and remove selected stops from the panel (Priority: P3)

**Goal**: A "Selected stops" panel above Continue with each stop's name, "{n}×" and a remove (×) control, kept in sync with the main list.

**Independent Test**: Select several stops, including one not in the current search results, and remove them one by one with ×. The main list, header and Continue update, and removing the last one returns to Default (spec US4 scenarios 1–3, quickstart check 14).

### Tests for User Story 4 ⚠️

- [X] T063 [P] [US4] Widget tests: the panel is hidden when nothing is selected; it shows no visible "Selected stops" title or count but is announced as "Selected stops, {n}" to screen readers (bug design-mismatch), an entry per stop with its name cut off as in the design and "{n}×"; tapping `stops.selected.{id}.remove` unselects the row in the main list and updates the header and Continue; removing the last stop hides the panel and shows the mode block; a selected stop that is not in the current search results still appears and can be removed; a saved package count shows in the panel. File: frontend/route_builder/test/presentation/widgets/selected_stops_panel_test.dart

### Implementation for User Story 4

- [X] T064 [US4] `SelectedStopsPanel` matching the design (key `stops.selected.panel`; entries come from the SelectedStop.stop snapshot in data-model.md, so stops that are not loaded still show) in frontend/route_builder/lib/presentation/widgets/selected_stops_panel.dart
- [X] T065 [US4] Place the panel above `ContinueButton` and wire × to `SelectionProvider.remove` in frontend/route_builder/lib/presentation/screens/stops_screen.dart (depends on T064)

**Checkpoint**: The panel is in sync with the list, header and Continue. T063 passes.

---

## Phase 7: User Story 5 - Jump through the list with alphabet navigation (Priority: P3)

**Goal**: An A–Z bar to the left of the list: active letters come from the loaded or displayed stops, tapping jumps to the letter, and the highlighted letter follows manual scrolling.

**Independent Test**: With the staging data, tap letters that have stops and letters that do not, scroll by hand, and repeat during a search and with no results (spec US5 scenarios 1–6, quickstart check 13).

### Tests for User Story 5 ⚠️

- [X] T066 [P] [US5] Provider tests for `activeLetters` and `firstIndexOfLetter` derived from the sorted loaded stops (the `#` group has no letter; letters update after a later page merges in; only search results count during a search; empty set when there are no results). Add to frontend/route_builder/test/presentation/providers/stops_provider_test.dart
- [X] T067 [P] [US5] Widget tests: tapping an active `stops.alphabet.Z` scrolls Zen Nails/Zita Deli into view; an inactive letter is styled as inactive and does nothing when tapped; manual scrolling updates the highlighted letter; with search results empty, tapping does not scroll or throw. File: frontend/route_builder/test/presentation/widgets/alphabet_bar_test.dart

### Implementation for User Story 5

- [X] T068 [US5] Add the derived `activeLetters` and `firstIndexOfLetter` to `StopsProvider` (cached and recalculated only when `stops` changes) in frontend/route_builder/lib/presentation/providers/stops_provider.dart
- [X] T069 [P] [US5] `AlphabetBar` widget (A–Z, active, inactive and highlighted styles from the design, keys `stops.alphabet.{L}`, semantics labels) in frontend/route_builder/lib/presentation/widgets/alphabet_bar.dart
- [X] T070 [US5] Wire `AlphabetBar` into `StopsScreen`: scroll to the first index of a letter (no extra page loads, research R3), track the group at the top of the visible list to set the highlighted letter, and do nothing on taps with no results. File: frontend/route_builder/lib/presentation/screens/stops_screen.dart (depends on T068, T069)

**Checkpoint**: All five stories work together. T066–T067 pass.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: End-to-end coverage, documentation, design check and the Definition of Done.

- [X] T071 [P] Integration test against the local server `node backend/server.js`: open → 24 stops sorted with no duplicates; One stop then Multi-stop selection; search "Sov"; edit a package count and Save; remove from the panel; Continue → the Instructions placeholder gets the right args; recovers from the server's planned 500 error. File: frontend/route_builder/integration_test/stops_flow_test.dart
- [X] T072 [P] Write docs/adr/0001-stops-totals-and-paging.md (context, problem, decision, rationale, consequences) covering research R2–R4: stop count versus the wrong `total` (D2), ignoring `has_more`/`total_pages` (D3/D4), removing duplicates (D5), sorting on the client (D1), and how this refines spec FR-002
- [X] T073 [P] Accessibility pass: semantics labels for rows (selected state, package count), badges, mode buttons, letters, popover −/+, and panel ×; tap targets ≥ 44 px where the design allows. Files: frontend/route_builder/lib/presentation/widgets/
- [X] T074 Compare every FR-043 state side by side with designs/Route Builder - Screens.html (spacing, colors, type, radii, badge fonts, disabled styles) and fix differences in frontend/route_builder/lib/presentation/ and frontend/route_builder/lib/core/theme/
- [X] T075 Layout and device tests: small (320×568) and large (430×932) screens, text scale 1.0/1.3/2.0, safe-area padding (notch and home indicator), and the keyboard open while searching (the selected-stops panel and Continue stay reachable or are covered as the design intends, with no overflow errors). File: frontend/route_builder/test/presentation/screens/stops_layout_test.dart. Fix findings in frontend/route_builder/lib/presentation/
- [X] T076 Check performance: no unnecessary rebuilds (`Selector`/`context.select` used for the header, Continue and rows), the list is built lazily, and the alphabet jump takes ≤0.5 s (SC-009). Files: frontend/route_builder/lib/presentation/screens/stops_screen.dart
- [X] T077 Run `flutter analyze` (must report no issues) and `flutter test` in frontend/route_builder/, and fix all findings
- [ ] T078 Run the quickstart.md manual checks 1–18 against the local server. Record the results, and say explicitly which checks could not be run (Constitution, Definition of Done). Update docs/api-notes.md with any new discrepancies found
  - **Open (2026-12-20)**: automated coverage for each check, and what was not run, are recorded in `specs/001-stops-selection/validation.md`. The 18 manual checks have not been done by hand on a device yet.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies.
- **Foundational (Phase 2)**: depends on Setup. Blocks all stories.
- **US1 (Phase 3)**: depends on Foundational. This is the MVP.
- **US2 (Phase 4)**: depends on Foundational. Independent of US1 (search works with or without a selection). Its test for selected stops in results (T049) needs the US1 row variant.
- **US3 (Phase 5)**: depends on US1 (it edits selected stops).
- **US4 (Phase 6)**: depends on US1 (it lists selected stops). US3 is optional (the panel shows saved counts if present).
- **US5 (Phase 7)**: depends on Foundational only. Its search-related tests need US2.
- **Polish (Phase 8)**: depends on every story being included.

### Story completion graph

```text
Setup → Foundational ─┬─▶ US1 (MVP) ─┬─▶ US3
                      │              └─▶ US4
                      ├─▶ US2
                      └─▶ US5
                                   all ─▶ Polish
```

### Within Each User Story

- Tests first, and they must FAIL → domain → data/provider → widgets → wiring into the screen.
- Tasks that edit the same file (`stops_screen.dart`, `stop_row.dart`, `stops_provider.dart`, `selection.dart`) run one after another across stories.

### Parallel Opportunities

- Setup: T002, T003, T004 in parallel after T001. T005 after T002, because both edit `pubspec.yaml`.
- Foundational tests T006–T012 all in parallel. Then implementation T013–T017, T019, T021–T023 in parallel, then T018/T020/T024 → T025 → T026 → T027 → T028/T029, with widgets T030–T032 in parallel and T033 last.
- After Foundational: US1, US2 and US5 can go in parallel (different developers), but merge their `stops_screen.dart` and `stops_provider.dart` changes in order.

## Parallel Example: User Story 1

```text
# Tests together (must fail first):
T034 test/domain/selection_test.dart
T035 test/presentation/providers/selection_provider_test.dart
T036 test/presentation/screens/stops_selection_test.dart

# Then domain and widgets together:
T037 domain selection entities    T038 instructions_args.dart
T040 mode_switch.dart             T041 stops_tabs.dart
T042 continue_button.dart         T045 instructions_placeholder_screen.dart

# Then in sequence: T039 → T043 → T044 → T046
```

## Parallel Example: User Story 2

```text
T047 match_ranges_test   T048 provider search tests   T049 stops_search_test
T050 match_ranges.dart   T052 highlighted_text.dart   T053 stops_search_field.dart   T054 stops_empty_state.dart
then T051 → T055
```

## Implementation Strategy

### MVP First (User Story 1)

1. Phase 1 Setup → Phase 2 Foundational (the address book can be browsed).
2. Phase 3 US1 → **STOP and check**: quickstart checks 1, 3–5, 15. Demo-able.

### Incremental Delivery

1. + US2 search → check 9–12.
2. + US3 package editing → check 6–8.
3. + US4 selected panel → check 14.
4. + US5 alphabet → check 13.
5. Polish: integration test, ADR, design comparison, analyze, quickstart 1–18.

### Notes

- [P] = different files and no dependency on unfinished tasks.
- Commit after each task or group of related tasks. Stop at any checkpoint to check the story on its own.
- Never report a check as passed if it was not run (Constitution, Definition of Done).

## Phase 9: Convergence

- [ ] T079 Run quickstart checks 1–18 by hand on an Android device or emulator against `node backend/server.js`, record pass/fail for each check in validation.md, and add any new discrepancies to docs/api-notes.md per T078, Constitution Definition of Done (missing)
- [X] T080 Add provider and widget tests for a failed search: the error state and Retry are shown, the selection, panel and header survive, and Retry runs the active query again, in frontend/route_builder/test/presentation/ per FR-044, Constitution VII (partial)
- [ ] T081 Add an integration check that hits a known backend failure (429 after 30 requests) and shows the error state, the Retry countdown and recovery with the selection kept, in frontend/route_builder/integration_test/stops_flow_test.dart per Constitution VII, T071 (partial)
- [X] T082 Stop an alphabet jump from triggering load-more in frontend/route_builder/lib/presentation/screens/stops_screen.dart, and prove it with a multi-page widget test per FR-039 (partial)
- [X] T083 Update FR-023, FR-024, US1/AC3, US1/AC6 and the Assumptions in spec.md to match docs/decisions.md rows 1–2 (the initials avatar stays, the pill replaces the phone) and the updated FR-002 (provisional total), and remove the duplicated "List order" sentence per FR-002, FR-023, FR-024 (contradicts)
- [ ] T084 Measure the alphabet-jump time and select/Save frame latency on a device in profile mode, and record the numbers in validation.md per SC-003, SC-009, T076 (partial)
