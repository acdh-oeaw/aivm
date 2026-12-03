@echo off
setlocal
chcp 65001 >nul

:: Shares %USERPROFILE%\aivm (created if missing) with a WSL distribution as /mnt/aivm,
:: the agent's workspace. Works on a distribution built by build.bat as well as on an
:: imported image. Usage: mount_aivm.bat [distribution name, default aivm]
::
:: Replaces the /mnt/aivm line of /var/lib/aivm/mounts, which wsl-isolation-win-win-ai-lab.nix
:: mounts at every boot, and keeps the other lines (e.g. /mnt/d).

set "DISTRONAME=%~1"
if not defined DISTRONAME set "DISTRONAME=aivm"

set "AIVMDIR=%USERPROFILE%\aivm"
if not exist "%AIVMDIR%" mkdir "%AIVMDIR%"

:: The line goes through a temp file, written with delayed expansion: the path may hold
:: characters cmd would otherwise parse (& ) ^). Its CR is stripped at boot.
set "LINEFILE=%TEMP%\aivm-mount"
setlocal EnableDelayedExpansion
echo Sharing !AIVMDIR! as /mnt/aivm in '%DISTRONAME%' ...
> "!LINEFILE!" echo(/mnt/aivm !AIVMDIR!
endlocal

:: No $ in the command: wsl passes it through the login shell, which would expand it.
wsl.exe -d %DISTRONAME% -u root -- sh -c "mkdir -p /var/lib/aivm && { grep -v '^/mnt/aivm[[:space:]]' /var/lib/aivm/mounts 2>/dev/null; cat; } > /var/lib/aivm/mounts.new && mv /var/lib/aivm/mounts.new /var/lib/aivm/mounts" < "%LINEFILE%"
:: Not `if errorlevel 1`: wsl.exe exits with -1 when it cannot start the distribution.
if %errorlevel% neq 0 (
    del /q "%LINEFILE%"
    echo ERROR: writing /var/lib/aivm/mounts failed.
    exit /b 1
)
del /q "%LINEFILE%"

:: Mount it right away if the distribution already runs the aivm config; otherwise
:: (e.g. during build.bat, before the first rebuild) it is mounted at the next start.
wsl.exe -d %DISTRONAME% -u root -- systemctl restart aivm-mounts >nul 2>&1
if %errorlevel% neq 0 (
    echo Not mounted yet; it is mounted on the next start of '%DISTRONAME%' ^(wsl --shutdown^).
) else (
    echo Mounted.
)
exit /b 0
