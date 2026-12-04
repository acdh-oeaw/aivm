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
:: scripts\win_win_ai_lab\mount_aivm.bat.
set "MOUNT_AIVM=1"
set "PASS_ENV=1"

call "%~dp0..\win_win_ai_lab\build_win_win_ai_lab.bat"
exit /b %errorlevel%
