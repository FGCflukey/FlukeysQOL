@echo off
setlocal EnableExtensions DisableDelayedExpansion
title CapacityLimitOverride - install into Project Zomboid

rem ===================================================================
rem  Copies CapacityLimitOverride.jar (sitting next to this file) into
rem  the Project Zomboid install folder, replacing any existing copy.
rem ===================================================================

set "JAR=CapacityLimitOverride.jar"
set "SRC=%~dp0%JAR%"

if not exist "%SRC%" (
    echo [ERROR] %JAR% was not found next to this batch file.
    echo         Expected it here: "%SRC%"
    goto :fail
)

rem --- The game lives in Program Files, so we need admin rights ---------
net session >nul 2>&1
if errorlevel 1 (
    echo Asking for administrator rights...
    set "SELF=%~f0"
    powershell -NoProfile -Command "Start-Process -FilePath $env:SELF -Verb RunAs"
    exit /b
)

rem --- Find the Project Zomboid install folder ----------------------------
set "PZ="
call :fromUninstallKey 64
if not defined PZ call :fromUninstallKey 32
if not defined PZ call :fromSteamLibraries

if not defined PZ (
    echo [ERROR] Could not find your Project Zomboid installation.
    echo         In Steam: right-click Project Zomboid ^> Manage ^> Browse local files,
    echo         then copy %JAR% into that folder yourself.
    goto :fail
)
echo Found Project Zomboid at:
echo   "%PZ%"
echo.

rem --- The jar can't be replaced while the game has it open --------------
tasklist /nh /fo csv | findstr /i "ProjectZomboid" >nul
if not errorlevel 1 (
    echo [ERROR] Project Zomboid is running. Close the game and run this again.
    goto :fail
)

rem --- Replace every existing copy in the install, or add it to the root -
set "FOUND=0"
set "FAILED=0"
for /f "delims=" %%F in ('dir /s /b /a-d "%PZ%\%JAR%" 2^>nul') do call :copyTo "%%F"

if "%FOUND%"=="0" (
    echo No existing %JAR% found, adding it to the game folder.
    call :copyTo "%PZ%\%JAR%"
)

echo.
if "%FAILED%"=="1" goto :fail
echo Done! CapacityLimitOverride is installed.
echo.
pause
exit /b 0


rem ===================================================================
:copyTo
rem  %1 = destination file path
set /a FOUND+=1
echo Copying to "%~1"
copy /y "%SRC%" "%~1" >nul
if errorlevel 1 (
    echo   [ERROR] Copy failed.
    set "FAILED=1"
) else (
    echo   OK
)
exit /b

:fromUninstallKey
rem  %1 = 64 or 32 (which registry view to read)
for /f "tokens=2,*" %%A in ('reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 108600" /v InstallLocation /reg:%1 2^>nul') do (
    if exist "%%B\" set "PZ=%%B"
)
exit /b

:fromSteamLibraries
rem  Fallback: look through every Steam library folder
set "STEAM="
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do set "STEAM=%%B"
if not defined STEAM exit /b
set "STEAM=%STEAM:/=\%"
call :checkLibrary "%STEAM%"
if defined PZ exit /b
set "VDF=%STEAM%\steamapps\libraryfolders.vdf"
if not exist "%VDF%" exit /b
for /f usebackq^ tokens^=2^,4^ delims^=^" %%K in ("%VDF%") do (
    if /i "%%K"=="path" if not defined PZ call :checkLibrary "%%L"
)
exit /b

:checkLibrary
rem  %1 = a Steam library folder (paths in the .vdf use double backslashes)
set "LIB=%~1"
set "LIB=%LIB:\\=\%"
if exist "%LIB%\steamapps\common\ProjectZomboid\" set "PZ=%LIB%\steamapps\common\ProjectZomboid"
exit /b

:fail
echo.
pause
exit /b 1
