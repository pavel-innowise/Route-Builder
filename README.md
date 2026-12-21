# Route Builder

A Flutter app for a courier depot dispatcher. It has two screens:

- **Stops** — pick today's stops from the address book and set the number of packages for each.
- **Instructions** — write a note for the driver on each stop's card, then send the route.

The app talks to the mock API in `backend/`. Built with GitHub Spec Kit and Claude Code: see [AI_PROCESS.md](AI_PROCESS.md) and [DECISIONS.md](DECISIONS.md).

| | |
|---|---|
| Platform | Flutter 3.50.3 / Dart 3, target Android (also runs on iOS and macOS) |
| Stack | Dio, Provider, GetIt, GoRouter. Layer-first Clean Architecture (`lib/core`, `data`, `domain`, `presentation`, `app`) |
| Backend | `backend/server.js` (mock API, a copy of staging) and `backend/API.md`. Nothing in the backend was changed |

## Run against the mock server

Requirements: Node 18+, Flutter 3.50.3, and an Android device or emulator with USB debugging.

**1. Start the mock API** (port 4000; a different port goes as the first argument):

```bash
node backend/server.js            # → Route Builder mock API on http://localhost:4000
```

The server keeps global counters (every 9th request fails, 30 requests per minute per client). Restart it before a demo or a test run.

**2. Make the server reachable from the phone.** The app uses `http://localhost:4000` by default. Forward the port over USB; this works for both an emulator and a physical device:

```bash
adb reverse tcp:4000 tcp:4000
```

**3. Run the app**:

```bash
cd frontend/route_builder
flutter pub get
flutter run                        # pick the Android device
```

Or install the prebuilt debug APK (from the GitHub release `route-builder-debug.apk`, or `dist/` after a local build):

```bash
adb install -r route-builder-debug.apk
adb reverse tcp:4000 tcp:4000
```

## Where the base URL is set

The base URL is in [`frontend/route_builder/lib/core/network/api_config.dart`](frontend/route_builder/lib/core/network/api_config.dart) (`ApiConfig.baseUrl`). It is read at build time from `--dart-define=API_BASE_URL=…`. The default is `http://localhost:4000`.

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000         # emulator, no adb reverse
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000     # phone on the same Wi‑Fi (your machine's IP)
```

Plain HTTP is allowed only in debug builds (`android/app/src/debug/AndroidManifest.xml`).

## Build the debug APK

```bash
cd frontend/route_builder
flutter build apk --debug          # add --dart-define=API_BASE_URL=... if you don't use adb reverse
# → build/app/outputs/flutter-apk/app-debug.apk
```

## Tests

```bash
cd frontend/route_builder
flutter analyze
flutter test                                   # unit, data (API layer with a fake HTTP adapter), widget
# End-to-end tests need a freshly started server:
node ../../backend/server.js 4517 &
flutter test integration_test/stops_flow_test.dart        -d <device> --dart-define=API_BASE_URL=http://localhost:4517
flutter test integration_test/instructions_flow_test.dart -d <device> --dart-define=API_BASE_URL=http://localhost:4517
```

On Android, run `adb reverse tcp:4517 tcp:4517` first. `instructions_live_checks_test.dart` takes about 2 minutes, because it waits out the rate limit.

## Repository map

| Path | What |
|---|---|
| `frontend/route_builder/` | The Flutter app |
| `.specify/memory/constitution.md` | Spec Kit constitution: the project rules every spec and plan was checked against |
| `specs/001-stops-selection/`, `specs/002-stop-instructions/` | Spec Kit artifacts per feature: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/`, `checklists/`, `tasks.md`, `analyze.md` (analyze and converge output), `quickstart.md`, `validation.md` |
| `.specify/bugs/design-mismatch/` | A Spec Kit bug cycle (assess → fix) |
| `docs/api-notes.md` | Every difference found between `API.md` and the running service (D1–D24), and how the app handles it |
| `docs/decisions.md`, `docs/adr/` | The full decision log and ADRs; [DECISIONS.md](DECISIONS.md) is the one-page summary |
