# ADR 0003: Finish creates the route once and notifies stops one at a time

- **Status**: Accepted
- **Date**: 2026-12-21
- **Feature**: specs/002-stop-instructions (Screen 2, Instructions)
- **Related**: research R9; discrepancies D18, D20–D24 in `docs/api-notes.md`; spec FR-032–FR-041

## Context

"Finish instructions" has to create a route (`POST /v1/routes`) and then notify the driver about
each stop (`POST /v1/routes/{id}/notify`). The staging service behaves differently from
`backend/API.md` in ways that matter here:

- Creating a route is **not idempotent**: every call makes a new route (D18).
- Notify answers `200` with `status: "failed"` on the first attempt for every third stop (D20).
  `200` alone does not mean the driver was notified.
- A repeated `Idempotency-Key` replays the **cached** answer, including a cached `failed` (D21).
- A new key after `sent` notifies the driver **again** (D22).
- Every request counts towards 30 per minute, and `429` comes with `Retry-After` (D24).

## Decision

1. **Validate first.** A stop without instructions stops Finish before any request.
2. **Create once.** `POST /v1/routes` is never retried automatically, by the client or by the shared
   retry interceptor (it retries GET only). A failure keeps the content editable and Finish enabled.
   Once a route id exists, it is kept for the life of the screen, so another Finish never creates a
   second route.
3. **Notify one stop at a time, in feed order.** Each attempt chain has its own 32-hex-character key
   from `Random.secure()`:

   | Result | Next step |
   |--------|-----------|
   | `sent` with the same `stop_id` | Done. Never notified again (D22) |
   | `failed` | One automatic retry after 500 ms with a **new** key (D21: the old key would replay `failed`) |
   | Unknown (timeout, connection error, 5xx, unexpected body) | One retry with the **same** key: the server replays the answer if the first call got through, so the driver is not notified twice |
   | `429` | Stop the run. Finish shows "Retry in Ns" until `Retry-After` has passed |
   | `404 route_not_found` | Stop the run and forget the route id. Content unfreezes; the next Finish creates a new route |
   | `422`, `401`, `403` | No retry |

4. **Frozen content.** Once the route exists, fields, Clear all and the swipe are disabled. The server
   cannot update a route, so later edits would never reach the driver.
5. **Partial result.** If some stops are not notified, the screen stays, a banner names them, their
   cards say "Not sent to the driver", and Finish retries **only those stops** on the same route. Back
   is blocked in this state, so the dispatcher cannot leave a half-notified route without noticing.
6. **Success.** All stops sent → clear the selection and the draft, return to an empty Stops screen
   and show "Route sent to the driver.".

## Consequences

- If `POST /v1/routes` times out after the server created the route, the next Finish creates
  another one. The first stays as an orphan draft that nobody was notified about. This is harmless
  for the driver and is the price of never notifying twice. Since convergence task T084, a timeout,
  5xx or unreadable create answer shows its own banner ("No answer from the server. The route may
  have been created…"), separate from a definite "Couldn't create the route." (spec FR-040b).
- After a `404 route_not_found`, every stop is notified again on the new route, including stops
  already sent on the lost one. This is the one exception to "exactly once" (spec SC-009, T085).
- Notifying sequentially is slower than in parallel (0.6–1.5 s per stop, D23), but it stays inside
  the rate limit and failures happen in a predictable order.
- After a `404`, the user must press Finish again; the old route is gone on the server anyway.
- The state machine is pure domain code (`RouteSubmission`, `SubmitRoute`) and is covered by
  `test/domain/route_submission_test.dart`.

## Alternatives rejected

- **Parallel notify**: bursts the 30/min budget and makes the order of failures random.
- **One key per stop for ever**: a cached `failed` would never clear (D21).
- **A new key on every retry**: a lost `sent` response would notify the driver twice (D22).
- **Retrying create automatically**: every retry is a new route (D18).
