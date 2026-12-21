# Validation record: Instructions screen (002-stop-instructions)

**Date**: 2026-12-21

## Automated checks

| Check | Result |
|-------|--------|
| `flutter analyze` | No issues found |
| `flutter test` (unit, data, widget) | 316 passed, 0 failed |
| `integration_test/stops_flow_test.dart` (Feature 001) on macOS against a fresh `node backend/server.js 4517` | 1 passed |
| `integration_test/instructions_flow_test.dart` (T074) on macOS against a fresh server | Passed in 6 of 7 runs. See "Flaky run" below |
| `integration_test/instructions_live_checks_test.dart` (quickstart checks 1–9) on macOS against a fresh server | 1 passed (about 2 min 20 s, most of it waiting out the rate limit) |

All integration tests ran with `-d macos --dart-define=API_BASE_URL=http://localhost:4517`. They
were **not** run on the Android emulator, an iOS simulator or web.

### Flaky run

One run of `instructions_flow_test.dart` failed after 40 s, and the error was not captured. Later
runs showed the likely cause. The macOS test window can't be brought to the front ("Failed to
foreground app"), and the integration binding uses the real platform text input. In that
situation, `enterText` right after the field lost focus sometimes doesn't reach the field. This
was reproduced in the live-checks test, where `testTextInput` was not registered. The same steps
pass in widget tests. Both integration tests now set the text of the card typed after a focus
change through the provider. Typing itself is still covered by the first card and by the widget
tests. Before that change the flow test passed 3 of 4 runs; after it, 2 of 2.

## Quickstart manual checks (section 4)

These checks were **run as an automated pass** against the live server
(`instructions_live_checks_test.dart`), not by hand on a phone. Each line below is what that run
asserted. Nobody looked at the screens by eye.

| # | Check | Result | How it was checked |
|---|-------|--------|--------------------|
| 1 | One card per stop in selection order; first active; marks = stop count | Pass | 4 stops (`stp_1002`, `stp_1003`, `stp_1000`, `stp_1001`): cards in that order, active index 0, marks 0–3 and no mark 4 |
| 2 | Photos: striped tiles, then images with labels; "no image" tile; empty text | Pass | Loading tiles shown first. `stp_1002` loaded in about 3.7 s with 2 tiles: "Entrance" with a real image downloaded through Dio and decoded, and "Parking" on the "no image" tile (`url: null`). `stp_1003` has 3 photos. `stp_1000` shows "No photos from the last delivery". Images come from picsum.photos, so this step needed network access |
| 3 | Counter per character; paste 250 → 200/200; Clear all; inactive Clear all | Pass | "1/200" after one character; 250 characters → "200/200"; Clear all → "0/200" and an empty draft; a second tap on the empty field changed nothing |
| 4 | Text kept across cards and after Back + Continue | Pass | Text set on card 1, moved to card 2 and back, then Back to Stops and Continue: the text was still there. The text was set through the provider (see "Flaky run") |
| 5 | Finish with an empty card: nothing sent, warning, feed jumps; typing removes it | Pass | Missing = the empty stop only, feed moved to index 2, warning shown, submission still idle (no request). Text set → warning gone. **Keyboard covering Finish was not checked here** (macOS has no on-screen keyboard); it is covered by `instructions_validation_test.dart` and `instructions_layout_test.dart` |
| 6 | Short swipe springs back; long swipe removes; mark lost; stop deselected on Stops; removing every stop returns to Stops | Pass | 30 % swipe: 4 stops kept. 80 % swipe: the stop was removed, 3 marks, and after Back it was not selected. Later, removing the only stop returned to Stops with nothing selected |
| 7 | Drop-off entry: "coming soon", nothing else changes | Pass | The message text appeared; still 4 stops |
| 8 | Finish with every card filled: spinner, then empty Stops with "Route sent to the driver." | Pass | `busy` was true right after the tap. The run ended on Stops with the message and an empty selection |
| 9 | Partial failure: banner, "Not sent to the driver", read-only, Back blocked, retry only those stops | Pass | Set up with the rate limit: the current window was filled until a `429`, then the test waited for a fresh window and sent 29 `/health` requests. Finish then created `rt_2000` (request 30), and the first notify got `429`. Seen: phase "partially notified", all three stops not sent, a banner naming them, "Not sent to the driver" on the visible card, fields read-only, system Back left the screen open, and the button read "Retry in 60s". After the wait, Finish completed on the **same** route `rt_2000` and returned to Stops. The automatic retry of `stp_1002`'s first `failed` (D20) is implied by the completion, but it was **not observed directly**: the server has no request log |
| 10 | 2.0× text on a small phone: card content scrolls, nothing overlaps | Pass in widget tests only | `instructions_layout_test.dart`: 320×568, 390×844 and 430×932 at 1.0, 1.3 and 2.0, no overflow. **Not run on a device** |

