# Phase 0 Research: Instructions — Driver Instructions per Stop

**Feature**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md) | **Date**: 2026-12-21

Sources checked: `backend/API.md` (documented contract), `backend/server.js` (staging copy, the
source of truth under Constitution Principle II), a live run of `node backend/server.js 4523`
(2026-12-21), `designs/Route Builder - Screens.html` states 5–7 (approved design), Feature 001
(`specs/001-stops-selection/`, `docs/decisions.md`, `docs/api-notes.md`) and the existing app in
`frontend/route_builder/`.

Evidence labels: **Confirmed** = reproduced against the running server. **Code-read** = seen in
`server.js`, not reproduced. **Assumption** = not provable from the sources; kept isolated so it can
change.

---

## R1. Backend discrepancies for photos, routes and notify (documented vs actual)

Numbering continues from Feature 001 (D1–D13). These rows go into `docs/api-notes.md` during
implementation.

| # | `API.md` says | Actual behavior | Status | Handling decision |
|---|---------------|-----------------|--------|-------------------|
| D14 | Nothing about timing of `GET /v1/stops/{id}/photos` | Deliberately slow: 3.5–4.5 s per call (3.77 s measured) | Confirmed | Load lazily for the active card and the next one, cache per stop for the session, show the loading tiles (R8). Fits inside the 15 s receive timeout |
| D15 | Photos have a `url` | 0–3 photos per stop (`id % 4`); the second photo always has `url: null` | Confirmed | `null`, empty or non-http(s) URL → the design's "no image" tile with the label (R8). Never dropped silently |
| D16 | `instructions` accepts up to 250 characters | `String(instructions).slice(0, 200)`: silently cut to 200 **UTF-16 code units** | Confirmed (230 sent → 200 kept) | Field limited to 200 code units (R2, ADR 0002). The echo is compared and a mismatch is logged as a contract violation |
| D17 | `packages` is an integer | `Number(packages) \|\| 1`: a string `"3"` is accepted; `0` or junk becomes `1` | Confirmed (`"3"` → 3), code-read (`0`) | The app always sends an integer ≥ 1 from the saved selection |
| D18 | Nothing about retries of `POST /v1/routes` | Not idempotent: every call creates a new route (`rt_2000`, `rt_2001`, …) | Code-read | Never retried automatically. The created route id is kept, so retries of Finish never create a second route (R9) |
| D19 | `stop_id` required | `stop_id` is not checked at all on create | Code-read | The app sends only ids from the selection. Not relied on |
| D20 | `200` response has `status: "sent"` | `200` with `status: "failed", reason: "carrier_rejected"` on the first attempt for every stop whose index `% 3 == 2` (`stp_1002`, `stp_1005`, `stp_1008`, …). The second attempt succeeds | Confirmed | `200` is not success by itself. The payload decides (R9) |
| D21 | `Idempotency-Key` "is supported" | A repeated key replays the **cached** payload, including a cached `failed` | Confirmed (key `A` twice → `failed` twice) | Same key only when the outcome of the previous attempt is unknown. A new key after a definite `failed` (R9) |
| D22 | Nothing about repeat notifications | A new key after `sent` notifies again (`deliveries` 2 → 3). No server-side de-duplication | Confirmed | A stop that is `sent` is never notified again (R9) |
| D23 | Nothing about timing of notify | 0.6–1.5 s per call | Code-read | Notify stops one at a time and show the busy state (R9) |
| D24 | 30 requests/min | Same limit as D11, counted per client across **every** request, including `/health` and 404s | Confirmed (`429`, `Retry-After: 49`) | Request budget in R10. `429` is never retried automatically |

Matches with `API.md` (no discrepancy): photos `404 {"error":"not_found"}` for an unknown stop;
create `422 validation_failed` for empty `stops`, `400 malformed_json` for bad JSON; notify `404
route_not_found` and `422` for a missing `stop_id`; create returns `201` with `status: "draft"`.

