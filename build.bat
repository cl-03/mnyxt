@echo off
REM build.bat - Build script for mnyxt on Windows
REM SPDX-FileCopyrightText: Atlas Engineer LLC
REM SPDX-License-Identifier: BSD-3-Clause

echo ========================================
echo mnyxt Browser Build Script
echo ========================================
echo.

REM Check if SBCL is available
where sbcl >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] SBCL not found in PATH
    echo Please install SBCL from https://www.sbcl.org/platforms.html
    echo and add it to your PATH
    pause
    exit /b 1
)

echo [INFO] SBCL found:
where sbcl
echo.

REM Create build directory
if not exist "build" mkdir build
echo [INFO] Build directory ready

REM Run the build
echo [INFO] Starting compilation...
echo.

sbcl --load build.lisp --quit

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] Build failed
    pause
    exit /b 1
)

echo.
echo ========================================
echo Build completed successfully!
echo ========================================
echo.
echo Executable: build\mnyxt.exe
echo.
echo To run mnyxt:
echo   build\mnyxt.exe
echo.
echo Or with arguments:
echo   build\mnyxt.exe --help
echo   build\mnyxt.exe https://example.com
echo.

pause
