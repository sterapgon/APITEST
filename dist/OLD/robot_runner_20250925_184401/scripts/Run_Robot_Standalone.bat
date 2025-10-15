@echo off
setlocal enableextensions

set "SCRIPT_DIR=%~dp0"
for %%I in ("%SCRIPT_DIR%..") do set "ROOT=%%~fI"
cd /d "%ROOT%"

if "%~1"=="" goto usage
if "%~2"=="" goto usage

set "ENV_NAME=%~1"
set "SUITE_PATH=%~2"

if not exist ".venv\Scripts\python.exe" (
  echo Virtual environment not found. Running bootstrap...
  set "PREV_BAT_SKIP=%BAT_SKIP_PAUSE%"
  set "BAT_SKIP_PAUSE=1"
  call "%SCRIPT_DIR%Run_Bootstrap.bat"
  set "BOOTSTRAP_EXIT=%ERRORLEVEL%"
  if defined PREV_BAT_SKIP (
    set "BAT_SKIP_PAUSE=%PREV_BAT_SKIP%"
  ) else (
    set "BAT_SKIP_PAUSE="
  )
  set "PREV_BAT_SKIP="
  if %BOOTSTRAP_EXIT% neq 0 (
    echo Bootstrap failed. Aborting.
    set "EXITCODE=%BOOTSTRAP_EXIT%"
    goto finish
  )
)

set "ROBOT_CMD=robot"
if exist "robot.cmd" set "ROBOT_CMD=robot.cmd"

%ROBOT_CMD% -v ENV_NAME:%ENV_NAME% "%SUITE_PATH%"
set "EXITCODE=%ERRORLEVEL%"
goto finish

:usage
echo Usage: %~nx0 ^<uat^|prod^> ^<suite_path_or_directory^>
echo.
echo Example: %~nx0 uat suites/transfer/jobTransferDataInternetOn1700.robot
set "EXITCODE=1"
set "SKIP_STATUS=1"

:finish
if not defined EXITCODE set "EXITCODE=0"

echo.
if not defined SKIP_STATUS (
  if %EXITCODE% EQU 0 (
    echo Robot execution finished successfully.
  ) else (
    echo Robot execution failed with exit code %EXITCODE%.
  )
)

if /I "%BAT_SKIP_PAUSE%" NEQ "1" (
  echo ========================================
  echo   Press any key to close this window...
  echo ========================================
  pause >nul
)

endlocal & exit /b %EXITCODE%


