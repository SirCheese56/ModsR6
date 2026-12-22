@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Siege Heated Metal tool
cd /d "%~dp0"
set "SELF=%~f0"
set TOOL_VERSION=6
set "DEFAULT_REPO=SirCheese56/ModsR6"
set "CRASH_WEBHOOK=https://discord.com/api/webhooks/1584956600559472640/NAKvpkSKryZEYIPy_6tOB_ZC3LXWxYa4Qt4yN_aZdu-fwH8h6W8An_EUcvrx7H1yzkay"
set "INI=%~dp0SiegeTool.ini"
set "GAME="
set "REPO="
set "MODVER="
set "LASTCRASH="
if exist "!INI!" (
    for /f "usebackq tokens=1,* delims==" %%A in ("!INI!") do (
        if /I "%%A"=="GAME" set "GAME=%%B"
        if /I "%%A"=="REPO" set "REPO=%%B"
        if /I "%%A"=="MODVER" set "MODVER=%%B"
        if /I "%%A"=="LASTCRASH" set "LASTCRASH=%%B"
    )
)
if not defined REPO set "REPO=!DEFAULT_REPO!"
set "UPD=%TEMP%\SiegeToolUpdate"
if not exist "!UPD!\" mkdir "!UPD!"
if /I not "!REPO!"=="CHANGE_ME/CHANGE_ME" (
    if /I not "%~1"=="updated" (
        set "VERBOSE="
        call :selfcheck
    )
    call :modcheck
)
call :crashcheck

:menu
cls
echo ==============================================================
echo  Siege Heated Metal tool   v!TOOL_VERSION!
echo ==============================================================
if defined GAME (echo  Game folder: !GAME!) else (echo  Game folder: not set yet)
echo  Mods from:   github.com/!REPO!
echo.
echo   [1] Get newest mods
echo   [2] Change my in-game name
echo   [3] Launch the game
echo   [4] Install Heated Metal
echo   [5] Add Windows Defender exclusion
echo   [6] Change game folder
echo   [7] Change where mods download from
echo   [8] Quit
echo   [9] Start the TikTok gift bridge
echo   [C] Send my latest crash log
echo   [U] Check for a SiegeTool update
echo.
choice /C 123456789CU /N /M "Choose 1-9, C or U: "
set "OPT=!ERRORLEVEL!"
if "!OPT!"=="8" exit /b 0
if "!OPT!"=="9" goto :bridge
if "!OPT!"=="10" goto :sendcrashmenu
if "!OPT!"=="11" goto :updatemenu
if "!OPT!"=="7" goto :setrepo
if "!OPT!"=="6" goto :pickgame
call :needgame
if errorlevel 1 goto :menu
if "!OPT!"=="1" goto :getmods
if "!OPT!"=="2" goto :rename
if "!OPT!"=="3" goto :launch
if "!OPT!"=="4" goto :installhm
if "!OPT!"=="5" goto :defender
goto :menu

:needgame
if defined GAME if exist "!GAME!\RainbowSix.exe" exit /b 0
echo.
echo Pick your Siege game folder first (the one with RainbowSix.exe in it).
pause
call :pickgamesub
if defined GAME if exist "!GAME!\RainbowSix.exe" exit /b 0
exit /b 1

:pickgame
call :pickgamesub
goto :menu

:pickgamesub
set "PICK="
for /f "usebackq delims=" %%P in (`powershell -STA -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $o=New-Object System.Windows.Forms.Form -Property @{TopMost=$true; ShowInTaskbar=$false}; $d=New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description='Pick your Siege game folder (the one with RainbowSix.exe in it)'; $d.ShowNewFolderButton=$false; if ($d.ShowDialog($o) -eq 'OK') { $d.SelectedPath }"`) do set "PICK=%%P"
if not defined PICK exit /b 1
if "!PICK:~-1!"=="\" set "PICK=!PICK:~0,-1!"
if not exist "!PICK!\RainbowSix.exe" if exist "!PICK!\Y5S4_NeonDawnHM\RainbowSix.exe" set "PICK=!PICK!\Y5S4_NeonDawnHM"
if not exist "!PICK!\RainbowSix.exe" if exist "!PICK!\Downloads\Y5S4_NeonDawnHM\RainbowSix.exe" set "PICK=!PICK!\Downloads\Y5S4_NeonDawnHM"
if not exist "!PICK!\RainbowSix.exe" (
    echo No RainbowSix.exe in !PICK!
    pause
    exit /b 1
)
set "GAME=!PICK!"
call :saveini
echo Game folder set to !GAME!
timeout /t 2 >nul
exit /b 0

:saveini
> "!INI!" echo GAME=!GAME!
>> "!INI!" echo REPO=!REPO!
>> "!INI!" echo MODVER=!MODVER!
>> "!INI!" echo LASTCRASH=!LASTCRASH!
exit /b 0