## R2. Instructions length: 200, measured in UTF-16 code units

- **Decision**: the field accepts at most **200** characters and the counter reads `n/200` (spec
  clarification, planning session 2026-12-21). The measure is the string's UTF-16 length, because
  that is what the server's `slice(0, 200)` cuts. Input is cut on a grapheme boundary so an emoji is
  never split, which can leave the text 1 code unit under the limit. The counter uses the same
  measure as the limit, so the number shown always matches the check. An emoji may count as 2.
- **Rationale**: the driver must receive exactly what the dispatcher typed. Measuring graphemes
  (Flutter's default `maxLength`) would let 200 emoji-rich characters exceed 200 code units and be
  cut again by the server.
- **Isolation**: one constant `InstructionsPolicy.maxLength = 200` in the domain, used by the
  formatter, the counter text and the validator. Back to 250 is a one-line change once the backend is
  fixed (ADR 0002).
- **Alternatives rejected**: keep 250 and accept silent truncation (driver loses text); keep 250 and
  block Finish above 200 (an undesigned warning, and a counter that lies about the real limit).
- **Spec alignment**: FR-016, FR-017, FR-019, SC-005 and the edge cases already say 200. The "emoji
  counts as one" edge case is replaced by "the counter and the limit use the same measure" (applied
  to the spec with this plan).

## R3. Shared route session: selection and instructions above both screens

- **Problem**: `SelectionProvider` is created inside the `stops` route, and Instructions is a sibling
  page pushed on top, so the two screens cannot share state. The spec needs shared state: removing a
  stop here deselects it on Stops (FR-028), instructions survive Back and return (FR-024), and a
  successful Finish empties Stops (FR-040a).
- **Decision**: wrap both routes in a GoRouter `ShellRoute` whose builder provides two session-level
  notifiers to both pages:
  - `SelectionProvider` (moved up from the `stops` route, unchanged API plus `removeStop`/`clear`)
  - `InstructionsDraftProvider` (new): `Map<stopId, text>` for the session.
  `StopsProvider` stays scoped to the `stops` route.
- **Reconciliation**: the Instructions screen derives its cards from `SelectionProvider.selection`
  (selection order). When the selection changes, the draft drops text for stops that are no longer
  selected (`retainOnly`), so a stop that is deselected and selected again starts empty (spec edge
  case).
- **Navigation**: `continueToInstructions()` still pushes `instructions`, so Back returns to Stops.
  `InstructionsArgs` is kept as the push payload for the route guard and for Feature 001's tests,
  but the screen's source of truth is the shared selection. The route redirects to `/stops` when the
  selection is empty.
