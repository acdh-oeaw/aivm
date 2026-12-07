@echo off

:: Shares %USERPROFILE%\aivm and passes the tokens from scripts\.env into the win_ai_lab
:: distribution; the steps are in scripts\win_win_ai_lab\inject_and_wire.bat.
:: Usage: inject_and_wire.bat [distribution name, default aivm]

call "%~dp0..\win_win_ai_lab\inject_and_wire.bat" %*
exit /b %errorlevel%
