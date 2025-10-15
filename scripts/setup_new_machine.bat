@echo off
REM ---------------------------------------------------------------------------
REM  One-time setup script for API WITH ROBOT project on a fresh Windows host.
REM  - Creates/updates Python virtual environment
REM  - Installs Python dependencies
REM  - Confirms rclone + Telegram settings
REM  - Leaves final reminders for manual steps (OAuth, Google/Telegram tokens)
REM ---------------------------------------------------------------------------

setlocal ENABLEDELAYEDEXPANSION
cd /d "%~dp0.."

echo ========================================
echo   API WITH ROBOT - Environment Setup
echo ========================================

REM ---------------------------------------------------------------------------
REM 1. Check Python
REM ---------------------------------------------------------------------------
echo [STEP] Checking Python...
python --version >nul 2>&1
if errorlevel 1 (
  echo [ERROR] Python is not on PATH. Install Python 3.10+ and re-run this script.
  goto :END_WITH_ERROR
)
for /f "tokens=2 delims= " %%A in ('python --version') do set PY_VERSION=%%A
for /f "tokens=1-3 delims=." %%A in ("%PY_VERSION%") do (
  set "PY_MAJOR=%%A"
  set "PY_MINOR=%%B"
  set "PY_PATCH=%%C"
)
echo [OK]  Python %PY_VERSION%

REM ---------------------------------------------------------------------------
REM 2. Create / refresh virtual environment
REM ---------------------------------------------------------------------------
set "RECREATE_VENV=0"
if exist ".venv" (
  if exist ".venv\pyvenv.cfg" (
    for /f "tokens=2 delims== " %%A in ('findstr /b /c:"version =" ".venv\pyvenv.cfg"') do set "VENV_VERSION_RAW=%%A"
    set "VENV_VERSION=!VENV_VERSION_RAW: =!"
    for /f "tokens=1-3 delims=." %%A in ("!VENV_VERSION!") do (
      set "VENV_MAJOR=%%A"
      set "VENV_MINOR=%%B"
    )
    if not "!VENV_MAJOR!.!VENV_MINOR!"=="!PY_MAJOR!.!PY_MINOR!" (
      echo [INFO] Existing virtual environment targets Python !VENV_MAJOR!.!VENV_MINOR!.
      set "RECREATE_VENV=1"
    ) else (
      echo [INFO] Virtual environment already exists. Skipping creation.
    )
  ) else (
    echo [WARN] Existing .venv is missing pyvenv.cfg. Recreating it.
    set "RECREATE_VENV=1"
  )
) else (
  set "RECREATE_VENV=1"
)

if "%RECREATE_VENV%"=="1" (
  if exist ".venv" (
    echo [STEP] Removing stale virtual environment...
    rd /s /q ".venv"
    if errorlevel 1 (
      echo [ERROR] Failed to remove old virtual environment.
      goto :END_WITH_ERROR
    )
  )
  echo [STEP] Creating virtual environment...
  python -m venv .venv
  if errorlevel 1 (
    echo [ERROR] Failed to create virtual environment.
    goto :END_WITH_ERROR
  )
)

echo [STEP] Activating virtual environment...
call ".venv\Scripts\activate.bat"
if errorlevel 1 (
  echo [ERROR] Failed to activate virtual environment.
  goto :END_WITH_ERROR
)

REM ---------------------------------------------------------------------------
REM 3. Install Python dependencies
REM ---------------------------------------------------------------------------
echo [STEP] Upgrading pip...
python -m pip install --upgrade pip >nul

echo [STEP] Installing project requirements...
python -m pip install -r requirements.txt
if errorlevel 1 (
  echo [ERROR] pip install failed.
  goto :DEACTIVATE_AND_FAIL
)

REM ---------------------------------------------------------------------------
REM 4. Verify presence of Telegram notification configuration
REM ---------------------------------------------------------------------------
echo [STEP] Checking Telegram configuration file...
if exist "scripts\line_oa.env" (
  echo [OK]  Found scripts\line_oa.env
) else (
  echo [WARN] scripts\line_oa.env not found.
  echo        Create this file with:
  echo        TELEGRAM_BOT_TOKEN=...
  echo        TELEGRAM_CHAT_ID=...
)

REM ---------------------------------------------------------------------------
REM 5. Validate rclone binary and remote
REM ---------------------------------------------------------------------------
set "RCLONE_EXE=%CD%\tools\rclone\rclone.exe"
if exist "%RCLONE_EXE%" (
  echo [STEP] rclone binary located at %RCLONE_EXE%
) else (
  echo [ERROR] rclone executable not found in tools\rclone. Copy it before proceeding.
  goto :DEACTIVATE_AND_FAIL
)

echo [STEP] Checking rclone remote "rclone_gdrice"...
"%RCLONE_EXE%" --config "%APPDATA%\rclone\rclone.conf" listremotes > "%TEMP%\rclone_remotes.txt" 2>nul
findstr /I "^rclone_gdrice" "%TEMP%\rclone_remotes.txt" >nul
if errorlevel 1 (
  echo [WARN] rclone remote "rclone_gdrice" not found.
  echo        Run: "%RCLONE_EXE%" --config "%APPDATA%\rclone\rclone.conf" config
  echo        and create/reconnect remote "rclone_gdrice" pointing to Google Drive ID 1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6
) else (
  echo [OK]  rclone remote "rclone_gdrice" detected.
)
del "%TEMP%\rclone_remotes.txt" >nul 2>&1

REM ---------------------------------------------------------------------------
REM 6. Final reminders
REM ---------------------------------------------------------------------------
echo.
echo ========================================
echo Setup completed successfully.
echo ========================================
echo  Next steps:
echo    1) Ensure scripts\line_oa.env has valid TELEGRAM_BOT_TOKEN / TELEGRAM_CHAT_ID.
echo    2) If rclone remote was missing, configure it before running any .bat.
echo    3) You can now run scripts\*.bat (they upload logs to Google Drive automatically).
echo ========================================

call deactivate >nul 2>&1
goto :EOF

:DEACTIVATE_AND_FAIL
call deactivate >nul 2>&1

:END_WITH_ERROR
echo ----------------------------------------
echo Setup encountered errors. Review messages above.
echo ----------------------------------------
exit /b 1

