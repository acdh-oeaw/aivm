@echo off
setlocal

:: Builds a variant with scripts\<variant>\build.bat and exports it with export.bat as
:: aivm.wsl into the current directory.
:: Usage: build_and_export.bat <win|win_ai_lab> [distribution name, default aivm]

set "VARIANT=%~1"
if not "%VARIANT%"=="win" if not "%VARIANT%"=="win_ai_lab" (
    echo Usage: build_and_export.bat ^<win^|win_ai_lab^> [distribution name]
    exit /b 1
)
set "DISTRONAME=%~2"
if not defined DISTRONAME set "DISTRONAME=aivm"

call "%~dp0..\%VARIANT%\build.bat"
if errorlevel 1 exit /b 1

call "%~dp0export.bat" %DISTRONAME%
exit /b %errorlevel%
