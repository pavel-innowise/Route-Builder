# ADR 0001: Stops totals, paging and sorting on the client

- **Status**: Accepted
- **Date**: 2026-12-20
- **Feature**: specs/001-stops-selection (Screen 1, Stops)
- **Refines**: spec FR-002 ("total stops as reported by the backend")

## Context

The Stops screen loads stops from `GET /v1/stops` page by page as the user scrolls (spec
clarification Q2). It shows the total number of stops and packages in the header, and an A–Z bar
that jumps to letter groups.

We tested the staging backend (`backend/server.js`) and found that its paging fields can't be
trusted. Each item below was confirmed live; reproduction steps are in `docs/api-notes.md`:

| Id | Behaviour |
|----|-----------|
| D1 | Items are not sorted by name. |
| D2 | `total` is always one more than the real number of stops. |
| D3 | `total_pages` rounds down, so the last partial page is not counted. |
| D4 | `has_more` is wrong on the last page. |
| D5 | Page 2 repeats the last item of page 1. |
| D6 | `items` is `null`, not `[]`, when a search finds nothing. |

## Problem

If the app used the server's figures as they are:

- The header would show 25 stops when there are 24.
- Paging would stop one page early (D3) or go on forever (D4).
- The list would show a duplicate row (D5).
- The A–Z groups and the letter bar would not work, because they need a sorted list (D1).

## Decision

1. **End of list.** A page is the last one when it has fewer items than `page_size` (counted before
   duplicates are removed), or when it is empty or `null`. `has_more` and `total_pages` are ignored.
   `page_size` is 50, the server's maximum (D13).
2. **Duplicates.** Loaded stops are kept in one map keyed by `id`. The first copy wins, and later
   copies are dropped (D5). If a page adds nothing new, loading stops, so a misbehaving server can't
   cause an endless loop.
3. **Sorting.** The client sorts the loaded stops by name: A–Z bucket first, then the name ignoring
   case, then the exact name, then `id`. It re-sorts after every page. A name that doesn't start
   with A–Z goes into a `#` group after Z, which has no letter in the bar.
4. **Total stops in the header.**
   - Once the end of the list is reached, the header shows the number of unique stops loaded. This
     figure is exact.
   - Until then, it shows the larger of the backend's `total` and the number loaded so far, as a
     provisional figure.
   - We don't use `total − 1`.
5. **Total packages** is the sum of `packages_max` over the loaded stops (clarification Q1). A
   missing or invalid value adds nothing (D7). Both totals are computed only while browsing, not
   during a search, so searching never changes the header.

## Rationale

- The short-page rule is the only end-of-list signal that stays correct under D3 and D4. It costs
  at most one extra empty request when the last page is exactly full.
- Counting unique loaded stops is exact whenever it can be computed. Subtracting one would build the
  server bug into the app and would silently give a wrong number once the bug is fixed.
- Constitution Principle II says the real backend is the source of truth and the app must handle how
  it actually behaves. It also forbids showing a figure we know is wrong.
- With today's data (24 stops), one 50-item page holds the whole address book. The user sees the
  exact count, a complete letter bar and no re-sorting from the first response.

## Consequences

- With a large address book, the stop count can change once the last page arrives, and letter groups
  cover only the stops loaded so far. The spec's Assumptions accept this.
- Jumping to a letter only reaches stops that are already loaded.
- The rules are covered by tests:
  - `test/domain/stop_sorting_test.dart`
  - `test/data/stops_repository_impl_test.dart`
  - `test/presentation/providers/stops_provider_test.dart`
  - `integration_test/stops_flow_test.dart` (live server: 24 unique, sorted stops; header shows
    "| 24 stops")
- If the backend fixes D1–D5, the app still works unchanged. Only the provisional figure would
  become exact earlier.
