# CLAUDE.md -- iapetus

## What is iapetus

iapetus is the operator-facing GUI for Panthalassa (Pan). It is a native Qt 6 / QML + C++ application that runs on the industrial PC's local display (touchscreen or monitor) and provides full local instrument control and visualization: real-time status monitoring, interactive spectrum viewer, measurement history browser, element trend charting, and manual control.

iapetus is open-source (GPL v3) and contains no proprietary logic. It communicates exclusively with the clymene backend via the Backend API (REST + WebSocket on localhost). It has no knowledge of PLC tag names, XAPI XML formats, state machine internals, or fault code definitions.

iapetus can run standalone in demo mode (`--demo`) without a clymene backend, serving mock data for all screens.

## Hierarchy

- **L1 (System):** Panthalassa
- **L2 (Software Part):** iapetus (this repo)

## Build / Run / Test

### Build (Windows, Qt 6.10.2 MinGW)

```bash
export PATH="/c/Qt/6.10.2/mingw_64/bin:/c/Qt/Tools/mingw1310_64/bin:$PATH"
mkdir build && cd build
cmake .. -G "MinGW Makefiles" -DCMAKE_PREFIX_PATH="C:/Qt/6.10.2/mingw_64"
cmake --build . --parallel
```

### Build (Linux)

```bash
mkdir build && cd build
cmake .. -DCMAKE_PREFIX_PATH=/opt/Qt/6.10.2/gcc_64
cmake --build . --parallel
```

### Run

```bash
./iapetus --demo                     # Demo mode (no backend)
./iapetus --kiosk                    # Kiosk mode
./iapetus --fullscreen               # Fullscreen with chrome
./iapetus --config /path/config.json # Custom config
./iapetus --backend 127.0.0.1:8100   # Override backend address
```

### Test

```bash
cd build
ctest --output-on-failure
```

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Language | C++20 |
| UI Framework | Qt 6.10+ / QML |
| Build System | CMake + Qt CMake API |
| HTTP Client | QNetworkAccessManager |
| WebSocket Client | QWebSocket (Qt WebSockets module) |
| Charts | Qt Charts module |
| Configuration | JSON (config.json) via QJsonDocument |

## Modules

| Module | Location | Purpose |
|--------|----------|---------|
| QML UI Layer | `qml/` | Declarative touchscreen UI (5 tabs + login dialog + controls + themes) |
| BackendClient | `src/BackendClient.h/.cpp` | REST + WebSocket client for clymene Backend API |
| Models | `src/Models.h/.cpp` | Q_GADGET value types and QAbstractListModel subclasses |
| SpectrumRenderer | `src/SpectrumRenderer.h/.cpp` | Spectrum chart rendering (counts vs. energy keV) |
| DemoBackend | `src/DemoBackend.h/.cpp` | Built-in mock backend for `--demo` mode |
| LoginDialog | `qml/LoginDialog.qml` | Compliance mode login overlay |
| Config | `src/Config.h/.cpp` | JSON config loader |

## Key Interfaces

iapetus communicates only with the clymene Backend API:

| Interface | Protocol | Format | Direction |
|-----------|----------|--------|-----------|
| Backend API | REST + WebSocket | JSON | clymene serves on localhost:8100; iapetus consumes |

REST endpoints consumed:
- `GET /api/v1/health` -- Health check, compliance mode detection
- `GET /api/v1/status` -- System status
- `GET /api/v1/methods` -- Available methods
- `POST /api/v1/measure` -- Trigger measurement
- `POST /api/v1/reset` -- Reset fault
- `GET /api/v1/results/latest` -- Latest result
- `GET /api/v1/results/{id}` -- Full measurement detail
- `GET /api/v1/results/history` -- Paginated history
- `GET /api/v1/results/trends` -- Element trends
- `GET /api/v1/results/statistics` -- Statistics
- `GET /api/v1/results/export?format=csv` -- CSV export
- `POST /api/v1/auth/login` -- Login (compliance mode)
- `POST /api/v1/auth/logout` -- Logout (compliance mode)

WebSocket: `/api/v1/ws` -- Events: state_changed, connection_changed, measurement_progress, measurement_complete, fault, log, session_expired

## Cross-Part Dependencies

- **clymene** serves the Backend API that iapetus consumes.
- **jupiter** (X-MET emulator) is not used directly by iapetus; jupiter emulates the X-MET for clymene.
- iapetus has no direct interaction with antaeus or Gaia.

## Code Layout

```
iapetus/
  CMakeLists.txt
  LICENSE                          # GPL v3
  README.md
  CLAUDE.md                        # This file
  config.json.example              # Example configuration
  Containerfile                    # Container build
  src/
    main.cpp                       # Entry point, CLI parsing, backend selection
    BackendClient.h / .cpp         # REST + WebSocket client (real)
    DemoBackend.h / .cpp           # Mock backend for --demo mode
    Models.h / .cpp                # Q_GADGET types, QAbstractListModel subclasses
    SpectrumRenderer.h / .cpp      # Spectrum chart rendering
    Config.h / .cpp                # JSON config loader
  qml/
    main.qml                       # Root window, tab bar, top banner
    LiveStatusTab.qml              # Status, results, mini spectrum, controls
    SpectrumViewerTab.qml          # Full spectrum viewer
    HistoryTab.qml                 # Measurement history browser
    TrendsTab.qml                  # Element trends, grade match, statistics
    AuditTab.qml                   # Audit log viewer (compliance mode)
    LoginDialog.qml                # Login overlay (compliance mode)
    controls/
      MeasureButton.qml            # Touch-friendly trigger button
      MethodSelector.qml           # Method dropdown
      DurationSpinner.qml          # Duration input with +/- buttons
      StatusIndicator.qml          # Green/amber/red state indicator
      ElementTable.qml             # Element results table
      SpectrumMiniView.qml         # Small spectrum preview widget
    themes/
      DarkTheme.qml                # Dark color palette
      LightTheme.qml               # Light color palette
  resources/
    element_energies.json           # Characteristic X-ray energies for markers
    icons/
      connected.svg
      disconnected.svg
      pass.svg
      fail.svg
  tests/
    tst_models.cpp                  # Unit tests for JSON deserialization
    tst_spectrum_math.cpp           # Unit tests for energy calibration
    tst_demo_backend.cpp            # Unit tests for mock data generation
```
