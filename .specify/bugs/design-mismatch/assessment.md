# Bug Assessment: "Selected stops" title and count are shown above the selected-stops cards but are not in the design

- **Slug**: design-mismatch
- **Created**: 2026-12-21
- **Source**: pasted text
- **Verdict**: valid
- **Severity**: low

## Report (verbatim or summarized)

> "При выборе stops над списком отображается количество выбранных, по дизанайнам этой надписи нет, поэттму удаляем"

In English: when stops are selected, a count of the selected stops appears above the list. The designs don't have this label, so it should be removed.

"Над списком" (above the list) refers to the line above the horizontal strip of selected-stop cards: the title "Selected stops" and the count next to it. That is the only place in the app that shows a count of selected stops apart from the "Continue (N stops)" button, and the design has the button.

## Symptom

In Multi-stop mode with at least one stop selected, the selected-stops panel above Continue shows a heading row: "Selected stops" in grey and the number of selected stops in the primary colour. Then come the cards. The design ("4 · Four stops selected" in `designs/Route Builder - Screens.html`) goes straight from the stops list to the cards ("Sova Studio Gallery 12× ✕", "Tal Optic 3× ✕", …) and then "Continue (4 stops)", with no title and no count.

## Reproduction

1. Open the Stops screen.
2. Switch to "Multi-stop route".
3. Tap one or more stops.
4. Above the selected-stop cards (and above Continue) the line "Selected stops  N" appears. The design has no such line.

## Suspected Code Paths

- `frontend/route_builder/lib/presentation/widgets/selected_stops_panel.dart:33-58`: `SelectedStopsPanel.build` draws the heading `Padding > Row` with `Text(AppStrings.selectedStops)` and `Text('${items.length}')`. This is the label to remove.
- `frontend/route_builder/lib/core/constants/app_strings.dart:17`: `AppStrings.selectedStops = 'Selected stops'`. Only the panel heading uses it, so it would be left unused.
- `frontend/route_builder/lib/core/theme/app_typography.dart:130`: `AppTypography.selectedTitle`. Only the heading uses it, so it would be left unused.
- `frontend/route_builder/test/presentation/widgets/selected_stops_panel_test.dart:32-41`: checks that the panel shows the text "Selected stops" and the count "2". This test will fail once the heading is gone and needs to change.
- `docs/decisions.md:11`: decision #4 records that we kept the title and count on purpose, even though the design leaves them out, because the spec requires them.
- `specs/001-stops-selection/spec.md:110` (US4, acceptance scenario 1) and `spec.md:213` (FR-034): both require the "Selected stops" title and the number of selected stops.
- `specs/001-stops-selection/contracts/stops-screen-ui.md:54`: lists "Panel: 'Selected stops'" as a UI string.
- `specs/001-stops-selection/tasks.md:164,170` (T063): its description says the test checks the "Selected stops" title and the count.

## Root Cause Hypothesis

This is not an accident in the code. The spec (FR-034, US4 scenario 1) requires the title and the count, while the design leaves them out, and the team resolved that conflict in favour of the spec (docs/decisions.md #4). The report now resolves it in favour of the design. So the "bug" is a gap between the spec and the design: the code follows the spec, and the spec is out of step with the agreed design. Confidence: **high**. I confirmed it in the code, the decisions log, and the text extracted from the design screen "Four stops selected".

## Proposed Remediation

**Preferred**: Remove the heading row from `SelectedStopsPanel`. The panel becomes just the horizontal `SingleChildScrollView` of cards, keeping `panelKey` on the outer widget so existing finders and layout tests still work. Check the spacing between the list and the first card against the design: the heading's bottom padding (`gap8`) goes away, and the cards may need a small top padding to match. Delete `AppStrings.selectedStops` and `AppTypography.selectedTitle` if nothing else uses them; the codebase has none today. Keep the remove control's semantics label (`'Remove <name>'`) unchanged.

Bring the documents in line in the same change so that the spec, the contract and the code agree:
- `spec.md` FR-034 and US4 scenario 1: drop "title" and "the number of selected stops" from the panel's requirements. The count is still visible on the Continue button (FR-036).
- `contracts/stops-screen-ui.md:54`: remove the "Panel: 'Selected stops'" string.
- `docs/decisions.md` #4: remove the row, or rewrite it to say we now follow the design.
- `tasks.md` T063: update the test description. Optional: these are historical task records.

**Alternatives**:
- Keep the label only for accessibility: give the panel `Semantics(label: 'Selected stops, N')` with no visible text. Screen readers keep the context, and the screen still matches the design. Trade-off: a little more code and a string to keep.
- Hide the heading behind a flag: not worth it. There is no requirement to switch between the two.

**Files likely to change**:
- `frontend/route_builder/lib/presentation/widgets/selected_stops_panel.dart`
- `frontend/route_builder/lib/core/constants/app_strings.dart`
- `frontend/route_builder/lib/core/theme/app_typography.dart`
- `frontend/route_builder/test/presentation/widgets/selected_stops_panel_test.dart`
- `specs/001-stops-selection/spec.md`
- `specs/001-stops-selection/contracts/stops-screen-ui.md`
- `docs/decisions.md`

**Tests to add or update**:
- `selected_stops_panel_test.dart`: replace the checks for "Selected stops" and the count with checks that the panel does **not** contain the text "Selected stops" and does not show a separate count. Keep the checks for card names, "4×", the shortened long name, and remove.
- Run `stops_layout_test.dart` and `stops_screen_frame_test.dart` again. The panel gets about 24 px shorter, so the list viewport and any size or overflow checks may change.
- Run `accessibility_test.dart` again to make sure no semantics test relied on the heading.
- `integration_test/stops_flow_test.dart` only uses `removeKey`, so no change is expected. Run it anyway as a check.

**Spec wording to adopt** (FR-034): the panel shows one entry per stop with its name (shortened if needed), package count and a remove (×) control, as in the design. It has no visible title or count. For screen readers it is announced as "Selected stops, N".

## Risks & Considerations

- **The spec and the code disagree**: if only the code changes, FR-034 and US4 scenario 1 fail validation, and so would `/speckit-analyze` or a re-run of the validation record. Update the spec in the same change.
- **Accessibility**: without the heading, screen-reader users lose the "Selected stops" context for the strip of cards. Each card's remove control still says "Remove <name>", and Continue still gives the count. Consider the semantics-only alternative if accessibility review needs it.
- **Layout**: the panel's height changes, so the list gets more room. Low risk, but layout and golden-style tests may need new expected values.
- No API, data, performance or security impact. The change is purely visual.

## Open Questions

None. The reporter answered all three on 2026-12-21:

- **Remove both the title and the count?** Yes. Neither appears on screen any more.
- **Update the spec in the same fix?** Yes. Change FR-034, US4 scenario 1, `contracts/stops-screen-ui.md` and `docs/decisions.md` #4 together with the code.
- **Keep a label for screen readers only?** Yes. Wrap the panel in `Semantics(container: true, label: 'Selected stops, N')` (or similar) with no visible text. Keep `AppStrings.selectedStops` for this label, or replace it with a function such as `selectedStopsSemantics(int n)`. `AppTypography.selectedTitle` can still be deleted. The widget test should check that the text "Selected stops" is not shown, and that the semantics label is present, using `find.bySemanticsLabel` or `tester.getSemantics`.

These answers override the "Preferred" remediation above wherever they differ: the accessibility alternative is now part of the preferred fix.
