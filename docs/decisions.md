# Implementation decisions: Stops screen

These are the places where the build follows the design (`designs/Route Builder - Screens.html`)
or practical limits rather than the spec text. Larger decisions are ADRs in `docs/adr/`.

| # | Topic | Spec says | We did | Why |
|---|-------|-----------|--------|-----|
| 1 | Package pill in a row | The "N×" pill replaces the stop's number or identifier. | The pill replaces the **phone** on the right. The initials avatar stays. | The design's selected rows show the avatar plus the pill where the phone was. |
| 2 | Row identifier | "Number, letter or icon as the design shows." | A 40 px initials avatar: the first letters of the first two words, skipping "The/A/An". Colour comes from a 5-colour pastel palette and is the same for a stop every time. | The design shows initials avatars. It writes "SG" for "Sova Studio Gallery", which doesn't match its own "P9" or "BS". We use one consistent rule, so that stop shows "SS". |
| 3 | Header on scroll | Not mentioned. | The header shrinks to a compact version (28 px mark, title 15/20, stats on the right) once the list is scrolled. | The design has both a large and a compact header. |
| 4 | "Selected stops" title and count | No visible title or count; announced to screen readers as "Selected stops, {n}" (FR-034, updated 2026-12-21). | No visible title or count above the cards, as in the design. The panel carries a semantics label "Selected stops, {n}". | Earlier builds showed them because the spec asked for them; the design leaves them out, so the spec was changed to follow it (bug `design-mismatch`). |
| 5 | App icon | "Application icon." | The Route Builder mark is drawn in code (`RouteBuilderMark`). | The design has no image file to export. Drawing it keeps it sharp at every size. |
| 6 | Error state | Not designed. | Built from design tokens: an icon, a message for each failure type, and a Retry button. A rate-limit failure shows a countdown first. | The backend fails on purpose (D10, D11), and the constitution requires an error state. |
| 7 | Letter bar colours | "Inactive letters look unavailable; the current letter is highlighted." | Inactive letters are `#C3CDD4` and can't be tapped. Letters with stops are secondary text. The current letter is primary and bold. | Matches the design's letter bar. |
| 8 | Going to Instructions | Same action for Continue and the Instructions tab. | Both call `continueToInstructions()`, which **pushes** the Instructions route (`pushNamed`, not `goNamed`). | With a push, Back returns to Stops with the selection and package counts intact. The UI contract was updated to match. |
| 9 | Large text | Not specified. | List rows scale with the system text size. The fixed chrome (header, tabs, mode switch, search, bottom bar) stops growing at 1.5× (`AppConstants.chromeMaxTextScale`). Labels that would overflow shrink to fit or end in "…". The letter bar squeezes to fit short lists. | At 2.0× on a 320×568 phone, fully scaled chrome left almost no room for the list, and the mode switch ended up under the bottom bar. Covered by `stops_layout_test.dart`. |
| 10 | Default mode | Not specified. | One stop. | The design shows One stop as active (recorded during clarification). |
| 11 | macOS network access | — | Added `com.apple.security.network.client` to the macOS entitlements. | Without it, the sandboxed macOS app can't reach the API. The integration test runs on macOS. |
| 12 | Android debug HTTP | — | `android:usesCleartextTraffic="true"` in `android/app/src/debug/AndroidManifest.xml` only. | The local mock API is plain HTTP. Release builds keep Android's default, which blocks it. |
| 13 | Small tap targets | Tap targets ≥ 44 px "where the design allows". | Two controls stay smaller: the panel ✕ (32×24 px) and the A–Z letters (24 px wide, about 12 px tall). Everything else is ≥ 44 px. | A bigger ✕ would make the design's cards taller, and 26 letters must fit the list height. The letter bar also supports dragging, and both controls have screen-reader labels and tap actions. |

# Implementation decisions: Instructions screen (Screen 2)

| # | Topic | Spec or design says | We did | Why |
|---|-------|---------------------|--------|-----|
| 14 | Character limit | Design: "n/250". | The field allows 200 and the counter reads "n/200", measured in UTF-16 code units. | The service silently keeps only 200 (D16). See ADR 0002. |
| 15 | Counter in the design | State 5 shows "64/250" under a 74-character text. | The counter shows the real length. | The design's number is inconsistent with its own text. |
| 16 | Photo tiles | Three previews in a row. | Tiles are `(rowWidth − 12) / 3` wide, 60 px tall, 6 px apart. More than three scroll sideways. | Matches the design for three photos and keeps the size for any number. |
| 17 | Photo without an image | Not designed. | The design's "no image" tile (white, border, faded camera) keeps its label. Used for `url: null` (D15), invalid URLs and failed downloads. | A photo is never dropped silently. |
| 18 | Photo empty and error states | Not designed. | "No photos from the last delivery", and "Couldn't load photos." with a Retry link (which waits out a 429). | Some stops have no photos; the service is slow and can fail (D14). |
| 19 | Photo loading | Not designed. | Three tiles with the design's striped pattern. Photos load for the active and next cards only, once per stop. | Each call takes about 4 s (D14) and counts towards 30/min (D24). |
| 20 | Drop-off photo | Entry shown, flow not designed. | Tapping shows "Adding a photo of the drop-off point is coming soon." | Spec clarification Q1. |
| 21 | Messages | Not designed. | Snackbars from the design tokens for the coming-soon text and "Route sent to the driver.". The success message is shown on Stops. | The app-level messenger keeps the message visible after navigation. |
| 22 | Finish banners | Not designed. | A banner above Finish for "Couldn't create the route.", for a create with no usable answer ("the route may have been created"), for stops not notified (named), and for a lost route. | The service fails on purpose (D20) and the user must know what reached the driver. See ADR 0003. |
| 23 | Position indicator | Dots for every stop. | With many stops the marks shrink so the indicator fits the feed height. | 30 stops at full size would not fit. |
| 24 | Back after a partial Finish | Not designed. | Back is blocked while the route exists and some stops are not notified. Finish retries those stops. | Leaving would strand a half-notified route. See ADR 0003. |
| 25 | Swipe on the text field | "Swipe the card right." | The swipe works anywhere on the card except inside the text field, which keeps its own drag (cursor and selection). | Taking the drag from the field would break text editing. The header, photos, drop-off row and caption all start the swipe, and screen readers have a "Remove from route" action. |
| 26 | Keyboard | Design state 6: keyboard covers Finish. | The feed moves up just enough to keep the active field and its warning above the keyboard; Finish stays pinned under it. | Matches state 6 (FR-038). |
| 27 | Small tap targets on Screen 2 | Tap targets ≥ 44 px "where the design allows". | Clear all stays 24 px tall (12/16 text in the counter row). Finish (52 px), the drop-off row (50 px) and the photos Retry link (44 px) meet the size. | A taller Clear all would push the counter row down and change the card layout. It is a labelled button that reports whether it is enabled. |
| 28 | Drop-off chevron | The design's CSS (`rotate(45deg)` of a left and bottom border) draws a "<". | A right-pointing chevron. | The row opens the next step, and the feature description calls it an arrow on the right that leads to the next screen. The "<" looks like a slip in the CSS rotation. |
