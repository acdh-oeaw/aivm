@echo off
setlocal
chcp 65001 >nul

:: Shared build of the WSL distribution for the win and win_ai_lab variants. Not
:: meant to be run directly: scripts\win\build.bat and scripts\win_ai_lab\build.bat
:: set these variables and `call` it:
::   VARIANT       nix\<VARIANT> is copied to /etc/nixos (win, win_ai_lab)
::   UPDATE_REPO   repository /etc/nixos is fetched from on every boot
::                 (nix/all/autobuild.nix: git pull origin main, nixos-rebuild switch)
::                 the wrappers derive it from the nix\<VARIANT> submodule URL
::   REBUILD_OPTS  extra arguments for the first nixos-rebuild, may be empty
::   MOUNT_AIVM    1: share %USERPROFILE%\aivm as /mnt/aivm (via mount_aivm.bat),
::                 0: leave it out, e.g. for an image that is exported and handed on;
::                 run mount_aivm.bat on the target host then. Default 1.
::   PASS_ENV      1: write the tokens from scripts\.env into the agent's ~/.profile,
::                 0: leave them out. Default 1.
::   DISTRONAME    name of the WSL distribution. Default aivm.
if not defined DISTRONAME set "DISTRONAME=aivm"
if not defined MOUNT_AIVM set "MOUNT_AIVM=1"
if not defined PASS_ENV set "PASS_ENV=1"
if not defined VARIANT (
    echo ERROR: VARIANT is not set; run scripts\win\build.bat or scripts\win_ai_lab\build.bat.
    exit /b 1
)
if not defined UPDATE_REPO (
    echo ERROR: UPDATE_REPO is not set; run scripts\win\build.bat or scripts\win_ai_lab\build.bat.
    exit /b 1
)

:: Regenerate nix\linux, nix\win and nix\win_ai_lab from nix\all, so the build always
:: uses the current nix\all, also when it was edited without running copy_to_custom.
:: Rewrites all three submodule working trees, not only nix\<VARIANT>. Done first, so
:: a failure stops the build before the existing distribution is removed.
echo Regenerating the variant directories from nix\all ...
call "%~dp0copy_to_custom.bat"
if errorlevel 1 (
    echo ERROR: copy_to_custom.bat failed.
    exit /b 1
)

:: Authentication tokens: loaded from scripts/.env (same file scripts/linux/build.sh
:: reads), forwarded into the VM near the end. A missing file or var just ends up
:: empty, same as the linux script. Skipped with PASS_ENV=0.
set "CLAUDE_CODE_OAUTH_TOKEN="
set "DHINFRA_API_KEY="
set "ENVFILE=%~dp0..\.env"
if "%PASS_ENV%"=="1" if exist "%ENVFILE%" (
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

:: Windows folders shared with the user "agent". They depend on this host,
:: so they are not in the Nix config: wsl-isolation-win-win-ai-lab.nix mounts whatever
:: /var/lib/aivm/mounts lists at every boot, one folder per line as
:: "<mount point> <Windows path>", or "ro <mount point> <Windows path>" for a
:: read-only folder. To change them later, edit that file as root and restart the distro.
::   ro /mnt/c/Users/<u>/.vscode/extensions and ro /mnt/c/Users/<u>/vscode-remote-wsl
::              the two VS Code folders of %USERNAME%, read-only (agent cannot plant
::              a malicious extension Windows later runs) at the canonical paths, so
::              in-VM VS Code resolves them as on Windows; the rest of C: stays
::              invisible (WSL automount is off). Only with MOUNT_AIVM=1, since they
::              name this host's user; for an image handed to another host, add the
::              two lines there as root.
::   ro /mnt/d/LMStudio/models
::              win_ai_lab only, only if this host has a D: (gpu-llama-win-ai-lab.nix
::              loads its model from there)
::   /mnt/aivm  %USERPROFILE%\aivm, the agent's workspace, only with MOUNT_AIVM=1;
::              added by mount_aivm.bat, which can also add it to an imported image
:: Trailing whitespace (the CRs of cmd's line endings, and the spaces cmd's echo
:: adds inside a ( ) block) is stripped at boot.
if "%VARIANT%"=="win_ai_lab" if exist D:\ (
    echo Writing /var/lib/aivm/mounts: ro /mnt/d/LMStudio/models D:\LMStudio\models
    echo ro /mnt/d/LMStudio/models D:\LMStudio\models| wsl.exe -d %DISTRONAME% -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
    if errorlevel 1 (
        echo ERROR: writing the mount list failed.
        exit /b 1
    )
)
if "%MOUNT_AIVM%"=="1" (
    echo Writing /var/lib/aivm/mounts: the two read-only VS Code folders
    rem one echo per line: inside a ( ) block, cmd appends a space to each line
    echo ro /mnt/c/Users/%USERNAME%/.vscode/extensions C:\Users\%USERNAME%\.vscode\extensions| wsl.exe -d %DISTRONAME% -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
    if errorlevel 1 (
        echo ERROR: writing the mount list failed.
        exit /b 1
    )
    echo ro /mnt/c/Users/%USERNAME%/vscode-remote-wsl C:\Users\%USERNAME%\vscode-remote-wsl| wsl.exe -d %DISTRONAME% -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
    if errorlevel 1 (
        echo ERROR: writing the mount list failed.
        exit /b 1
    )
    call "%~dp0mount_aivm.bat" %DISTRONAME%
    if errorlevel 1 exit /b 1
) else (
    echo Skipping the /mnt/aivm share ^(MOUNT_AIVM=%MOUNT_AIVM%^).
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

:: Two restarts are needed. WSL reads /etc/wsl.conf (default user, automount, interop)
:: when the instance starts, before NixOS activates. On the first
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
:: The reset (without --hard) points main at origin/main but leaves the files as the
:: build copied them: whatever differs from UPDATE_REPO shows up as a local change.
:: Without it, main has no commits and every file is untracked, and git pull refuses
:: to overwrite untracked files even when identical, so no boot would ever rebuild.
echo Setting up auto update from %UPDATE_REPO% ...
wsl.exe -d %DISTRONAME% -u root -- sh -c "cd /etc/nixos && git init -b main && git remote add origin %UPDATE_REPO% && git fetch origin main && git reset origin/main"
if errorlevel 1 (
    echo ERROR: setting up auto update failed.
    exit /b 1
)

if "%PASS_ENV%"=="1" (
    echo Writing authentication tokens into the VM ...
    (
        echo export CLAUDE_CODE_OAUTH_TOKEN=%CLAUDE_CODE_OAUTH_TOKEN%
        echo export DHINFRA_API_KEY=%DHINFRA_API_KEY%
    ) | wsl.exe -d %DISTRONAME% -u root -- sh -c "sed 's/\r$//' >> /home/agent/.profile"
    if errorlevel 1 (
        echo ERROR: writing authentication tokens failed.
        exit /b 1
    )
) else (
    echo Skipping authentication tokens ^(PASS_ENV=%PASS_ENV%^).
)

echo Done. Start it with: wsl -d %DISTRONAME%

endlocal
