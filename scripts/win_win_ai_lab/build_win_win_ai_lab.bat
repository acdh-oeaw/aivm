@echo off
setlocal
chcp 65001 >nul

:: Shared build of the WSL distribution for the win and win_ai_lab variants. Not
:: meant to be run directly: scripts\win\build.bat and scripts\win_ai_lab\build.bat
:: set these variables and `call` it:
::   VARIANT       nix\<VARIANT> is copied to /etc/nixos (win, win_ai_lab)
::   UPDATE_REPO   repository /etc/nixos is fetched from on every boot
::                 (nix/all/autobuild.nix: git fetch origin main,
::                 git reset --hard origin/main, nixos-rebuild switch)
::   REBUILD_OPTS  extra arguments for the first nixos-rebuild, may be empty
if not defined VARIANT (
    echo ERROR: VARIANT is not set; run scripts\win\build.bat or scripts\win_ai_lab\build.bat.
    exit /b 1
)
if not defined UPDATE_REPO (
    echo ERROR: UPDATE_REPO is not set; run scripts\win\build.bat or scripts\win_ai_lab\build.bat.
    exit /b 1
)

:: Authentication tokens: loaded from scripts/.env (same file scripts/linux/build.sh
:: reads), forwarded into the VM near the end. A missing file or var just ends up
:: empty, same as the linux script.
set "CLAUDE_CODE_OAUTH_TOKEN="
set "DHINFRA_API_KEY="
set "ENVFILE=%~dp0..\.env"
if exist "%ENVFILE%" (
    for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%ENVFILE%") do (
        if "%%A"=="CLAUDE_CODE_OAUTH_TOKEN" set "CLAUDE_CODE_OAUTH_TOKEN=%%B"
        if "%%A"=="DHINFRA_API_KEY" set "DHINFRA_API_KEY=%%B"
    )
)

:: download

set "URL=https://github.com/nix-community/NixOS-WSL/releases/download/2605.7.2/nixos.wsl"
set "DIR=%TEMP%\nixos-wsl"
set "FILE=%DIR%\nixos.wsl"
set "PARTFILE=%FILE%.part"

if exist "%FILE%" (
    echo Already present: %FILE%
) else (
    if not exist "%DIR%" mkdir "%DIR%"
    echo Downloading %URL% ...
    curl.exe -L --fail -o "%PARTFILE%" "%URL%"
    if errorlevel 1 (
        del /q "%PARTFILE%" 2>nul
        echo ERROR: download failed.
        exit /b 1
    )
    move /y "%PARTFILE%" "%FILE%" >nul
    echo Saved to %FILE%
)


:: install wsl instance

set "DISTRONAME=aivm"
set "DISTRODIR=%LOCALAPPDATA%\wsl\%DISTRONAME%"

:: Unregister unconditionally; harmless (and silent) if it is not installed yet.
echo Removing existing WSL distribution '%DISTRONAME%' if present ...
wsl.exe --unregister %DISTRONAME% >nul 2>&1

:: Remove leftovers, e.g. a disk image from an aborted earlier run
if exist "%DISTRODIR%" rmdir /s /q "%DISTRODIR%"
mkdir "%DISTRODIR%"

echo Installing '%DISTRONAME%' from %FILE% ...
wsl.exe --install --from-file "%FILE%" --name %DISTRONAME% --location "%DISTRODIR%" --no-launch
if errorlevel 1 (
    echo ERROR: wsl --install failed.
    exit /b 1
)


:: set up nixos

:: Source folder: nix\<VARIANT> in the repo, two levels up from this script,
:: so it works from any current directory
set "SRCDIR=%~dp0..\..\nix\%VARIANT%"
if not exist "%SRCDIR%" (
    echo ERROR: Source folder not found: %SRCDIR%
    exit /b 1
)
:: Resolve the ..\.. ; `wsl --cd` needs a plain absolute Windows path
for %%I in ("%SRCDIR%") do set "SRCDIR=%%~fI"

:: Copy the folder contents into /etc/nixos, overwriting existing files. nix\<VARIANT>
:: is a git submodule, so it holds a .git file pointing into this repo's .git/modules;
:: that one is left out, /etc/nixos gets its own repository further down.
echo Copying %SRCDIR% to /etc/nixos/ in '%DISTRONAME%' ...
wsl.exe -d %DISTRONAME% -u root --cd "%SRCDIR%" -- sh -c "find . -mindepth 1 -maxdepth 1 ! -name .git -exec cp -r -t /etc/nixos/ {} +"
if errorlevel 1 (
    echo ERROR: copy failed.
    exit /b 1
)

