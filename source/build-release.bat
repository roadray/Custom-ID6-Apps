@echo off
setlocal EnableExtensions
title Custom ID6 Apps - Windows Release Build
cd /d "%~dp0"
if errorlevel 1 (
    echo [ERROR] Cannot enter source folder.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   Custom ID6 Apps - Windows Release Builder
echo ============================================================
echo.

if not exist "tools\build_release.py" (
    echo [ERROR] tools\build_release.py not found.
    echo         Run this BAT from the source folder.
    pause
    exit /b 1
)
REM Default to desktop-only so users do not need QNX SDK for the Windows EXE.
set "DESKTOP_ONLY=1"
if /i "%~1"=="--full-release" set "DESKTOP_ONLY=0"

if not exist "tools\stage_payload.py" (
    echo [ERROR] tools\stage_payload.py not found.
    pause
    exit /b 1
)

where winget >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Windows Package Manager winget is unavailable.
    echo         Update "App Installer" from Microsoft Store and retry.
    pause
    exit /b 1
)

REM Find any usable Python 3.9 or newer. Python 3.12 is not mandatory.
call :find_python
if not defined PYTHON_EXE (
    echo [INFO] No usable Python was detected. Installing Python 3.12...
    winget install --id Python.Python.3.12 --exact --scope user --silent --accept-package-agreements --accept-source-agreements
    call :refresh_path
    call :find_python
)
if not defined PYTHON_EXE (
    echo [ERROR] Python installation was reported, but python.exe could not be found.
    echo         Check Windows Settings - Apps - Installed apps for Python.
    echo         If Python is installed, open a new terminal and verify:
    echo             py -3 --version
    echo             python --version
    echo         Then retry this BAT file.
    pause
    exit /b 1
)
echo [OK] Python found: "%PYTHON_EXE%"
"%PYTHON_EXE%" --version
if errorlevel 1 goto :python_error

REM Find Go; install it only when no working go.exe is found.
call :find_go
if not defined GO_EXE (
    echo [INFO] Go was not detected. Installing with the official Go installer...
    if not exist "tools\install_go.ps1" (
        echo [ERROR] tools\install_go.ps1 not found.
        pause
        exit /b 1
    )
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "tools\install_go.ps1"
    if errorlevel 1 (
        echo.
        echo [ERROR] Automatic Go installation failed.
        echo         If Windows requests permission, approve it or run this BAT as Administrator.
        echo         You can also install Go manually from https://go.dev/dl/
        pause
        exit /b 1
    )
    call :refresh_path
    call :find_go
)
if not defined GO_EXE (
    echo [ERROR] Go installation completed or was skipped, but go.exe was not found.
    echo         Install Go from https://go.dev/dl/ and reopen this BAT file.
    pause
    exit /b 1
)
echo [OK] Go found: "%GO_EXE%"
"%GO_EXE%" version
if errorlevel 1 goto :go_error

if "%DESKTOP_ONLY%"=="1" goto :desktop_only_build

echo.
echo [INFO] Validating already-built QNX/ARM payloads...
"%PYTHON_EXE%" "tools\stage_payload.py" --check
if errorlevel 1 (
    echo.
    echo [ERROR] QNX payload validation failed.
    echo This release script packages existing QNX ARM files; it does not build
    echo the BMW native apps. Follow docs\BUILD.md to build and stage them first.
    pause
    exit /b 1
)

