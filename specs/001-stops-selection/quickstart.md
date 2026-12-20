# Quickstart: Checking the Stops screen

How to show the feature works from start to finish. Behavior details are in [spec.md](./spec.md),
[data-model.md](./data-model.md) and [contracts/](./contracts/).

## Prerequisites

- Flutter 3.50.3 (`flutter --version`)
- Node 18+ for the local staging copy
- An iOS simulator or Android emulator. On web, use Chrome (CORS is open)

## 1. Start the backend

```bash
cd backend && node server.js            # http://localhost:4000
curl -s localhost:4000/health           # {"ok":true,"requests":N}
```

The server is deterministic: every 9th `/v1/stops` call returns 500, and every 14th returns a slow
503. Restart it to reset the counter and the rate limit (30 requests per minute).

## 2. Run the automated checks

```bash
cd frontend/route_builder
flutter pub get
flutter analyze                         # must be clean
flutter test                            # unit + data + widget
flutter test integration_test -d <device>   # needs the server from step 1
```

Expected: everything passes. Coverage that must exist (Constitution Principle VII):
- the domain rules for `Selection`, sorting and grouping, and match ranges
- every case listed in the data-layer section of `contracts/stops-api.md`
- state changes in the providers, including the debounce and a stale response arriving late
- widget tests for each state in spec FR-043

## 3. Run the app

```bash
flutter run -d <device> --dart-define=API_BASE_URL=http://10.0.2.2:4000   # Android emulator
flutter run -d <device>                                                   # iOS sim / web (localhost default)
```

## 4. Manual checks (compare against `designs/Route Builder - Screens.html`)

| # | Steps | Expected |
|---|-------|----------|
| 1 | Open the app | Header "Morning route — Central area", "{Σ packages_max} packages \| 24 stops", **not 25** (D2). One stop mode active. "Continue (0 stops)" disabled. Instructions tab does nothing |
| 2 | Look at the list | Sorted A→Z. "24/7 Pharmacy" in the group after Z. Long "Roma Pizza…" name cut off with an ellipsis. No duplicate rows (D5) |
| 3 | Tap "Tal Optic", then "Net Sport" (One stop mode) | Only Net Sport selected. Badge "1×". Header "1 package". Mode block hidden |
| 4 | Tap Net Sport again | Back to Default (step 1 view) |
| 5 | Choose Multi-stop, then select 3 stops | Panel lists all 3 with "1×" each. "Continue (3 stops)" enabled. Header "3 packages" |
| 6 | Open the popover on a stop with a known `packages_max`, press + up to the maximum | + becomes disabled at the maximum. − is disabled at 1. Header unchanged before Save |
| 7 | Press Save | Row, panel and header update. Other stops unchanged |
| 8 | Open the popover, change the value, tap outside | Change discarded |
| 9 | Type `  Sov ` | One search sent for "Sov". "Sova Studio Gallery" listed with "Sov" highlighted |
| 10 | Type `7946 0477` | Sova (phone "02079460477") matched, with digits highlighted across the formatting |
| 11 | Type `xyz` | "No stop found" / "Try another street or enter an address manually". Tapping letters does nothing |
| 12 | Clear the search | Full list again. Selection and header unchanged by searching |
| 13 | Tap the "Z" letter, then scroll by hand | Jumps to Zen Nails / Zita Deli. Highlighted letter follows the scroll. Letters with no stops look inactive |
| 14 | Remove stops with × in the panel down to zero | Main list rows unselect. Ends in Default |
| 15 | Select 2 stops, press Continue. Go back, select again, tap the Instructions tab | Both reach the Instructions placeholder with the same `stopId` + `packages` list |
| 16 | Restart the server. Then open the app and type and clear searches until the server has handled its 9th `/v1/stops` call (watch `curl localhost:4000/health`) | That call's 500 is recovered by the automatic retry. No error visible to the user |
| 17 | With stops selected, stop the server and type a new search (or restart the app with the server stopped) | Error state with Retry. Selection kept. Start the server again, tap Retry → the list loads |
| 18 | Send more than 30 requests in a minute (fast typing plus reloads) | Error state with a retry that is disabled until `Retry-After` passes. No crash |

## 5. Record the results

- Write the verified discrepancies D1–D13 into `docs/api-notes.md`, and the totals and paging decision
  into `docs/adr/0001-stops-totals-and-paging.md`.
- If any check could not be run (no device, no server), say so explicitly (Constitution, Definition
  of Done). Never report it as passed.
