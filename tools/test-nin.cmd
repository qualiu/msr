@echo off
setlocal
pwsh -NoLogo -NoProfile -NonInteractive -File "%~dp0tests\windows-smoke.ps1" -NinOnly
exit /b %errorlevel%
