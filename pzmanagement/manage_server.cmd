@echo off
REM Double-click launcher for manage_server.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage_server.ps1" %*