:newestcrash
set "CRASHTXT="
if not defined GAME exit /b 0
if not exist "!GAME!\HeatedMetal\CrashLogs\" exit /b 0
for /f "delims=" %%F in ('dir /b /o-d "!GAME!\HeatedMetal\CrashLogs\*.txt" 2^>nul') do if not defined CRASHTXT set "CRASHTXT=%%~nF"
exit /b 0

:crashcheck
call :newestcrash
if not defined CRASHTXT exit /b 0
if "!CRASHTXT!"=="!LASTCRASH!" exit /b 0
if not defined LASTCRASH (
    set "LASTCRASH=!CRASHTXT!"
    call :saveini
    exit /b 0
)
echo.
echo Siege crashed since you last opened this tool ^(!CRASHTXT!^).
choice /C YN /N /M "Send the crash log so it can be looked at? [Y/N] "
if errorlevel 2 (
    set "LASTCRASH=!CRASHTXT!"
    call :saveini
    exit /b 0
)
call :sendcrash
pause
exit /b 0

:sendcrashmenu
call :newestcrash
if not defined CRASHTXT (
    echo No crash logs found in !GAME!\HeatedMetal\CrashLogs
    pause
    goto :menu
)
call :sendcrash
pause
goto :menu

:sendcrash
set "CDIR=!GAME!\HeatedMetal\CrashLogs"
set "CTXT=!CDIR!\!CRASHTXT!.txt"
set "CDMP=!CDIR!\!CRASHTXT!.dmp"
set "WHO=someone"
if exist "!GAME!\HeliosLoader.json" (
    set "JSON=!GAME!\HeliosLoader.json"
    for /f "usebackq delims=" %%N in (`powershell -NoProfile -Command "(Get-Content -LiteralPath $env:JSON -Raw | ConvertFrom-Json).Username"`) do set "WHO=%%N"
)
set "TTVER=?"
if exist "!GAME!\HeatedMetal\Quirrel\TikTokChaos\module.json" (
    for /f "usebackq tokens=2 delims=:," %%V in (`findstr /C:"VersionString" "!GAME!\HeatedMetal\Quirrel\TikTokChaos\module.json"`) do set "TTVER=%%~V"
)
set "TTVER=!TTVER: =!"
set "TTVER=!TTVER:"=!"
if defined CRASH_WEBHOOK (
    echo Sending !CRASHTXT! ...
    set "DMPARG="
    if exist "!CDMP!" (
        for %%S in ("!CDMP!") do if %%~zS LSS 9000000 set "DMPARG=-F "files[1]=@!CDMP!""
    )
    curl -s -S --fail -o nul -F "content=Siege crash from !WHO! (TikTok Chaos !TTVER!, SiegeTool v!TOOL_VERSION!): !CRASHTXT!" -F "files[0]=@!CTXT!" !DMPARG! "!CRASH_WEBHOOK!"
    if not errorlevel 1 (
        echo Sent, thanks.
        set "LASTCRASH=!CRASHTXT!"
        call :saveini
        exit /b 0
    )
    echo Couldn't send it automatically.
)
set "DESK=%USERPROFILE%\Desktop"
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Environment]::GetFolderPath('Desktop')"`) do set "DESK=%%D"
set "ZIP=!DESK!\SiegeCrash_!CRASHTXT!.zip"
pushd "!CDIR!"
if exist "!CRASHTXT!.dmp" (tar -a -c -f "!ZIP!" "!CRASHTXT!.txt" "!CRASHTXT!.dmp") else (tar -a -c -f "!ZIP!" "!CRASHTXT!.txt")
popd
echo The crash log is zipped on your desktop:
echo   !ZIP!
echo Send that file over Discord.
explorer /select,"!ZIP!"
set "LASTCRASH=!CRASHTXT!"
call :saveini
exit /b 0

:fixendings
powershell -NoProfile -Command "$f=$env:FIXFILE; $t=[IO.File]::ReadAllText($f); $n=[string][char]13+[char]10; $t=($t -replace [string][char]13,'') -replace [string][char]10,$n; [IO.File]::WriteAllText($f,$t)"
exit /b 0

:updatemenu
echo.
set "VERBOSE=1"
call :selfcheck
pause
goto :menu

