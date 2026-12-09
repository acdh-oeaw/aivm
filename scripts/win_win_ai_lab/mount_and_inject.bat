@echo off
setlocal
chcp 65001 >nul

:: Wires a win or win_ai_lab WSL distribution to this host and user: everything the
:: build leaves out so that its image stays public. Works on a distribution built here
:: (scripts\win\build.bat, scripts\win_ai_lab\build.bat) and on an imported pre-built
:: image alike, and can be run again, e.g. after changing scripts\.env.
::   - shares %USERPROFILE%\aivm as /mnt/aivm (via mount_aivm.bat)
::   - writes the tokens from scripts\.env into the agent's ~/.profile
:: Usage: mount_and_inject.bat [distribution name, default aivm]

set "DISTRONAME=%~1"
if not defined DISTRONAME set "DISTRONAME=aivm"

:: Windows folders shared with the user "agent". They depend on this host,
:: so they are not in the Nix config: wsl-isolation-win-win-ai-lab.nix mounts whatever
:: /var/lib/aivm/mounts lists at every boot, one folder per line as
:: "<mount point> <Windows path>", or "ro <mount point> <Windows path>" for a
:: read-only folder. To change them later, edit that file as root and restart the distro.
::   ro /mnt/c/Users/<u>/.vscode/extensions and ro /mnt/c/Users/<u>/vscode-remote-wsl
::              the two VS Code folders of %USERNAME%, read-only (agent cannot plant
::              a malicious extension Windows later runs) at the canonical paths, so
::              in-VM VS Code resolves them as on Windows; the rest of C: stays
::              invisible (WSL automount is off).
::   ro /mnt/d/LMStudio/models
::              win_ai_lab only - the variant is read from the presence of
::              /etc/nixos/gpu-llama-win-ai-lab.nix - and only if this host has a
::              D: (gpu-llama-win-ai-lab.nix loads its model from there)
::   /mnt/aivm  %USERPROFILE%\aivm, the agent's workspace; added by mount_aivm.bat,
::              which can also add it to an imported image
:: Trailing whitespace (the CRs of cmd's line endings, and the spaces cmd's echo
:: adds inside a ( ) block) is stripped at boot.
:: Which variant this distribution is: gpu-llama-win-ai-lab.nix is only in
:: nix\win_ai_lab, and the build copies nix\<variant> into /etc/nixos as it is.
:: Read from the distro, not from the caller, so an imported pre-built image and
:: a direct run of this script behave like the two wrappers.
set "AI_LAB="
wsl.exe -d %DISTRONAME% -u root -- test -e /etc/nixos/gpu-llama-win-ai-lab.nix && set "AI_LAB=1"
if defined AI_LAB if exist D:\ (
    echo Writing /var/lib/aivm/mounts: ro /mnt/d/LMStudio/models D:\LMStudio\models
    echo ro /mnt/d/LMStudio/models D:\LMStudio\models| wsl.exe -d %DISTRONAME% -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
    if errorlevel 1 (
        echo ERROR: writing the mount list failed.
        exit /b 1
    )
)

echo Writing /var/lib/aivm/mounts: the two read-only VS Code folders
:: one echo per line: inside a ( ) block, cmd appends a space to each line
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
if errorlevel 1 (
    echo ERROR: sharing %USERPROFILE%\aivm failed.
    exit /b 1
)
echo Shared %USERPROFILE%\aivm as /mnt/aivm.

:: Authentication tokens: loaded from scripts\.env (same file scripts/linux/build.sh
:: reads). A var missing from the file ends up empty, same as the linux script.
set "ENVFILE=%~dp0..\.env"
if not exist "%ENVFILE%" (
    echo No %ENVFILE%, skipping the authentication tokens.
    exit /b 0
)
set "CLAUDE_CODE_OAUTH_TOKEN="
set "DHINFRA_API_KEY="
for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%ENVFILE%") do (
    if "%%A"=="CLAUDE_CODE_OAUTH_TOKEN" set "CLAUDE_CODE_OAUTH_TOKEN=%%B"
    if "%%A"=="DHINFRA_API_KEY" set "DHINFRA_API_KEY=%%B"
)

:: Replaces the export lines of an earlier run instead of adding more. Written back
:: with cat > rather than moved into place, so .profile keeps its owner (agent).
:: -e, not --: with -- the command goes through root's login shell first, which
:: expands $f (unset there) before sh -c ever sees it.
echo Writing authentication tokens into the VM ...
(
    echo export CLAUDE_CODE_OAUTH_TOKEN=%CLAUDE_CODE_OAUTH_TOKEN%
    echo export DHINFRA_API_KEY=%DHINFRA_API_KEY%
) | wsl.exe -d %DISTRONAME% -u root -e sh -c "f=/home/agent/.profile; touch $f; grep -v -e '^export CLAUDE_CODE_OAUTH_TOKEN=' -e '^export DHINFRA_API_KEY=' $f > $f.new; sed 's/\r$//' >> $f.new && cat $f.new > $f && rm $f.new && chown agent $f"
if errorlevel 1 (
    echo ERROR: writing authentication tokens failed.
    exit /b 1
)

echo Done.
exit /b 0
