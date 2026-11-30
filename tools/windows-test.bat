@echo off
setlocal
where msr.exe >nul 2>nul || (
    >&2 echo Install the verified msr.exe on PATH before running this smoke test.
    exit /b 1
)
powershell -NoLogo -NoProfile -NonInteractive -Command "$actual = 'alpha', 'beta' | msr --ignore-env=all -t '^alpha$' -PAC --exit gt0-to-0,le0-to-1; if ($LASTEXITCODE -ne 0 -or ($actual -join ',') -cne 'alpha') { throw 'msr pipe search failed' }"
if errorlevel 1 exit /b %errorlevel%
call "%~dp0test-nin.cmd"
exit /b %errorlevel%