- **Lifetime**: memory only. Backgrounding keeps it; a killed process loses it (spec says "sends the
  app to the background and returns", which memory covers). **Assumption**, documented.
- **Alternatives rejected**: passing a callback in `extra` (not restorable, hides coupling); a
  GetIt singleton notifier (works, but makes the session global and harder to reset in tests than a
  shell-scoped provider).

## R4. The feed: vertical paging with de-emphasised neighbours

Design measurements (state 5, 390 × 844 frame): feed area from y = 47 to y = 746 (699 px). Card
420 px tall, 16 px side margins, radius 16, active card top at 139. Neighbours at −298 and 577, so
one page step is 437–438 px. Neighbours use `scale(0.8, 0.94)`, `blur(3px)`, `opacity 0.65`.

- **Decision**: a vertical `PageView.builder` with `viewportFraction = pageExtent / viewportHeight`,
  where `pageExtent = cardHeight + 18` (design step). Each page interpolates scale, blur and opacity
  from its distance to the current page (0 = active, ≥1 = neighbour values). Paging gives the snap
  required by FR-002. The active card is `controller.page.round()`; the indicator and photo loading
  listen to it.
- **Card height**: 420 at text scale 1.0. Content inside the card scrolls if larger text makes it
  overflow (the card never grows past the page), following the Feature 001 large-text decision.
- **Blur**: `ImageFiltered(ImageFilter.blur(3, 3))` only on pages whose distance is > 0.5, so at most
  two cards are blurred at a time.
- **Indicator**: a column of marks at left 6, centred: inactive 5 × 5 `#BFCCD2`, active 5 × 16
  primary, gap 6. If `n` marks do not fit the available height, the gap shrinks to 2 and then the
  dots shrink to 3 px, keeping the active mark 16 px (spec edge case). Semantics: "Stop i of n".
- **Alternatives rejected**: `ListView` with manual snapping (more code for the same result);
  `CarouselView` (horizontal-first, no per-item transforms).

## R5. Keyboard (design state 6)

Design: the feed area ends at the keyboard top (`bottom: 336px`), the Finish button is not visible,
and the active card is shifted up so its instructions field, warning and counter sit above the
keyboard.

- **Decision**: the screen does not resize for the keyboard (`resizeToAvoidBottomInset: false`), so
  the pinned Finish bar stays where it is and the keyboard covers it (spec FR-038). The feed area's
  bottom follows `MediaQuery.viewInsets.bottom`. When the active field gains focus, the card shifts
  up by the amount needed to keep the field's bottom edge plus the counter row visible
  (`Scrollable.ensureVisible` inside the card's own scroll area, then a translation of the active
  page if needed).
- Starting a horizontal swipe or scrolling to another card unfocuses the field (keyboard closes).
  Tapping outside the field unfocuses it.

## R6. Swipe right to remove (design state 7)

Design: the card is moved right by 150 px, a `#33454F` area with radius 16 sits under it, and
"Remove from route" (14/20, bold, white) is drawn in the left 150 px.

- **Decision**: wrap each card in `Dismissible(direction: startToEnd)` with that background and
  `dismissThresholds: {startToEnd: 0.5}` (about 179 px on the design frame, past the 150 px reveal).
  Released earlier, the card springs back (FR-027). `onDismissed` calls
  `InstructionsProvider.removeStop(id)`, which removes the stop from the shared selection and the
  draft. No confirmation and no undo, matching the design.
- Gesture arena: `Dismissible` claims horizontal drags and `PageView` claims vertical drags, so a
  mostly vertical drag never starts a removal (spec edge case). A drag to the left does nothing
  because only `startToEnd` is enabled.
- Accessibility: each card gets a `CustomSemanticsAction('Remove from route')` that runs the same
  removal (FR-030).
- Disabled while a Finish is in progress or after the route was created (R9).
- Removing the last stop pops back to Stops with an empty selection (FR-029).
- **Alternatives rejected**: a hand-written `GestureDetector` (re-implements what `Dismissible`
  already does, including the fling threshold).

## R7. Required instructions and warnings

- **Rule** (domain, `InstructionsPolicy.hasInstructions`): the text contains at least one character
  that is not whitespace (`text.trim().isNotEmpty`, which covers spaces and line breaks). FR-021.
- **Warnings**: the provider keeps `finishAttempted`. A card shows the warning when
  `finishAttempted && !hasInstructions(stop)`. It disappears on the first non-space character
  (FR-036). The flag stays on until the screen is left, so emptying a field again shows its warning
  again.
- **Scroll to first missing**: `PageController.animateToPage(firstMissingIndex)` (FR-035).
- **What is sent**: the text exactly as typed (no trimming), as the spec keeps text as typed.

## R8. Photos from the last delivery

- **Loading**: `LastDeliveryPhotosProvider` (one per Instructions screen) requests photos for the
  active card and the next one when the active index changes, at most one request per stop at a
  time, and caches the result per stop for the life of the screen. A failed load is not retried
  automatically beyond the shared GET policy (one retry on 500/503/timeouts, Feature 001 R6); the
  block shows a retry link.
- **States** (FR-014, spec User Story 5):
  - loading: three tiles with the design's striped pattern (`#DCE4E8`/`#E9EEF1`, 135°, 6 px)
  - loaded: tiles of equal width `(rowWidth − 2 × 6) / 3`, left-aligned; more than 3 → the row
    scrolls horizontally (FR-013)
  - empty (`items` `[]` or `null`): text "No photos from the last delivery"
  - error (any failure, including `404`): "Couldn't load photos." with a "Retry" link; for `429` the
    link waits out `Retry-After`, as on Stops
- **One tile**: the image covers the 60 px tile. The label strip (`rgba(22,35,46,0.62)`, 10/14 white)
  shows `Entrance`, `Parking` or `Back door` for the tags `entrance`, `parking`, `back_door`; an
  unknown or missing tag shows no strip.
- **Missing or broken image**: the design's own "no image" tile (white, `#DFE5E9` border, faded
  camera icon at 40 % opacity) with the label. Used for `url: null` (D15), an invalid URL and an
  image that fails to download (spec User Story 5, scenario 5). While the image downloads, the tile
  shows the striped pattern.
