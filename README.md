# iapetus

Panthalassa Operator GUI. Open source (GPL v3). Native Qt 6 / QML + C++ touchscreen application for the X-MET8000 XRF industrial platform.

## Building

```bash
# Using Qt 6.10.2 MinGW (Windows)
export PATH="/c/Qt/6.10.2/mingw_64/bin:/c/Qt/Tools/mingw1310_64/bin:$PATH"
mkdir build && cd build
cmake .. -G "MinGW Makefiles" -DCMAKE_PREFIX_PATH="C:/Qt/6.10.2/mingw_64"
cmake --build . --parallel
```

## Running

```bash
# Demo mode (no backend required)
./iapetus --demo

# Kiosk mode
./iapetus --kiosk

# With custom config
./iapetus --config /path/to/config.json
```

## License

GNU General Public License v3. See [LICENSE](LICENSE).
