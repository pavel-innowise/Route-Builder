# Analyze and converge record: 001-stops-selection

The output of `/speckit-analyze` and `/speckit-converge` for this feature, copied from the agent chat (Claude Code session log).

## 1. `/speckit-analyze` (before implementation, 2026-12-20 22:01)

Run after `/speckit-tasks` and before `/speckit-implement`. The agent changed no files during the analysis.

### Report (verbatim)

#### Specification Analysis Report: 001-stops-selection

The spec, plan and tasks are consistent and nearly complete. There is **one critical issue**: the central error handling leaves out error types the constitution says it must cover. It's a small fix, but it should be fixed before `/speckit-implement`. There are no extension hooks, so none ran. I changed no files.

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| D1 | Constitution | CRITICAL | constitution §VI. data-model.md `StopsFailure`. contracts/stops-api.md error table. tasks T009, T022 | The constitution says central error handling MUST cover 401/403, validation errors and not found, and turn them into meaningful app errors. The plan's error types are only `Network`, `Timeout`, `RateLimited`, `Server(code)` and `UnexpectedResponse`. 401, 403, 404 and 422 all end up as a generic "server error". | Add `Unauthorized`, `Forbidden`, `NotFound` and `Validation` error types. Map them in T022 and add test cases to T009. About 30 minutes of work. |
| I1 | Inconsistency | MEDIUM | spec.md FR-002 ("as reported by the backend") vs research R4 / plan | The plan counts stops itself because the backend's `total` is one too high. The spec text still says the backend's figure, so a tester working from the spec would expect 25, not 24. | Update FR-002 to match R4 and point to ADR 0001. |
| I2 | Inconsistency | MEDIUM | spec.md Assumptions "List order" | Still says stops are "assumed to arrive... in alphabetical order", but research confirmed they don't (D1). | Rewrite it as confirmed behavior: the app sorts the stops itself. |
| I3 | Inconsistency | MEDIUM | quickstart.md checks 16 and 17 ("reloading", "pull to retry") | Pull-to-refresh and a manual reload are not in the spec or tasks, so those checks can't be done as written. | Rephrase the checks to use the Retry button and restarting the app, or add pull-to-refresh to the spec. |
| C1 | Coverage | MEDIUM | spec FR-001. tasks T029 | The header task covers the title and figures, but not the app icon or the Route Builder logo, and no task extracts those images from the design. | Add a setup task to extract the icon and logo into `assets/`, and include them in T029 and T011. |
| C2 | Coverage | MEDIUM | constitution "UI implementation" (device sizes, safe areas, keyboard). tasks T072–T073 | No task covers small screens, safe areas, large text, or the keyboard covering the selected-stops panel and Continue while searching. | Add a polish task with widget tests on small and large screen sizes and with the keyboard open. |
| U1 | Underspecification | MEDIUM | spec FR-043 "Search active". tasks T048 | It isn't defined what the user sees while a search is waiting or loading (spinner? previous results?), and no test covers it. | Decide this in the design check. My suggestion: keep the previous results and show a small loading indicator in the search field. Add it to T048. |
| C3 | Coverage | MEDIUM | spec Edge Cases (header not shown as 0 while loading. Fast double taps) | Neither edge case has a test. | Add the loading-header case to T011 and the double-tap case to T035. |
| T1 | Test reliability | MEDIUM | tasks T070 | The end-to-end test relies on the server's deterministic every-9th-request failure. Its results will change depending on how many requests the server has already handled. | Restart the server before the run (or read the counter from `/health`) and write the expectations around that. |
| C4 | Coverage | LOW | spec SC-006 (results within 1 s), plan "60 fps" | No task measures either one. | Add a timing check to T076, or accept checking them by hand. |
| C5 | Coverage | LOW | spec FR-027 (a stop selected again starts at 1) | T033 doesn't test selecting a stop a second time. | Add that case to T033. |
| A1 | Ambiguity | LOW | tasks T051 ("design's highlight style") | I haven't confirmed the design actually shows search highlighting. If it doesn't, the style is unspecified. | Check during T073. If missing, use bold in the primary color and record that choice. |
| P1 | Duplication | LOW | spec FR-004 / FR-026 / FR-035 | The "update everything that depends on the selection" rule is stated three times. | Optional: keep FR-026 as the main rule and have the others refer to it. |
| F1 | Field citation | LOW | data-model.md `StopsPageDto.page/page_size/has_more/total_pages`, `StopsPage.page/pageSize` | No task names these fields. They have no rules beyond "used for logging only", so nothing breaks. | Optional: mention them in T018 and T015. |

##### Coverage summary

