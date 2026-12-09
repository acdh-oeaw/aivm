@echo off

:: Exports the win_ai_lab distribution as aivm.wsl into the current directory; the steps
:: are in scripts\win_win_ai_lab\export.bat.
:: Usage: export.bat [distribution name, default aivm]

call "%~dp0..\win_win_ai_lab\export.bat" %*
exit /b %errorlevel%
