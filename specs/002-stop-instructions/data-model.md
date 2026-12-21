# Data Model: Instructions — Driver Instructions per Stop

**Feature**: [spec.md](./spec.md) | **Research**: [research.md](./research.md) | **Date**: 2026-12-21

Paths are relative to `frontend/route_builder/lib/`. Feature 001 types (`Stop`, `SelectedStop`,
`Selection`, `InstructionsArgs`, `RouteStopDraft`, `StopsFailure`, `Result`) are reused and not
repeated here.

## Domain (`domain/`)

### InstructionsPolicy (`domain/services/instructions_policy.dart`, pure functions)

| Member | Rule | Source |
|--------|------|--------|
| `maxLength = 200` | Single limit used by the formatter, the counter and validation | R2, ADR 0002 |
| `length(String text)` | UTF-16 length (`text.length`), the server's measure | R2, D16 |
| `fit(String text)` | Longest prefix, cut on a grapheme boundary, with `length ≤ maxLength` | R2, FR-016 |
| `hasInstructions(String? text)` | `text != null && text.trim().isNotEmpty` | FR-021, R7 |

### InstructionsDraft (`domain/entities/instructions_draft.dart`, immutable)

Text per stop for the session.

| Field / method | Meaning |
|----------------|---------|
| `Map<String, String> byStop` | Unmodifiable, keyed by stop id. Missing key = empty text |
| `textOf(id) → String` | `''` when missing |
| `set(id, text) → InstructionsDraft` | Stores `InstructionsPolicy.fit(text)`; an empty result removes the key |
| `clear(id)` | Removes the key (Clear all, FR-019) |
| `retainOnly(Iterable<String> ids)` | Drops text for stops no longer selected (R3) |
| `missing(List<String> orderedIds) → List<String>` | Ids without instructions, in feed order (FR-032–FR-035) |

Invariant: every stored value has `1 ≤ length ≤ maxLength`.

### PhotoTag (`domain/entities/photo_tag.dart`)

`enum PhotoTag { entrance, parking, backDoor }`. Unknown or missing tag → `null` (no label strip).

### DeliveryPhoto (`domain/entities/delivery_photo.dart`)

| Field | Type | Rule |
|-------|------|------|
| `id` | `String` | Non-empty. Items without an id are skipped and logged |
| `imageUrl` | `Uri?` | `null` when the URL is `null`, empty, unparsable or not `http`/`https` (D15) |
| `tag` | `PhotoTag?` | See above |
| `width`, `height` | `int?` | Positive whole numbers or `null`. Not used for layout (tiles are fixed) |

### RouteSubmissionStop (`domain/entities/route_submission.dart`)

`{stopId, packages ≥ 1, instructions}` with `InstructionsPolicy.hasInstructions(instructions)` and
`length ≤ maxLength`. Built from the selection (order and saved packages) and the draft.

### CreatedRoute (`domain/entities/created_route.dart`)

`{id: String (non-empty), status: String? (raw, "draft" today), echoedStops: List<RouteSubmissionStop>}`.
`echoedStops` is used only for the echo check (R9 step 3).

### NotifyOutcome (`domain/entities/notify_outcome.dart`, sealed)

| Variant | When (data mapping) |
|---------|---------------------|
| `NotifySent(sentAt: DateTime?)` | `200`, `status == "sent"`, `stop_id` equals the requested id |
| `NotifyRejected(reason: String?)` | `200`, `status == "failed"` (D20) |
| `NotifyUnknown(detail)` | `200` with any other status, a mismatched `stop_id` or a malformed body |

Transport errors stay as `StopsFailure` (`Err`).

### StopNotifyState (per stop inside `RouteSubmission`)

| Field | Meaning |
|-------|---------|
| `status` | `pending` → `sent` or `notSent` |
| `idempotencyKey` | Key of the current attempt chain |
| `outcomeUnknown` | `true` when the last attempt's result is unknown, so the next attempt reuses the key (R9) |
| `lastFailure` | `NotifyRejected`, `NotifyUnknown` or a `StopsFailure`, for the message |