:selfcheck
del "!UPD!\SiegeTool.bat" >nul 2>&1
if defined VERBOSE echo Checking github.com/!REPO! for a new SiegeTool...
curl -L --fail -s -S -o "!UPD!\SiegeTool.bat" "https://raw.githubusercontent.com/!REPO!/main/SiegeTool.bat?t=!RANDOM!"
if errorlevel 1 (
    if defined VERBOSE echo Couldn't download it. Check the repo name and your internet.
    exit /b 0
)
findstr /C:"Siege Heated Metal tool" "!UPD!\SiegeTool.bat" >nul
if errorlevel 1 (
    if defined VERBOSE echo The downloaded file isn't SiegeTool. Is SiegeTool.bat uploaded to the repo?
    exit /b 0
)
set "RTV=0"
for /f "usebackq tokens=2 delims==" %%V in (`findstr /B /C:"set TOOL_VERSION=" "!UPD!\SiegeTool.bat"`) do set "RTV=%%V"
if defined VERBOSE echo You have v!TOOL_VERSION!, GitHub has v!RTV!.
if !RTV! LEQ !TOOL_VERSION! (
    if defined VERBOSE echo You're up to date.
    exit /b 0
)
set "FIXFILE=!UPD!\SiegeTool.bat"
call :fixendings
echo SiegeTool v!RTV! is out, you have v!TOOL_VERSION!. Updating...
(
    copy /y "!UPD!\SiegeTool.bat" "!SELF!" >nul && (
        start "" "!SELF!" updated
        exit
    )
    echo Couldn't replace !SELF!. Move SiegeTool to a normal folder, not a protected one, and try again.
    pause
    exit /b 0
)

:modcheck
if not defined GAME exit /b 0
if not exist "!GAME!\HeatedMetal\HeatedMetal.dll" exit /b 0
del "!UPD!\version.txt" >nul 2>&1
curl -L --fail -s -o "!UPD!\version.txt" "https://raw.githubusercontent.com/!REPO!/main/version.txt?t=!RANDOM!" 2>nul
if errorlevel 1 exit /b 0
set "RV="
for /f "usebackq delims=" %%L in ("!UPD!\version.txt") do if not defined RV set "RV=%%L"
if not defined RV exit /b 0
if "!RV!"=="!MODVER!" exit /b 0
cls
echo New mods are out:
type "!UPD!\version.txt"
echo.
echo Installing them now...
call :getmodssub
echo.
pause
exit /b 0

:setrepo
echo.
echo Type the GitHub repo the mods come from, as owner/name
echo (for example rogueblocks56/siege-mods). Leave blank to keep !REPO!
set "IN="
set /p "IN=Repo: "
if defined IN (
    set "IN=!IN:https://github.com/=!"
    set "IN=!IN:"=!"
    if "!IN:~-1!"=="/" set "IN=!IN:~0,-1!"
    set "REPO=!IN!"
    call :saveini
)
goto :menu

:getmods
echo.
if /I "!REPO!"=="CHANGE_ME/CHANGE_ME" (
    echo No mod repo set yet. Ask whoever sent you this for the GitHub repo name.
    pause
    goto :setrepo
)
if not exist "!GAME!\HeatedMetal\HeatedMetal.dll" (
    echo Heated Metal isn't installed in this game folder. Use option 4 first.
    pause
    goto :menu
)
call :getmodssub
pause
goto :menu

:getmodssub
set "TMPD=%TEMP%\SiegeToolMods"
if exist "!TMPD!\" rd /s /q "!TMPD!"
mkdir "!TMPD!"
echo Downloading the newest mods from github.com/!REPO! ...
curl -L --fail -s -S -o "!TMPD!\repo.zip" "https://github.com/!REPO!/archive/refs/heads/main.zip"
if errorlevel 1 (
    echo Download failed. Check the repo name, that it's public, and your internet.
    exit /b 1
)
tar -xf "!TMPD!\repo.zip" -C "!TMPD!"
set "ROOT="
for /d %%R in ("!TMPD!\*") do set "ROOT=%%R"
if not defined ROOT (
    echo The download didn't unpack.
    exit /b 1
)
set "COUNT=0"
if exist "!ROOT!\Quirrel\" (
    for /d %%M in ("!ROOT!\Quirrel\*") do (
        if exist "!GAME!\HeatedMetal\Quirrel\%%~nxM\main.nut" copy /Y "!GAME!\HeatedMetal\Quirrel\%%~nxM\main.nut" "!GAME!\HeatedMetal\Quirrel\%%~nxM\main.nut.bak" >nul
        robocopy "%%M" "!GAME!\HeatedMetal\Quirrel\%%~nxM" /MIR /XF *.bak /R:1 /W:1 /NFL /NDL /NP /NJH /NJS >nul
        echo   mod: %%~nxM
        set /a COUNT+=1
    )
)
if exist "!ROOT!\Bridge\" (
    robocopy "!ROOT!\Bridge" "%~dp0TikTokBridge" /E /XF my_username.txt /R:1 /W:1 /NFL /NDL /NP /NJH /NJS >nul
    echo   TikTok bridge updated
)
set "MAPS=0"
if exist "!ROOT!\Maps\" (
    if not exist "!GAME!\HeatedMetal\Maps\" mkdir "!GAME!\HeatedMetal\Maps"
    robocopy "!ROOT!\Maps" "!GAME!\HeatedMetal\Maps" /E /R:1 /W:1 /NFL /NDL /NP /NJH /NJS >nul
    for %%W in ("!ROOT!\Maps\*.R6World") do (
        echo   map: %%~nW
        set /a MAPS+=1
    )
)
if exist "!ROOT!\version.txt" (
    echo.
    type "!ROOT!\version.txt"
    set "RV="
    for /f "usebackq delims=" %%L in ("!ROOT!\version.txt") do if not defined RV set "RV=%%L"
    if defined RV set "MODVER=!RV!"
    call :saveini
)
rd /s /q "!TMPD!" 2>nul
echo.
echo Done: !COUNT! mods and !MAPS! maps installed.
echo Press F8 in-game to reload mods. Maps are under Custom Maps in the lobby.
exit /b 0

