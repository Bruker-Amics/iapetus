#!/bin/bash
# build_installer.sh -- Build iapetus release and create Inno Setup installer.
# Run from the iapetus root directory.
#
# Prerequisites:
#   - Qt 6.10.2 MinGW installed at C:/Qt/6.10.2/mingw_64
#   - MinGW toolchain at C:/Qt/Tools/mingw1310_64
#   - Inno Setup 6 installed (iscc on PATH or at default location)
#
# Usage:
#   ./installer/build_installer.sh          # Full build + installer
#   ./installer/build_installer.sh --skip-build   # Installer only (reuse existing build)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/build-release"

QT_DIR="C:/Qt/6.10.2/mingw_64"
MINGW_DIR="C:/Qt/Tools/mingw1310_64"

# Find Inno Setup compiler
ISCC=""
for candidate in \
    "$(which iscc 2>/dev/null || true)" \
    "$LOCALAPPDATA/Programs/Inno Setup 6/ISCC.exe" \
    "C:/Program Files (x86)/Inno Setup 6/ISCC.exe" \
    "C:/Program Files/Inno Setup 6/ISCC.exe"; do
    if [ -n "$candidate" ] && [ -f "$candidate" ]; then
        ISCC="$candidate"
        break
    fi
done

if [ -z "$ISCC" ]; then
    echo "ERROR: Inno Setup 6 not found."
    echo "Download from: https://jrsoftware.org/isdl.php"
    echo "Install to the default location or add iscc to PATH."
    exit 1
fi

echo "=== iapetus Installer Build ==="
echo "  Qt:         $QT_DIR"
echo "  MinGW:      $MINGW_DIR"
echo "  Build dir:  $BUILD_DIR"
echo "  Inno Setup: $ISCC"
echo ""

# Export PATH for MinGW and Qt tools
export PATH="$QT_DIR/bin:$MINGW_DIR/bin:$PATH"

# Step 1: CMake configure + build (unless --skip-build)
if [ "${1:-}" != "--skip-build" ]; then
    echo "--- Step 1: Configure ---"
    mkdir -p "$BUILD_DIR"
    cmake -S "$PROJECT_DIR" -B "$BUILD_DIR" \
        -G "MinGW Makefiles" \
        -DCMAKE_PREFIX_PATH="$QT_DIR" \
        -DCMAKE_BUILD_TYPE=Release

    echo ""
    echo "--- Step 2: Build ---"
    cmake --build "$BUILD_DIR" --parallel

    echo ""
    echo "--- Step 3: windeployqt ---"
    # windeployqt is run automatically by the CMake post-build step,
    # but run it again explicitly to be sure we have everything
    windeployqt.exe \
        --release \
        --qmldir "$PROJECT_DIR/qml" \
        --no-translations \
        "$BUILD_DIR/iapetus.exe"
else
    echo "--- Skipping build (--skip-build) ---"
    if [ ! -f "$BUILD_DIR/iapetus.exe" ]; then
        echo "ERROR: $BUILD_DIR/iapetus.exe not found. Run without --skip-build first."
        exit 1
    fi
fi

echo ""
echo "--- Step 4: Inno Setup ---"
mkdir -p "$SCRIPT_DIR/output"

"$ISCC" \
    "/DBuildDir=$BUILD_DIR" \
    "$SCRIPT_DIR/iapetus.iss"

echo ""
echo "=== Done ==="
echo "Installer: $SCRIPT_DIR/output/iapetus-1.0.0-setup.exe"
