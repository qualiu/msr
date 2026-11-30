@echo off
setlocal
where nin.exe >nul 2>nul || (
    >&2 echo Install the verified nin.exe on PATH before running this smoke test.
    exit /b 1
)
powershell -NoLogo -NoProfile -NonInteractive -Command "$actual = 'alpha', 'alpha', 'beta' | nin --ignore-env=all --first stdin --latter nul -u -PAC --exit gt0-to-0,le0-to-1; if ($LASTEXITCODE -ne 0 -or ($actual -join ',') -cne 'alpha,beta') { throw 'nin deduplication failed' }"
exit /b %errorlevel%