echo.
echo [INFO] Building Windows installer and release ZIP...
for %%I in ("%GO_EXE%") do set "GO_BIN=%%~dpI"
set "PATH=%GO_BIN%;%PATH%;%ProgramFiles%\Go\bin;%LocalAppData%\Programs\Go\bin"
"%PYTHON_EXE%" "tools\build_release.py"
if errorlevel 1 (
    echo.
    echo [ERROR] Release build failed. Read the error shown above.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   BUILD COMPLETED
echo ============================================================
echo Output: %CD%\dist
if exist "dist\ID6 App Installer.exe" echo   - ID6 App Installer.exe
if exist "dist\ID6-App-Installer-Windows-x64.zip" echo   - ID6-App-Installer-Windows-x64.zip
if exist "dist\SHA256SUMS.json" echo   - SHA256SUMS.json
echo.
pause
exit /b 0

:find_python
set "PYTHON_EXE="
REM First use the Python launcher, accepting any installed Python 3.
where py >nul 2>nul
if not errorlevel 1 (
    for /f "delims=" %%P in ('py -3 -c "import sys; print(sys.executable)" 2^>nul') do set "PYTHON_EXE=%%P"
)
if defined PYTHON_EXE exit /b 0

REM Then try python/python3 from PATH and validate the interpreter itself.
for %%N in (python.exe python3.exe) do (
    for /f "delims=" %%P in ('where %%N 2^>nul') do (
        if not defined PYTHON_EXE (
            "%%P" -c "import sys; raise SystemExit(0 if sys.version_info >= (3,9) else 1)" >nul 2>nul
            if not errorlevel 1 set "PYTHON_EXE=%%P"
        )
    )
)
if defined PYTHON_EXE exit /b 0

REM Check standard per-user and machine installation locations.
for %%P in (
    "%LocalAppData%\Programs\Python\Python314\python.exe"
    "%LocalAppData%\Programs\Python\Python313\python.exe"
    "%LocalAppData%\Programs\Python\Python312\python.exe"
    "%LocalAppData%\Programs\Python\Python311\python.exe"
    "%LocalAppData%\Programs\Python\Python310\python.exe"
    "%LocalAppData%\Programs\Python\Python39\python.exe"
    "%ProgramFiles%\Python314\python.exe"
    "%ProgramFiles%\Python313\python.exe"
    "%ProgramFiles%\Python312\python.exe"
    "%ProgramFiles%\Python311\python.exe"
    "%ProgramFiles%\Python310\python.exe"
    "%ProgramFiles%\Python39\python.exe"
) do (
    if not defined PYTHON_EXE if exist "%%~P" (
        "%%~P" -c "import sys; raise SystemExit(0 if sys.version_info >= (3,9) else 1)" >nul 2>nul
        if not errorlevel 1 set "PYTHON_EXE=%%~P"
    )
)
if defined PYTHON_EXE exit /b 0

REM Last resort: query PythonCore registry install paths (including 32-bit installs).
for /f "delims=" %%P in ('powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$roots=@('HKCU:\Software\Python\PythonCore','HKLM:\Software\Python\PythonCore','HKLM:\Software\WOW6432Node\Python\PythonCore'); foreach($r in $roots){if(Test-Path $r){Get-ChildItem $r -ErrorAction SilentlyContinue | ForEach-Object {$p=Join-Path $_.PSPath 'InstallPath'; if(Test-Path $p){$v=(Get-ItemProperty $p -ErrorAction SilentlyContinue).'(default)'; if($v){$e=Join-Path $v 'python.exe'; if(Test-Path $e){& $e -c 'import sys; raise SystemExit(0 if sys.version_info >= (3,9) else 1)' 2>$null; if($LASTEXITCODE -eq 0){$e; exit}}}}}}}" 2^>nul') do if not defined PYTHON_EXE set "PYTHON_EXE=%%P"
exit /b 0

:find_go
set "GO_EXE="
for /f "delims=" %%P in ('where go.exe 2^>nul') do (
    if not defined GO_EXE (
        "%%P" version >nul 2>nul
        if not errorlevel 1 set "GO_EXE=%%P"
    )
)
if defined GO_EXE exit /b 0
for %%P in ("%ProgramFiles%\Go\bin\go.exe" "%LocalAppData%\Programs\Go\bin\go.exe" "C:\Go\bin\go.exe") do (
    if not defined GO_EXE if exist "%%~P" (
        "%%~P" version >nul 2>nul
        if not errorlevel 1 set "GO_EXE=%%~P"
    )
)
exit /b 0

:refresh_path
set "PATH=%PATH%;%LocalAppData%\Programs\Python\Python314;%LocalAppData%\Programs\Python\Python313;%LocalAppData%\Programs\Python\Python312;%LocalAppData%\Programs\Python\Python311;%ProgramFiles%\Python312;%ProgramFiles%\Go\bin;%LocalAppData%\Programs\Go\bin;C:\Go\bin"
exit /b 0

:python_error
echo [ERROR] Python could not be started.
pause
exit /b 1

:go_error
echo [ERROR] Go could not be started.
pause
exit /b 1
:desktop_only_build
echo.
echo [INFO] Building desktop UI/connection EXE without QNX SDK or ARM payload validation...
for %%I in ("%GO_EXE%") do set "GO_BIN=%%~dpI"
set "PATH=%GO_BIN%;%PATH%;%ProgramFiles%\Go\bin;%LocalAppData%\Programs\Go\bin"
"%PYTHON_EXE%" "tools\build_release.py" --desktop-only
if errorlevel 1 (
    echo.
    echo [ERROR] Desktop-only build failed.
    pause
    exit /b 1
)
echo.
echo [OK] Desktop-only EXE build completed.
echo Output: %CD%\dist\ID6 App Installer.exe
echo NOTE: This build is not a complete BMW app deployment package.
echo It does not include verified QNX/ARM app payloads.
pause
exit /b 0
