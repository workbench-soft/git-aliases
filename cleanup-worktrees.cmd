@echo off
setlocal
title Clean up Git worktrees
powershell.exe -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0cleanup-worktrees.ps1" %*
set "result=%ERRORLEVEL%"
echo.
if not "%result%"=="0" echo Cleanup exited with code %result%.
pause
exit /b %result%
