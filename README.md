# Iapetus – XRF Control Interface

[![CI](https://github.com/Bruker-Amics/iapetus/actions/workflows/ci.yml/badge.svg)](https://github.com/Bruker-Amics/iapetus/actions/workflows/ci.yml)

Open-source, cross-platform Qt front-end for XRF (X-Ray Fluorescence)
instrument control.  The GUI communicates with a Python back-end over
[gRPC](https://grpc.io/) using a well-defined Protocol Buffer service
interface.

---

## Architecture

```
┌─────────────────────────────┐        gRPC (proto/xrf_service.proto)
│   Iapetus Qt Application    │  ◄────────────────────────────────────►  Python back-end
│  (C++17 / Qt 5.15 or Qt 6)  │                port 50051
└─────────────────────────────┘
```

| Layer | Technology |
|-------|-----------|
| UI    | Qt Widgets (C++17) |
| IPC   | gRPC / Protocol Buffers |
| Back-end | Python (separate repo) |

---

## Prerequisites

| Tool | Minimum version | Notes |
|------|----------------|-------|
| CMake | 3.16 | |
| Qt | 5.15 **or** Qt 6 | Qt6 preferred |
| gRPC C++ | 1.50 | includes `grpc_cpp_plugin` |
| Protobuf | 3.21 | provides `protoc` |
| C++ compiler | GCC 10 / Clang 13 / MSVC 2019 | C++17 support required |

### Linux (Ubuntu / Debian)

```bash
sudo apt-get install -y \
  cmake ninja-build \
  qt6-base-dev \
  libgrpc++-dev libprotobuf-dev protobuf-compiler-grpc
```

### macOS (Homebrew)

```bash
brew install cmake ninja qt@6 grpc protobuf
```

### Windows

Install Qt 6 via the [Qt online installer](https://www.qt.io/download-open-source) or
[`aqtinstall`](https://github.com/miurahr/aqtinstall), then install gRPC and
Protobuf via [vcpkg](https://vcpkg.io/):

```powershell
vcpkg install grpc protobuf --triplet x64-windows
```

---

## Building

```bash
# Clone
git clone https://github.com/Bruker-Amics/iapetus.git
cd iapetus

# Configure (Linux / macOS)
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release

# macOS with Homebrew Qt
cmake -S . -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$(brew --prefix qt@6);$(brew --prefix grpc);$(brew --prefix protobuf)"

# Build
cmake --build build --parallel

# Run
./build/bin/iapetus
```

### Windows (MSVC)

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 `
  -DCMAKE_TOOLCHAIN_FILE="$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake"
cmake --build build --config Release
```

---

## Running the tests

```bash
cmake -S . -B build -DBUILD_TESTS=ON
cmake --build build --parallel
cd build && ctest --output-on-failure
```

---

## Project structure

```
iapetus/
├── CMakeLists.txt          # Top-level build
├── proto/
│   └── xrf_service.proto   # gRPC service definition
├── src/
│   ├── main.cpp
│   ├── mainwindow.{h,cpp,ui}
│   ├── spectrumwidget.h    # Inline live-spectrum widget
│   └── grpc/
│       ├── xrf_client.h
│       └── xrf_client.cpp  # Qt-friendly gRPC client wrapper
└── tests/
    ├── CMakeLists.txt
    ├── test_spectrum_widget.cpp
    └── test_xrf_client_params.cpp
```

---

## gRPC service overview

The service contract is defined in [`proto/xrf_service.proto`](proto/xrf_service.proto).

| RPC | Type | Description |
|-----|------|-------------|
| `GetStatus` | unary | Query instrument status |
| `GetConfig` | unary | Retrieve instrument configuration |
| `SetConfig` | unary | Update default measurement parameters |
| `StartMeasurement` | unary | Begin a new measurement |
| `StopMeasurement` | unary | Abort a running measurement |
| `GetResults` | unary | Fetch results for a measurement |
| `StreamSpectrum` | server-streaming | Receive live spectrum updates |

The Python back-end should implement `XrfService` and listen on `localhost:50051`
by default (configurable via `--host` / `--port` flags or the UI connection bar).

---

## Contributing

1. Fork the repository and create a feature branch.
2. Follow the existing C++17 / Qt coding style.
3. Ensure all CI checks pass before opening a pull request.

---

## License

See [LICENSE](LICENSE).
