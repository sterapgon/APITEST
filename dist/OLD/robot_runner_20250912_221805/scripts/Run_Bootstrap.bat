@echo off
setlocal
REM Run bootstrap.ps1 from the package root
for %%I in ("%~dp0..") do set "ROOT=%%~fI"
cd /d "%ROOT%"

powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 %*
set "EXITCODE=%ERRORLEVEL%"

echo.
if %EXITCODE% EQU 0 (
  echo Bootstrap finished successfully.
) else (
  echo Bootstrap failed. If blocked, try: Unblock-File .\bootstrap.ps1
  echo Or run this in PowerShell: Set-ExecutionPolicy -Scope Process Bypass
)

if /I "%BAT_SKIP_PAUSE%" NEQ "1" (
  echo ========================================
  echo   Press any key to close this window...
  echo ========================================
  pause >nul
)

endlocal & exit /b %EXITCODE%


