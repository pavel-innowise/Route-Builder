# Bug Fix: "Selected stops" title and count removed from the selected-stops panel

- **Slug**: design-mismatch
- **Fixed**: 2026-12-21
- **Assessment**: ./assessment.md
- **Status**: applied

## Summary

The selected-stops panel no longer shows the "Selected stops" title and count above the cards, so it matches the design ("4 · Four stops selected"). For screen readers the panel is still announced as "Selected stops, N". The spec, the UI contract, the task record and the decisions log now describe the same behaviour.

## Changes

| File | Change | Notes |
|------|--------|-------|
| `frontend/route_builder/lib/presentation/widgets/selected_stops_panel.dart` | modified | Removed the heading row (title and count). The root widget is now `Semantics(key: panelKey, container: true, explicitChildNodes: true, label: "Selected stops, N")` around the horizontal card strip. Card spacing is unchanged (`0 / 14 / 10`), the same as the design's bottom bar. |
| `frontend/route_builder/lib/core/constants/app_strings.dart` | modified | Replaced `selectedStops` with `selectedStopsSemantics(int n) => 'Selected stops, $n'`. |
| `frontend/route_builder/lib/core/theme/app_typography.dart` | modified | Removed `selectedTitle`, which nothing uses any more. |
| `frontend/route_builder/test/presentation/widgets/selected_stops_panel_test.dart` | updated test | Checks that no visible title or count is shown and that the screen-reader label is present. |
| `specs/001-stops-selection/spec.md` | modified | User Story 4 intro and scenario 1, FR-034: no visible title or count; screen-reader label "Selected stops, {n}". |
| `specs/001-stops-selection/contracts/stops-screen-ui.md` | modified | The "Panel" string entry now records the screen-reader label only. |
| `specs/001-stops-selection/tasks.md` | modified | Updated the T063 test description to match. |
| `docs/decisions.md` | modified | Rewrote decision #4: the build follows the design and the spec has been changed to agree. |

## Diff Highlights

```dart
// selected_stops_panel.dart
return Semantics(
  key: panelKey,
  container: true,
  explicitChildNodes: true,
  label: AppStrings.selectedStopsSemantics(items.length),
  child: SingleChildScrollView(/* cards, unchanged */),
);
```

## Tests Added or Updated

- `test/presentation/widgets/selected_stops_panel_test.dart` › "lists entries without a visible title or count; × syncs list, header and Continue":
  - `find.textContaining('Selected stops')` finds nothing.
  - The panel contains no "2" count text.
  - `tester.getSemantics(panel)` matches `isSemantics(label: 'Selected stops, 2')`.
  - The existing checks for entries, "4×", the shortened long name and remove/sync still run.
- Mutation check: changing the expected label to "Selected stops, 3" makes the test fail. The original test was then restored.

## Local Verification

- `dart format` on the changed files: no changes.
- `flutter analyze`: no issues. The first draft used the deprecated `containsSemantics`; it was replaced with `isSemantics`.
- `flutter test`: 141 tests passed, including `stops_layout_test`, `stops_screen_frame_test` and `accessibility_test`, which the assessment asked to re-run.
- Not run: `integration_test/stops_flow_test.dart`, because it needs the local staging server and a device. It only uses `SelectedStopsPanel.removeKey`, which is unchanged.
- Not done: checking the screen by eye on a device.

## Deviations from Assessment

- The assessment suggested possibly adding a top padding to the cards. None was needed: the design's bottom bar goes straight from its 10 px top padding to the cards row, and the code's spacing already matches that.
- `AppStrings.selectedStops` was replaced by `selectedStopsSemantics(n)`, one of the two options the answered open questions allowed.
- `tasks.md` T063 was updated as well as the required documents. The assessment listed it as optional.

## Follow-ups

- Run the integration test against staging, and check the screen on a device against the design.
- Check with a screen reader (VoiceOver or TalkBack) that "Selected stops, N" is read before the cards.
- `docs/decisions.md` lists places where the build departs from the spec. Row #4 is no longer a departure, so consider removing it at the next cleanup.
