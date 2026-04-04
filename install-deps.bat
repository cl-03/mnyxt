@echo off
REM install-deps.bat - Install Quicklisp and dependencies for mnyxt
REM SPDX-FileCopyrightText: Atlas Engineer LLC
REM SPDX-License-Identifier: BSD-3-Clause

echo ========================================
echo mnyxt - Install Dependencies
echo ========================================
echo.

REM Check if SBCL is available
where sbcl >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] SBCL not found in PATH
    echo Please install SBCL from https://www.sbcl.org/platforms.html
    pause
    exit /b 1
)

echo [INFO] SBCL found

REM Check if Quicklisp is installed
if exist "%USERPROFILE%\quicklisp\setup.lisp" (
    echo [INFO] Quicklisp already installed
) else (
    echo [INFO] Quicklisp not found, downloading...

    REM Create quicklisp directory
    if not exist "%USERPROFILE%\quicklisp" mkdir "%USERPROFILE%\quicklisp"

    REM Download quicklisp.lisp
    echo [INFO] Downloading quicklisp.lisp...
    powershell -Command "Invoke-WebRequest -Uri 'https://beta.quicklisp.org/quicklisp.lisp' -OutFile '%TEMP%\quicklisp.lisp'"

    if %ERRORLEVEL% NEQ 0 (
        echo [ERROR] Failed to download quicklisp.lisp
        echo Please download manually from https://beta.quicklisp.org/quicklisp.lisp
        pause
        exit /b 1
    )

    echo [INFO] Installing Quicklisp...

    REM Install Quicklisp
    sbcl --non-interactive --load "%TEMP%\quicklisp.lisp" ^
         --eval "(quicklisp-quickstart:install :path \"%USERPROFILE%\\quicklisp\")" ^
         --eval "(ql:add-to-init-file)" ^
         --quit

    if %ERRORLEVEL% NEQ 0 (
        echo [ERROR] Failed to install Quicklisp
        pause
        exit /b 1
    )

    echo [INFO] Quicklisp installed successfully
)

echo.
echo [INFO] Installing system dependencies...
echo.

REM Install dependencies
sbcl --non-interactive ^
     --load "%USERPROFILE%\quicklisp\setup.lisp" ^
     --eval "(ql:quickload '(alexandria serapeum closer-mop bordeaux-threads calispel quri str log local-time hooks lparallel trivial-types fset containers uiop asdf) :prompt nil)" ^
     --quit

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] Failed to install dependencies
    echo Please check your network connection and try again
    pause
    exit /b 1
)

echo.
echo ========================================
echo Dependencies installed successfully!
echo ========================================
echo.
echo You can now build mnyxt by running:
echo   build.bat
echo.

pause
