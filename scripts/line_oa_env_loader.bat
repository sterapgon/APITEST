@echo off
rem Loads notification environment variables for Robot suites.
rem Looks for line_oa.env inside the scripts directory.

setlocal EnableDelayedExpansion
set "_TELEGRAM_BOT_TOKEN="
set "_TELEGRAM_CHAT_ID="
set "CONFIG_FILE=%~dp0line_oa.env"

if exist "%CONFIG_FILE%" (
    for /f "usebackq tokens=* delims=" %%L in ("%CONFIG_FILE%") do (
        set "LINE=%%L"
        for /f "tokens=* delims= " %%T in ("!LINE!") do set "LINE=%%T"
        if not "!LINE!"=="" if not "!LINE:~0,1!"==";" if not "!LINE:~0,1!"=="#" (
            for /f "tokens=1* delims==" %%A in ("!LINE!") do (
                set "KEY=%%A"
                set "VALUE=%%B"
            )
            for /f "tokens=* delims= " %%K in ("!KEY!") do set "KEY=%%K"
            for /f "tokens=* delims= " %%V in ("!VALUE!") do set "VALUE=%%V"
            if /i "!KEY!"=="TELEGRAM_BOT_TOKEN" (
                set "_TELEGRAM_BOT_TOKEN=!VALUE!"
                echo Loaded TELEGRAM_BOT_TOKEN from %CONFIG_FILE%
            )
            if /i "!KEY!"=="TELEGRAM_CHAT_ID" (
                set "_TELEGRAM_CHAT_ID=!VALUE!"
                echo Loaded TELEGRAM_CHAT_ID from %CONFIG_FILE%
            )

        )
    )
) else (
    rem Config file not found; rely on existing environment.
)

set "_EXPORT_TELEGRAM_TOKEN=%_TELEGRAM_BOT_TOKEN%"
set "_EXPORT_TELEGRAM_CHAT_ID=%_TELEGRAM_CHAT_ID%"

endlocal & (
    if not "%_EXPORT_TELEGRAM_TOKEN%"=="" set "TELEGRAM_BOT_TOKEN=%_EXPORT_TELEGRAM_TOKEN%"
    if not "%_EXPORT_TELEGRAM_CHAT_ID%"=="" set "TELEGRAM_CHAT_ID=%_EXPORT_TELEGRAM_CHAT_ID%"
)

goto :EOF