| Requirement | Has task? | Task IDs | Notes |
|-------------|-----------|----------|-------|
| FR-001 | Partial | T013, T029 | No icon or logo (C1) |
| FR-002 | ✓ | T010, T025, T029 | Text differs from the plan (I1) |
| FR-003, FR-004, FR-005 | ✓ | T035, T043, T045 | |
| FR-006, FR-007, FR-008 | ✓ | T034, T035, T040, T045 | |
| FR-009 to FR-014 | ✓ | T033, T035, T036, T039, T045 | |
| FR-015 to FR-022 | ✓ | T046–T054 | FR-016 is matched by the server, highlighted by T049 |
| FR-023, FR-023a | ✓ | T010, T011, T025, T030, T032 | |
| FR-024 to FR-027 | ✓ | T033, T035, T042, T045 | Selecting again not tested (C5) |
| FR-028 to FR-033 | ✓ | T055–T061 | |
| FR-034, FR-035 | ✓ | T062–T064 | |
| FR-036, FR-037 | ✓ | T034, T041, T044, T045 | |
| FR-038 to FR-042 | ✓ | T065–T069 | |
| FR-043 | ✓ | T011, T035, T048, T057, T073 | "Search active" not defined (U1) |
| FR-044, FR-045 | ✓ | T010, T031, T032, T047, T062 | |
| FR-046 | ✓ | T073 | |
| SC-003 | ✓ | T045, T074 | |
| SC-004, SC-005 | ✓ | T047 | |
| SC-006 | ✗ | — | C4 |
| SC-007 | ✓ | T034, T035, T070 | |
| SC-008 | ✓ | T073, T076 | |
| SC-009 | ✓ | T066, T074 | |

SC-001 and SC-002 are left out because they measure how fast a person can do the task, not something to build.

##### Field citations

| Field | Defined in | Tasks that name it | Notes |
|-------|------------|--------------------|-------|
| `Stop.id/name/address/phone/zone/packagesMax` | data-model › Stop | T015, T058, T059 | ✓ consistent |
| `StopsPage.items/reportedTotal/isLastPage/droppedInvalid` | data-model › StopsPage | T015, T019 | ✓ |
| `StopsPage.page/pageSize` | data-model › StopsPage | — | F1 (no rules on them) |
| `SelectedStop.stop/packages` | data-model › SelectedStop | T036, T058, T063 | ✓ |
| `Selection.mode/items` | data-model › Selection | T036 | ✓ |
| `RouteSummary.name` | data-model › RouteSummary | T013 | ✓ |
| `RouteStopDraft.stopId/packages/name`, `InstructionsArgs.stops` | data-model › InstructionsArgs | T037 | ✓ |
| `StopDto.*` (7 fields), `StopsPageDto.items/total` | data-model › StopDto, StopsPageDto | T018 | ✓ |
| `StopsPageDto.page/page_size/has_more/total_pages` | data-model › StopsPageDto | — | F1 (logging only) |

No task states a rule for a field that contradicts `data-model.md`.

**Tasks not tied to a requirement:** none. Setup, docs and ADR tasks trace back to the constitution (§II, §VIII).

##### Metrics

- Requirements: 54 (47 functional requirements and 7 success criteria that need building work)
- Tasks: 76
- Coverage: 98% (53 of 54 have at least one task; only SC-006 has none)
- Ambiguities: 2 (U1, A1)
- Duplications: 1 (P1)
- Critical issues: 1 (D1)

##### Next steps

1. **Before `/speckit-implement`:** fix D1 in `data-model.md`, `contracts/stops-api.md` and tasks T009 and T022.
2. **Should fix:** I1 and I2 in `spec.md` (text drift from what research found), C1, C2 and C3 in `tasks.md`, and I3 in `quickstart.md`.
3. **Can wait:** everything rated LOW. A1 and C4 can be settled during the design check (T073) and the quickstart run (T076).

Would you like me to suggest concrete edits for the top 8 issues (D1, I1, I2, I3, C1, C2, C3, U1)?

### Gate decision

Reply to the agent: "yes, apply the fixes for all 8 issues". The fixes were applied to the spec, plan and tasks before `/speckit-implement` started.

### What the agent changed (verbatim)

I've applied all 8 fixes. The task list now has 78 tasks: I added 2 new ones and renumbered everything, including the cross-references, dependency notes and parallel examples.