## Design comparison (T080)

- **How**: The design file's markup for states 5, 6 and 7 was extracted. Its sizes, colours, type
  and spacing were compared with the widgets and with the frame test. Positions checked: card top
  139 px, height 420, sides 16, neighbours at 0.8 × 0.94 scale, 65 % opacity and 3 px blur.
- **Fixed**:
  - Photos: the heading-to-row gap is 6 px (was 5).
  - Photos: label strips are centred with 2 px vertical padding.
  - "No image" tile: the camera is drawn in the dark text colour.
  - Drop-off row: now has a white background, and the label sits left-aligned 10 px after the
    icon (it was centred).
  - "Remove from route": left-aligned with 14 px padding (it was centred).
- **Remaining differences**: listed in `docs/decisions.md` rows 14–28. One of them: the design's
  drop-off chevron points left, from a CSS rotation slip (row 28).
- **Not done**: no rendered screenshots were compared and no pixel diff was run. This comparison
  is from markup values only.

## Layout, accessibility and performance (T078, T079, T081)

Layout (`instructions_layout_test.dart`):

- 320×568, 390×844 and 430×932 at text scale 1.0, 1.3 and 2.0.
- Safe areas, the keyboard open on a small phone, 1 stop, and 30 stops (the indicator shrinks).
- Fixed: at 2.0× the counter row ("n/200" and Clear all) overflowed on narrow cards. Both now
  shrink to fit.

Accessibility (`instructions_accessibility_test.dart`):

- Indicator reads "Stop i of n" as a live region.
- The field label includes its count.
- The warning is announced (`instructions_validation_test.dart`).
- Photo tiles are images labelled with their tag.
- Cards have the "Remove from route" action.
- Finish and the drop-off row are labelled buttons ≥ 44 px.
- Clear all reports whether it is enabled.
- Every tappable element has a label.
- Fixed:
  - The drop-off row and Finish hid their tap action from screen readers.
  - Two tap areas showed up as unlabelled nodes: the field's tap-to-focus wrapper and the
    screen's tap-to-dismiss-keyboard area.
- Clear all stays 24 px tall (`docs/decisions.md` row 27).

Performance (`instructions_performance_test.dart`):

- One keystroke rebuilds only the field of its own card. No card, photo block or Finish bar is
  rebuilt.
- Pages are built lazily.
- The neighbour blur no longer changes the widget tree's shape when it switches on or off, so
  cards are not rebuilt mid-scroll.

## Server behavior

No new discrepancies were found. D14–D24 in `docs/api-notes.md` matched what the runs saw:

- photos took about 3.7 s
- the second photo had `url: null`
- `stp_1000` had no photos
- `429` with `Retry-After`, counted across every request

## Not performed

- Checks on the Android emulator, an iOS simulator or web.
- Looking at the screens by eye, and a screenshot or pixel comparison with the design.
- The keyboard covering Finish on a device with an on-screen keyboard (widget tests only).
- Observing `stp_1002`'s automatic notify retry directly.
