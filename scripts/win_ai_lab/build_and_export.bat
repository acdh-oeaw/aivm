@echo off
setlocal

:: Builds the win_ai_lab variant with build.bat and exports it as aivm.wsl into the
:: current directory, for handing on to other lab PCs. Left out, since they belong to
:: this host and user: the /mnt/aivm share and the tokens from scripts\.env. After
:: importing the image, run scripts\win_win_ai_lab\mount_aivm.bat on the target host.
:: /mnt/d is part of the Nix config and needs nothing.

set "DISTRONAME=aivm"
set "MOUNT_AIVM=0"
set "PASS_ENV=0"

call "%~dp0build.bat"
if errorlevel 1 exit /b 1

:: Export a stopped distro, not a running one. Like the build, --shutdown stops all
:: running WSL distros.
wsl.exe --shutdown
echo Exporting '%DISTRONAME%' to %CD%\aivm.wsl ...
wsl.exe --export %DISTRONAME% aivm.wsl --format tar.gz
if errorlevel 1 (
    del /q aivm.wsl 2>nul
    echo ERROR: export failed.
    exit /b 1
)
echo Exported to %CD%\aivm.wsl
exit /b 0
