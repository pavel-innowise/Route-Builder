---
description: "Task list for Instructions — Driver Instructions per Stop (Screen 2)"
---

# Tasks: Instructions — Driver Instructions per Stop (Screen 2)

**Input**: Design documents from `/specs/002-stop-instructions/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/instructions-api.md, contracts/instructions-screen-ui.md, quickstart.md

**Tests**: REQUIRED. Constitution Principle VII (non-negotiable) needs unit, data/API, provider, widget and integration tests. Within each phase, write the test tasks first and make sure they FAIL before implementing.

**Organization**: Tasks are grouped by user story (US1–US6 from spec.md), so each story can be built and tested on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependency on unfinished tasks)
- **[Story]**: The user story the task belongs to (US1–US6 from spec.md)

## Path Conventions

- App root: `frontend/route_builder/`. In the tasks, `lib/`, `test/` and `integration_test/` are relative to it.
- Project docs: `docs/` at the repository root.
- Widgets import `package:material_ui/material_ui.dart`, following the existing convention.
- Widget keys and text strings come from contracts/instructions-screen-ui.md. Measurements and tokens come from research.md R4–R6 and R11, checked against design states 5–7 in `designs/Route Builder - Screens.html`.
- "data-model.md › X.y" refers to entity `X`, field or member `y` in data-model.md, which is the source of truth for that constraint.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Dependency, API notes and the length decision record.

- [X] T001 Add `characters` as a direct dependency with the version Flutter pins (`flutter pub add characters` from `frontend/route_builder/`; do not upgrade other locked versions, research R13) in frontend/route_builder/pubspec.yaml
- [X] T002 [P] Add rows D14–D24 from specs/002-stop-instructions/research.md R1 to docs/api-notes.md (documented vs actual, Confirmed/Code-read, `curl` reproduction against `node backend/server.js`, app handling), and replace the "Other endpoints … to be verified" section with them
- [X] T003 [P] Write docs/adr/0002-instructions-length.md (context: design/spec/API.md say 250, server keeps 200 UTF-16 code units (D16); decision: data-model.md › InstructionsPolicy.maxLength = 200 measured as InstructionsPolicy.length; rationale; consequences; how to return to 250), per research R2

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Tokens and strings, the 200-character policy, the shared session (shell route), navigation additions and the screen frame (feed, cards with header, indicator, Finish bar). Every story builds on these.

**⚠️ CRITICAL**: No user story work can start until this phase is complete.

### Tests for Foundation ⚠️

- [X] T004 [P] Unit tests for data-model.md › InstructionsPolicy.maxLength, InstructionsPolicy.length, InstructionsPolicy.fit and InstructionsPolicy.hasInstructions: 199/200/201 ASCII; 250 pasted → 200; emoji counted as 2 and never split (199 + emoji → stays 199); combining marks kept whole; `''`, `'   '`, `'\n\n'`, `null` → no instructions; `' a '` → has instructions. File: frontend/route_builder/test/domain/instructions_policy_test.dart
- [X] T005 [P] Unit tests for data-model.md › InstructionsDraft.byStop (unmodifiable; stored values satisfy its invariant), InstructionsDraft.textOf, .set (fits and removes on empty), .clear, .retainOnly, .missing (feed order, whitespace-only counted as missing). File: frontend/route_builder/test/domain/instructions_draft_test.dart
- [X] T006 [P] Extend provider tests for `SelectionProvider.clear()` (keeps the mode, notifies once) and `removeStop(id)` in frontend/route_builder/test/presentation/providers/selection_provider_test.dart
- [X] T007 [P] Provider tests for `InstructionsDraftProvider`: `setText`/`clear`/`reset`; deselecting a stop on the shared `SelectionProvider` drops its text; selecting it again starts empty (spec edge case "Back to Stops and returning"). File: frontend/route_builder/test/presentation/providers/instructions_draft_provider_test.dart
- [X] T008 [P] Router tests (contracts/instructions-screen-ui.md › Routes): the shell provides one `SelectionProvider` to both pages; Continue pushes `instructions`; Back returns to Stops with the selection intact; `/instructions` with an empty selection redirects to `/stops`. File: frontend/route_builder/test/app/app_router_test.dart
- [X] T009 [P] Widget tests for the screen frame (design state 5): one card per selected stop in selection order (FR-001); card name, "{n}×" and address with keys `instructions.card.{id}.name|packages|address`; a long name is cut with "…" while the count stays whole (FR-009); the first card is active, the next card is partly visible and dimmed (FR-003); indicator has one mark per stop with the active mark elongated and moving when the page changes (FR-004, FR-005); Finish button pinned and not scrolling (FR-006); caption text (FR-025); one stop → one card and one mark. File: frontend/route_builder/test/presentation/screens/instructions_screen_frame_test.dart

### Implementation for Foundation

- [X] T010 [P] Add Screen 2 tokens from research R11 (`feedBackground`, `feedDecor`, `cardSurface`, `cardShadow`, `warning`, `warningText`, `removeArea`, `indicatorDot`, `photoStripeA/B`, `photoLabelScrim`), text styles and sizes to frontend/route_builder/lib/core/theme/app_colors.dart, app_typography.dart and app_spacing.dart
- [X] T011 [P] Add every Screen 2 string from contracts/instructions-screen-ui.md › Text strings (designed and undesigned, plus `counter(int count)` → "{count}/200" built from InstructionsPolicy.maxLength and the semantics labels) to frontend/route_builder/lib/core/constants/app_strings.dart
- [X] T012 [P] Add the photos, routes and notify paths (`stopPhotosPath(id)` with URL encoding, `routesPath`, `notifyPath(routeId)`) to frontend/route_builder/lib/core/network/api_config.dart
- [X] T013 [P] Implement data-model.md › InstructionsPolicy (maxLength, length, fit on grapheme boundaries via `characters`, hasInstructions) in frontend/route_builder/lib/domain/services/instructions_policy.dart
- [X] T014 [P] Implement data-model.md › InstructionsDraft (byStop and its invariant, textOf, set, clear, retainOnly, missing) in frontend/route_builder/lib/domain/entities/instructions_draft.dart
- [X] T015 Add `clear()` and `removeStop(String id)` to frontend/route_builder/lib/presentation/providers/selection_provider.dart (data-model.md › SelectionProvider)
- [X] T016 Implement `InstructionsDraftProvider` (listens to `SelectionProvider`, calls `retainOnly` on change; data-model.md › InstructionsDraftProvider) in frontend/route_builder/lib/presentation/providers/instructions_draft_provider.dart
- [X] T017 Add `backToStops()` and `showMessage(String)` to `AppNavigator` in frontend/route_builder/lib/presentation/navigation/app_navigator.dart; implement them in `GoRouterAppNavigator` (frontend/route_builder/lib/app/router/app_router.dart) with an app-level `ScaffoldMessenger` key set in frontend/route_builder/lib/app/app.dart (research R12); update `RecordingNavigator` in frontend/route_builder/test/support/fakes.dart
- [X] T018 Wrap `stops` and `instructions` in a `ShellRoute` that provides `SelectionProvider` and `InstructionsDraftProvider`; keep `StopsProvider` scoped to `stops`; make `instructions` build `InstructionsScreen` and redirect to `/stops` when the selection is empty (research R3, contracts/instructions-screen-ui.md › Routes) in frontend/route_builder/lib/app/router/app_router.dart
- [X] T019 Delete frontend/route_builder/lib/presentation/screens/instructions_placeholder_screen.dart; change frontend/route_builder/integration_test/stops_flow_test.dart to expect `instructions.screen` instead of `instructions.placeholder`; update the Stops test helper frontend/route_builder/test/support/pump.dart so it provides `SelectionProvider` and `InstructionsDraftProvider` at the shell level, as T018 does, and keep every Feature 001 test passing
  - **Note (2026-12-21)**: `pump.dart` needed no change: the Stops screen only reads `SelectionProvider` from the tree, which the helper still provides. The shell-level setup is covered by the new `test/support/instructions_harness.dart` and `test/app/app_router_test.dart`.
- [X] T020 [P] Shared components: `DashedBorder` (CustomPainter, 1.5 px, radius 10), `StripedPlaceholder` (135°, 6 px stripes), `WarningNote` (15 px "!" circle + 12/16 text) in frontend/route_builder/lib/presentation/components/dashed_border.dart, striped_placeholder.dart and warning_note.dart
- [X] T021 [P] `FeedPositionIndicator` (left 6, centred; 5×5 dots, 5×16 active, gap 6; shrinks gap to 2 then dots to 3 px when `n` does not fit; semantics "Stop {i} of {n}"; key `instructions.indicator`) per research R4 in frontend/route_builder/lib/presentation/widgets/feed_position_indicator.dart
- [X] T022 [P] `CardHeader` (44 px row, radius 10, 1.5 px border: `primary` when active, `border` otherwise; name 15/23 with ellipsis; IBM Plex Mono 13/500 count; address line 11/15 primary) in frontend/route_builder/lib/presentation/widgets/card_header.dart
- [X] T023 [P] `FinishButtonBar` (52 px, radius 12, primary, 15/700 white; padding 12/14 plus bottom safe area; `busy` shows a spinner and disables; key `instructions.finish`) in frontend/route_builder/lib/presentation/widgets/finish_button_bar.dart
- [X] T024 `InstructionsProvider` skeleton: `stops` from the shared selection, `activeIndex`, `setActive(i)` (data-model.md › InstructionsProvider) in frontend/route_builder/lib/presentation/providers/instructions_provider.dart
- [X] T025 `InstructionCard` frame (420 px, radius 16, `cardSurface`, shadow, padding 12/14/10, gap 5; slots for photos, field and drop-off entry; caption 10.5/14; content scrolls inside the card at large text scales) in frontend/route_builder/lib/presentation/widgets/instruction_card.dart
- [X] T026 `InstructionsScreen`: `feedBackground` with the two decorative circles, vertical `PageView.builder` with `viewportFraction` from the 438 px step and per-page scale (0.8 × 0.94), opacity 0.65 and blur 3 for pages farther than 0.5 (research R4), indicator, pinned `FinishButtonBar`, `resizeToAvoidBottomInset: false`, keys from the UI contract, in frontend/route_builder/lib/presentation/screens/instructions_screen.dart
- [X] T027 Register `InstructionsDraftProvider`, `InstructionsProvider` factory and the shell providers in frontend/route_builder/lib/app/di/injection.dart

**Checkpoint**: The screen shows real cards for the selected stops, scrolls and snaps, and the indicator follows. Back returns to Stops with the selection intact.

---

## Phase 3: User Story 1 - Write instructions for every stop and finish (Priority: P1) 🎯 MVP

**Goal**: Type instructions per card (kept automatically) and press Finish to create the route, notify the driver about every stop, and land on an empty Stops screen with a confirmation. Failures keep the user on the screen and retry only what failed.

**Independent Test**: With every card filled, Finish creates one route and notifies each stop once (including a first `failed` for `stp_1002`), clears the selection and shows "Route sent to the driver." on Stops. Text survives moving between cards and Back/return. Failure paths (create error, partial notify, 429, route lost) behave as research R9 says.

### Tests for User Story 1 ⚠️

- [X] T028 [P] [US1] State-machine tests for data-model.md › RouteSubmission (phase, routeId, stops, frozen, retryAfter, failure) and StopNotifyState (status, idempotencyKey, outcomeUnknown): every row of the research R9 table; new key for the first attempt and after `NotifyRejected`, same key after unknown; `sent` never retried; 429 stops the run and marks the rest not sent; `404 route_not_found` drops `routeId` and unfreezes; a later Finish notifies only `notSent` stops; create failure leaves content unfrozen. File: frontend/route_builder/test/domain/route_submission_test.dart
- [X] T029 [P] [US1] Data tests for create route and notify, cases 9–20 of contracts/instructions-api.md (request body and header, data-model.md › CreatedRoute.id required, NotifyOutcome mapping, no interceptor retry on POST). File: frontend/route_builder/test/data/routes_remote_data_source_test.dart
- [X] T030 [P] [US1] Repository tests: every `DioException`/`FormatException` → `StopsFailure` subtype; truncated echo of RouteSubmissionStop.instructions → `Ok` plus a logged violation (data-model.md › CreatedRoute.echoedStops). File: frontend/route_builder/test/data/routes_repository_impl_test.dart
- [X] T031 [P] [US1] Widget tests for `InstructionsField`: placeholder "Special instructions for the driver…" and "0/200"; the counter updates per keystroke (74 characters → "74/200"); typing past the limit is ignored; pasting 250 characters → "200/200"; an emoji counts as 2 and is never split (data-model.md › InstructionsPolicy.fit); line breaks allowed; read-only when frozen. File: frontend/route_builder/test/presentation/widgets/instructions_field_test.dart
- [X] T032 [P] [US1] Provider tests for the Finish flow with fake repositories and fixed keys: payload in feed order with saved packages and the text as typed (SC-003); sequential notify; `busy` during the run and a second `finish()` ignored (FR-037); success → `SelectionProvider.clear()`, draft reset, `backToStops()`, `showMessage("Route sent to the driver.")`; create failure → `createFailed`; partial → `partiallyNotified` with names; `canPop` false while busy and while frozen and not completed. File: frontend/route_builder/test/presentation/providers/instructions_provider_test.dart
- [X] T033 [P] [US1] Screen tests: text kept when scrolling to another card and back and after Back/return (FR-022–FR-024); busy spinner; create-error banner; partial banner (`instructions.banner`) and "Not sent to the driver" on the right cards (`instructions.card.{id}.notSent`); fields read-only while the create request is in flight and once the route exists (FR-040); text still present after an app pause/resume lifecycle cycle (FR-023); system Back blocked while frozen; Finish disabled until `retryAfter` with "Retry in {s}s". File: frontend/route_builder/test/presentation/screens/instructions_finish_test.dart

### Implementation for User Story 1

- [X] T034 [P] [US1] Entities data-model.md › RouteSubmissionStop (stopId, packages ≥ 1, instructions), CreatedRoute (id, status, echoedStops) and NotifyOutcome (NotifySent, NotifyRejected, NotifyUnknown) in frontend/route_builder/lib/domain/entities/route_submission.dart, created_route.dart and notify_outcome.dart
- [X] T035 [US1] State machine data-model.md › RouteSubmission and StopNotifyState (all fields; transitions from the diagram; key rules from research R9) in frontend/route_builder/lib/domain/entities/route_submission.dart
- [X] T036 [P] [US1] `IdempotencyKeys` (`next()` → 32 hex chars from `Random.secure()`, injectable) in frontend/route_builder/lib/core/utils/idempotency_keys.dart
- [X] T037 [P] [US1] `RoutesRepository` contract (data-model.md › Repository contracts) and use cases `CreateRoute`, `NotifyDriver` in frontend/route_builder/lib/domain/repositories/routes_repository.dart, frontend/route_builder/lib/domain/usecases/create_route.dart and notify_driver.dart
- [X] T038 [P] [US1] DTOs data-model.md › CreateRouteRequestDto / CreatedRouteDto and NotifyResponseDto (lenient parsing as specified) in frontend/route_builder/lib/data/models/route_dto.dart and notify_dto.dart
- [X] T039 [US1] Mapper DTO → CreatedRoute and NotifyOutcome (NotifySent only when `stop_id` matches; anything unexpected → NotifyUnknown) in frontend/route_builder/lib/data/mappers/route_mapper.dart
- [X] T040 [US1] `RoutesRemoteDataSource`: `POST /v1/routes` with JSON body; `POST /v1/routes/{id}/notify` with `Idempotency-Key` (contracts/instructions-api.md) in frontend/route_builder/lib/data/datasources/routes_remote_data_source.dart
- [X] T041 [US1] `RoutesRepositoryImpl` (FailureMapper, explicit mapping, echo check with an `AppLogger` contract-violation log that contains only the stop id and the sent and received lengths, never the instructions text) in frontend/route_builder/lib/data/repositories/routes_repository_impl.dart
- [X] T042 [US1] Add `setText(id, text)` and `finish()` to `InstructionsProvider`, with data-model.md › InstructionsProvider.busy, InstructionsProvider.readOnly and InstructionsProvider.canPop as defined there: build RouteSubmissionStop list from the selection and draft (if any stop lacks instructions, do nothing here; US2 adds warnings); run create once and notify sequentially with the research R9 retry and key rules, 500 ms before the automatic retry of a `failed`; expose `busy`, `canPop`, banner state; on success clear the session, `backToStops()` and `showMessage` in frontend/route_builder/lib/presentation/providers/instructions_provider.dart
- [X] T043 [P] [US1] `InstructionsField` (multi-line `TextField`, min height 84, radius 10, padding 10, 15/23 text; a `TextInputFormatter` that applies InstructionsPolicy.fit; counter "n/200" in IBM Plex Mono 12/16 with key `instructions.card.{id}.counter`; semantics label with the count; read-only flag) in frontend/route_builder/lib/presentation/widgets/instructions_field.dart
- [X] T044 [P] [US1] `InstructionsBanner` (warning tokens, "!" icon, create-error / partial / route-lost texts, countdown text) in frontend/route_builder/lib/presentation/widgets/instructions_banner.dart
- [X] T045 [US1] Wire the field, the "Not sent to the driver" note, the banner, `FinishButtonBar.busy`, `PopScope(canPop)` and the read-only state from data-model.md › InstructionsProvider.readOnly (true while busy, including during the create request, and once the route exists) into frontend/route_builder/lib/presentation/widgets/instruction_card.dart and frontend/route_builder/lib/presentation/screens/instructions_screen.dart
- [X] T046 [US1] Keyboard handling (research R5): the feed bottom follows `viewInsets.bottom`, the active field stays visible above the keyboard, Finish stays pinned and covered, scrolling to another card or tapping outside unfocuses, in frontend/route_builder/lib/presentation/screens/instructions_screen.dart
- [X] T047 [US1] Register `RoutesRemoteDataSource`, `RoutesRepository`, `CreateRoute`, `NotifyDriver`, `IdempotencyKeys` in frontend/route_builder/lib/app/di/injection.dart; add `ManualRoutesRepository` and `SequentialKeys` fakes to frontend/route_builder/test/support/fakes.dart

**Checkpoint**: A route with filled cards is created and sent to the driver; every failure path keeps the user on the screen with a way to retry.

---

## Phase 4: User Story 2 - Be stopped from finishing with a stop that has no instructions (Priority: P1)

**Goal**: Finish with any empty (or whitespace-only) card sends nothing, warns on exactly those cards and brings the first one into view.

**Independent Test**: Leave cards empty, press Finish: no request is made, warnings appear only on empty cards, the feed jumps to the first one; typing a non-space character removes that card's warning; no warning before the first attempt.

### Tests for User Story 2 ⚠️

- [X] T048 [P] [US2] Provider tests: `finish()` with missing stops sets `finishAttempted`, computes data-model.md › InstructionsProvider.missingIds via InstructionsDraft.missing, emits one scroll request for the first missing index, and calls no repository (SC-002); whitespace-only counts as missing; the flag stays on; no warnings before the first attempt (FR-036). File: frontend/route_builder/test/presentation/providers/instructions_provider_validation_test.dart
- [X] T049 [P] [US2] Widget tests for design state 6: warning border 1.5 `warning`, "!" icon and "Add instructions for this stop before finishing" (`instructions.card.{id}.warning`) on exactly the empty cards; feed animates to the first empty card; typing a letter removes the warning; the keyboard covers Finish while the field and warning stay visible (FR-038). File: frontend/route_builder/test/presentation/screens/instructions_validation_test.dart

### Implementation for User Story 2

- [X] T050 [US2] Add validation to `InstructionsProvider.finish()` before the run starts: data-model.md › InstructionsProvider.finishAttempted and InstructionsProvider.missingIds (via InstructionsDraft.missing), plus the scroll request, in frontend/route_builder/lib/presentation/providers/instructions_provider.dart
- [X] T051 [US2] Warning state in `InstructionsField` (1.5 px `warning` border + `WarningNote` under the field, announced with `SemanticsService.announce` when it appears) in frontend/route_builder/lib/presentation/widgets/instructions_field.dart
- [X] T052 [US2] Listen to scroll requests and `animateToPage(firstMissingIndex)` in frontend/route_builder/lib/presentation/screens/instructions_screen.dart

**Checkpoint**: US1 + US2 together are the full P1 flow.

---

## Phase 5: User Story 3 - Clear instructions in one tap (Priority: P2)

**Goal**: Clear all empties a card's field; it is inactive on an empty field.

**Independent Test**: Type, tap Clear all → placeholder and "0/200"; on an empty field Clear all is greyed and does nothing; a cleared stop counts as missing on Finish.

### Tests for User Story 3 ⚠️

- [X] T053 [P] [US3] Widget tests: Clear all (`instructions.card.{id}.clear`) active colour with text, `#93A3AC` and no effect when empty, tap clears the field and counter, disabled when frozen; a cleared card shows the warning after a Finish attempt. File: frontend/route_builder/test/presentation/widgets/instructions_clear_all_test.dart

