# API notes: documented contract vs actual staging behavior

Reference contract: `backend/API.md`. Actual service: `backend/server.js` (staging copy).
Per the constitution (Principle II), the running service is the source of truth. This file records
every difference we found, how to reproduce it, and how the app handles it.

**Verified**: 2026-12-20, against `node backend/server.js 4517`. The server is deterministic: a global
request counter drives its failures. Restart it to reset the counter and the rate limit.

Status values: **Confirmed** = reproduced against the running service (the `curl` steps below).
**Code-read** = seen in `server.js`, not reproduced live.

## `GET /v1/stops`

| # | `API.md` says | Actual behavior | Status | How to reproduce | App handling |
|---|---------------|-----------------|--------|------------------|--------------|
| D1 | Nothing about order | Insertion order, not sorted by name (`Bluebell Event Hall`, `North Cafe`, `Sova Studio Gallery`, …) | Confirmed | `curl 'localhost:4000/v1/stops?page_size=50'` | The client sorts by name, ignoring case. Names not starting with A–Z go into a `#` group after Z |
| D2 | `total` = number of stops | `total` = matching rows **+ 1** (25 for 24 returned items; `q=sov`, which matches nothing, gives `total: 1`) | Confirmed | Same request: `total: 25`, `items.length: 24` | `total` is used only as a provisional count until the end of the list is reached (ADR 0001) |
| D3 | `total_pages` | `floor(rows / page_size)`, so `0` with 24 rows and `page_size=50` | Confirmed | Same request | Ignored |
| D4 | `has_more` | `true` on the last page whenever `rows % page_size != 0` | Confirmed | Same request: `has_more: true` with all 24 rows returned | Ignored. A page with fewer than `page_size` items is the last one |
| D5 | Pages are disjoint | Page 2 starts with the last item of page 1 | Confirmed | `page=1&page_size=10` ends with `stp_1009`, and `page=2&page_size=10` starts with `stp_1009` | Duplicates removed by `id`, keeping the first occurrence |
| D6 | `items` is an array | `items: null` when a search matches nothing. `[]` when browsing past the end | Confirmed | `curl 'localhost:4000/v1/stops?q=sov'` → `"items":null` | `null` and `[]` are both treated as an empty page. Any other type → `UnexpectedResponseFailure` |
| D7 | `packages_max` is an integer | It can be an integer, a numeric string (`"7"`) or `null` | Confirmed | Types seen in the page-size-50 response: `int`, `str`, `NoneType` | Parsed leniently. Anything that isn't a positive whole number becomes "unknown" (adds 0 to totals, no upper limit) |
| D8 | `last_delivery_at` is an ISO timestamp | Three formats: ISO with `Z`, ISO without `Z`, epoch seconds | Code-read | `server.js` lines 50–54 | Not used on the Stops screen. Kept raw in the DTO |
| D9 | `notes` is optional | Present as `null` on some records | Code-read | `server.js` line 56 | Not used on the Stops screen |
| D10 | Not documented | Every 9th request returns `500 {"error":"internal_error","request_id":"req_N"}`. Every 14th returns `503 {"error":"upstream_unavailable"}` with `Retry-After: 2`, after a 1.2 s delay | Confirmed | 10 calls in a row: the 9th is `500`. The 14th call (`q=xyz`) is `503` | One automatic retry for GET (503 waits `min(Retry-After, 3 s)`) |
| D11 | 30 requests/min, else `429` + `Retry-After` | Same, but counted per client IP across **all** endpoints | Confirmed | The 31st request in a minute → `429`, `Retry-After: 51` | No automatic retry. The Retry button is disabled until `Retry-After` has passed |
| D12 | `q` "matches name, address, or phone digits" | The server trims `q`. Name and address matching is **case-sensitive** exact substring. Phones match only when the query has ≥3 digits, compared digits-only | Confirmed | `q=sov` → no results. `q=7946 0477` → Sova Studio Gallery (`02079460477`) | The query is sent trimmed and otherwise unchanged (spec FR-017). Highlighting ignores case and falls back to digits-only for phones |
| D13 | `page_size` max 50 | Clamped to 1..50 | Code-read | `server.js` line 104 | The app always sends `page_size=50` |

## Other endpoints

Not used by the Stops screen. To be verified when the Instructions screen is built:
- `POST /v1/routes`: `API.md` says `instructions` accepts up to 250 characters, but the server silently truncates it to 200 (`server.js` line 176).
- `POST /v1/routes/{id}/notify`: can return `200` with a failure payload (`status: "failed"`).
