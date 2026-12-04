@echo off
setlocal

:: Builds the WSL distribution of the win variant; the steps themselves are in
:: scripts\win_win_ai_lab\build_win_win_ai_lab.bat, shared with win_ai_lab.

set "VARIANT=win"
set "UPDATE_REPO=https://github.com/acdh-oeaw/aivm-nix-win.git"
set "REBUILD_OPTS="

:: 1/0: share %USERPROFILE%\aivm as /mnt/aivm; pass the tokens from scripts\.env
:: into the VM. With MOUNT_AIVM=0, add the share later with
:: scripts\win_win_ai_lab\mount_aivm.bat. Defaults; a caller may set them first
:: (build_and_export.bat sets both to 0), likewise DISTRONAME (default aivm).
if not defined MOUNT_AIVM set "MOUNT_AIVM=1"
if not defined PASS_ENV set "PASS_ENV=1"

call "%~dp0..\win_win_ai_lab\build_win_win_ai_lab.bat"
exit /b %errorlevel%
