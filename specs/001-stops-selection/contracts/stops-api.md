# Contract: how the app uses `GET /v1/stops`

This is the contract the app depends on, the one the data layer is tested against. It combines
`backend/API.md` with what the real service does (`backend/server.js`). Discrepancies D1–D13 are in
[research.md](../research.md#r1-backend-discrepancies-on-get-v1stops-documented-vs-actual).

## Request

```http
GET {baseUrl}/v1/stops?page={n}&page_size=50[&q={query}]
Accept: application/json
```

| Param | Sent value | Notes |
|-------|------------|-------|
| `page` | 1, 2, … | 1-based |
| `page_size` | `50` | The server maximum |
| `q` | The trimmed user query, URL-encoded, **case and inner spaces unchanged** | Left out when empty (browse mode) |
| `zone` | never sent | Out of scope |

Base URL per platform (from `API.md`): Android emulator `http://10.0.2.2:4000`, iOS simulator
`http://localhost:4000`. It is set in one place in `core/network/`.

## Success: `200`

```json
{ "items": [Stop, …] | null, "page": 1, "page_size": 50, "total": 25, "total_pages": 0, "has_more": true }
```

What the app relies on:
- `items`: a list, or `null` (no search results). Anything else → `UnexpectedResponseFailure`.
- Each item: `id` (non-empty string) and `name` (non-empty string) are required. If either is
  missing, the record is left out and counted. The page itself is still accepted.
- `address`, `phone`: optional strings.
- `packages_max`: an int, a numeric string, or null (parsing rules in data-model).
- `total`: a provisional stop count only (it is one too high).
- `has_more`, `total_pages`: **not relied on**. End of list is `items.length < page_size`.
- Duplicates across pages are possible: de-duplicated by `id`, keeping the first occurrence.
- Order is not guaranteed: the client sorts.

## Errors

| Status | Body seen | App behavior | Domain failure |
|--------|-----------|--------------|----------------|
| 500 | `{"error":"internal_error","request_id":"req_N"}` | 1 automatic retry, then error | `ServerFailure(500, requestId)` |
| 503 | `{"error":"upstream_unavailable"}` + `Retry-After: 2` | 1 automatic retry after `min(Retry-After, 3s)`, then error | `ServerFailure(503)` |
| 429 | `{"error":"rate_limited"}` + `Retry-After: s` | No automatic retry. Retry button disabled for `s` seconds | `RateLimitedFailure(s)` |
| 401 | any or none | error | `UnauthorizedFailure` |
| 403 | any or none | error | `ForbiddenFailure` |
| 404 | `{"error":"not_found"}` or other | error | `NotFoundFailure` |
| 400 / 422 | `{"error":"validation_failed","fields":{…}}` or other | error | `ValidationFailure(fields)` (`fields` empty if missing or malformed) |
| other 4xx/5xx | any or none | error | `ServerFailure(code)` |
| — | timeout (connect 10 s / receive 15 s) | 1 automatic retry, then error | `TimeoutFailure` |
| — | connection refused / offline | 1 automatic retry, then error | `NetworkFailure` |
| 200 | malformed JSON / not an object / `items` of the wrong type | error | `UnexpectedResponseFailure` |
| — | cancelled (query changed) | ignored silently | — |

## Data-layer test cases this contract requires

- Path, `page`, `page_size=50`, `q` left out when empty, `q` sent unchanged (e.g. `"King St"`,
  `"sov"` lowercase, `"+44 20"`).
- `items: null` → empty page. `items: []` → empty page. `items: {}` → `UnexpectedResponseFailure`.
- `packages_max` as `7`, `"7"`, `null`, `"abc"`, `0`, `-3`, `2.5`, `true`, and missing.
- A record without `id` or `name` is left out, and the others are kept.
- Page 2 repeating the last item of page 1 → a single entry after merging.
- `has_more: true` with a short page → treated as the last page.
- 500 then 200 → success after one retry. 500 twice → `ServerFailure`.
- 503 with `Retry-After` → waits (with a fake clock) and then retries once.
- 429 → `RateLimitedFailure` with the duration from `Retry-After`, and no retry.
- 401, 403, 404, 422 (with and without `fields`, and with `fields` of the wrong type) → the matching error type.
- Timeouts, connection errors, malformed JSON.
