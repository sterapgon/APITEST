@echo off
setlocal
cd /d "%~dp0.."
robot -v ENV_NAME:prod "suites/after_process/JobUpdateDataAfterProcessOn0300_VAT.robot"

set "EXITCODE=%ERRORLEVEL%"

echo.
if %EXITCODE% EQU 0 (
  echo Robot execution finished successfully.
) else (
  echo Robot execution failed with exit code %EXITCODE%.
)

echo ========================================
echo   Press any key to close this window...
echo ========================================
pause >nul

endlocal & exit /b %EXITCODE%