- **Images through Dio** (Constitution VI: all HTTP goes through the single Dio client): photo
  bytes are downloaded by a data-layer `PhotoImageRemoteDataSource` with the shared Dio
  (`GET <absolute url>`, `ResponseType.bytes`, `Accept: image/*`), exposed through a domain
  `PhotoImageRepository.loadBytes(Uri)`. Presentation uses `RepositoryImageProvider`, a small
  `ImageProvider` keyed by the URL that calls the repository and decodes the bytes, so Flutter's
  `ImageCache` still caches decoded images. The shared GET retry policy applies. Image hosts are
  outside the API, so these calls do not count against the 30/min budget of our service. The
  factory is injected (`PhotoImageFactory`) so widget tests use in-memory images.
- **Alternatives rejected**: loading photos for every card when the screen opens (N slow calls at
  once against a 30/min budget); `cached_network_image` (new dependency, and its own HTTP client
  would bypass Dio); `Image.network` (bypasses the single Dio client, Constitution VI).

## R9. Finish: create the route, then notify each stop

The flow is a small state machine in the domain (`RouteSubmission`), run by
`InstructionsProvider` through two use cases (`CreateRoute`, `NotifyDriver`).

1. **Validate** (R7). Any stop without instructions → warnings, scroll, stop. Nothing is sent.
2. **Create** (`POST /v1/routes`, once). Body: `stops` in feed order, each with `stop_id`,
   `packages` (saved count), `instructions` (text as typed). `201` with a non-empty string `id` →
   keep `routeId`, freeze the content. Anything else → `CreateFailed`: stay, show the error, enable
   Finish to try again; content is not frozen. **No automatic retry** (D18). A timeout here has an
   unknown outcome; a manual retry may leave an orphan draft route on the server, which is harmless
   because nobody is notified about it (documented in ADR 0003).
3. **Echo check**: if any echoed `instructions` differs from what was sent, log a contract violation
   (no user-facing change; the 200 limit makes this unexpected). The log carries only the stop id
   and the sent and received lengths, never the text: instructions can contain personal data
   (`AppLogger` rule).
4. **Notify** each stop **sequentially** in feed order, with an `Idempotency-Key` per attempt chain:

   | Result of the call | Meaning | Next step for that stop |
   |--------------------|---------|-------------------------|
   | `200`, `status: "sent"`, `stop_id` matches | Sent | Done. Never notified again (D22) |
   | `200`, `status: "failed"` | Definitely not sent | One automatic retry with a **new** key after 500 ms (D20, D21). Second `failed` → stop marked not notified |
   | `200`, other or malformed payload | Unknown | Retry once with the **same** key; still unknown → not notified |
   | timeout, connection error, `500`, `503` | Unknown | Retry once with the **same** key (safe: the server replays); still failing → not notified |
   | `429` | Not processed | Stop the run. This and all remaining stops are not notified. Retry waits out `Retry-After` |
   | `404 route_not_found` | Route lost (e.g. server restarted) | Stop the run, drop `routeId` and unfreeze, so the next Finish creates a new route; the user sees "The route could not be found. Finish again to resend it." |
   | `422` | Request rejected | Not notified (no retry) |

   Keys are 128-bit random hex from `Random.secure()` (no new dependency).
