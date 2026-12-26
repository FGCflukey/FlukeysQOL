@echo off
setlocal EnableExtensions DisableDelayedExpansion
title CapacityLimitOverride - install into Project Zomboid

rem ===================================================================
rem  Copies CapacityLimitOverride.jar and ProjectZomboid64-Override.bat
rem  (sitting next to this file) into the Project Zomboid install folder,
rem  replacing any existing copies. Memory settings (-Xms / -Xmx) that a
rem  player changed in their existing launcher are carried over.
rem ===================================================================

set "JAR=CapacityLimitOverride.jar"
set "SRC=%~dp0%JAR%"
set "LAUNCHER=ProjectZomboid64-Override.bat"
set "LAUNCHERSRC=%~dp0%LAUNCHER%"

if not exist "%SRC%" (
    echo [ERROR] %JAR% was not found next to this batch file.
    echo         Expected it here: "%SRC%"
    goto :fail
)
if not exist "%LAUNCHERSRC%" (
    echo [ERROR] %LAUNCHER% was not found next to this batch file.
    echo         Expected it here: "%LAUNCHERSRC%"
    goto :fail
)

rem --- The game lives in Program Files, so we need admin rights ---------
fltmc >nul 2>&1
if errorlevel 1 (
    echo Asking for administrator rights...
    set "SELF=%~f0"
    powershell -NoProfile -Command "Start-Process -FilePath $env:SELF -Verb RunAs"
    if errorlevel 1 (
        echo [ERROR] Administrator rights were not granted, so nothing was installed.
        goto :fail
    )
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
    echo         then copy %JAR%
    echo         and %LAUNCHER% into that folder yourself.
    goto :fail
)
echo Found Project Zomboid at:
echo   "%PZ%"
echo.

rem --- The jar can't be replaced while the game has it open --------------
rem  Looks for any program running from the game folder, because the game
rem  shows up as java.exe when it is started from a batch file.
powershell -NoProfile -Command "if (Get-Process | Where-Object { $_.Path -and $_.Path.StartsWith($env:PZ + '\', 'OrdinalIgnoreCase') }) { exit 7 }"
if "%ERRORLEVEL%"=="7" (
    echo [ERROR] Project Zomboid is running. Close the game and run this again.
    goto :fail
)

rem --- Replace every existing copy in the install, or add it to the root -
set "FOUND=0"
set "FAILED=0"
for /f "delims=" %%F in ('dir /s /b /a-d "%PZ%\%JAR%" 2^>nul') do call :copyTo "%SRC%" "%%F"

if "%FOUND%"=="0" (
    echo No existing %JAR% found, adding it to the game folder.
    call :copyTo "%SRC%" "%PZ%\%JAR%"
)

rem --- The launcher must sit in the game's main folder -------------------
call :installLauncher

echo.
if "%FAILED%"=="1" goto :fail
echo Done! CapacityLimitOverride is installed.
echo Start the game with %LAUNCHER% in this folder:
echo   "%PZ%"
echo.
pause
exit /b 0


rem ===================================================================
:copyTo
rem  %1 = source file, %2 = destination file path
set /a FOUND+=1
echo Copying to "%~2"
copy /y "%~1" "%~2" >nul
if errorlevel 1 (
    echo   [ERROR] Copy failed.
    set "FAILED=1"
) else (
    echo   OK
)
exit /b

:installLauncher
rem  Writes the new launcher, keeping the memory settings from the old one.
rem  Settings that would stop the game from starting (minimum above maximum)
rem  are not kept.
set "LAUNCHERDST=%PZ%\%LAUNCHER%"
echo Copying to "%LAUNCHERDST%"
powershell -NoProfile -Command ^
 "$ErrorActionPreference = 'Stop'; try {" ^
 "$new = [IO.File]::ReadAllText($env:LAUNCHERSRC); $out = $new; $dst = $env:LAUNCHERDST;" ^
 "if (Test-Path -LiteralPath $dst) {" ^
 "  $old = [IO.File]::ReadAllText($dst);" ^
 "  $s = [regex]::Match($old, '-Xms(\d+[kmg])\b', 'IgnoreCase').Groups[1].Value;" ^
 "  $x = [regex]::Match($old, '-Xmx(\d+[kmg])\b', 'IgnoreCase').Groups[1].Value;" ^
 "  if ($s -and $x) {" ^
 "    if ((($s + 'b') / 1) -le (($x + 'b') / 1)) {" ^
 "      $out = $new -replace '-Xms\d+[kmg]\b', ('-Xms' + $s) -replace '-Xmx\d+[kmg]\b', ('-Xmx' + $x);" ^
 "      if ($out -ne $new) { Write-Host ('  Kept your memory settings: -Xms' + $s + ' -Xmx' + $x) }" ^
 "    } else { Write-Host '  Your old memory settings were not valid (-Xms was higher than -Xmx), so the defaults are used.' }" ^
 "  }" ^
 "}" ^
 "[IO.File]::WriteAllText($dst, $out); exit 0 } catch { exit 1 }"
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
