@echo off
setlocal

:: Exports a win or win_ai_lab WSL distribution as aivm.wsl into the current directory,
:: for handing on. A build holds nothing of its host or user; after importing the
:: image, run mount_and_inject.bat on the target host.
:: Usage: export.bat [distribution name, default aivm]

set "DISTRONAME=%~1"
if not defined DISTRONAME set "DISTRONAME=aivm"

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
