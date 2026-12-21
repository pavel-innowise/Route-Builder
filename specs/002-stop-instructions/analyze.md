# Analyze and converge record: 002-stop-instructions

The output of `/speckit-analyze` and `/speckit-converge` for this feature, copied from the agent chat (Claude Code session log).

## 1. `/speckit-analyze` (before implementation, 2026-12-20 23:34)

Run after `/speckit-tasks` and before `/speckit-implement`. The agent changed no files during the analysis.

### Report (verbatim)

#### Specification Analysis Report

I found one critical issue. Photos would be downloaded outside the app's single network client, which the constitution forbids. The rest are one high-severity citation gap and several medium and low fixes. No files were changed.

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| D1 | Constitution | CRITICAL | research.md R8 (Images and Dio); plan.md Constitution Check VI; tasks T069 | Photos are downloaded with `Image.network`, which bypasses Dio. Principle VI says "All HTTP communication MUST go through a single, centrally configured Dio setup", and photo downloads are HTTP calls. The plan marks VI as PASS and doesn't justify the exception. | Add a small image loader that fetches photo bytes through the shared Dio and plugs into Flutter's image cache. Update R8, the plan's VI row and T069, and add a data test for it. If you'd rather allow the exception, that needs a separate `/speckit-constitution` amendment. |
| C1 | Coverage (field citation) | HIGH | tasks T050, T042; data-model.md › InstructionsProvider | The tasks that build `InstructionsProvider.missingIds` (T050) and `InstructionsProvider.canPop`/`busy` (T042) don't cite data-model.md. Only the test task T048 cites `missingIds`, and test-only references don't count. | In T050, cite data-model.md › InstructionsProvider.missingIds. In T042, cite InstructionsProvider.busy and InstructionsProvider.canPop. |
| I1 | Inconsistency | MEDIUM | spec.md FR-016, FR-017, SC-005, Key Entities; research.md R2 | The spec says "200 characters", but the limit is really measured in UTF-16 code units, so an emoji counts as 2. Only the edge-case note says so. SC-005 ("the counter always equals the number of characters") can't be tested exactly as written. | Add one sentence to FR-016 defining what counts as a character (the service's measure, research R2). Reword SC-005 to "the counter always equals the length used for the limit". |
| I2 | Inconsistency | MEDIUM | spec.md FR-041 and Edge Cases; research.md R9; tasks T032, T033 | R9 blocks Back while a created route still has stops the driver wasn't notified about. FR-041 makes no exception, and the edge case covers only "while Finish is in progress". | Add the exception to FR-041 (or add an edge case for this partial state) so the spec matches the planned behaviour. |
| U1 | Underspecification | MEDIUM | spec.md FR-040; data-model.md › RouteSubmission.frozen and screen state mapping; tasks T045, T031, T033 | FR-040 forbids editing and removal while the route is being sent. But `frozen` only becomes true once the route exists, and T045 makes fields read-only only when frozen. Fields could still be edited while the create request is running. | In T045, make fields read-only when busy or frozen. Add a check to T033 that fields are read-only during the create request. |
| I3 | Inconsistency | MEDIUM | tasks T019; test/support/pump.dart | T019 says to update `stops_selection_test.dart`, but that file doesn't use the placeholder key. Only `integration_test/stops_flow_test.dart` does. Meanwhile `test/support/pump.dart` builds `SelectionProvider` for the Stops screen itself and will break when the selection moves to the shell (T018). No task covers it. | In T019, replace `stops_selection_test.dart` with `test/support/pump.dart` (provide the shell-level providers) and keep the integration test. |
| D2 | Constitution / convention | MEDIUM | research.md R9 step 3; contracts/instructions-api.md (create, echo row); tasks T041 | The echo check logs a "contract violation". `AppLogger` forbids personal data, and instructions can hold addresses, gate codes or names. Nothing says what may be logged. | Log only the stop id and the lengths sent and received, never the text. Say so in T041 and contract case 12. |
| C2 | Coverage | LOW | spec.md FR-023, SC-004 ("sends the app to the background") | No test checks that text survives going to the background. It is kept in memory, so it's low risk. | Add an app-lifecycle pause/resume step to T033. |
| C3 | Coverage | LOW | spec.md edge case "Removing the active card after a Finish attempt" | No test checks that the remaining cards keep their warnings after a removal. | Add that case to T055. |
| F1 | Inconsistency | LOW | plan.md tree (`instructions_screen_test`); tasks T008, T009, T033, T049, T056, T078 | The tasks split screen tests across several files and add `test/app/app_router_test.dart` and `instructions_accessibility_test.dart`. The plan's file tree doesn't list them. | Update the plan's tree, or note that the tasks list is the authority on test file names. |
| A1 | Ambiguity | LOW | contracts/instructions-api.md (create, "any 2xx other than 201"); data-model.md › CreatedRouteDto ("Response 201") | The two documents disagree on accepting a 2xx response other than 201. | Pick one wording: accept any 2xx response with a valid `id`. |
| U2 | Underspecification | LOW | research.md R9 (404 route_not_found); spec.md SC-009 | If the server loses a route after some stops were notified, the next Finish creates a new route and notifies every stop again. That breaks SC-009's "exactly once" in this rare case. | State the exception in ADR 0003 (T075) and in SC-009's scope. |