### Implementation for User Story 3

- [X] T054 [US3] Add `clearText(id)` to frontend/route_builder/lib/presentation/providers/instructions_provider.dart and the Clear all link (12/16 underlined, right of the counter, active/inactive per FR-019/FR-020) to frontend/route_builder/lib/presentation/widgets/instructions_field.dart

---

## Phase 6: User Story 4 - Remove a stop from the route by swiping (Priority: P2)

**Goal**: Swipe a card right past the threshold to remove the stop from the route and from the Stops selection.

**Independent Test**: A short swipe springs back; a full swipe removes the stop, the indicator loses a mark, Back shows the stop unselected on Stops; removing the last stop returns to an empty Stops screen; the semantics action removes too; removal is unavailable while busy or frozen.

### Tests for User Story 4 ⚠️

- [X] T055 [P] [US4] Provider tests: `removeStop(id)` removes from the shared selection and draft, picks the next (or previous) card as active, calls `backToStops()` when none are left (FR-029), and is ignored while `busy` or data-model.md › RouteSubmission.frozen. File: frontend/route_builder/test/presentation/providers/instructions_provider_remove_test.dart
- [X] T056 [P] [US4] Widget tests for design state 7: dragging right reveals `removeArea` with "Remove from route"; release below half width springs back (SC-008); past half removes; a left drag and a mostly vertical drag never remove; the custom semantics action "Remove from route" removes; the indicator count updates. File: frontend/route_builder/test/presentation/screens/instructions_remove_test.dart

