@echo off
setlocal

:: Builds the WSL distribution of the win_ai_lab variant; the steps themselves are
:: in scripts\win_win_ai_lab\build_win_win_ai_lab.bat, shared with win.

set "VARIANT=win_ai_lab"

:: The repository /etc/nixos is fetched from on every boot: the URL of the
:: nix\win_ai_lab submodule.
for /f "usebackq delims=" %%u in (`git -C "%~dp0..\.." config -f .gitmodules --get submodule.nix/win_ai_lab.url`) do set "UPDATE_REPO=%%u"
if not defined UPDATE_REPO (
    echo ERROR: could not read submodule.nix/win_ai_lab.url from .gitmodules
    exit /b 1
)

:: The CUDA cache is passed to the first nixos-rebuild on the command line: the
:: nix.settings in gpu-llama-win-ai-lab.nix only take effect after that build.
:: Without it, llama.cpp (CUDA) is compiled locally.
set "REBUILD_OPTS=--option extra-substituters https://cache.nixos-cuda.org --option extra-trusted-public-keys cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="

:: The result is a public image: share %USERPROFILE%\aivm and pass the tokens from
:: scripts\.env with scripts\win_win_ai_lab\mount_and_inject.bat. A caller may set
:: DISTRONAME first.
if not defined DISTRONAME set "DISTRONAME=aivm"

call "%~dp0..\win_win_ai_lab\build_win_win_ai_lab.bat"
if errorlevel 1 exit /b 1

:: gpu-llama-win-ai-lab.nix mounts D: at /mnt/d (the model is there) with nofail, so a
:: host without D: still boots; fail the build here instead of at the first `oc`.
wsl.exe -d %DISTRONAME% -u root -- mountpoint -q /mnt/d
if errorlevel 1 (
    echo ERROR: D: is not mounted at /mnt/d; does this host have a D: drive?
    exit /b 1
)
exit /b 0
