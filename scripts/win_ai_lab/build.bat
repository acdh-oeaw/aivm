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

:: 1/0: share %USERPROFILE%\aivm as /mnt/aivm; pass the tokens from scripts\.env
:: into the VM. With MOUNT_AIVM=0, add the share later with
:: scripts\win_win_ai_lab\mount_aivm.bat. Defaults; a caller may set them first
:: (build_and_export.bat sets both to 0), likewise DISTRONAME.
if not defined MOUNT_AIVM set "MOUNT_AIVM=1"
if not defined PASS_ENV set "PASS_ENV=1"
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