### Implementation for User Story 4

- [X] T057 [US4] Implement `removeStop(id)` in frontend/route_builder/lib/presentation/providers/instructions_provider.dart
- [X] T058 [P] [US4] `RemoveFromRouteBackground` (radius 16, `removeArea`, label 14/20/700 white in the left 150 px) in frontend/route_builder/lib/presentation/widgets/remove_from_route_background.dart
- [X] T059 [US4] Wrap each card in `Dismissible(key: instructions.card.{id}, direction: startToEnd, dismissThresholds: {startToEnd: 0.5})` disabled while busy or frozen, plus `CustomSemanticsAction('Remove from route')` (research R6), unfocusing the field when a swipe starts, in frontend/route_builder/lib/presentation/screens/instructions_screen.dart

---

## Phase 7: User Story 5 - See photos from the last delivery (Priority: P3)

**Goal**: Each card shows the stop's last-delivery photos with labels, with loading, empty and error states.

**Independent Test**: Against fakes and the local server: striped tiles while loading; labelled photos; the "no image" tile for `url: null` or a broken image; "No photos from the last delivery" when there are none; "Couldn't load photos." with Retry on failure; only the active and next cards are requested, once each.

### Tests for User Story 5 ⚠️

- [X] T060 [P] [US5] DTO and mapper tests, cases 1–6 of contracts/instructions-api.md (data-model.md › DeliveryPhoto.id skip rule, DeliveryPhoto.imageUrl null rules, DeliveryPhoto.tag unknown → null, DeliveryPhoto.width/height parsing; `items` `null`/`[]`/`{}`). File: frontend/route_builder/test/data/photos_dto_test.dart
- [X] T061 [P] [US5] Data source and repository tests, cases 7–8a (path encoding, 404 → `NotFoundFailure`, 429 with `Retry-After`, GET retried once on 500 by the shared interceptor; photo bytes fetched through the shared Dio with `Accept: image/*`, and `404`, empty body or non-image content type → `Err`). File: frontend/route_builder/test/data/photos_remote_data_source_test.dart
- [X] T062 [P] [US5] Provider tests for `LastDeliveryPhotosProvider`: `ensureLoaded` for active and next only; one request per stop; cached results reused; failure → `failed` and `retry` reloads; 429 retry waits for `retryAfter`; dispose cancels in-flight requests through `CancelSignal`. File: frontend/route_builder/test/presentation/providers/last_delivery_photos_provider_test.dart
- [X] T063 [P] [US5] Widget tests with an in-memory `PhotoImageFactory`: loading tiles; three equal-width tiles with "Entrance"/"Parking"/"Back door" strips; no strip for an unknown tag; "no image" tile for `imageUrl == null` and for an image error; more than 3 → horizontal scroll (FR-013); empty and error texts; Retry key `instructions.card.{id}.photos.retry`; a photos failure leaves the field usable. File: frontend/route_builder/test/presentation/widgets/last_delivery_photos_test.dart

