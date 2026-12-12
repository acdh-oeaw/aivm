@echo off
setlocal

:: Windows equivalent of copy_to_custom.sh: regenerates the variant directories
:: nix\linux, nix\win and nix\win_ai_lab from nix\all. Works from any current
:: directory.

:: nix\ in the repo, two levels up from this script; resolve the ..\..
set "NIX=%~dp0..\..\nix"
for %%I in ("%NIX%") do set "NIX=%%~fI"

:: Clear the variant directories. Like `rm -rf dir/*`, this leaves entries whose
:: name starts with a dot: nix\linux and nix\win_ai_lab are git submodules, and
:: their .git file has to survive.
for %%V in (linux win win_ai_lab) do (
    if not exist "%NIX%\%%V" mkdir "%NIX%\%%V"
    for /f "delims=" %%F in ('dir /b /ad "%NIX%\%%V" 2^>nul ^| findstr /v /b /c:"."') do (
        rmdir /s /q "%NIX%\%%V\%%F"
    )
    for /f "delims=" %%F in ('dir /b /a-d "%NIX%\%%V" 2^>nul ^| findstr /v /b /c:"."') do (
        del /f /q /a "%NIX%\%%V\%%F"
    )
)

:: -- all -------------------------------------------------------------------------------------------

call :copy all\core.nix linux\core.nix || exit /b 1
call :copy all\core.nix win\core.nix || exit /b 1
call :copy all\core.nix win_ai_lab\core.nix || exit /b 1

call :copy all\autobuild.nix linux\ || exit /b 1
call :copy all\autobuild.nix win\ || exit /b 1
call :copy all\autobuild.nix win_ai_lab\ || exit /b 1

call :copy all\agents.nix linux\ || exit /b 1
call :copy all\agents.nix win\ || exit /b 1
call :copy all\agents.nix win_ai_lab\ || exit /b 1

call :copy all\agent-skills.nix linux\ || exit /b 1
call :copy all\agent-skills.nix win\ || exit /b 1
call :copy all\agent-skills.nix win_ai_lab\ || exit /b 1

call :copy all\user-separation.nix linux\ || exit /b 1
call :copy all\user-separation.nix win\ || exit /b 1
call :copy all\user-separation.nix win_ai_lab\ || exit /b 1

:: -- win + win_ai_lab ------------------------------------------------------------------------------

call :copy all\configuration-base-win-win-ai-lab.nix win\ || exit /b 1
call :copy all\configuration-base-win-win-ai-lab.nix win_ai_lab\ || exit /b 1

call :copy all\wsl-isolation-win-win-ai-lab.nix win\ || exit /b 1
call :copy all\wsl-isolation-win-win-ai-lab.nix win_ai_lab\ || exit /b 1

call :copy all\login-win-win-ai-lab.nix win\ || exit /b 1
call :copy all\login-win-win-ai-lab.nix win_ai_lab\ || exit /b 1

call :copy all\home-backup.nix win\ || exit /b 1
call :copy all\home-backup.nix win_ai_lab\ || exit /b 1

call :copy all\gcm-browser-auth.nix win\ || exit /b 1
call :copy all\gcm-browser-auth.nix win_ai_lab\ || exit /b 1

:: -- linux -----------------------------------------------------------------------------------------

call :copy all\configuration-linux.nix linux\configuration.nix || exit /b 1
call :copy all\login-linux.nix linux\ || exit /b 1

:: -- win -------------------------------------------------------------------------------------------

call :copy all\configuration-win.nix win\configuration.nix || exit /b 1

:: -- win_ai_lab ------------------------------------------------------------------------------------

call :copy all\configuration-win-ai-lab.nix win_ai_lab\configuration.nix || exit /b 1
call :copy all\gpu-llama-win-ai-lab.nix win_ai_lab\ || exit /b 1
call :copy all\llama-management-skill-win-ai-lab.nix win_ai_lab\ || exit /b 1

endlocal
exit /b 0

:: copy <source> <destination>, both relative to nix\. copy /b leaves the bytes
:: untouched, so the LF line endings of nix\all are kept.
:copy
copy /y /b "%NIX%\%~1" "%NIX%\%~2" >nul
if errorlevel 1 (
    echo ERROR: copying nix\%~1 to nix\%~2 failed.
    exit /b 1
)
exit /b 0
