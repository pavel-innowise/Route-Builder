# Data Model: Stops — Selecting Stops for a Route

**Feature**: [spec.md](./spec.md) | **Research**: [research.md](./research.md)

Layers follow Constitution Principle IV: **Domain** holds pure Dart entities and rules, **Data** holds
DTOs and mapping, and **Presentation** holds UI state. Paths are relative to
`frontend/route_builder/lib/`.

---

## Domain (`domain/entities/`)

### Stop

| Field | Type | Rules |
|-------|------|-------|
| `id` | `String` | Required, not empty. List identity. Used for de-duplication (research D5) |
| `name` | `String` | Required, not empty after trimming |
| `address` | `String?` | `null` when missing or empty |
| `phone` | `String?` | `null` when missing or empty. Shown exactly as received |
| `zone` | `String?` | Unknown values kept as raw text. Not used on this screen |
| `packagesMax` | `int?` | Above 0 when known. `null` = unknown (research R5) |

Derived values (pure functions in `domain/`):
- `groupKey(stop)` → `'A'..'Z'`, or `'#'` when the first character is not A–Z after converting to upper case.
- `badgeLetter(stop)` → the first character of the name in upper case. It is the identifier badge for unselected rows.
- `compareByName(a, b)` → ignore case first, then compare the original text to break ties.

### StopsPage

| Field | Type | Rules |
|-------|------|-------|
| `items` | `List<Stop>` | May be empty. Null from the backend becomes empty (D6) |
| `page` | `int` | The page that was requested |
| `pageSize` | `int` | The page size that was requested |
| `reportedTotal` | `int?` | The backend's `total`. Known to be too high (D2), so used only as a provisional figure |
| `isLastPage` | `bool` | `items.length < pageSize` (raw count, before duplicates are removed). `has_more` and `total_pages` are ignored |
| `droppedInvalid` | `int` | How many records were left out because a required field was invalid |

### SelectionMode

`enum SelectionMode { oneStop, multiStop }`. The default is `oneStop`.

### SelectedStop

| Field | Type | Rules |
|-------|------|-------|
| `stop` | `Stop` | A snapshot taken at selection time, so it still works when the stop is no longer loaded |
| `packages` | `int` | `1 ≤ packages ≤ stop.packagesMax`. When the max is `null`, only the lower bound applies. The initial value is **1** (FR-027) |

### Selection (value object, immutable)

| Field | Type |
|-------|------|
| `mode` | `SelectionMode` |
| `items` | `List<SelectedStop>`, in the order the stops were selected, unique by `stop.id` |

Operations, each returning a new `Selection`:

| Operation | Rule |
|-----------|------|
| `toggle(stop)` | If selected → remove it. Otherwise: in `oneStop` mode, replace all items with `[SelectedStop(stop, 1)]`. In `multiStop` mode, append `SelectedStop(stop, 1)` |
| `remove(id)` | Removes the item if it is present. Does nothing otherwise |
| `updatePackages(id, n)` | Requires `id` to be selected and `n` to be within bounds. Otherwise it fails with `InvalidPackageCount` |
| `setMode(m)` | Allowed only while `items` is empty. Otherwise it fails with `ModeLocked` (FR-011) |
| `clear()` | Empties `items` and keeps `mode` |

Derived: `isEmpty`, `count`, `totalPackages = Σ packages`, `contains(id)`, `packagesOf(id)`.

State transitions:

```text
            toggle (first stop)                    toggle/remove (last stop)
 Default ───────────────────────▶ Selected[mode] ─────────────────────────────▶ Default ("Selection cleared")
 (mode switchable)                (mode locked)
                                   │  ▲
                                   │  │ toggle / remove / updatePackages (count ≥ 1)
                                   └──┘
```

### RouteSummary

| Field | Type | Rules |
|-------|------|-------|
| `name` | `String` | The fixed text "Morning route — Central area", defined once in `core/constants/` (clarification Q3) |

Header figures are calculated, not stored (see Presentation):
- `defaultTotalPackages = Σ stop.packagesMax ?? 0` over the **loaded** unique stops (clarification Q1 and Q2)
- `totalStops = loadedUniqueCount` once the end is reached. Before that, `reportedTotal` (research R4)
- `selectedTotalPackages = selection.totalPackages`

### MatchRange

`matchRanges(String text, String query, {bool phone = false}) → List<TextRange>`. The rules are in
research R7: ignore case, and for phones only, fall back to matching digits only.

### InstructionsArgs / RouteStopDraft

What Continue hands to Instructions (FR-037).

| Field | Type |
|-------|------|
| `RouteStopDraft.stopId` | `String` |
| `RouteStopDraft.packages` | `int` (≥1) |
| `RouteStopDraft.name` | `String`, display only, for the next screen |
| `InstructionsArgs.stops` | `List<RouteStopDraft>`, not empty, in selection order |

### StopsFailure (sealed)