| # | Fix | Files changed |
|---|-----|---------------|
| **D1** (critical) | The error types now include unauthorized (401), forbidden (403), not found (404) and validation (400/422, with any field errors read defensively). The error table and test cases list them. The test, error-mapping and error-screen tasks (T010, T023, T032) cover them. | `data-model.md`, `contracts/stops-api.md`, `research.md` R6, `tasks.md` |
| **I1** | FR-002 now says what the plan does: the app counts the stops it loaded once the list is complete, and shows the backend's `total` only before that. The plan's "deviation" note now says the spec was aligned. | `spec.md`, `plan.md` |
| **I2** | The list-order assumption now states the checked fact: the backend doesn't sort, so the app sorts the stops itself. | `spec.md` |
| **I3** | Checks 16 and 17 no longer mention pull-to-refresh. Check 16 restarts the server and watches its request count. Check 17 uses the Retry button. | `quickstart.md` |
| **C1** | New task **T005** extracts the app icon and logo from the design. The header task (T030) and its tests (T012) now include them. | `tasks.md` |
| **C2** | New task **T075** adds layout tests: small and large screens, text scale up to 2.0, safe areas, and the keyboard open while searching. | `tasks.md` |
| **C3** | T012 checks the header never shows "0 packages \| 0 stops" while loading. T036 checks that a fast double tap never adds a duplicate. | `tasks.md` |
| **U1** | "Search active" is now defined: previous results stay visible and a small loading indicator shows in the search field, unless the design shows something else. This is in FR-043, the data model, the test task T049 and the search-field task T053. | `spec.md`, `data-model.md`, `tasks.md` |

**One more change:** T005 isn't marked as parallel, because T002 (fonts) also edits `pubspec.yaml`. It runs after T002.

**Not done:**
- **The LOW findings** (A1, C4, C5, P1, F1).
- **The flaky-test note (T1)** on the end-to-end test, now T071.
- **Rerunning `/speckit-analyze`** to confirm the critical issue is cleared.

Next step is `/speckit-implement`.

## 2. `/speckit-converge` (after implementation, 2026-12-21)

Code assessed against spec.md, plan.md, every task in tasks.md (checkboxes were not taken as evidence) and the constitution. The agent changed no code; the only write was the new `## Phase 9: Convergence` at the end of tasks.md.

### Convergence findings

| ID | Gap type | Severity | Source | Evidence | Remaining work → task |
|----|----------|----------|--------|----------|----------------|
| F1 | missing | HIGH | T078, Constitution DoD | T078 unchecked. validation.md: "None of these were done by hand". Integration runs on macOS only | Manual quickstart checks 1–18 on an Android device → **T079** |
| F2 | partial | MEDIUM | Constitution VII, T071 | `stops_flow_test.dart` only asserts that no error state appears; the planned 500 is not observed | Integration check for error → Retry → recovery → **T081** |
| F3 | partial | MEDIUM | FR-044, edge case "failed search keeps the selection" | Selection is kept in code (`SelectionProvider`), but no test fails a search | Provider and widget tests → **T080** |
| F4 | partial | LOW | FR-039 ("the bar MUST NOT trigger loading of further pages") | `stops_screen.dart` `_jumpToLetter` → `jumpTo` → `_onScroll` → `_maybeLoadMore` | Suppress load-more on letter jumps → **T082** |
| F5 | contradicts | LOW | FR-023/024, US1/AC3/AC6, Assumptions | Code follows decisions #1–2 (avatar stays, pill replaces phone); spec text still says the badge is replaced. "Header totals" says total is exact from page 1, against FR-002. "List order" sentence duplicated | Align spec wording → **T083** |
| F6 | partial | LOW | SC-003, SC-009, T076 | validation.md: "Not measured: … jump timing on a real device" | Measure on a device → **T084** |

**Checked**: 101 requirements and acceptance criteria (47 FRs, 31 acceptance scenarios, 14 edge cases, 9 SCs) and all 78 tasks. 7 plan decisions plus the technical constraints (350 ms debounce, `page_size` 50, one request in flight, ≤ 1 automatic retry, single Dio). Constitution I–VIII and the Definition of Done: no MUST violated in code.
**By gap type**: missing 1, partial 4, contradicts 1, unrequested 0. **By severity**: CRITICAL 0, HIGH 1, MEDIUM 2, LOW 3.

**Outcome**: `tasks_appended`. 6 tasks appended (T079–T084, Phase 9). Next step: `/speckit-implement`.

### Implement after converge

- **T080**: a provider test (a failed search → error; Retry re-runs "Tal") and a widget test (a failed search keeps the selection, the panel and the header; Retry recovers).
- **T082**: the new widget test first **failed**: a jump to "Z" requested page 2. There were two causes:
  - the scroll listener;
  - the post-frame check after the jump's `setState`.

  The fix pauses paging after an alphabet jump until the user's next drag (`ScrollStartNotification` with drag details), so paging still resumes when the list is already at its end.
- **T083**: in spec.md, FR-023–FR-025, US1/AC3 and AC6 and the Assumptions now match the decisions in `docs/decisions.md` (the avatar stays, the pill replaces the phone, the total is provisional); the duplicate sentence is removed.
- **Still open**:
  - T079 (manual quickstart on a device) and T084 (profiling on a device): no device was attached;
  - T081 (an integration test for 429 recovery): it needs a run of more than a minute against the rate limit. The 429 countdown is covered by `stops_screen_frame_test` with a fake repository.
- Result: `flutter analyze` clean, `flutter test` 328 passed.