:: Windows editors may save the files with CRLF line endings. Inside '' strings the
:: CR ends up in generated shell scripts (e.g. "fi\r"), which then fail to build.
:: --exec runs the command without a shell (so the arguments arrive unchanged) and
:: without NixOS' PATH, hence the absolute paths.
set "SW=/run/current-system/sw/bin"
wsl.exe -d %DISTRONAME% -u root --exec "%SW%/find" /etc/nixos -name "*.nix" -exec "%SW%/sed" -i "s/\r$//" "{}" "+"
if errorlevel 1 (
    echo ERROR: converting line endings failed.
    exit /b 1
)

:: Windows folder shared read/write with the user "agent" (mounted at /mnt/aivm).
:: windows-isolation-win-win-ai-lab.nix reads its Windows path from /etc/nixos/aivm-path.
:: chcp 65001 above makes this a plain UTF-8 write, no BOM, keeping non-ASCII names intact.
set "AIVMDIR=%USERPROFILE%\aivm"
if not exist "%AIVMDIR%" mkdir "%AIVMDIR%"
echo Writing /etc/nixos/aivm-path (%AIVMDIR%) ...
echo %AIVMDIR%| wsl.exe -d %DISTRONAME% -u root -- tee /etc/nixos/aivm-path >nul
if errorlevel 1 (
    echo ERROR: writing aivm-path failed.
    exit /b 1
)

:: nixos-unstable channel: agents.nix takes OpenCode from it
:: (the 26.05 one segfaults).
echo Adding the nixos-unstable channel ...
wsl.exe -d %DISTRONAME% -u root -- nix-channel --add https://channels.nixos.org/nixos-unstable nixos-unstable
if errorlevel 1 (
    echo ERROR: nix-channel --add failed.
    exit /b 1
)
wsl.exe -d %DISTRONAME% -u root -- nix-channel --update
if errorlevel 1 (
    echo ERROR: nix-channel --update failed.
    exit /b 1
)

:: Build the new configuration and make it the boot default.
echo Running nixos-rebuild boot ...
wsl.exe -d %DISTRONAME% -u root -- nixos-rebuild boot %REBUILD_OPTS%
if errorlevel 1 (
    echo ERROR: nixos-rebuild failed.
    exit /b 1
)

:: Two restarts are needed. WSL reads /etc/wsl.conf (default user, automount root
:: /win, interop) when the instance starts, before NixOS activates. On the first
:: start the new generation activates and writes the new wsl.conf, but this start
:: still ran with the old one (drives under /mnt/c, ...). Only the second start
:: runs fully with the new config. Use --shutdown, not --terminate (see
:: configuration-base-win-win-ai-lab.nix); it stops all running WSL distros.
echo Activating the new configuration (restart 1/2) ...
wsl.exe --shutdown
wsl.exe -d %DISTRONAME% -u root -- true
if errorlevel 1 (
    echo ERROR: first start failed.
    exit /b 1
)

echo Restarting with the new wsl.conf (restart 2/2) ...
wsl.exe --shutdown

:: Auto update: make /etc/nixos a git repository tracking UPDATE_REPO, so
:: rebuild-on-boot (nix/all/autobuild.nix) pulls it on every following start.
:: Done only now because git comes with the new generation (core.nix), which the
:: pristine NixOS-WSL does not have.
echo Setting up auto update from %UPDATE_REPO% ...
wsl.exe -d %DISTRONAME% -u root -- sh -c "cd /etc/nixos && git init -b main && git remote add origin %UPDATE_REPO%"
if errorlevel 1 (
    echo ERROR: setting up auto update failed.
    exit /b 1
)

:: incus has a per-instance environment store that `incus exec` inherits into every
:: process (that's what scripts/linux/build.sh uses); WSL has no equivalent, so this
:: appends to /etc/profile.local instead: NixOS's generated /etc/profile sources it
:: unconditionally for every login shell, regardless of which shell agent runs, and
:: `wsl -d` starts one by default. sed strips the CR that `echo` below adds, so the
:: file stays LF-only.
echo Writing authentication tokens into the VM ...
(
    echo export CLAUDE_CODE_OAUTH_TOKEN=%CLAUDE_CODE_OAUTH_TOKEN%
    echo export DHINFRA_API_KEY=%DHINFRA_API_KEY%
) | wsl.exe -d %DISTRONAME% -u root -- sh -c "sed 's/\r$//' >> /etc/profile.local"
if errorlevel 1 (
    echo ERROR: writing authentication tokens failed.
    exit /b 1
)

echo Done. Start it with: wsl -d %DISTRONAME%

endlocal
