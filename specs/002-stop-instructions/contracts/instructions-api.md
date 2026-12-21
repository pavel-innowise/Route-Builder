# Contract: how the app uses the photos, routes and notify endpoints

Actual behavior of the staging service (`backend/server.js`, checked live on 2026-12-21), not
only `backend/API.md`. Discrepancies D14–D24 are in [research.md](../research.md) R1. All calls use
the single Dio client (base URL, 10 s connect / 15 s receive timeout, `Accept: application/json`).

## `GET /v1/stops/{id}/photos`

**Request**: `id` URL-encoded. No query parameters. Covered by the shared GET retry policy
(one retry on 500, 503, timeouts and connection errors; never on 429).

**`200`**: `{"items": [{id, url, tag, width, height}]}`

| Case | Result |
|------|--------|
| `items` array | Parsed item by item (data-model › DeliveryPhotoDto) |
| `items` `[]` or `null` | `Ok([])` → empty state |
| `items` any other type, or body not an object | `Err(UnexpectedResponseFailure)` |
| item without a non-empty string `id` | Skipped and logged |
| `url` `null`, empty, not `http(s)` | `imageUrl = null` → "no image" tile |
| `tag` not one of `entrance`, `parking`, `back_door` | `tag = null` → no label |

**Errors**: `404 not_found` → `NotFoundFailure` (error state, not empty). `429` →
`RateLimitedFailure(retryAfter)`. Others as `FailureMapper`.

## Photo image bytes (`GET <photo url>`)

Absolute URL from `DeliveryPhoto.imageUrl`, fetched with the **shared Dio** (Constitution VI),
`ResponseType.bytes`, header `Accept: image/*`. Covered by the shared GET retry policy. A non-2xx
status, an empty body or a content type that is not `image/*` → `Err` → the "no image" tile. The
host is not our service, so these calls do not use the 30/min budget.

## `POST /v1/routes`

**Request**: `Content-Type: application/json`

```json
{ "stops": [ { "stop_id": "stp_1002", "packages": 2, "instructions": "Ring twice" } ] }
```

Stops in feed order. `packages` is always an int ≥ 1. `instructions` is the text as typed,
`length ≤ 200` UTF-16 code units (R2). Never retried automatically (D18).

**`201`**: `{"id": "rt_2000", "stops": [...], "status": "draft"}`

| Case | Result |
|------|--------|
| `id` is a non-empty string | `Ok(CreatedRoute)` |
| `id` missing or not a string | `Err(UnexpectedResponseFailure)` |
| echoed `stops[].instructions` differs from what was sent | `Ok`, plus a logged contract violation (stop id and lengths only, never the text) |
| `stops` missing or malformed | `Ok`, echo check skipped (logged) |
| any `2xx` other than `201` with a valid `id` | Treated as `201` (logged) |

**Errors**: `400 malformed_json`, `422 validation_failed` → `ValidationFailure(fields)`; `429`,
`5xx`, timeouts → as `FailureMapper`. All shown as "Couldn't create the route." with Finish enabled.

## `POST /v1/routes/{id}/notify`

**Request**: header `Idempotency-Key: <32 hex chars>`, body `{"stop_id": "stp_1002"}`. One call per
stop, one at a time, in feed order.

**`200`**:

| Body | `NotifyOutcome` |
|------|-----------------|
| `status: "sent"` and `stop_id` equals the request | `NotifySent(sentAt)` |
| `status: "failed"` | `NotifyRejected(reason)` |
| anything else (other status, wrong `stop_id`, not an object) | `NotifyUnknown` |

**Errors**: `404 route_not_found` → `NotFoundFailure` (run stops, route id dropped). `422` →
`ValidationFailure`. `429` → `RateLimitedFailure` (run stops). Timeouts, connection errors, 5xx →
unknown outcome. Key reuse rules are in research R9.

## Data-layer test cases this contract requires

Photos:
1. Three items with tags `entrance`, `parking`, `back_door` → three photos with tags.
2. `url: null` on one item → that photo has `imageUrl == null`; others are kept.
3. `items: []` and `items: null` → `Ok([])`.
4. `items: {}` and a non-JSON body → `UnexpectedResponseFailure`.
5. Unknown `tag`, numeric-string `width` → `tag == null`, `width` parsed.
6. Item without `id` → skipped.
7. `404` → `NotFoundFailure`; `429` with `Retry-After: 49` → `RateLimitedFailure(49 s)`.
8. Path encodes the id (`stp/1` → `stp%2F1`).
8a. Photo bytes: the request goes through the shared Dio to the absolute URL with `Accept: image/*`;
    `200 image/jpeg` → bytes; `404`, an empty body and `200 text/html` → `Err`.

Create route:
9. Request body has `stops` in the given order with `stop_id`, int `packages`, `instructions`.
10. `201` → `CreatedRoute(id: "rt_2000")`.
11. `201` without `id` → `UnexpectedResponseFailure`.
12. `201` echo with a shorter `instructions` → `Ok` and a logged violation that contains the stop id and both lengths but not the instructions text.
13. `400`, `422` with `fields` → `ValidationFailure(fields)`.
14. A `500` is **not** retried (exactly one request recorded).

Notify:
15. The `Idempotency-Key` header carries the given key; body is `{"stop_id": ...}`.
16. `sent` → `NotifySent` with the parsed `sent_at`.
17. `failed` with `reason: "carrier_rejected"` → `NotifyRejected("carrier_rejected")`.
18. `status: "queued"` and a mismatched `stop_id` → `NotifyUnknown`.
19. `404 route_not_found` → `NotFoundFailure`; `422` → `ValidationFailure`; `429` →
    `RateLimitedFailure`.
20. A `500` on notify is not retried by the interceptor (POST); the retry decision belongs to the
    domain state machine.