##### Coverage summary

| Requirement | Has task? | Task IDs | Notes |
|---|---|---|---|
| FR-001 to FR-007 (feed, indicator, Finish bar, design) | Yes | T009, T021, T023, T025, T026, T080 | |
| FR-008 to FR-010 (card header) | Yes | T009, T022 | |
| FR-011 to FR-014 (photos) | Yes | T060 to T071 | See D1 |
| FR-015 to FR-017 (field, limit, counter) | Yes | T031, T043, T013 | See I1 |
| FR-018 to FR-020 (Clear all) | Yes | T053, T054 | |
| FR-021 (what counts as instructions) | Yes | T004, T013 | |
| FR-022 to FR-024 (automatic saving) | Yes | T007, T016, T033 | Background case: C2 |
| FR-025 (caption) | Yes | T009, T025 | |
| FR-026 to FR-030 (swipe to remove) | Yes | T055 to T059 | |
| FR-031 (drop-off "coming soon") | Yes | T072, T073 | |
| FR-032 to FR-036 (validation and warnings) | Yes | T048 to T052 | |
| FR-037 (no second Finish) | Yes | T032, T042 | |
| FR-038 (keyboard) | Yes | T046, T049 | |
| FR-039, FR-040 (create route, notify) | Yes | T028 to T047 | See U1 |
| FR-040a to FR-040c (success and failures) | Yes | T028, T032, T033, T042, T044 | |
| FR-041 (Back) | Yes | T008, T032, T033 | See I2 |
| FR-042 (accessibility) | Yes | T021, T043, T051, T078 | |
| SC-002, SC-003, SC-005, SC-008, SC-009 | Yes | T048, T032, T031, T056, T028/T074 | |
| SC-004 | Yes | T033 | See C2 |
| SC-007 | Yes | T080 | |
| SC-001, SC-006 (usability outcomes) | — | — | Not counted: these are outcomes, not buildable work |

##### Constrained-field coverage

| Field | Implementing tasks | Notes |
|---|---|---|
| InstructionsPolicy.maxLength, .length, .fit, .hasInstructions | T013 (also T003, T011) | OK |
| InstructionsDraft.byStop and its invariant | T014 | OK |
| DeliveryPhoto.id, .imageUrl, .tag, .width, .height; PhotoTag | T064, T066 | OK |
| RouteSubmissionStop.packages (≥ 1), .instructions | T034 | Matches data-model |
| CreatedRoute.id, .echoedStops | T034, T041 | OK |
| NotifyOutcome variants | T034, T039 | OK |
| StopNotifyState.idempotencyKey, .outcomeUnknown, .status | T035 | OK |
| RouteSubmission.phase, .routeId, .frozen, .retryAfter | T035 | See U1 about `frozen` |
| CreateRouteRequestDto, CreatedRouteDto, NotifyResponseDto, PhotosResponseDto | T038, T066 | OK |
| InstructionsProvider.missingIds, .canPop, .busy | Not cited in T050 or T042 | C1 |

**Unmapped tasks:** none. Every task traces to a story, a requirement or a constitution item (setup, ADRs, docs, analyze).

**Metrics**
- Requirements: 45 (42 functional, 3 of them split into a/b/c, plus 7 buildable success criteria)
- Tasks: 83
- Coverage: 100% of requirements have at least one task
- Ambiguities: 2 (I1, A1)
- Duplications: 0
- Critical issues: 1 (D1)

#### Next Actions

- **Fix D1 before `/speckit-implement`.** Changing the plan is quicker than amending the constitution: route photo downloads through the shared Dio by editing research R8, the plan's VI row and T069, and adding a data test.
- **Fix C1** with two small edits to tasks.md.
- **I1, I2 and U1** are small edits to spec.md and tasks.md and worth doing now. They decide testable behaviour.
- **I3 and D2** are task-wording fixes that will prevent a broken test helper and a logging slip during implementation.
- The low-severity items can be folded into the same edit pass or left as is.

There are no extension hooks to run after analysis.

Would you like me to suggest concrete edits for the top 7 issues (D1, C1, I1, I2, U1, I3, D2)?

### Gate decision

Reply to the agent: "yes, apply the fixes for all 7 issues". The fixes were applied to the spec, plan and tasks before `/speckit-implement` started.

### What the agent changed (verbatim)

I applied all 7 fixes. The task list still has 83 tasks, every one still passes the format check, and the numbering is unchanged.

