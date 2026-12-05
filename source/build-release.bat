@echo off
setlocal EnableExtensions
title Custom ID6 Apps - Windows Release Build

REM Run this file from the source folder, next to build-release.sh.
cd /d "%~dp0"
if errorlevel 1 (
    echo [ERROR] Cannot enter the source directory.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   Custom ID6 Apps - Windows Release Builder
echo ============================================================
echo.

REM The release builder packages already-built QNX payloads.
REM It does NOT compile QNX binaries or create missing BMW framework files.
if not exist "tools\build_release.py" (
    echo [ERROR] tools\build_release.py was not found.
    echo         Place this BAT file in the source folder.
    pause
    exit /b 1
)
if not exist "tools\stage_payload.py" (
    echo [ERROR] tools\stage_payload.py was not found.
    pause
    exit /b 1
)

REM Check Windows Package Manager. It is normally included with Windows 10/11.
where winget >nul 2>nul
if errorlevel 1 (
    echo [ERROR] winget is not installed or not available in PATH.
    echo         Install or update "App Installer" from Microsoft Store,
    echo         then run this BAT file again.
    pause
    exit /b 1
)

REM -------------------- Python --------------------
call :find_python
if not defined PYTHON_EXE (
    echo [INFO] Python 3.12 is missing. Installing it with winget...
    winget install --id Python.Python.3.12 --exact --silent --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo [ERROR] Python installation failed.
        echo         Install Python 3.12 from python.org and retry.
        pause
        exit /b 1
    )
    call :refresh_path
    call :find_python
)
if not defined PYTHON_EXE (
    echo [ERROR] Python was installed but could not be located.
    echo         Restart Windows or add Python 3.12 to PATH, then retry.
    pause
    exit /b 1
)
echo [OK] Python: "%PYTHON_EXE%"
"%PYTHON_EXE%" --version
if errorlevel 1 goto :python_error

REM -------------------- Go --------------------
call :find_go
if not defined GO_EXE (
    echo [INFO] Go is missing. Installing it with winget...
    winget install --id Go.Golang --exact --silent --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo [ERROR] Go installation failed.
        echo         Install Go from go.dev/dl and retry.
        pause
        exit /b 1
    )
    call :refresh_path
    call :find_go
)
if not defined GO_EXE (
    echo [ERROR] Go was installed but could not be located.
    echo         Restart Windows or add Go\bin to PATH, then retry.
    pause
    exit /b 1
)
echo [OK] Go: "%GO_EXE%"
"%GO_EXE%" version
if errorlevel 1 goto :go_error

REM The checked release script expects the staged ARM payload to exist.
REM Validate it first so missing private QNX artifacts are clearly reported.
echo.
echo [INFO] Checking staged vehicle payload...
"%PYTHON_EXE%" "tools\stage_payload.py" --check
if errorlevel 1 (
    echo.
    echo [ERROR] Payload validation failed.
    echo The release package cannot be built until all required QNX ARM payloads
    echo have been built and staged. See docs\BUILD.md, sections "ARM payload"
    echo and "Windows release".
    pause
    exit /b 1
)

REM Build the Windows EXE, ZIP package and SHA256SUMS.json.
echo.
echo [INFO] Starting release build...
"%PYTHON_EXE%" "tools\build_release.py"
if errorlevel 1 (
    echo.
    echo [ERROR] Release build failed. Review the error messages above.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   BUILD COMPLETED
echo ============================================================
echo Output folder: %CD%\dist
if exist "dist\ID6 App Installer.exe" echo   - ID6 App Installer.exe
if exist "dist\ID6-App-Installer-Windows-x64.zip" echo   - ID6-App-Installer-Windows-x64.zip
if exist "dist\SHA256SUMS.json" echo   - SHA256SUMS.json
echo.
pause
exit /b 0

:find_python
set "PYTHON_EXE="
where py >nul 2>nul
if not errorlevel 1 (
    for /f "delims=" %%P in ('py -3.12 -c "import sys; print(sys.executable)" 2^>nul') do set "PYTHON_EXE=%%P"
)
if defined PYTHON_EXE exit /b 0
where python >nul 2>nul
if not errorlevel 1 (
    for /f "delims=" %%P in ('python -c "import sys; print(sys.executable)" 2^>nul') do set "PYTHON_EXE=%%P"
    if defined PYTHON_EXE (
        "%PYTHON_EXE%" -c "import sys; raise SystemExit(0 if sys.version_info >= (3,9) else 1)" >nul 2>nul
        if errorlevel 1 set "PYTHON_EXE="
    )
)
if defined PYTHON_EXE exit /b 0
if exist "%LocalAppData%\Programs\Python\Python312\python.exe" set "PYTHON_EXE=%LocalAppData%\Programs\Python\Python312\python.exe"
if not defined PYTHON_EXE if exist "%ProgramFiles%\Python312\python.exe" set "PYTHON_EXE=%ProgramFiles%\Python312\python.exe"
exit /b 0

:find_go
set "GO_EXE="
where go >nul 2>nul
if not errorlevel 1 for /f "delims=" %%P in ('where go') do if not defined GO_EXE set "GO_EXE=%%P"
if defined GO_EXE exit /b 0
if exist "%ProgramFiles%\Go\bin\go.exe" set "GO_EXE=%ProgramFiles%\Go\bin\go.exe"
if not defined GO_EXE if exist "%LocalAppData%\Programs\Go\bin\go.exe" set "GO_EXE=%LocalAppData%\Programs\Go\bin\go.exe"
exit /b 0

:refresh_path
set "PATH=%PATH%;%LocalAppData%\Programs\Python\Python312;%ProgramFiles%\Python312;%ProgramFiles%\Go\bin;%LocalAppData%\Programs\Go\bin"
exit /b 0

:python_error
echo [ERROR] Python could not be started.
pause
exit /b 1

:go_error
echo [ERROR] Go could not be started.
pause
exit /b 1
