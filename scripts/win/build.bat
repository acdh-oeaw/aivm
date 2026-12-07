@echo off
setlocal

:: Builds the WSL distribution of the win variant; the steps themselves are in
:: scripts\win_win_ai_lab\build_win_win_ai_lab.bat, shared with win_ai_lab. The result
:: is a public image: share %USERPROFILE%\aivm and pass the tokens from scripts\.env
:: with scripts\win_win_ai_lab\mount_and_inject.bat. A caller may set DISTRONAME first
:: (default aivm).

set "VARIANT=win"
set "UPDATE_REPO=https://github.com/acdh-oeaw/aivm-nix-win.git"
set "REBUILD_OPTS="

call "%~dp0..\win_win_ai_lab\build_win_win_ai_lab.bat"
exit /b %errorlevel%
