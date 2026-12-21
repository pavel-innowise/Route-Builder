# Contract: Instructions screen UI, shared session and navigation

What things look like is defined by design states 5–7 in `designs/Route Builder - Screens.html`
(Constitution Principle III) and the measurements in [research.md](../research.md) R4–R6 and R11.
This file fixes routes, shared state, widget keys and text strings that tests rely on.

## Routes (GoRouter, `app/router/`)

| Name | Path | Scope | Notes |
|------|------|-------|-------|
| (shell) | — | `ShellRoute` | Provides `SelectionProvider` and `InstructionsDraftProvider` to both pages (R3) |
| `stops` | `/stops` | inside the shell | Unchanged. `StopsProvider` stays scoped here |
| `instructions` | `/instructions` | inside the shell | Pushed. `extra: InstructionsArgs` as in Feature 001. Redirects to `/stops` when the shared selection is empty. Replaces `InstructionsPlaceholderScreen` |

Changes to Feature 001 (its contract `stops-screen-ui.md` is updated during implementation):
- `SelectionProvider` is created by the shell, not by the `stops` route.
- `AppNavigator` gains `backToStops()` (pop if possible, else `go('/stops')`) and
  `showMessage(String)` (app-level `ScaffoldMessenger`).

## Hand-over on Finish (FR-039, FR-040, SC-003)

Payload sent to `POST /v1/routes`: for every stop in the shared selection, in order,
`{stop_id, packages (saved), instructions (draft text as typed)}`. Then one notify per stop
([instructions-api.md](./instructions-api.md), research R9).

On success: `SelectionProvider.clear()`, `InstructionsDraftProvider.reset()`,
`AppNavigator.backToStops()`, then `showMessage("Route sent to the driver.")`.

## Removal (FR-026–FR-030)

`InstructionsProvider.removeStop(id)` → `SelectionProvider.remove(id)` (the draft drops the text
through `retainOnly`). When the selection becomes empty → `backToStops()`.

## Back navigation (FR-041, R9)

`PopScope(canPop: provider.canPop)`. Blocked while a request is in flight and while a created
route still has stops the driver was not notified about.

## Widget keys (stable, used by widget and integration tests)

| Key | Element |
|-----|---------|
| `instructions.screen` | Screen root |
| `instructions.feed` | The vertical `PageView` |
| `instructions.card.{id}` | A stop card (also the `Dismissible` key) |
| `instructions.card.{id}.name` / `.packages` / `.address` | Card header texts |
| `instructions.card.{id}.photos` | Photos block |
| `instructions.card.{id}.photo.{photoId}` | One photo tile |
| `instructions.card.{id}.photos.retry` | Retry link in the photos error state |
| `instructions.card.{id}.field` | Instructions `TextField` |
| `instructions.card.{id}.counter` | "n/200" |
| `instructions.card.{id}.clear` | Clear all |
| `instructions.card.{id}.warning` | Missing-instructions message |
| `instructions.card.{id}.notSent` | "Not sent to the driver" note |
| `instructions.card.{id}.dropOff` | Photo of the drop-off point entry |
| `instructions.indicator` | Position indicator; `instructions.indicator.{i}` for a mark |
| `instructions.banner` | Create-error / partial-notification banner |
| `instructions.finish` | Finish instructions button |

## Text strings (one place: `core/constants/app_strings.dart`)

From the design: "Photos from the last delivery", "Special instructions for the driver…", "Clear
all", "Photo of the drop-off point", "Instructions save automatically and go to the driver when you
finish", "Add instructions for this stop before finishing", "Remove from route", "Finish
instructions", "Entrance", "Parking", "Back door", `"{n}×"`, `"{count}/200"`.

Not designed (R11, R12, recorded in `docs/decisions.md`): "No photos from the last delivery",
"Couldn't load photos.", "Retry", "Adding a photo of the drop-off point is coming soon.", "Route sent
to the driver.", "Couldn't create the route.", "The driver wasn't notified about {n} stop(s):
{names}.", "Not sent to the driver", "The route could not be found. Finish again to resend it.",
"Retry in {s}s".

Semantics: indicator "Stop {i} of {n}"; field label "Special instructions for the driver, {count} of
200 characters"; card custom action "Remove from route"; photo tile label = its tag text or
"Photo".
