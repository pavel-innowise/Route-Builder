# Validation record: Stops screen (001-stops-selection)

**Date**: 2026-12-20

## Automated checks

| Check | Result |
|-------|--------|
| `flutter analyze` | No issues found |
| `flutter test` (unit, data, widget) | 141 passed, 0 failed |
| `flutter test integration_test/stops_flow_test.dart -d macos --dart-define=API_BASE_URL=http://localhost:4517` against a freshly started `node backend/server.js 4517` | 1 passed (about 7 s) |

What the integration test covers:

- Data: 24 unique stops, sorted; header shows "| 24 stops".
- Selection: One stop replaces the previous stop; Multi-stop selection; package count saved as 3 and the header shows "4 packages".
- Search: "Sov" returns only Sova; selection survives searching; 8 more searches; clearing restores all 24.
- Panel and navigation: ✕ in the panel removes a stop; Continue opens Instructions with the right `(stopId, packages)`; Back keeps the selection.
- Server failures: the 500 is triggered by request count. The 9th `/v1/stops` call falls inside the search loop, and no error state appeared. The server has no request log, so the 500 was not observed directly.

The integration test was **not** run on the Android emulator, an iOS simulator or web.

## Design comparison (T074)

- **How**: Screenshots of our Default, Selected (4 stops), Popover, Search and Empty states were rendered at 390×844 with the real fonts. They were compared with the design file rendered in headless Chrome.
- **Fixed during the comparison**:
  - The A–Z letters overlapped the group headers. The letters were centred in their 24 px tap box; they are now drawn where the design draws them.
  - The panel "✕" was a text glyph that the app fonts don't have. It is now an icon.
- **Remaining differences**: all intentional, listed in `docs/decisions.md`.
- **Not done**: no pixel-diff tooling was used.

## Layout and accessibility (T073, T075)

Layout:

- Tested sizes: 320×568 and 430×932, at text scale 1.0, 1.3 and 2.0.
- Also tested: safe areas, and the keyboard open while searching.
- All pass with no overflow errors (`stops_layout_test.dart`).

Accessibility:

- `accessibility_test.dart` checks labels, selected state and tap actions.
- It found and fixed two problems:
  - Row text was read twice.
  - Several custom buttons had no screen-reader tap action.
- Not tested with VoiceOver or TalkBack on a real device.

## Performance (T076)

- **Checked in code**:
  - The header, rows, tabs and bottom bar read only the selection state they need (`context.select`/`Selector`), so changing the selection doesn't rebuild the whole screen.
  - The list is built lazily with `SliverVariedExtentList.builder`.
  - The letter jump is a single `jumpTo` to a precomputed offset.
- **Not measured**: rebuild counts and jump timing on a real device (SC-009, ≤ 0.5 s).

## Quickstart manual checks 1–18 (T078)

**None of these were done by hand.** Nobody ran the app on a device and went through the steps. The table shows which automated test covers each check instead. Every check still needs to be done by hand on a device.

| # | Covered by automated test |
|---|---------------------------|
| 1 | Integration test (live header "| 24 stops"); `stops_screen_frame_test` |
| 2 | Integration test (sorted, unique); `stop_sorting_test` |
| 3–4 | `stops_selection_test` (One stop replaces); integration test |
| 5 | `stops_selection_test`; integration test |
| 6–8 | `package_popover_test`, `package_editor_controller_test` |
| 9–12 | `stops_search_test`, `match_ranges_test`, `stops_provider_test`; integration test ("Sov", clear) |
| 13 | `alphabet_bar_test` |
| 14 | `selected_stops_panel_test` |
| 15 | `stops_selection_test` (Continue and the tab hand off the same arguments) |
| 16 | Integration test (indirectly, see above); `retry_interceptor_test` |
| 17 | `stops_screen_frame_test` (error and Retry), with a fake repository rather than a stopped server |
| 18 | `stops_screen_frame_test` (429 countdown), with a fake repository. Not tried against the live rate limit |

No new backend discrepancies were found, so `docs/api-notes.md` is unchanged.

## Re-run after convergence (2026-12-21)

After the convergence tasks (T080, T082, T083): `flutter analyze` clean, `flutter test` **328 passed**.
`instructions_flow_test.dart` passed on macOS against a fresh server.

`stops_flow_test.dart` on macOS against a fresh server is **flaky on this machine**:

| Code | Runs | Result |
|------|------|--------|
| This branch (after T080, T082) | 4 | 1 passed, 3 failed |
| Commit `2dc96df` (before any convergence change) | 2 | 2 failed |

Every failure except one is the same symptom: `enterText` in the search loop never reached the field (`raw` query still the previous one). This is the macOS test-window focus problem described in `specs/002-stop-instructions/validation.md` ("Flaky run"). The other failure (on `2dc96df`) found three `3×` widgets where one was expected. Neither failure involves the alphabet bar or paging that T082 changed. The search-loop fix used in 002 (setting text through the provider after a focus change) has **not** been applied to this test yet. Still not run on an Android device or emulator (T079).
