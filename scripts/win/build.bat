@echo off
setlocal

:: Builds the WSL distribution of the win variant; the steps themselves are in
:: scripts\win_win_ai_lab\build_win_win_ai_lab.bat, shared with win_ai_lab. The result
:: is a public image: share %USERPROFILE%\aivm and pass the tokens from scripts\.env
:: with scripts\win_win_ai_lab\mount_and_inject.bat. A caller may set DISTRONAME first
:: (default aivm).

set "VARIANT=win"

:: The repository /etc/nixos is fetched from on every boot: the URL of the
:: nix\win submodule.
for /f "usebackq delims=" %%u in (`git -C "%~dp0..\.." config -f .gitmodules --get submodule.nix/win.url`) do set "UPDATE_REPO=%%u"
if not defined UPDATE_REPO (
    echo ERROR: could not read submodule.nix/win.url from .gitmodules
    exit /b 1
)

set "REBUILD_OPTS="

call "%~dp0..\win_win_ai_lab\build_win_win_ai_lab.bat"
exit /b %errorlevel%
