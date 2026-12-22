@echo off
setlocal EnableExtensions
title TikTok Chaos bridge
cd /d "%~dp0"

set "PY="
py -3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
if not errorlevel 1 set "PY=py -3"
if not defined PY (
    python -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
    if not errorlevel 1 set "PY=python"
)
if not defined PY (
    echo Python 3.10 or newer is needed for the TikTok bridge.
    choice /C YN /N /M "Install Python now with winget? [Y/N] "
    if errorlevel 2 goto :end
    winget install --id Python.Python.3.12 -e --source winget
    echo.
    echo Close this window and open TikTokBridge.bat again so it can find Python.
    goto :end
)

%PY% -c "import TikTokLive" >nul 2>&1
if errorlevel 1 (
    echo Installing the TikTokLive library, one time only...
    %PY% -m pip install --upgrade TikTokLive
    if errorlevel 1 (
        echo Couldn't install TikTokLive. Check your internet and try again.
        goto :end
    )
)

%PY% tiktok_bridge.py %*

:end
echo.
pause
