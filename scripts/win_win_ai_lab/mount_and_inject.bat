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

:: Shared folder. wsl-isolation-win-win-ai-lab.nix mounts whatever the root-owned
:: /var/lib/aivm/mounts lists ("<mount point> <Windows path>" per line) at every boot;
:: to change it later, edit that file as root and restart the distro. A repeated run
:: adds the line again, which is harmless: the last line per mount point wins.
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
