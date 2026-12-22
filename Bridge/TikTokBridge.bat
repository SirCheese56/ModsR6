@echo off
setlocal EnableExtensions EnableDelayedExpansion
title TikTok Chaos bridge
cd /d "%~dp0"

call :findpython
if defined PY goto :havepy

echo Python isn't installed. Installing it now, this takes a minute or two...
echo.
where winget >nul 2>&1
if not errorlevel 1 (
    winget install --id Python.Python.3.12 -e --source winget --scope user --silent --accept-package-agreements --accept-source-agreements
)
call :findpython
if defined PY goto :installed

echo Trying the direct download from python.org instead...
set "PYSETUP=%TEMP%\python-3.12.8-amd64.exe"
curl -L --fail -s -S -o "!PYSETUP!" "https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe"
if errorlevel 1 (
    echo The download failed. Check your internet and try again.
    goto :end
)
"!PYSETUP!" /quiet InstallAllUsers=0 PrependPath=1 Include_launcher=1 Include_test=0
del "!PYSETUP!" >nul 2>&1
call :findpython
if not defined PY (
    echo Python still can't be found. Restart your PC and open this again.
    goto :end
)

:installed
echo Python installed.
echo.

:havepy
"!PY!" -c "import TikTokLive" >nul 2>&1
if errorlevel 1 (
    echo Installing the TikTokLive library, one time only...
    "!PY!" -m pip install --upgrade --disable-pip-version-check TikTokLive
    if errorlevel 1 (
        echo Couldn't install TikTokLive. Check your internet and try again.
        goto :end
    )
    echo.
)

"!PY!" tiktok_bridge.py %*
goto :end

:findpython
set "PY="
for %%V in (313 312 311 310) do (
    if not defined PY if exist "%LOCALAPPDATA%\Programs\Python\Python%%V\python.exe" set "PY=%LOCALAPPDATA%\Programs\Python\Python%%V\python.exe"
    if not defined PY if exist "%ProgramFiles%\Python%%V\python.exe" set "PY=%ProgramFiles%\Python%%V\python.exe"
)
if defined PY exit /b 0
for /f "usebackq delims=" %%P in (`py -3 -c "import sys; print(sys.executable if sys.version_info >= (3, 10) else '')" 2^>nul`) do set "PY=%%P"
if defined PY exit /b 0
for /f "usebackq delims=" %%P in (`python -c "import sys; print(sys.executable if sys.version_info >= (3, 10) else '')" 2^>nul`) do set "PY=%%P"
exit /b 0

:end
echo.
pause
