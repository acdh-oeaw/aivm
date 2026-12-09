@echo off
setlocal
:: UTF-8, for user names with non-ASCII characters.
chcp 65001 >nul

:: Installs the image at D:\AIVM\aivm.wsl as the WSL distribution 'aivm' and shares
:: %USERPROFILE%\aivm with it as /mnt/aivm. The bat counterpart of the import part of
:: install_prebuilt.ps1, for lab PCs where the image is already on D: instead of being
:: downloaded. Pauses before exiting, so a double-clicked window stays open.

set "IMG=D:\AIVM\aivm.wsl"
set "SHARE=%USERPROFILE%\aivm"

if not exist "%IMG%" (
    echo ERROR: image not found: %IMG%
    goto fail
)

echo importing
wsl.exe --install --from-file "%IMG%" --name aivm --no-launch
if errorlevel 1 (
    echo ERROR: import failed
    goto fail
)

echo setting up shared folder
if not exist "%SHARE%" mkdir "%SHARE%"
:: aivm-mounts strips the CR that echo appends.
echo /mnt/aivm %SHARE%| wsl.exe -d aivm -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
if errorlevel 1 (
    echo ERROR: setting up the shared folder failed
    goto fail
)
wsl.exe --terminate aivm >nul

echo done
pause
exit /b 0

:fail
pause
exit /b 1
