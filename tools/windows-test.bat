@echo off
setlocal
pwsh -NoLogo -NoProfile -NonInteractive -File "%~dp0tests\windows-smoke.ps1"
exit /b %errorlevel%
