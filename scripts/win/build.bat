@echo off
setlocal

:: Builds the WSL distribution of the win variant; the steps themselves are in
:: scripts\win_win_ai_lab\build_win_win_ai_lab.bat, shared with win_ai_lab.

set "VARIANT=win"
set "UPDATE_REPO=https://github.com/acdh-oeaw/aivm-nix-win.git"
set "REBUILD_OPTS="

call "%~dp0..\win_win_ai_lab\build_win_win_ai_lab.bat"
exit /b %errorlevel%
