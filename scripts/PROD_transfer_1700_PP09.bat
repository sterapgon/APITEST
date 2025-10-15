@echo off
setlocal
cd /d "%~dp0.."
call "%~dp0line_oa_env_loader.bat"
if not defined TELEGRAM_BOT_TOKEN (
  echo [WARN] TELEGRAM_BOT_TOKEN not set. Telegram notifications will be skipped.
)
if not defined TELEGRAM_CHAT_ID (
  echo [WARN] TELEGRAM_CHAT_ID not set. Telegram notifications will be skipped.
)
robot -v ENV_NAME:prod "suites/transfer/jobTransferDataInternetOn1700(PP09).robot"

set "EXITCODE=%ERRORLEVEL%"
set "DATESTAMP=%DATE:~10,4%%DATE:~4,2%%DATE:~7,2%"

echo.
if %EXITCODE% EQU 0 (
  echo Robot execution finished successfully.
  echo [INFO] Sync log_data to Google Drive...
  "%~dp0..\tools\rclone\rclone.exe" --config "%APPDATA%\rclone\rclone.conf" ^
    --drive-root-folder-id "1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6" ^
    copy "log_data\all" "rclone_gdrice:" ^
    --create-empty-src-dirs --fast-list --log-level=INFO --log-file="%TEMP%\rclone_robot.log"
) else (
  echo Robot execution failed with exit code %EXITCODE%.
  echo [INFO] Skipping log upload because run failed.
)

echo ========================================
echo   Press any key to close this window...
echo ========================================
pause >nul

endlocal & exit /b %EXITCODE%





