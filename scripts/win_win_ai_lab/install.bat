@echo off
setlocal

rem Downloads the aivm WSL image, installs it and sets up the shared folder.
rem Usage: setup_aivm.bat [distro-name]   (default: aivm)

set "DISTRO=%~1"
if "%DISTRO%"=="" set "DISTRO=aivm"

set "IMAGE_URL=https://oeawcloud.oeaw.ac.at/public.php/dav/files/fze8BJixKYXLjFL"
set "MOUNT_URL=https://raw.githubusercontent.com/acdh-oeaw/aivm/main/scripts/win_win_ai_lab/mount_aivm.bat"
set "IMAGE=%TEMP%\aivm.wsl"
set "MOUNT_SCRIPT=%TEMP%\mount_aivm.bat"

rem Make wsl.exe print UTF-8 instead of UTF-16 so findstr can read it
set "WSL_UTF8=1"

where curl.exe >nul 2>&1 || (echo ERROR: curl.exe not found. & exit /b 1)
where wsl.exe  >nul 2>&1 || (echo ERROR: WSL is not installed. Run "wsl --install" first. & exit /b 1)

rem --- 1. Install (skip if the distro already exists) ---
wsl.exe -l -q 2>nul | findstr /x /i /c:"%DISTRO%" >nul
if not errorlevel 1 (
    echo WSL distro "%DISTRO%" already exists, skipping download and install.
    goto mount
)

if exist "%IMAGE%" (
    echo Using existing image "%IMAGE%".
) else (
    echo Downloading aivm image to "%IMAGE%" ...
    curl.exe -fL --progress-bar -o "%IMAGE%.part" "%IMAGE_URL%"
    if errorlevel 1 (echo ERROR: download failed. & exit /b 1)
    move /y "%IMAGE%.part" "%IMAGE%" >nul
)

echo Installing WSL distro "%DISTRO%" ...
wsl.exe --install --from-file "%IMAGE%" --name "%DISTRO%" --no-launch
if errorlevel 1 (
    echo ERROR: install failed. If "--from-file" is unknown, run "wsl --update" and try again.
    echo The downloaded image is kept at "%IMAGE%", so a rerun will not download it again.
    exit /b 1
)
del /q "%IMAGE%" >nul 2>&1

rem --- 2. Shared folder (C:\Users\<YOUR_USER>\aivm) ---
:mount
echo Setting up shared folder ...
curl.exe -fsSLo "%MOUNT_SCRIPT%" "%MOUNT_URL%"
if errorlevel 1 (echo ERROR: could not download mount_aivm.bat. & exit /b 1)
cmd /c ""%MOUNT_SCRIPT%" "%DISTRO%""
if errorlevel 1 (echo ERROR: mount_aivm.bat failed. & exit /b 1)

echo.
echo Done. Start it with:  wsl -d %DISTRO%
echo Shared folder: %USERPROFILE%\aivm  (inside WSL: /mnt/aivm)
exit /b 0