`NetworkFailure`, `TimeoutFailure`, `RateLimitedFailure(Duration? retryAfter)`,
`UnauthorizedFailure` (401), `ForbiddenFailure` (403), `NotFoundFailure` (404),
`ValidationFailure(Map<String, String> fields)` (400/422, with `fields` read defensively, empty when missing),
`ServerFailure(int statusCode, String? requestId)` (5xx and any other unexpected status),
`UnexpectedResponseFailure(String detail)` (malformed or wrongly shaped body, serialization failure).

These are the error types the constitution requires (§VI). `GET /v1/stops` is not documented to return 401/403/404/422 today, but the shared error mapper handles them so that later endpoints and backend changes are covered.

### Repository contract (`domain/repositories/stops_repository.dart`)

```text
fetchStops({required int page, required int pageSize, String? query, CancelSignal? cancel})
  → Future<Result<StopsPage, StopsFailure>>
```

`query` is passed through exactly as given. The caller has already trimmed it.

Use case: `GetStopsPage` (a thin wrapper that keeps the paging defaults in one place).

---

## Data (`data/`)

### StopDto (`data/models/stop_dto.dart`)

A tolerant `fromJson(Map<String, dynamic>)`. No unsafe casts. Every field is read with a type check:

| JSON | DTO handling |
|------|--------------|
| `id` | A `String` that is not empty. Otherwise the record is invalid |
| `name` | A `String` that is not empty after trimming. Otherwise the record is invalid |
| `address`, `phone`, `zone` | `String` or null. Any other type becomes null |
| `packages_max` | `int > 0`, or a `String` that is a whole number above 0, or a whole `double` above 0. Otherwise null |
| `last_delivery_at`, `notes` | Kept raw (`Object?`). Not mapped to the domain in this feature |

### StopsPageDto

| JSON | Handling |
|------|----------|
| `items` | A `List` of maps. `null` becomes `[]`. Any other type → `UnexpectedResponseFailure` |
| `total` | An int, or null when it is not an int |
| `page`, `page_size`, `has_more`, `total_pages` | Read for logging only. Never drive behavior (D3, D4) |

Mapping (`data/mappers/stop_mapper.dart`): DTO → domain, explicit and field by field. Invalid
records are counted in `droppedInvalid` and logged without personal details.

### StopsRemoteDataSource (`data/datasources/stops_remote_data_source.dart`)

`GET /v1/stops?page=&page_size=&q=`. `q` is sent only when it is not empty. It uses the shared Dio
instance and a `CancelToken`. The exact request and response handling is in
[contracts/stops-api.md](./contracts/stops-api.md).

### StopsRepositoryImpl (`data/repositories/stops_repository_impl.dart`)

Implements the domain contract. Turns `DioException` and parse errors into `StopsFailure` through
the central error mapper in `core/error/`.

---

## Presentation (`presentation/providers/`)

### StopsListState (exposed by `StopsProvider`)

| Field | Type | Meaning |
|-------|------|---------|
| `rawQuery` | `String` | The text in the search field |
| `activeQuery` | `String` | The trimmed query whose results are shown. Empty = browse |
| `status` | `enum {loading, ready, empty, error}` | Status of the first page (FR-043) |
| `stops` | `List<Stop>` | Unique by id and sorted by name (research R3) |
| `isLoadingMore` | `bool` | Shows the loading indicator at the end of the list |
| `loadMoreFailure` | `StopsFailure?` | Shows the inline retry at the end of the list |
| `reachedEnd` | `bool` | Set when a page is the last one |
| `failure` | `StopsFailure?` | The error for the full-screen error state |
| `retryAvailableAt` | `DateTime?` | Waiting period after a 429 |
| `reportedTotal` | `int?` | From the first page of the browse list |
| `browseTotals` | `(int packages, int stops)?` | Kept from **browse** mode, so a search does not change the Default header |
| `generation` | `int` | Guards against applying stale responses (research R8) |

Derived for widgets: `activeLetters: Set<String>`, `firstIndexOfLetter: Map<String,int>`,
`isSearchEmpty = activeQuery.isNotEmpty && status == empty`.

### SelectionProvider

Wraps the domain `Selection` and exposes `toggle`, `remove`, `savePackages`, `setMode`, and
`continueToInstructions()`, the single action shared by Continue and the Instructions tab.

### PackageEditorController (scoped to one popover)

`draft: int`, `min = 1`, `max = stop.packagesMax`, `canDecrement`, `canIncrement`, `increment()`,
`decrement()`. Save → `SelectionProvider.savePackages(id, draft)`. Closing the popover throws the draft
away. If the stop is deselected while the popover is open, the popover closes.

### Screen state mapping (spec FR-043)

| Spec state | Condition |
|------------|-----------|
| Loading | `status == loading` |
| Error | `status == error` |
| Default / Selection cleared | `selection.isEmpty && activeQuery.isEmpty && status == ready` |
| One stop selected | `!selection.isEmpty && mode == oneStop` |
| Multi-stop selected | `!selection.isEmpty && mode == multiStop` |
| Search active | `rawQuery.trim() != activeQuery` (debounce pending or request in flight). The previous results stay visible and a small loading indicator shows in the search field |
| Search results | `activeQuery.isNotEmpty && status == ready` |
| Search empty | `activeQuery.isNotEmpty && status == empty` |
| Package editing | Popover open (local UI state) |