5. **All sent** → success (FR-040a): clear the shared selection and the draft, pop to Stops, and
   show the confirmation there.
6. **Some not sent** → partial state (FR-040c): the screen stays, content stays frozen, a banner
   above the Finish button lists the stops the driver was not notified about, those cards show a
   small "Not sent to the driver" note, and Finish retries **only those stops** against the same
   `routeId`. `sent` stops are skipped.

- **Frozen content**: once the route exists, fields are read-only, Clear all and the swipe are off.
  Editing afterwards would not reach the driver, because the route on the server cannot be updated.
- **Leaving during a partial state**: Back is blocked (`PopScope`) while a route exists and not every
  stop is notified, so the driver is never left with half a route without the dispatcher knowing.
  The `404` case above is the way out when the route is gone. While any request is in flight, Back
  and Finish are disabled (FR-037).
- **Busy state**: the Finish button shows a spinner and is disabled during create and notify.
- **Alternatives rejected**: notifying in parallel (faster, but bursts the 30/min budget and makes
  the order of failures non-deterministic); reusing one key per stop forever (a cached `failed`
  would never clear, D21); a new key on every retry (a lost `sent` response would notify twice,
  D22).

## R10. Request budget (30 per minute, shared by every call, D11/D24)

Typical visit with N stops: Stops screen 1–2 calls, photos ≤ N (only cards the user reaches, plus
one look-ahead), create 1, notify N, plus about N/3 automatic retries (D20). For N = 10 that is about
27 in the worst case inside one minute, which is close to the limit. Mitigations: lazy, cached photos
(R8); sequential notify; `429` handled as a resumable stop (R9) with the countdown used on Stops. The
integration test uses 3 stops to stay well inside the budget.

## R11. Design tokens and strings for Screen 2

New tokens added to `core/theme/` (all from states 5–7):

| Token | Value | Used for |
|-------|-------|----------|
| `feedBackground` | `#CBD7DD` | Screen background |
| `feedDecor` | `rgba(13,110,118,0.10)` | The two decorative circles (top-right 300 px, bottom-left 220 px) |
| `cardSurface` | `#F7FAFB` | Card |
| `cardShadow` | `rgba(10,25,35,0.18)`, 0 8 24 | Card shadow |
| `warning` | `#B4762A` | Missing-instructions border (1.5 px) and icon |
| `warningText` | `#8A5A1E` | Warning message |
| `removeArea` | `#33454F` | Area under a swiped card |
| `indicatorDot` | `#BFCCD2` | Inactive indicator marks |
| `photoStripeA` / `photoStripeB` | `#DCE4E8` / `#E9EEF1` | Loading and placeholder pattern |
| `photoLabelScrim` | `rgba(22,35,46,0.62)` | Photo label strip |

Existing tokens reused: `primary`, `textPrimary`, `textSecondary`, `border`, `surface`,
`buttonDisabledText` (`#93A3AC`, the inactive Clear all).

Typography (Heebo unless noted): card name 15/23; package count IBM Plex Mono 13/500 primary;
address 11/15 primary; section label 11/15 secondary; field text and placeholder 15/23; counter IBM
Plex Mono 12/16 secondary; Clear all 12/16 underlined (secondary active, `#93A3AC` inactive);
warning 12/16; drop-off label 14/20; caption 10.5/14 centred secondary; photo label 10/14 white;
Finish 15/700 white; "Remove from route" 14/20/700 white.

