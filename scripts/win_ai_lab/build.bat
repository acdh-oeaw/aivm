@echo off
setlocal
chcp 65001 >nul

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

:: Source folder: nix\win_ai_lab in the repo, two levels up from this script,
:: so it works from any current directory
set "SRCDIR=%~dp0..\..\nix\win_ai_lab"
if not exist "%SRCDIR%" (
    echo ERROR: Source folder not found: %SRCDIR%
    exit /b 1
)
:: Resolve the ..\.. ; `wsl --cd` needs a plain absolute Windows path
for %%I in ("%SRCDIR%") do set "SRCDIR=%%~fI"

:: Copy the folder contents into /etc/nixos, overwriting existing files
echo Copying %SRCDIR% to /etc/nixos/ in '%DISTRONAME%' ...
wsl.exe -d %DISTRONAME% -u root --cd "%SRCDIR%" -- cp -r ./. /etc/nixos/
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

:: Agent configuration: the repo's configs folder is a mirror of /home/agent (see
:: AGENTS.md), copied in as a whole. Staged under /root now, while this is still a
:: pristine NixOS-WSL with the Windows drives mounted, and copied into the home
:: directory at the end of this script: the user and its home directory only exist
:: after the first activation below.
set "CFGDIR=%~dp0..\..\configs"
if not exist "%CFGDIR%" (
    echo ERROR: Source folder not found: %CFGDIR%
    exit /b 1
)
:: Resolve the ..\.. ; `wsl --cd` needs a plain absolute Windows path
for %%I in ("%CFGDIR%") do set "CFGDIR=%%~fI"

echo Staging %CFGDIR% in '%DISTRONAME%' under /root/configs ...
wsl.exe -d %DISTRONAME% -u root -- mkdir -p /root/configs
if errorlevel 1 (
    echo ERROR: creating /root/configs failed.
    exit /b 1
)
wsl.exe -d %DISTRONAME% -u root --cd "%CFGDIR%" -- cp -r ./. /root/configs/
if errorlevel 1 (
    echo ERROR: staging the agent configuration failed.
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
:: The CUDA cache is passed on the command line: the nix.settings in
:: gpu-llama-win-ai-lab.nix only take effect after this build. Without it,
:: llama.cpp (CUDA) is compiled locally.
echo Running nixos-rebuild boot ...
wsl.exe -d %DISTRONAME% -u root -- nixos-rebuild boot ^
    --option extra-substituters https://cache.nixos-cuda.org ^
    --option extra-trusted-public-keys "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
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

:: Copy the staged agent configuration into /home/agent, which exists since the first
:: activation above. chown with -h, never without: the home directory already holds
:: root-owned symlinks into /mnt/aivm (nix/all/agents.nix), i.e. into real Windows
:: files, and those links are to be changed, not followed; chmod -R skips symlinks by
:: itself. A .gitkeep file is how configs/ marks a folder that is meant to be created
:: empty, since git cannot track an empty folder.
echo Copying the agent configuration into /home/agent ...
wsl.exe -d %DISTRONAME% -u root -- sh -c "set -e; cp -a /root/configs/. /home/agent/; rm -rf /root/configs; find /home/agent -name .gitkeep -delete; chown -Rh agent:users /home/agent; chmod -R u+rwX,go-rwx /home/agent"
if errorlevel 1 (
    echo ERROR: copying the agent configuration failed.
    exit /b 1
)

echo Done. Start it with: wsl -d %DISTRONAME%

endlocal
