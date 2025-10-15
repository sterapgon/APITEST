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
robot -v ENV_NAME:prod "suites/after_process/JobUpdateDataAfterProcessOn0300_SBT.robot"

set "EXITCODE=%ERRORLEVEL%"
set "DATESTAMP=%DATE:~10,4%%DATE:~4,2%%DATE:~7,2%"

if %EXITCODE% EQU 0 (
  echo Robot execution finished successfully.
  echo [INFO] Sync log_data to Google Drive...
  set "RCLONE_LOG=%TEMP%\rclone_robot.log"
  set "UPLOAD_LOG=%~dp0..\log_data\rclone_upload_history.log"
  "%~dp0..\tools\rclone\rclone.exe" --config "%APPDATA%\rclone\rclone.conf" ^
    --drive-root-folder-id "1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6" ^
    copy "log_data\all" "rclone_gdrice:" ^
    --create-empty-src-dirs --fast-list --log-level=INFO --log-file="%RCLONE_LOG%"
  set "RCLONE_EXIT=%ERRORLEVEL%"
  echo [%DATE% %TIME%] %~nx0 - rclone exit %RCLONE_EXIT%>> "%UPLOAD_LOG%"
  if exist "%RCLONE_LOG%" (
    echo ----- rclone output (%DATE% %TIME%) ----->> "%UPLOAD_LOG%"
    type "%RCLONE_LOG%" >> "%UPLOAD_LOG%"
    echo ------------------------------------------>> "%UPLOAD_LOG%"
  )
  if %RCLONE_EXIT% EQU 0 (
    echo [OK] Logs synced successfully.
  ) else (
    echo [ERROR] rclone copy failed with exit code %RCLONE_EXIT%.
  )
  echo.>> "%UPLOAD_LOG%"
  set "EXITCODE=%RCLONE_EXIT%"
) else (
  echo Robot execution failed with exit code %EXITCODE%.
  echo [INFO] Skipping log upload because run failed.
)

echo ========================================
echo   Press any key to close this window...
echo ========================================
pause >nul

endlocal & exit /b %EXITCODE%