Sizes: card 420 tall, radius 16, padding 12/14/10, gap 5; name row 44 tall, radius 10, border 1.5
(`primary` on the active card, `border` on neighbours); photo tiles 60 tall, radius 8, gap 6;
field min height 84, radius 10, padding 10, border 1 (`border`) or 1.5 (`warning`); warning icon 15
circle; drop-off row 50 tall, radius 10, **dashed** 1.5 `border` (a small `CustomPainter`, Flutter
has no dashed border); Finish 52 tall, radius 12, bar padding 12/14 plus the bottom safe area.

Design inconsistency noted: state 5 shows "64/250" for a 74-character text. The counter follows the
real length (FR-017).

New strings (undesigned ones marked †, built from the tokens above and listed in
`docs/decisions.md`): "Photos from the last delivery", "Special instructions for the driver…",
"Clear all", "Photo of the drop-off point", "Instructions save automatically and go to the driver
when you finish", "Add instructions for this stop before finishing", "Remove from route", "Finish
instructions", "Entrance", "Parking", "Back door"; † "No photos from the last delivery", †
"Couldn't load photos.", † "Adding a photo of the drop-off point is coming soon.", † "Route sent to
the driver.", † "The driver wasn't notified about {n} stop(s): {names}.", † "Not sent to the
driver", † "Couldn't create the route.", † "The route could not be found. Finish again to resend
it."

## R12. Messages that are not designed

- **"Coming soon" (FR-031) and the success confirmation (FR-040a)**: the app's `SnackBar` from a
  single app-level `ScaffoldMessenger`, styled with tokens (`textPrimary` background, white 14/20,
  radius 12, floating above the bottom bar). The success message is shown on the Stops screen after
  the pop, so it survives the navigation.
- **Partial-notification banner (FR-040c)** and **create errors (FR-040b)**: an inline banner above
  the Finish button using the warning tokens (1.5 px `warning` border, `warningText` 12/16, the 15 px
  "!" icon), matching the missing-instructions warning so the screen keeps one visual language.

## R13. Dependencies

No new packages. `characters` (grapheme boundaries for R2) ships with Flutter; it is added to
`pubspec.yaml` as a direct dependency with the SDK-pinned version so the `depend_on_referenced_packages`
lint stays clean. Idempotency keys use `dart:math`. Images are downloaded through the shared Dio (R8).

## R14. Errors

`FailureMapper` and the sealed `StopsFailure` from Feature 001 are reused as they are for the new
calls (they already cover network, timeout, 404, 400/422, 429 with `Retry-After`, 5xx and unexpected
responses). The name is Stops-specific; renaming it to a general API failure is a separate refactor,
not done here.

## R15. Testing approach

- **Domain**: `InstructionsPolicy` (limit in code units, grapheme-safe cut, whitespace rule),
  `InstructionsDraft` (set, clear, retainOnly, missing list), `RouteSubmission` state machine (every
  row of the R9 table, key reuse vs new key, 429 stop, 404 reset, retry only not-notified stops).
- **Data** (`FakeHttpAdapter`): photos (normal, `[]`, `null` items, `url: null`, unknown tag, 404,
  slow), create (201, 400, 422, missing `id`, truncated echo), notify (`sent`, `failed`, unknown
  status, 429, 404, 422, timeout) and the `Idempotency-Key` header.
- **Widget**: card layout and text, counter and limit (typing, paste, emoji), Clear all states,
  warnings after Finish, scroll to first missing, swipe below and past the threshold, semantics
  action, keyboard state, photo states, coming-soon message, busy state, partial banner, frozen
  content, Back blocked.
- **Integration** (local server): select 3 stops including `stp_1002` (its first notify fails, the
  automatic retry succeeds), write instructions, Finish, land on an empty Stops screen with the
  confirmation; and a missing-instructions attempt first.