### Implementation for User Story 5

- [X] T064 [P] [US5] Entities data-model.md › PhotoTag and DeliveryPhoto (id, imageUrl, tag, width, height) in frontend/route_builder/lib/domain/entities/photo_tag.dart and delivery_photo.dart
- [X] T065 [P] [US5] `PhotosRepository` and `PhotoImageRepository` contracts and the `GetLastDeliveryPhotos` and `LoadPhotoImage` use cases in frontend/route_builder/lib/domain/repositories/photos_repository.dart, photo_image_repository.dart and frontend/route_builder/lib/domain/usecases/get_last_delivery_photos.dart, load_photo_image.dart
- [X] T066 [P] [US5] DTOs data-model.md › DeliveryPhotoDto / PhotosResponseDto and the mapper to DeliveryPhoto in frontend/route_builder/lib/data/models/photos_dto.dart and frontend/route_builder/lib/data/mappers/photo_mapper.dart
- [X] T067 [US5] `PhotosRemoteDataSource` (`GET /v1/stops/{id}/photos`), `PhotoImageRemoteDataSource` (photo bytes through the shared Dio, contracts/instructions-api.md › Photo image bytes) and their repositories in frontend/route_builder/lib/data/datasources/photos_remote_data_source.dart, photo_image_remote_data_source.dart and frontend/route_builder/lib/data/repositories/photos_repository_impl.dart, photo_image_repository_impl.dart
- [X] T068 [US5] `LastDeliveryPhotosProvider` (data-model.md › LastDeliveryPhotosProvider; research R8) in frontend/route_builder/lib/presentation/providers/last_delivery_photos_provider.dart
- [X] T069 [P] [US5] `RepositoryImageProvider` (an `ImageProvider` keyed by URL that loads bytes with `LoadPhotoImage` and decodes them, so `ImageCache` still applies; no `Image.network`, research R8), `PhotoImageFactory` (default `RepositoryImageProvider`) and `PhotoTile` (60 px, radius 8; image cover; `StripedPlaceholder` while loading; the design's "no image" tile on null URL or error; label strip) in frontend/route_builder/lib/presentation/widgets/photo_tile.dart
- [X] T070 [US5] `LastDeliveryPhotos` block (heading 11/15, row of tiles with width `(rowWidth − 12) / 3`, gap 6, horizontal scroll, empty and error states) in frontend/route_builder/lib/presentation/widgets/last_delivery_photos.dart
- [X] T071 [US5] Wire the block into `InstructionCard`; call `ensureLoaded` for the active and next stop on page change; provide `LastDeliveryPhotosProvider` per screen; register the photos and photo-image data sources, repositories, use cases and `PhotoImageFactory` in frontend/route_builder/lib/presentation/screens/instructions_screen.dart and frontend/route_builder/lib/app/di/injection.dart

---

## Phase 8: User Story 6 - Add a photo of the drop-off point (Priority: P3)

**Goal**: The drop-off entry is shown as designed and tapping it says the feature is coming soon.

**Independent Test**: Tap the entry: "Adding a photo of the drop-off point is coming soon." appears, and nothing else on the screen changes.

### Tests for User Story 6 ⚠️

- [X] T072 [P] [US6] Widget test: the entry (`instructions.card.{id}.dropOff`) shows the camera icon, label and chevron in a 50 px dashed row; tapping calls `showMessage` with the coming-soon text and changes no state. File: frontend/route_builder/test/presentation/widgets/drop_off_photo_entry_test.dart

### Implementation for User Story 6

- [X] T073 [US6] `DropOffPhotoEntry` (`DashedBorder`, outline camera icon drawn as in the design, label 14/20, chevron, ≥ 44 px tap target) wired into `InstructionCard` with `AppNavigator.showMessage` in frontend/route_builder/lib/presentation/widgets/drop_off_photo_entry.dart and frontend/route_builder/lib/presentation/widgets/instruction_card.dart

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: End-to-end coverage, documentation, design check and the Definition of Done.

- [X] T074 [P] Integration test against the local server: select 3 stops including Sova Studio Gallery (`stp_1002`), Continue, Finish with one empty card (warning, nothing sent), fill it, Finish → empty Stops screen with "Route sent to the driver." (the first `failed` for `stp_1002` is retried automatically). File: frontend/route_builder/integration_test/instructions_flow_test.dart
- [X] T075 [P] Write docs/adr/0003-finish-flow-and-idempotency.md (create once, no POST retry and the orphan-draft consequence, sequential notify, key reuse rules from D20–D22, 429 and 404 handling, frozen content and blocked Back) per research R9
- [X] T076 [P] Add Screen 2 rows to docs/decisions.md: "/200" counter (ADR 0002), photo tile width and the "no image" tile, photo empty/error states, coming-soon and success snackbars, banners, indicator shrinking, design "64/250" inconsistency, Back blocked in the partial state
- [X] T077 [P] Update specs/001-stops-selection/contracts/stops-screen-ui.md: `SelectionProvider` lives in the shell; the placeholder is replaced by `InstructionsScreen`; new `AppNavigator` methods
- [X] T078 [P] Accessibility pass: indicator "Stop {i} of {n}", field label with the count, warning announced, photo tile labels, "Remove from route" action, tap targets ≥ 44 px where the design allows, in frontend/route_builder/lib/presentation/widgets/ and frontend/route_builder/test/presentation/instructions_accessibility_test.dart
- [X] T079 Layout and device tests: 320×568 and 430×932, text scale 1.0/1.3/2.0 (card content scrolls inside the card), safe areas, keyboard open, 1 stop and 30 stops (indicator shrink). File: frontend/route_builder/test/presentation/screens/instructions_layout_test.dart. Fix findings in frontend/route_builder/lib/presentation/
- [X] T080 Compare states 5, 6 and 7 side by side with designs/Route Builder - Screens.html (spacing, colours, type, radii, neighbour transforms, dashed row, indicator) and fix differences in frontend/route_builder/lib/presentation/ and frontend/route_builder/lib/core/theme/
- [X] T081 Performance check: blur only on non-active pages, `context.select`/`Selector` for the card, counter, banner and Finish so typing rebuilds only its card, pages built lazily, in frontend/route_builder/lib/presentation/screens/instructions_screen.dart
- [X] T082 Run `flutter analyze` (no issues) and `flutter test` in frontend/route_builder/ and fix all findings
- [X] T083 Run the quickstart.md manual checks 1–10 against the local server and record each result in specs/002-stop-instructions/validation.md, saying explicitly which checks could not be run (Constitution, Definition of Done); add any new discrepancy to docs/api-notes.md

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies.
- **Foundational (Phase 2)**: depends on Setup. Blocks all stories.
- **US1 (Phase 3)**: depends on Foundational. MVP together with US2.
- **US2 (Phase 4)**: depends on US1 (it extends `finish()` and `InstructionsField`).
- **US3 (Phase 5)**: depends on US1 (`InstructionsField`). Its "counts as missing" check needs US2.
- **US4 (Phase 6)**: depends on Foundational. Its "disabled while busy or frozen" tests need US1.
- **US5 (Phase 7)**: depends on Foundational only.
- **US6 (Phase 8)**: depends on Foundational only.
- **Polish (Phase 9)**: depends on every story being included.

### Story completion graph

```text
Setup → Foundational ─┬─▶ US1 ─┬─▶ US2 (US1 + US2 = MVP)
                      │        └─▶ US3
                      ├─▶ US4
                      ├─▶ US5
                      └─▶ US6
                                 all ─▶ Polish
```

### Within Each User Story

- Tests first, and they must FAIL → domain → data → provider → widgets → wiring into the screen and DI.
- Tasks that edit the same file run one after another across stories: `instructions_provider.dart` (T024, T042, T050, T054, T057), `instructions_field.dart` (T043, T051, T054), `instructions_screen.dart` (T026, T045, T046, T052, T059, T071), `instruction_card.dart` (T025, T045, T073), `injection.dart` (T027, T047, T071), `route_submission.dart` (T034, T035).

### Parallel Opportunities

- Setup: T002 and T003 in parallel with T001.
- Foundational tests T004–T009 all in parallel. Then T010–T014, T020–T023 in parallel; then T015 → T016 → T017 → T018 → T019; then T024 → T025 → T026 → T027.
- After Foundational: US1, US4, US5 and US6 can be built in parallel by different people; merge their changes to `instructions_screen.dart`, `instruction_card.dart` and `injection.dart` in order.

## Parallel Example: User Story 1

```text
# Tests together (must fail first):
T028 test/domain/route_submission_test.dart
T029 test/data/routes_remote_data_source_test.dart
T030 test/data/routes_repository_impl_test.dart
T031 test/presentation/widgets/instructions_field_test.dart
T032 test/presentation/providers/instructions_provider_test.dart
T033 test/presentation/screens/instructions_finish_test.dart

# Then together:
T034 entities   T036 idempotency_keys.dart   T037 repository + use cases
T038 DTOs       T043 instructions_field.dart  T044 instructions_banner.dart

# Then in sequence: T035 → T039 → T040 → T041 → T042 → T045 → T046 → T047
```

## Parallel Example: User Story 5

```text
T060 photos_dto_test   T061 photos_remote_data_source_test
T062 last_delivery_photos_provider_test   T063 last_delivery_photos_test
T064 entities   T065 repository + use case   T066 DTOs + mapper   T069 photo_tile.dart
then T067 → T068 → T070 → T071
```

## Implementation Strategy

### MVP First (User Stories 1 and 2, both P1)

1. Phase 1 Setup → Phase 2 Foundational (the screen shows cards for the selected stops).
2. Phase 3 US1 → Phase 4 US2 → **STOP and check**: quickstart checks 1, 3 (counter part), 4, 5, 8, 9. Route creation and driver notification work end to end.

### Incremental Delivery

1. + US3 Clear all → check 3.
2. + US4 swipe to remove → check 6.
3. + US5 photos → check 2.
4. + US6 drop-off entry → check 7.
5. Polish: integration test, ADR 0003, decisions, design comparison, analyze, quickstart 1–10.

### Notes

- [P] = different files and no dependency on unfinished tasks.
- Commit after each task or group of related tasks. Stop at any checkpoint to check the story on its own.
- Never report a check as passed if it was not run (Constitution, Definition of Done).

## Phase 10: Convergence

- [X] T084 Treat a timeout, connection error or 5xx on `POST /v1/routes` as an unknown outcome, separate from a definite failure: show its own message that a route may already exist, add the state to RouteSubmission and SubmitRoute with tests, and record the orphan-route trade-off from ADR 0003 in spec.md FR-040b and the edge cases per FR-040b, FR-040c, Edge Cases "Hand-over fails", D18 (partial)
- [X] T085 Make SC-009 consistent with `AttemptRouteLost` handling: either keep stops already sent as sent when the route is created again, or state the exception in SC-009 and ADR 0003 per SC-009, Edge Cases "Back during hand-over" (contradicts)
- [X] T086 Add a widget test that types into a card, runs the app lifecycle through inactive → hidden → paused → resumed, and checks the field text and counter are unchanged, in frontend/route_builder/test/presentation/screens/ per FR-023, SC-004, T033 (partial)
