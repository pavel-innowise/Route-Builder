# Contract: Stops screen UI and the hand-off to Instructions

This covers the screen's route, what it passes to Instructions, and the widget keys tests rely on.
What things look like is defined by `designs/Route Builder - Screens.html` (Constitution Principle
III). It is not repeated here.

## Routes (GoRouter, `app/router/`)

Both routes live in a `ShellRoute` that provides the session's `SelectionProvider` and
`InstructionsDraftProvider` (updated by feature 002: the selection is shared with Instructions, so
it now lives in the shell instead of the Stops route).

| Name | Path | Input | Notes |
|------|------|-------|-------|
| `stops` | `/stops` | none | Initial location |
| `instructions` | `/instructions` | `extra: InstructionsArgs` (required) | `InstructionsScreen` (feature 002; it replaced this feature's placeholder). If `extra` is missing or invalid, or the shared selection is empty, it redirects to `/stops` |

## Hand-off to Instructions (FR-008, FR-037, SC-007)

Continue and the Instructions tab both call `SelectionProvider.continueToInstructions()`:

1. If the selection is empty, do nothing. Both controls are disabled anyway.
2. Build `InstructionsArgs(stops: [RouteStopDraft(stopId, packages, name) …])` in selection order,
   using **saved** package counts only.
3. `pushNamed('instructions', extra: args)`. Pushing (not `goNamed`) keeps the Stops screen on the
   stack, so Back returns with the selection intact (docs/decisions.md). The navigation call is passed in through a
   navigator abstraction, so the provider can be tested without a widget tree.

`AppNavigator` (feature 002 added the last two):

| Method | Used for |
|--------|----------|
| `goToInstructions(InstructionsArgs)` | Continue and the Instructions tab |
| `backToStops()` | Instructions → Stops: pops when it can, otherwise goes to `/stops` |
| `showMessage(String)` | App-level snackbar that stays visible across navigation |

The payload lines up with the `POST /v1/routes` request (`stop_id`, `packages`). Instructions adds
`instructions` later.

## Widget keys (stable, used by widget and integration tests)

| Key | Element |
|-----|---------|
| `stops.header.title` | Route name |
| `stops.header.stats` | "38 packages \| 14 stops" or "N packages" |
| `stops.tab.stops` / `stops.tab.instructions` | Tabs |
| `stops.mode.oneStop` / `stops.mode.multiStop` | Mode buttons |
| `stops.search.field` / `stops.search.clear` | Search field and its clear button |
| `stops.list` | The scrolling list |
| `stops.row.{id}` | A stop row |
| `stops.row.{id}.badge` | Letter badge or the "N×" package badge |
| `stops.alphabet.{L}` | Letter in the A–Z bar |
| `stops.empty` | The "No stop found" state |
| `stops.error` / `stops.error.retry` | Full-screen error |
| `stops.loadMore.retry` | Inline retry at the end of the list |
| `stops.popover` / `.minus` / `.plus` / `.value` / `.save` | Package popover |
| `stops.selected.panel` / `stops.selected.{id}.remove` | Selected-stops panel |
| `stops.continue` | Continue button |

## Text strings (from the design, kept in one place)

- Placeholder: "Search by name, street, or phone"
- Empty state: "No stop found" / "Try another street or enter an address manually"
- Modes: "One stop" / "Single delivery", "Multi-stop route" / "Several stops"
- Popover: "Number of packages", "Save"
- Panel: no visible text; screen-reader label "Selected stops, {n}"
- Button: "Continue ({n} stop)" when n = 1, otherwise "Continue ({n} stops)"
- Header: "{p} packages | {s} stops" (Default). "{p} packages" (with a selection). Singular "package" / "stop" when the number is 1, the same rule as the Continue button
- Package badge: "{n}×"
