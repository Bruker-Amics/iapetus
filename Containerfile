# Containerfile -- Multi-stage build for iapetus
# Stage 1: Build with Qt SDK
# Stage 2: Runtime with minimal Qt dependencies

# --- Build stage ---
FROM ubuntu:24.04 AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential cmake git \
    qt6-base-dev qt6-declarative-dev qt6-charts-dev \
    qt6-websockets-dev libqt6network6 \
    libgl-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build
COPY . .

RUN mkdir -p build && cd build \
    && cmake .. -DCMAKE_BUILD_TYPE=Release \
    && cmake --build . --parallel

# TODO: Install to /opt/iapetus using cmake --install or manual copy
# RUN cmake --install build --prefix /opt/iapetus

# --- Runtime stage ---
FROM ubuntu:24.04 AS runtime

# Qt runtime dependencies (no dev packages, no Python)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 libglib2.0-0 libxkbcommon0 libdbus-1-3 \
    libegl1 libfontconfig1 libx11-xcb1 libxcb-cursor0 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /opt/iapetus /opt/iapetus

ENTRYPOINT ["/opt/iapetus/bin/iapetus"]
CMD ["--config", "/etc/iapetus/config.json"]
