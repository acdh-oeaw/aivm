@echo off
setlocal
chcp 65001 >nul

:: Shares %USERPROFILE%\aivm (created if missing) with a WSL distribution as /mnt/aivm by
:: adding it to /var/lib/aivm/mounts, which wsl-isolation-win-win-ai-lab.nix mounts at
:: every boot. Works on built and imported images alike.
:: Usage: mount_aivm.bat [distribution name, default aivm]

set "DISTRONAME=%~1"
if not defined DISTRONAME set "DISTRONAME=aivm"
set "AIVMDIR=%USERPROFILE%\aivm"

if not exist "%AIVMDIR%" mkdir "%AIVMDIR%"
echo /mnt/aivm %AIVMDIR%| wsl.exe -d %DISTRONAME% -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
if %errorlevel% neq 0 exit /b 1

:: Mount it now. Fails harmlessly before the first rebuild; the next start mounts it then.
wsl.exe -d %DISTRONAME% -u root -- systemctl restart aivm-mounts >nul 2>&1
exit /b 0
