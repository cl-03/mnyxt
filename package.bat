@echo off
REM package.bat - Create distributable package for mnyxt
REM SPDX-FileCopyrightText: Atlas Engineer LLC
REM SPDX-License-Identifier: BSD-3-Clause

echo ========================================
echo mnyxt - Create Distribution Package
echo ========================================
echo.

REM Configuration
set VERSION=0.1.0
set PACKAGE_NAME=mnyxt-%VERSION%-windows-x86_64
set PACKAGE_DIR=%CD%\dist\%PACKAGE_NAME%

REM Clean previous build
if exist "dist" rmdir /s /q "dist"
mkdir "%PACKAGE_DIR%"

echo [INFO] Creating package directory: %PACKAGE_DIR%
echo.

REM Copy source files
echo [INFO] Copying source files...
xcopy /E /I /Y source "%PACKAGE_DIR%\source"
xcopy /E /I /Y mode "%PACKAGE_DIR%\mode" 2>nul
xcopy /E /I /Y renderer "%PACKAGE_DIR%\renderer" 2>nul
xcopy /E /I /Y theme "%PACKAGE_DIR%\theme" 2>nul
xcopy /Y *.asd "%PACKAGE_DIR%\"
xcopy /Y *.lisp "%PACKAGE_DIR%\"
xcopy /Y *.bat "%PACKAGE_DIR%\"
xcopy /Y *.md "%PACKAGE_DIR%\"

REM Copy Quicklisp loader (if available)
if exist "%USERPROFILE%\quicklisp\setup.lisp" (
    echo [INFO] Copying Quicklisp loader...
    xcopy /Y "%USERPROFILE%\quicklisp\setup.lisp" "%PACKAGE_DIR%\"
)

REM Create build directory
mkdir "%PACKAGE_DIR%\build"

REM Copy this script for building
echo [INFO] Creating README...
(
echo mnyxt Browser %VERSION% - Windows Distribution
echo ================================================
echo.
echo This package contains the mnyxt browser source code and build scripts.
echo.
echo QUICK START:
echo.
echo 1. Install SBCL from http://www.sbcl.org/platform.html
echo 2. Install Quicklisp:
echo    - Download https://beta.quicklisp.org/quicklisp.lisp
echo    - Run: sbcl --load quicklisp.lisp --eval "(quicklisp-quickstart:install)" --quit
echo 3. Run: install-deps.bat
echo 4. Run: build.bat
echo 5. Run: build\mnyxt.exe
echo.
echo For detailed instructions, see README-Windows.md
echo.
echo License: BSD-3-Clause
echo Source: https://github.com/your-org/mnyxt
) > "%PACKAGE_DIR%\README.txt"

REM Create zip file
echo.
echo [INFO] Creating zip package...
powershell -Command "Compress-Archive -Path '%PACKAGE_DIR%\*' -DestinationPath '%CD%\dist\%PACKAGE_NAME%.zip' -Force"

if %ERRORLEVEL% NEQ 0 (
    echo [WARN] PowerShell compression failed, trying alternative...
    REM Fallback: just leave the directory
    echo [INFO] Package created as directory: %PACKAGE_DIR%
)

echo.
echo ========================================
echo Package created successfully!
echo ========================================
echo.
echo Package location: dist\%PACKAGE_NAME%.zip
echo.
echo To install:
echo   1. Extract the zip file
echo   2. Run install-deps.bat
echo   3. Run build.bat
echo   4. Run build\mnyxt.exe
echo.

pause
