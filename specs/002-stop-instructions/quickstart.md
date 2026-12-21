# Quickstart: Checking the Instructions screen

How to show the feature works from start to finish. Behavior details are in [spec.md](./spec.md),
[data-model.md](./data-model.md) and [contracts/](./contracts/).

## Prerequisites

- Flutter 3.50.3, Node 18+, an iOS simulator or Android emulator (Chrome works for local checks)
- Feature 001 (Stops screen) working, because Instructions is reached from it

## 1. Start the backend

```bash
cd backend && node server.js            # http://localhost:4000
```

Restart it before each manual run: the failure schedule and the 30 requests/min limit are global
counters. Useful facts for checking (research R1):
- Photos take about 4 s. `stp_1000` has none, `stp_1002` has two (the second without an image),
  `stp_1003` (Daily Farm Deli) has three.
- The first notify for `stp_1002`, `stp_1005`, `stp_1008`, … fails and the second succeeds.
- The server keeps only 200 characters of instructions.

## 2. Run the automated checks

```bash
cd frontend/route_builder
flutter pub get
flutter analyze                               # must be clean
flutter test                                  # unit + data + widget
flutter test integration_test -d <device>     # needs the server from step 1
```

For the server-dependent parts of the manual checks below, `integration_test/instructions_live_checks_test.dart`
runs checks 1–9 against a fresh server (about 2 minutes; it waits out the rate limit for check 9).

Expected: all pass. The integration test selects 3 stops including Sova Studio Gallery
(`stp_1002`), tries Finish once with an empty card (warning shown, nothing sent), fills it, finishes,
and ends on an empty Stops screen with "Route sent to the driver."

## 3. Run the app

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:4000
```

Android emulator: use `http://10.0.2.2:4000`.

## 4. Manual checks (compare against design states 5–7)

1. Select Sova Studio Gallery, Tal Optic, Daily Farm Deli and Bluebell Event Hall on Stops (the
   design's "Flower Lakes" is not in the staging data), press Continue. One card per stop, in
   selection order; the first is active; indicator marks = stop count. (US1-1, US1-2)
2. Photos: striped tiles for about 4 s, then images with labels; a missing image shows the white
   tile with the faded camera icon; a stop with none says "No photos from the last delivery". (US5)
3. Type text: the counter goes up per character; paste 250 characters → "200/200". Clear all
   empties the field; on an empty field it is greyed and does nothing. (US3, FR-016–FR-020)
4. Scroll between cards and back; the text is still there. Go Back to Stops and Continue again;
   the text is still there for stops that stayed selected. (FR-022–FR-024)
5. Leave one card empty and press Finish: nothing is sent; the empty card has the amber border and
   "Add instructions for this stop before finishing"; the feed jumps to it. Tap the field: the
   keyboard covers Finish, the field stays visible. Type a letter: the warning goes. (US2, state 6)
6. Swipe a card right a little and release: it springs back. Swipe past half: it is removed, the
   indicator loses a mark, and on Back the stop is no longer selected on Stops. Remove every stop:
   you land on Stops with nothing selected. (US4, state 7)
7. Tap "Photo of the drop-off point": a "coming soon" message, nothing else changes. (US6)
8. Finish with every card filled (include Sova Studio Gallery): the button shows a spinner; after a
   few seconds you are on an empty Stops screen with "Route sent to the driver." (FR-040a)
9. Partial failure: stop the server right after the route is created (watch the server log), or
   exhaust the rate limit first (`for i in $(seq 31); do curl -s localhost:4000/health >/dev/null; done`).
   The banner lists the stops not notified, those cards say "Not sent to the driver", fields are
   read-only, Back is blocked, and Finish retries only those stops once allowed. (FR-040c)
10. Large text (2.0×) on a small phone: card content scrolls inside the card; nothing overlaps.

## 5. Record the results

Write the outcome of each step, with any differences from the design, in
`specs/002-stop-instructions/validation.md` (same format as Feature 001). A step that could not be
performed is recorded as not performed, never as passed (Constitution, Definition of Done).
