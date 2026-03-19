@echo off
setlocal enabledelayedexpansion

REM build_installer.bat -- Build iapetus release and create Inno Setup installer.
REM Run from the iapetus root directory, or the installer\ directory.
REM
REM Usage:
REM   installer\build_installer.bat              Full build + installer
REM   installer\build_installer.bat --skip-build Installer only (reuse existing build)

REM --- Resolve paths ---
set "SCRIPT_DIR=%~dp0"
set "PROJECT_DIR=%SCRIPT_DIR%.."
set "BUILD_DIR=%PROJECT_DIR%\build-release"

set "QT_DIR=C:\Qt\6.10.2\mingw_64"
set "MINGW_DIR=C:\Qt\Tools\mingw1310_64"

REM --- Find Inno Setup ---
set "ISCC="
if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" (
    set "ISCC=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
) else if exist "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" (
    set "ISCC=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
) else if exist "C:\Program Files\Inno Setup 6\ISCC.exe" (
    set "ISCC=C:\Program Files\Inno Setup 6\ISCC.exe"
) else (
    where iscc >nul 2>&1
    if !errorlevel! equ 0 (
        for /f "delims=" %%i in ('where iscc') do set "ISCC=%%i"
    )
)

if "%ISCC%"=="" (
    echo ERROR: Inno Setup 6 not found.
    echo Download from: https://jrsoftware.org/isdl.php
    echo Or install via: winget install JRSoftware.InnoSetup
    exit /b 1
)

echo === iapetus Installer Build ===
echo   Qt:         %QT_DIR%
echo   MinGW:      %MINGW_DIR%
echo   Build dir:  %BUILD_DIR%
echo   Inno Setup: %ISCC%
echo.

REM --- Add Qt and MinGW to PATH ---
set "PATH=%QT_DIR%\bin;%MINGW_DIR%\bin;%PATH%"

REM --- Step 1-3: Build (unless --skip-build) ---
if "%~1"=="--skip-build" (
    echo --- Skipping build [--skip-build] ---
    if not exist "%BUILD_DIR%\iapetus.exe" (
        echo ERROR: %BUILD_DIR%\iapetus.exe not found. Run without --skip-build first.
        exit /b 1
    )
    goto :installer
)

echo --- Step 1: Configure ---
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cmake -S "%PROJECT_DIR%" -B "%BUILD_DIR%" -G "MinGW Makefiles" -DCMAKE_PREFIX_PATH="%QT_DIR%" -DCMAKE_BUILD_TYPE=Release
if errorlevel 1 (
    echo ERROR: CMake configure failed.
    exit /b 1
)

echo.
echo --- Step 2: Build ---
cmake --build "%BUILD_DIR%" --parallel
if errorlevel 1 (
    echo ERROR: Build failed.
    exit /b 1
)

echo.
echo --- Step 3: windeployqt ---
windeployqt.exe --release --qmldir "%PROJECT_DIR%\qml" --no-translations "%BUILD_DIR%\iapetus.exe"
if errorlevel 1 (
    echo WARNING: windeployqt reported errors, but continuing...
)

:installer
echo.
echo --- Step 4: Inno Setup ---
if not exist "%SCRIPT_DIR%output" mkdir "%SCRIPT_DIR%output"

"%ISCC%" /DBuildDir="%BUILD_DIR%" "%SCRIPT_DIR%iapetus.iss"
if errorlevel 1 (
    echo ERROR: Inno Setup compile failed.
    exit /b 1
)

echo.
echo === Done ===
echo Installer: %SCRIPT_DIR%output\iapetus-1.0.0-setup.exe