Key rules (R9): a new key is created for the first attempt and after a definite `NotifyRejected`;
the same key is reused after an unknown result; a `sent` stop is never attempted again.

### RouteSubmission (`domain/entities/route_submission.dart`, immutable state machine)

```text
            validate ─ missing ─▶ (no change; warnings)
               │ all present
               ▼
   ┌──────▶ creating ── Err ──▶ createFailed ──(Finish)──┐
   │           │ Ok(CreatedRoute)                        │
   │           ▼                                         │
   │       notifying(routeId, stops[])  ◀────────────────┘ (when routeId kept)
   │           │ all sent          │ some notSent / 429
   │           ▼                   ▼
   │       completed        partiallyNotified(routeId, notSentIds, retryAfter?)
   │                               │ Finish → notifying(only notSent)
   └── 404 route_not_found ◀───────┘ (routeId dropped → next Finish creates again)
```

| Field | Meaning |
|-------|---------|
| `phase` | `idle`, `creating`, `createFailed`, `notifying`, `partiallyNotified`, `completed` |
| `routeId` | `String?`, set after a successful create, cleared on `404 route_not_found` |
| `stops` | `List<StopNotifyState>` in feed order |
| `frozen` | `routeId != null`: content read-only, no removal, Back blocked unless `completed` (R9) |
| `retryAfter` | `DateTime?` from a `429`; Finish stays disabled until then |
| `failure` | Last create failure or run-level failure, for the banner |

### Repository contracts (`domain/repositories/`)

```dart
abstract interface class PhotosRepository {
  Future<Result<List<DeliveryPhoto>, StopsFailure>> lastDeliveryPhotos(
      String stopId, {CancelSignal? cancel});
}

abstract interface class RoutesRepository {
  Future<Result<CreatedRoute, StopsFailure>> createRoute(
      List<RouteSubmissionStop> stops);
  Future<Result<NotifyOutcome, StopsFailure>> notifyDriver({
      required String routeId,
      required String stopId,
      required String idempotencyKey});
}

abstract interface class PhotoImageRepository {
  Future<Result<Uint8List, StopsFailure>> loadBytes(Uri imageUrl);
}
```

`PhotoImageRepository` downloads photo bytes through the shared Dio (research R8, Constitution VI).

`CancelSignal` is Feature 001's domain cancellation handle (`domain/repositories/stops_repository.dart`).
Photo requests are cancelled only when the screen is disposed; while it is open they are cached (R8).

### Use cases (`domain/usecases/`)

- `GetLastDeliveryPhotos(PhotosRepository)`
- `LoadPhotoImage(PhotoImageRepository)`
- `CreateRoute(RoutesRepository)`
- `NotifyDriver(RoutesRepository)`
- `IdempotencyKeys` (`core/utils/idempotency_keys.dart`): `String next()`, 128-bit hex from
  `Random.secure()`; injected so tests get predictable keys.

## Data (`data/`)

### DeliveryPhotoDto / PhotosResponseDto (`data/models/photos_dto.dart`)

| JSON | Parsing |
|------|---------|
| `items` | Array → parse each; `null` → empty list (same tolerance as D6); anything else → `UnexpectedResponseFailure` |
| `items[].id` | Non-empty string, else the item is skipped |
| `items[].url` | String or `null`; any other type → `null` |
| `items[].tag` | String or `null`; unknown values are kept raw and mapped to `null` tag |
| `items[].width` / `height` | Int or numeric string → int; otherwise `null` |

### CreateRouteRequestDto / CreatedRouteDto (`data/models/route_dto.dart`)

Request: `{"stops": [{"stop_id", "packages" (int), "instructions" (string)}]}`.
Response `201`: `id` must be a non-empty string, else `UnexpectedResponseFailure`. `stops` is
parsed leniently for the echo check; a missing or malformed `stops` skips the check (logged).
`status` is kept raw.

### NotifyResponseDto (`data/models/notify_dto.dart`)

