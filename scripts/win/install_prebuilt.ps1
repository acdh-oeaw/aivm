# Installs the pre-built win image as the WSL distribution 'aivm' and shares
# %USERPROFILE%\aivm with it as /mnt/aivm. Meant to be run straight from GitHub:
#   irm https://raw.githubusercontent.com/acdh-oeaw/aivm/main/scripts/win/install_prebuilt.ps1 | iex
# Hence `throw` instead of `exit` (which would close the user's window), and the
# script block, which keeps the variables out of the user's session.

& {
    $img = "$env:TEMP\aivm.wsl"
    $share = "$env:USERPROFILE\aivm"

    Write-Host "downloading"
    if (Test-Path $img) {
        Write-Host "already existing image at $img, using that"
    } else {
        curl.exe -fL -o $img https://oeawcloud.oeaw.ac.at/public.php/dav/files/fze8BJixKYXLjFL
        if ($LASTEXITCODE -ne 0) { Remove-Item $img -ErrorAction SilentlyContinue; throw "download failed" }
    }

    Write-Host "importing"
    wsl.exe --install --from-file $img --name aivm --no-launch
    if ($LASTEXITCODE -ne 0) { throw "import failed" }

    Write-Host "setting up shared folder"
    New-Item -ItemType Directory -Force $share | Out-Null
    # UTF-8, for user names with non-ASCII characters.
    $OutputEncoding = New-Object System.Text.UTF8Encoding $false
    "/mnt/aivm $share" | wsl.exe -d aivm -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
    if ($LASTEXITCODE -ne 0) { throw "setting up the shared folder failed" }
    wsl.exe --terminate aivm | Out-Null

    Remove-Item $img

    # `aivm` command, short for `wsl -d aivm --cd ~`. Without --cd, WSL starts in the
    # current Windows folder, which agent cannot enter (/win is root-only), and prints
    # "chdir(...) failed 13". WindowsApps is on every user's PATH by default, so nothing
    # has to be added to it; a .cmd works in cmd and PowerShell, whatever the execution
    # policy.
    Set-Content -Encoding ascii "$env:LOCALAPPDATA\Microsoft\WindowsApps\aivm.cmd" "@wsl.exe -d aivm --cd ~ %*"

    Write-Host "done. You may enter the VM with: aivm"
}
