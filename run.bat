@echo off
REM run.bat - Run mnyxt directly from source
REM SPDX-FileCopyrightText: Atlas Engineer LLC
REM SPDX-License-Identifier: BSD-3-Clause

echo [MNYXT] Starting mnyxt from source...
echo.

REM Check if SBCL is available
where sbcl >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] SBCL not found in PATH
    echo Please install SBCL from https://www.sbcl.org/platforms.html
    pause
    exit /b 1
)

REM Run mnyxt with SBCL
sbcl --non-interactive ^
     --load "%USERPROFILE%\quicklisp\setup.lisp" ^
     --eval "(ql:quickload :mnyxt :prompt nil)" ^
     --eval "(mnyxt:main)" ^
     %*
