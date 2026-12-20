# Implementation decisions: Stops screen

These are the places where the build follows the design (`designs/Route Builder - Screens.html`)
or practical limits rather than the spec text. Larger decisions are ADRs in `docs/adr/`.

| # | Topic | Spec says | We did | Why |
|---|-------|-----------|--------|-----|
| 1 | Package pill in a row | The "N×" pill replaces the stop's number or identifier. | The pill replaces the **phone** on the right. The initials avatar stays. | The design's selected rows show the avatar plus the pill where the phone was. |
| 2 | Row identifier | "Number, letter or icon as the design shows." | A 40 px initials avatar: the first letters of the first two words, skipping "The/A/An". Colour comes from a 5-colour pastel palette and is the same for a stop every time. | The design shows initials avatars. It writes "SG" for "Sova Studio Gallery", which doesn't match its own "P9" or "BS". We use one consistent rule, so that stop shows "SS". |
| 3 | Header on scroll | Not mentioned. | The header shrinks to a compact version (28 px mark, title 15/20, stats on the right) once the list is scrolled. | The design has both a large and a compact header. |
| 4 | "Selected stops" title and count | Shown in the spec's example. | Shown above the cards: the title, then the count in the primary colour. | The design leaves them out, but the spec asks for them explicitly. |
| 5 | App icon | "Application icon." | The Route Builder mark is drawn in code (`RouteBuilderMark`). | The design has no image file to export. Drawing it keeps it sharp at every size. |
| 6 | Error state | Not designed. | Built from design tokens: an icon, a message for each failure type, and a Retry button. A rate-limit failure shows a countdown first. | The backend fails on purpose (D10, D11), and the constitution requires an error state. |
| 7 | Letter bar colours | "Inactive letters look unavailable; the current letter is highlighted." | Inactive letters are `#C3CDD4` and can't be tapped. Letters with stops are secondary text. The current letter is primary and bold. | Matches the design's letter bar. |
| 8 | Going to Instructions | Same action for Continue and the Instructions tab. | Both call `continueToInstructions()`, which **pushes** the Instructions route (`pushNamed`, not `goNamed`). | With a push, Back returns to Stops with the selection and package counts intact. The UI contract was updated to match. |
| 9 | Large text | Not specified. | List rows scale with the system text size. The fixed chrome (header, tabs, mode switch, search, bottom bar) stops growing at 1.5× (`AppConstants.chromeMaxTextScale`). Labels that would overflow shrink to fit or end in "…". The letter bar squeezes to fit short lists. | At 2.0× on a 320×568 phone, fully scaled chrome left almost no room for the list, and the mode switch ended up under the bottom bar. Covered by `stops_layout_test.dart`. |
| 10 | Default mode | Not specified. | One stop. | The design shows One stop as active (recorded during clarification). |
| 11 | macOS network access | — | Added `com.apple.security.network.client` to the macOS entitlements. | Without it, the sandboxed macOS app can't reach the API. The integration test runs on macOS. |
| 12 | Android debug HTTP | — | `android:usesCleartextTraffic="true"` in `android/app/src/debug/AndroidManifest.xml` only. | The local mock API is plain HTTP. Release builds keep Android's default, which blocks it. |
| 13 | Small tap targets | Tap targets ≥ 44 px "where the design allows". | Two controls stay smaller: the panel ✕ (32×24 px) and the A–Z letters (24 px wide, about 12 px tall). Everything else is ≥ 44 px. | A bigger ✕ would make the design's cards taller, and 26 letters must fit the list height. The letter bar also supports dragging, and both controls have screen-reader labels and tap actions. |
