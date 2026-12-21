@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Siege Heated Metal tool
cd /d "%~dp0"
set TOOL_VERSION=2
set "DEFAULT_REPO=SirCheese56/ModsR6"
set "INI=%~dp0SiegeTool.ini"
set "GAME="
set "REPO="
set "MODVER="
if exist "!INI!" (
    for /f "usebackq tokens=1,* delims==" %%A in ("!INI!") do (
        if /I "%%A"=="GAME" set "GAME=%%B"
        if /I "%%A"=="REPO" set "REPO=%%B"
        if /I "%%A"=="MODVER" set "MODVER=%%B"
    )
)
if not defined REPO set "REPO=!DEFAULT_REPO!"
set "UPD=%TEMP%\SiegeToolUpdate"
if not exist "!UPD!\" mkdir "!UPD!"
if /I not "!REPO!"=="CHANGE_ME/CHANGE_ME" (
    if /I not "%~1"=="updated" call :selfcheck
    call :modcheck
)

:menu
cls
echo ==============================================================
echo  Siege Heated Metal tool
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
echo.
choice /C 12345678 /N /M "Choose 1-8: "
set "OPT=!ERRORLEVEL!"
if "!OPT!"=="8" exit /b 0
if "!OPT!"=="7" goto :setrepo
if "!OPT!"=="6" goto :pickgame
call :needgame
if errorlevel 1 goto :menu
if "!OPT!"=="1" goto :getmods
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
echo Done: !COUNT! mod(s) and !MAPS! map(s) installed.
echo Press F8 in-game to reload mods. Custom maps show up in Heated Metal's map loader.
exit /b 0

:rename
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
exit /b 0

:fixendings
powershell -NoProfile -Command "$f=$env:FIXFILE; $t=[IO.File]::ReadAllText($f); $n=[string][char]13+[char]10; $t=($t -replace [string][char]13,'') -replace [string][char]10,$n; [IO.File]::WriteAllText($f,$t)"
exit /b 0

:selfcheck
del "!UPD!\SiegeTool.bat" >nul 2>&1
curl -L --fail -s -o "!UPD!\SiegeTool.bat" "https://raw.githubusercontent.com/!REPO!/main/SiegeTool.bat?t=!RANDOM!" 2>nul
if errorlevel 1 exit /b 0
findstr /C:"Siege Heated Metal tool" "!UPD!\SiegeTool.bat" >nul
if errorlevel 1 exit /b 0
set "RTV=0"
for /f "usebackq tokens=2 delims==" %%V in (`findstr /B /C:"set TOOL_VERSION=" "!UPD!\SiegeTool.bat"`) do set "RTV=%%V"
if !RTV! LEQ !TOOL_VERSION! exit /b 0
set "FIXFILE=!UPD!\SiegeTool.bat"
call :fixendings
echo SiegeTool v!RTV! is out (you have v!TOOL_VERSION!). Updating...
timeout /t 1 >nul
(copy /y "!UPD!\SiegeTool.bat" "%~f0" >nul & start "" "%~f0" updated & exit)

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
set "TMPD=%TEMP%\SiegeToolMods"
if exist "!TMPD!\" rd /s /q "!TMPD!"
mkdir "!TMPD!"
echo Downloading the newest mods from github.com/!REPO! ...
curl -L --fail -s -S -o "!TMPD!\repo.zip" "https://github.com/!REPO!/archive/refs/heads/main.zip"
if errorlevel 1 (
    echo Download failed. Check the repo name, that it's public, and your internet.
    pause
    goto :menu
)
tar -xf "!TMPD!\repo.zip" -C "!TMPD!"
set "ROOT="
for /d %%R in ("!TMPD!\*") do set "ROOT=%%R"
if not defined ROOT (
    echo The download didn't unpack.
    pause
    goto :menu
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
if exist "!ROOT!\Maps\" (
    robocopy "!ROOT!\Maps" "!GAME!\HeatedMetal\Maps" /E /R:1 /W:1 /NFL /NDL /NP /NJH /NJS >nul
    echo   maps updated
)
if exist "!ROOT!\version.txt" (
    echo.
    type "!ROOT!\version.txt"
)
rd /s /q "!TMPD!" 2>nul
echo.
echo Done, !COUNT! mod^(s^) installed. Press F8 in-game to reload if the game is open.
pause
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