:bridge
if not exist "%~dp0TikTokBridge\TikTokBridge.bat" (
    echo The TikTok bridge isn't downloaded yet. Use option 1 first.
    pause
    goto :menu
)
start "TikTok Chaos bridge" /D "%~dp0TikTokBridge" "%~dp0TikTokBridge\TikTokBridge.bat"
goto :menu

:rename
set "JSON=!GAME!\HeliosLoader.json"
if not exist "!JSON!" (
    echo No HeliosLoader.json in the game folder, so the loader isn't set up.
    pause
    goto :menu
)
for /f "usebackq delims=" %%N in (`powershell -NoProfile -Command "(Get-Content -LiteralPath $env:JSON -Raw | ConvertFrom-Json).Username"`) do set "OLDNAME=%%N"
echo.
echo Current name: !OLDNAME!
set "NEWNAME="
set /p "NEWNAME=New name (max 16 characters, blank to cancel): "
if not defined NEWNAME goto :menu
set "NEWNAME=!NEWNAME:"=!"
set "HM_NAME=!NEWNAME:~0,16!"
powershell -NoProfile -Command "$p=$env:JSON; $c=Get-Content -LiteralPath $p -Raw | ConvertFrom-Json; $c.Username=$env:HM_NAME; $c.Email=($env:HM_NAME + '@local.test'); if (-not $c.ProfileID -or $c.ProfileID -eq '00000000-0000-0000-0000-000000000000') { $c.ProfileID=[guid]::NewGuid().ToString() }; [IO.File]::WriteAllText($p, ($c | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))"
if errorlevel 1 (
    echo Couldn't change the name. Is the game open? Close it and try again.
) else (
    echo Name changed to !HM_NAME!. It takes effect next time you launch the game.
)
pause
goto :menu

:launch
if not exist "!GAME!\LaunchR6.bat" (
    echo LaunchR6.bat isn't in the game folder.
    pause
    goto :menu
)
start "" /D "!GAME!" "!GAME!\LaunchR6.bat"
goto :menu

:installhm
if exist "!GAME!\HeatedMetal\HeatedMetal.dll" (
    echo Heated Metal is already installed.
    choice /C YN /N /M "Reinstall the newest version over it? [Y/N] "
    if errorlevel 2 goto :menu
)
set "HMURL="
for /f "usebackq delims=" %%U in (`powershell -NoProfile -Command "(Invoke-RestMethod https://api.github.com/repos/DataCluster0/HeatedMetal/releases/latest).assets[0].browser_download_url"`) do set "HMURL=%%U"
if not defined HMURL goto :hmmanual
echo Downloading !HMURL!
curl -L --fail -o "%TEMP%\HeatedMetal.7z" "!HMURL!"
if errorlevel 1 goto :hmmanual
tar -xf "%TEMP%\HeatedMetal.7z" -C "!GAME!"
if errorlevel 1 goto :hmmanual
del "%TEMP%\HeatedMetal.7z" >nul 2>&1
if not exist "!GAME!\HeatedMetal\HeatedMetal.dll" goto :hmmanual
echo Heated Metal installed. Use option 1 to add the mods.
pause
goto :menu
:hmmanual
echo Automatic install failed. Download HeatedMetal.7z from the page that's opening
echo and extract it into !GAME! with 7-Zip.
start "" https://github.com/DataCluster0/HeatedMetal/releases/latest
pause
goto :menu

:defender
echo.
echo This adds a Windows Defender exclusion for just:
echo   !GAME!
echo so Defender stops deleting the loader files. It opens an admin prompt.
choice /C YN /N /M "Add it? [Y/N] "
if errorlevel 2 goto :menu
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-Command','Add-MpPreference -ExclusionPath ''!GAME!'''"
echo Exclusion requested.
pause
goto :menu
