@echo off
setlocal

for %%I in ("%~dp0..") do set "ROOT=%%~fI"
cd /d "%ROOT%"

set "RCLONE=%ROOT%\tools\rclone\rclone.exe"
set "RCLONE_CFG=%APPDATA%\rclone\rclone.conf"
set "DRIVE_FOLDER_ID=1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6"
set "RCLONE_LOG=%TEMP%\rclone_robot.log"
set "UPLOAD_LOG=%ROOT%\log_data\rclone_upload_history.log"

if not exist "%RCLONE%" (
  echo [ERROR] rclone not found at %RCLONE%
  goto :END_WITH_ERROR
)

if not exist "%RCLONE_CFG%" (
  echo [ERROR] rclone config not found at %RCLONE_CFG%
  goto :END_WITH_ERROR
)

echo ========================================
echo   Uploading log_data\all to Google Drive
echo ========================================

"%RCLONE%" --config "%RCLONE_CFG%" ^
  --drive-root-folder-id "%DRIVE_FOLDER_ID%" ^
  copy "log_data\all" "rclone_gdrice:" ^
  --create-empty-src-dirs --fast-list --log-level=INFO --log-file="%RCLONE_LOG%"

set "EXITCODE=%ERRORLEVEL%"
echo [%DATE% %TIME%] upload_logs_to_drive.bat - rclone exit %EXITCODE%>> "%UPLOAD_LOG%"
if exist "%RCLONE_LOG%" (
  echo ----- rclone output (%DATE% %TIME%) ----->> "%UPLOAD_LOG%"
  type "%RCLONE_LOG%" >> "%UPLOAD_LOG%"
  echo ------------------------------------------>> "%UPLOAD_LOG%"
)
echo.>> "%UPLOAD_LOG%"

if %EXITCODE% EQU 0 (
  echo [OK] Logs synced successfully.
) else (
  echo [ERROR] rclone copy failed with exit code %EXITCODE%.
)

goto :FINISH

:END_WITH_ERROR
set "EXITCODE=1"
echo [%DATE% %TIME%] upload_logs_to_drive.bat - precheck failed (exit %EXITCODE%)>> "%UPLOAD_LOG%"
echo.>> "%UPLOAD_LOG%"

:FINISH
endlocal & exit /b %EXITCODE%
