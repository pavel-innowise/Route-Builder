# Phase 0 Research: Stops — Selecting Stops for a Route

**Feature**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md) | **Date**: 2026-12-20

Sources checked: `backend/API.md` (documented contract), `backend/server.js` (the staging copy, which
is the source of truth under Constitution Principle II), `designs/Route Builder - Screens.html`
(approved design), and `frontend/route_builder/` (the existing Flutter project).

Evidence labels: **Confirmed** = read in `server.js` (the code is deterministic). **Assumption** = not
provable from the sources; kept separate so it can be changed.

---

## R1. Backend discrepancies on `GET /v1/stops` (documented vs actual)

These go into the project API notes (`docs/api-notes.md`, created during implementation) as
Constitution Principle II and the Technology Stack section require.

| # | `API.md` says | Actual behavior (`server.js`) | Status | Handling decision |
|---|---------------|-------------------------------|--------|-------------------|
| D1 | Nothing about order | Items come back in insertion order, not sorted by name | Confirmed | The client sorts loaded stops by name (see R3) |
| D2 | `total` = number of stops | `total` = matching rows **+ 1** (counts a soft-deleted record that is never returned) | Confirmed | `total` is never trusted for the stop count (see R4) |
| D3 | `total_pages` | `floor(rows / size)`, so 0 when the rows fit on one page | Confirmed | Ignored |
| D4 | `has_more` | Returns `true` on the last page whenever `rows % size != 0` | Confirmed | Ignored. End of list is detected as in R2 |
| D5 | Pages are disjoint | Page 2 starts with the last item of page 1 | Confirmed | The client removes duplicates by `id`, which the docs name as the list identity |
| D6 | `items` is an array | No results while searching gives `items: null`. No results while browsing gives `[]` | Confirmed | Both are treated as an empty page. Any other non-list value is a format error |
| D7 | `packages_max` is an integer | It can be an integer, a numeric **string** (e.g. `"7"`), or `null` | Confirmed | Parsed leniently (see R5) |
| D8 | `last_delivery_at` is an ISO timestamp | Three formats: ISO with `Z`, ISO without `Z`, epoch seconds as a number | Confirmed | Not used on this screen, so it is not mapped into the domain. The DTO keeps it raw for later features |
| D9 | `notes` is optional | Present as `null` on some records | Confirmed | Not used on this screen |
| D10 | Not documented | Every 9th request to the endpoint returns `500 {"error":"internal_error","request_id":…}`. Every 14th returns, after 1.2 s, `503 {"error":"upstream_unavailable"}` with `Retry-After: 2` | Confirmed | Retry policy in R6 |
| D11 | 30 requests/min, else `429` + `Retry-After` | Same, counted per client IP across **all** endpoints | Confirmed | Request budget in R6 |
| D12 | `q` "matches name, address, or phone digits" | The server trims `q`. Name and address matching is **case-sensitive** and exact-substring. Phone matches only when the query has ≥3 digits, compared digits-only | Confirmed | The client still sends the trimmed query unchanged, as FR-017 requires. Highlighting must allow for digits-only phone matches (R7) |
| D13 | `page_size` max 50 | Clamped to the range 1..50 | Confirmed | `page_size=50` (R2) |