`stop_id`, `status`, `reason`, `sent_at` (ISO string, parsed leniently), `attempts`, `deliveries`.
Mapping to `NotifyOutcome` as in the table above.

### Data sources and repositories

- `PhotosRemoteDataSource`: `GET /v1/stops/{id}/photos` (id URL-encoded).
- `PhotoImageRemoteDataSource`: `GET` of the photo's absolute URL with the shared Dio,
  `ResponseType.bytes`, `Accept: image/*`. Non-2xx, empty body or a non-image content type →
  failure (the tile shows the "no image" state). `PhotoImageRepositoryImpl` maps errors through
  `FailureMapper`.
- `RoutesRemoteDataSource`: `POST /v1/routes` (JSON body, `Content-Type: application/json`) and
  `POST /v1/routes/{id}/notify` with header `Idempotency-Key`.
- `PhotosRepositoryImpl`, `RoutesRepositoryImpl`: catch `DioException` / `FormatException`, map via
  `FailureMapper`, map DTOs to entities explicitly. Endpoints live in `ApiConfig`.

## Presentation (`presentation/providers/`)

### SelectionProvider (moved to the shell scope, R3)

Unchanged behavior. Additions: `removeStop(String id)` (same as `remove`) and `clear()` (keeps the
mode).

### InstructionsDraftProvider (shell scope, session)

Wraps `InstructionsDraft`: `textOf`, `setText`, `clear`, `retainOnly`, `reset()`. Listens to
`SelectionProvider` and calls `retainOnly(selected ids)` whenever the selection changes.

### InstructionsProvider (one per Instructions screen)

Coordinates the screen. Depends on `SelectionProvider`, `InstructionsDraftProvider`, `CreateRoute`,
`NotifyDriver`, `IdempotencyKeys`, `Clock`, `AppNavigator`.

| State | Type | Meaning |
|-------|------|---------|
| `stops` | `List<SelectedStop>` | From the shared selection, in order |
| `activeIndex` | `int` | Card in the centre |
| `finishAttempted` | `bool` | Shows warnings (R7) |
| `missingIds` | `Set<String>` | Derived: `finishAttempted ? draft.missing(ids) : {}` |
| `submission` | `RouteSubmission` | R9 |
| `busy` | `bool` | `creating` or `notifying` |
| `readOnly` | `bool` | `busy \|\| submission.frozen`: fields, Clear all and the swipe are disabled (FR-040) |
| `canPop` | `bool` | `!busy && !(submission.frozen && phase != completed)` |
| `scrollRequests` | stream/one-shot | "scroll to index i" after a failed validation |

Actions: `setActive(i)`, `setText(id, text)`, `clearText(id)`, `removeStop(id)`, `finish()`.

### LastDeliveryPhotosProvider (one per Instructions screen)

`Map<String, PhotosState>`; `PhotosState` = `loading | loaded(List<DeliveryPhoto>) | empty |
failed(StopsFailure)`. `ensureLoaded(stopId)` for the active and next cards; `retry(stopId)`.

### Screen state mapping (spec states and FR references)

| Screen state | Condition | Visible result |
|--------------|-----------|----------------|
| At rest (state 5) | `!busy`, keyboard closed | Feed, indicator, Finish enabled |
| Instruction missing (state 6) | `finishAttempted` and stop in `missingIds` | Warning border, "!" and message on that card |
| Keyboard open (state 6) | field focused | Feed above keyboard, Finish covered (FR-038) |
| Removing a stop (state 7) | swipe in progress | Dark area with "Remove from route" |
| Sending | `busy` | Finish spinner, fields and swipe disabled, Back disabled |
| Create failed | `phase == createFailed` | Banner with the error; Finish enabled |
| Partially notified | `phase == partiallyNotified` | Banner listing stops; their cards say "Not sent to the driver"; content frozen; Finish retries those stops (disabled until `retryAfter`) |
| Completed | `phase == completed` | Pop to Stops, confirmation, selection and draft cleared |
