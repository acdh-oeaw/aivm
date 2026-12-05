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
    # "chdir(...) failed 13". A .cmd on the user PATH rather than a profile function,
    # since it works in cmd too and does not depend on the execution policy.
    Write-Host "installing the aivm command"
    $bin = "$env:LOCALAPPDATA\aivm\bin"
    New-Item -ItemType Directory -Force $bin | Out-Null
    Set-Content -Encoding ascii "$bin\aivm.cmd" "@wsl.exe -d aivm --cd ~ %*"
    # Read and write the registry value unexpanded, so entries such as
    # %USERPROFILE%\... stay as they are.
    $envKey = Get-Item HKCU:\Environment
    $userPath = $envKey.GetValue("Path", "", "DoNotExpandEnvironmentNames")
    if (($userPath -split ";") -notcontains $bin) {
        $userPath = (@($userPath.TrimEnd(";"), $bin) | Where-Object { $_ }) -join ";"
        Set-ItemProperty HKCU:\Environment Path $userPath -Type ExpandString
        # Setting a variable through .NET broadcasts the change, so terminals started
        # from now on see the new PATH without signing out.
        [Environment]::SetEnvironmentVariable("AIVM_PATH_REFRESH", "1", "User")
        [Environment]::SetEnvironmentVariable("AIVM_PATH_REFRESH", $null, "User")
    }
    if (($env:Path -split ";") -notcontains $bin) { $env:Path += ";$bin" }

    Write-Host "done. You may enter the VM with: aivm"
}