Data quirks that matter for the UI (Confirmed): a very long name ("Roma Pizza — Central Bus Station
branch, 6th floor, next to the north elevator"), a name starting with a digit ("24/7 Pharmacy"), an
emoji ("Zen Nails ✨"), an apostrophe and an ampersand, and phone formats that vary ("020 7946 0220",
"+44-20-7946-0188", "02079460477").

---

## R2. Pagination strategy

**Decision**: `page_size = 50` (the server maximum). Load the first page when the screen opens and
each time a new search query is sent. Load the next page when the user scrolls within about one
viewport of the end. Treat a page as the **last** one when it holds fewer than `page_size` items
(before duplicates are removed), or when it is empty or null. Ignore `has_more` and `total_pages`.
Allow only one page request at a time for each query. A page result whose query has changed since
the request was sent is thrown away (the same generation check as R8).

**Rationale**: The clarification chose page-by-page loading. D3 and D4 make the server's paging
fields wrong, so "short page = end" is the only reliable signal. The biggest page keeps requests
inside the rate limit. With today's data (24 stops), a single page holds the whole address book, so
totals and the letter bar are complete from the first response, while the paging code still handles
larger address books.

**Alternatives considered**: Trusting `has_more`, which loops forever or fetches empty pages (D4).
Using `total_pages`, which says 0 pages (D3). A small page size, which spends the 30-requests-a-minute
budget and makes the totals that grow as pages load more noticeable.

---

## R3. Sort order and alphabet groups with page-by-page loading

**Decision**: The presentation layer keeps the loaded stops in a list with duplicates removed by `id`
and sorted by name: ignore case, then compare the original text to break ties. When a page arrives,
merge it in and re-sort. Group key = the first character of the name in upper case if it is A–Z.
Otherwise the stop goes into a `#` group placed after Z, which has no letter in the A–Z bar (as the
spec's Assumptions say). Letter-bar state (active letters, the highlighted letter) is calculated from
the sorted, loaded list.

**Rationale**: D1 shows the backend does not sort, and the letter bar and letter groups need a sorted
list. The spec's Assumptions already said that without server sorting, "letter groups can only be
ordered within the loaded stops". With a 50-item page and today's data, the list does not reshuffle
in practice.

**Alternatives considered**: Asking the backend to sort is out of our control, and the docs say not
to wait on the backend team. Showing stops in server order breaks the groups.

**Known consequence**: On an address book larger than one page, a new page can insert stops above
the user's scroll position. The list keeps its scroll position anchored to the first visible stop
when merging, so content does not jump.

---

## R4. Header "total stops" given D2

**Decision**: Use the number of unique stops loaded so far once the end of the list is reached. Until
then, show the backend `total` as a provisional figure. With today's data, the end is reached on the
first response, so the user only ever sees the exact figure.

**Rationale**: The clarification said the stop count comes from the backend, but D2 shows `total` is
always too high by one. Constitution Principle II requires handling how the service actually behaves
and forbids showing a known-wrong figure as truth. The counted figure is exact whenever it is
available.

**Alternatives considered**: `total - 1` builds in a server bug and breaks silently if the bug is
fixed. Always showing `total` displays a figure known to be wrong.

**Spec impact**: This refines FR-002 ("as reported by the backend"). Recorded as an ADR
(`docs/adr/0001-stops-totals-and-paging.md`) and in the API notes. The spec text is left as it is,
and the ADR explains the refinement.

---

## R5. `packages_max` parsing and validity

**Decision**: In the data layer: an `int` above 0 is valid. A `String` that parses fully as an integer
above 0 is valid. A `double` that is a whole number above 0 is valid. Everything else (null, missing,
0, negative, fractions, text that is not a number, other types) becomes `null`, meaning **unknown**,
and the stop is still kept. The domain uses `int? packagesMax`.

Effects in the domain: an unknown maximum adds 0 to the Default header total, and the popover has
no upper limit (spec Edge Cases). A stop whose **required** fields are invalid (`id` or `name`
missing or empty) is left out of the list, logged as a contract violation, and counted. The rest of
the page still renders. Missing `address` or `phone` become `null`, and the row leaves them out.

**Rationale**: Constitution Principle VI: parse defensively, don't invent business values, keep
"missing" separate from "invalid", and don't crash on one bad record.

---

## R6. Errors, retry and rate-limit budget

**Decision**:
- Every `GET /v1/stops` call goes through one shared Dio instance. Connect timeout 10 s, receive
  timeout 15 s.
- **One automatic retry** for safe GETs on: 503 (wait for `Retry-After`, at most 3 s, default 1 s),
  500, connection error, or timeout (after 500 ms). This is implemented as a Dio interceptor that
  only applies to GET.
- **429**: no automatic retry. Map it to `RateLimitedFailure(retryAfter)`. The error state shows
  retry, and the retry button is disabled until `Retry-After` has passed.
- Any other failure maps to a domain `StopsFailure`: `NetworkFailure`, `TimeoutFailure`,
  `RateLimitedFailure`, `UnauthorizedFailure` (401), `ForbiddenFailure` (403), `NotFoundFailure` (404),
  `ValidationFailure` (400/422), `ServerFailure(statusCode, requestId?)` (5xx and other),
  `UnexpectedResponseFailure`. This covers every error category in Constitution §VI, even though
  the stops endpoint is not known to return 401/403/404/422 today.
- First-page failure → full-screen error state with retry. Later-page failure → inline retry
  at the end of the list. Either way the selection is kept (FR-044).
- Request budget: a 350 ms debounce, at most one page request in flight for each query, and the
  previous search request is cancelled with a Dio `CancelToken` when the query changes.

**Rationale**: D10 shows the failures are deterministic and pass on immediate retry, and GET is
safe to repeat. A single retry hides that from the user while costing at most one extra request.
Retrying on 429 would make the limit worse. The Constitution requires central error mapping and a
retry option in the UI.

**Alternatives considered**: No automatic retry: about 1 in 9 screen loads would show an error.
Unlimited retries with backoff: risks the 30-per-minute budget.

---

## R7. Search highlight

**Decision**: A pure Dart domain function, `matchRanges(text, query) → List<TextRange>`:
1. Find every match of the trimmed query in `text`, ignoring case.
2. **For phone numbers only**: if step 1 found nothing and the query has ≥3 digits, match on digits
   only, then map the match back to the character range in the formatted phone (so the range covers
   the formatting characters in between).

The widget draws the ranges with the design's highlight style. If the query is empty, there are no
ranges.

**Rationale**: FR-020 and the spec's Assumptions on highlighting. D12 shows the server matches phones
on digits, so a query like "7946 0477" matches "02079460477" and must still be highlighted.
Ignoring case highlights a superset of what the case-sensitive server matched, which is harmless.

---

## R8. Debounce and stale responses

**Decision**: The provider owns a `Timer` debounce of 350 ms on the raw input and a growing
`queryGeneration` counter. When a request starts it records the current generation. A response is
applied only if its generation is still current. The superseded request is also cancelled with
`CancelToken`, but correctness does not rely on cancellation. A query that is empty after trimming
goes back to browse mode right away (FR-022). Clearing the field skips the debounce.

**Rationale**: FR-018 and FR-019, and SC-004 and SC-005. The generation check makes stale responses
impossible to apply, even if cancellation fails.

---

## R9. Selection model

**Decision**: A pure domain `Selection` value object holding: `mode` (`oneStop` by default, matching
the design), and an ordered list of `SelectedStop {Stop stop, int packages}`. Each selected stop keeps
a **snapshot** of its `Stop`, so the panel and popover still work when the stop is not in the current
search results or after paging was reset. Domain operations: `toggle(stop)`, `remove(id)`,
`updatePackages(id, n)`, `clear()`, and `setMode(m)`, which is only allowed while the selection is
empty. Business rules (a new stop starts at 1, the count stays within 1..max, One stop replaces the
current stop) live here and are unit-tested. Derived values: `count`, `totalPackages`, `isEmpty`.

The package popover keeps a **draft** value in its own small `ChangeNotifier`. Only Save commits it
to `Selection`, which keeps unsaved changes local (FR-031 and FR-033).

---

## R10. Navigation hand-off to Instructions

**Decision**: GoRouter with two named routes: `stops` (`/stops`, the initial route) and
`instructions` (`/instructions`). Continue and the Instructions tab both call the same provider
method, `continueToInstructions()`. It checks the selection is not empty, builds an
`InstructionsArgs(List<RouteStopDraft{stopId, packages, name}>)`, and asks the router to `pushNamed`
with `extra` (changed from `goNamed` during implementation so Back keeps the selection; see
docs/decisions.md). The Instructions screen is out of scope. A minimal placeholder screen is registered so
the route exists and the hand-off can be tested. If the route is opened without `extra`, it redirects
back to `/stops`.

**Rationale**: FR-008, FR-037 and SC-007 (the two entry points must behave the same). The
Constitution requires GoRouter and centralized routes.

---

## R11. Design tokens, fonts and the Material dependency

**Decision**:
- Colors from the design go into an `AppColors` token class:
  - primary `#0D6E76`
  - text primary `#16232E`
  - text secondary `#6B7C8A`
  - border `#DFE5E9`
  - surface `#FFFFFF`
  - subtle backgrounds `#F7FAFB`, `#EEF1F3`, `#E9EEF1`
  - primary tint `#E3F0F1`
  - disabled button `#DCE4E8` with text `#93A3AC`
  - badge `#FFEDA8`
  - inactive letter `#C3CDD4`

  Exact uses are confirmed per component against the design during implementation.
- Type: **Heebo** at weights 400/500/700/800 for UI text, and **IBM Plex Mono** at 400/500 for package
  badges ("12×"). The design embeds them as WOFF2, which Flutter does not reliably load, so the
  matching static **TTF** files (SIL OFL) are bundled under `assets/fonts/`. No runtime font fetching
  and no new font package.
- Sizes and radii come from the design: type sizes 10–24 px, radii 3/5/6/8/10/11/12/16/20 px, design
  frame width 390 px. They are written as theme tokens, not literal values in widgets.
- The project already depends on `material_ui` (the Material library that Flutter 3.50 ships as a
  separate package, imported in `lib/main.dart`). It is used as is. Widgets import
  `package:material_ui/material_ui.dart`, following the existing convention.

---

## R12. Dependencies to add

**Decision**: Add the stack the Constitution requires, at versions that `flutter pub add` resolves
against Flutter 3.50.3 at implementation time. Existing locked versions are not upgraded.
- runtime: `dio`, `provider`, `get_it`, `go_router`
- dev: `mocktail`

Widget and unit tests use `flutter_test`. Integration tests use `integration_test` from the SDK,
with the real local server (`node backend/server.js`) optional.

**Rationale**: Constitution, Technology Stack section. No other packages are needed: debounce uses
`Timer`, and the sorted list and letter bar are built by hand.
