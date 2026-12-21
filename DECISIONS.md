# DECISIONS

Full log: [docs/decisions.md](docs/decisions.md) · API differences D1–D24, each with a `curl` reproduction: [docs/api-notes.md](docs/api-notes.md) · [ADRs](docs/adr/). Rule: the running service wins over `API.md`.

## Ambiguous or contradictory → decision

| Conflict | Decision |
|---|---|
| Design and `API.md` allow 250 characters; the service silently keeps 200 (D16) | Limit and counter "n/200", counted like the server (UTF-16), so the driver gets exactly what was typed. One constant ([ADR 0002](docs/adr/0002-instructions-length.md)) |
| `total` = rows+1, wrong `has_more`, page 2 repeats the last item of page 1, `items: null` (D2–D6) | Ignore the paging fields; a short page is the last one; de-duplicate by `id` ([ADR 0001](docs/adr/0001-stops-totals-and-paging.md)) |
| `packages_max` is int, `"7"` or `null`; unsorted list; case-sensitive `q` (D1, D7, D12) | Lenient DTOs (a bad record is dropped, not the page); sort on the client; send `q` as typed |
| `POST /v1/routes` is not idempotent (D18) | Finish is locked while busy; create is never retried automatically; once a route id exists, retries reuse it. No answer to create → "the route may have been created" banner |
| Notify returns `200` + `failed` (D20); the same `Idempotency-Key` replays `failed` (D21); a new key re-notifies (D22) | The payload decides. Same key only when the outcome is unknown. A sent stop is never notified again. Partial failure: banner names the stops, Finish retries only those ([ADR 0003](docs/adr/0003-finish-flow-and-idempotency.md)) |
| Undocumented 500/503; 30 requests/min across **all** endpoints; photos take ~4 s (D10, D11, D14, D24) | One automatic retry, GET only. `429` → countdown. Photos load lazily for the active and next card and are cached |
| Photo `url: null`, stops with no photos (D15) | The design's "no image" tile keeps its label; empty and error states from design tokens |
| Design slips: avatar "SG" for "Sova Studio Gallery"; "64/250" under 74 characters; chevron points left | One initials rule ("SS"); the real count; a right chevron |
| Not specified: default mode, Back from Instructions | One stop, as drawn. A shared session: Back keeps the selection; removing a stop there deselects it on Stops |

## What I cut and why

- **Drop-off photo by camera**: the entry says "coming soon". The flow isn't designed and no endpoint delivers the photo to the driver.
- **Manual address entry**: `POST /v1/routes` accepts only `stop_id`, so a typed address can't reach the driver.
- **Drafts on disk**: drafts survive backgrounding, not the OS killing the app.
- **Device checks**: integration tests ran on macOS against the live mock. The video was recorded on **[physical device / emulator — fill in]**.

Optional items built: photos, the focus effect (scale, opacity, blur), swipe to remove, the A–Z index, notify, and unit tests for the API layer.

## What I would argue with the PM

1. **Three sources disagree** (design, `API.md`, service: 250 vs 200, `200 OK` meaning failed). Who owns the contract? The service should return `422` for long text, not cut it.
2. **Create is not idempotent**, so "exactly once" is impossible after a timeout. Honour `Idempotency-Key` on `POST /v1/routes`.
3. **One notify per stop with 30 requests/min**: a 30-stop route can't be sent in a minute. Ask for a batch notify.
4. **No draft persistence** for someone typing in a hurry at a counter: one app kill loses every note. That should be a product decision, not an accident.
5. **No edit after send**: a typo found during notify can't be fixed.
