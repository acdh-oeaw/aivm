@echo off

:: Builds the win_ai_lab variant and exports it as aivm.wsl into the current
:: directory; the steps are in scripts\win_win_ai_lab\build_and_export.bat.
:: Usage: build_and_export.bat [distribution name, default aivm]

call "%~dp0..\win_win_ai_lab\build_and_export.bat" win_ai_lab %*
exit /b %errorlevel%