| Issue | What changed |
|---|---|
| **D1** Photos bypassing Dio (critical) | Photo images are now downloaded through the app's single Dio client, then decoded by a small image loader that still uses Flutter's image cache. `Image.network` is no longer used. Updated: research R8 and R13, the data model (new `PhotoImageRepository` and `LoadPhotoImage`), the API contract (new photo-bytes section and test case 8a), the plan, and tasks T061, T065, T067, T069 and T071. |
| **C1** Missing citations | T042 now cites `InstructionsProvider.busy`, `readOnly` and `canPop` from the data model; T050 cites `finishAttempted` and `missingIds`. |
| **I1** What counts as a character | FR-016 now says characters are counted the way the service counts them, so some emoji count as 2, and the counter and the limit use the same count. SC-005 and the Key Entities entry follow it. |
| **I2** Back during a partial send | FR-041 and its edge case now say Back is blocked while Finish is running, and while a route exists that the driver hasn't been notified about for every stop. |
| **U1** Editing during route creation | The data model has a new `readOnly` state (busy or locked). T045 uses it, so fields, Clear all and the swipe are also off while the create request is running. T033 tests this, and also that text survives the app going to the background (that was C2). |
| **I3** Wrong test files in T019 | T019 now names `integration_test/stops_flow_test.dart` and the Stops test helper `test/support/pump.dart`, which must provide the selection at the shell level, and requires every Feature 001 test to keep passing. |
| **D2** Personal data in logs | The echo-check log now records only the stop id and the two lengths, never the instructions text. This is in research R9, the API contract (table and test case 12) and T041. |

I also updated the plan's spec-alignment notes to mention the FR-041 and FR-016 changes.

Of the low-severity items, only C2 (text surviving the background) was fixed, as part of U1. C3, F1, A1 and U2 are still open. They're small and can be fixed now or during implementation.

The critical and high-severity issues are fixed, so the plan is ready for `/speckit-implement`. You could re-run `/speckit-analyze` first to confirm.

## 2. `/speckit-converge` (after implementation, 2026-12-21)

Code assessed against spec.md, plan.md, every task in tasks.md and the constitution. The agent changed no code; the only write was the new `## Phase 10: Convergence` at the end of tasks.md.

### Convergence findings

| ID | Gap type | Severity | Source | Evidence | Remaining work → task |
|----|----------|----------|--------|----------|----------------|
| F1 | partial | HIGH | FR-040b, FR-040c, edge case "Hand-over fails", D18 | `submit_route.dart` sends every create error (timeout, connection error, 5xx and a definite 4xx alike) to `createFailed`; `routeId` stays null, fields unfreeze, the banner says "Couldn't create the route." If a `201` is lost, the next Finish creates a second route. ADR 0003 accepts this as an "orphan draft"; the spec doesn't mention it | Separate unknown create outcome, its own message, spec text → **T084** |
| F2 | contradicts | MEDIUM | SC-009 vs edge case "Back during hand-over" | `route_submission.dart` `AttemptRouteLost` resets every stop to pending, including ones already `sent`; they are notified again on the new route | Make SC-009 and the code agree → **T085** |
| F3 | partial | LOW | FR-023, SC-004, T033 | The in-memory draft above both screens keeps text, but the lifecycle test checks only the create count, not the field text | Lifecycle widget test → **T086** |

Confirmed in code, not gaps:
- Finish ignores a double tap (`_running` is set synchronously, the button is disabled while busy).
- The notify `Idempotency-Key` is new after `failed` and reused after an unknown outcome; a stop that was `sent` is never notified again.
- A `429` stops the run and shows a countdown.
- The retry interceptor retries GET only.
- Logs carry only the stop id and lengths, never the text.
- FR-040a, FR-040c and FR-041 are implemented.

**Checked**: 98 items (45 FRs, 30 acceptance scenarios, 17 edge cases, 6 buildable SCs) and all 83 tasks; 9 plan decisions (R2–R9, R12); constitution I–VIII, no MUST violated.
**By gap type**: missing 0, partial 2, contradicts 1, unrequested 0. **By severity**: CRITICAL 0, HIGH 1, MEDIUM 1, LOW 1.

**Outcome**: `tasks_appended`. 3 tasks appended (T084–T086, Phase 10). Next step: `/speckit-implement`.

### Implement after converge

The reviewer was asked at the `/speckit-implement` gate about the unchecked `checklists/api-resilience.md` and chose to continue.

- **T084**: `RouteSubmission.createOutcomeUnknown` is true for a timeout, a 5xx or an unreadable answer on create. The screen shows its own banner ("No answer from the server. The route may have been created without notifying the driver. Finish again to send it."). Updated FR-040b, the "Hand-over fails" edge case, ADR 0003 and `docs/decisions.md` row 22.
  - **Deviation from the task text**: a connection error (`DioExceptionType.connectionError`) stays a definite "not created", because the request never reached the server.
- **T085**: the exception is now stated in SC-009 and ADR 0003. The code is unchanged, because the lost route no longer exists for the driver, so every stop has to be on the new one.
- **T086**: a widget test types, runs inactive → hidden → paused → hidden → inactive → resumed, and checks the text and the counter.
- Result: `flutter analyze` clean, `flutter test` 328 passed. One existing provider test was switched from `500` to `422`, because a `500` on create is now an unknown outcome.
