
# AIVM 

Convenient sandboxed AI agents, tools included and forking friendly.

## Table of Contents

- [Introduction](#introduction)
- [prerequisites](#prerequisites)
  - [windows](#windows)
  - [linux](#linux)
- [How to use a pre-built VM](#how-to-use-a-pre-built-vm)
  - [windows](#windows-1)
  - [linux](#linux-1)
- [usage inside the VM](#usage-inside-the-vm)
- [LLM API authentication](#llm-api-authentication)
  - [Injecting authentication tokens into a running VM](#injecting-authentication-tokens-into-a-running-vm)
  - [Injecting authentication tokens during building](#injecting-authentication-tokens-during-building)
- [how to build and adapt a VM](#how-to-build-and-adapt-a-vm)
  - [windows](#windows-2)
  - [linux](#linux-2)
  - [nix configs](#nix-configs)
  - [customize](#customize)
    - [forking only the nix repo](#forking-only-the-nix-repo)
    - [forking this build repo](#forking-this-build-repo)

# Introduction

Sandboxing agentic AI provides both efficiency and safety, as the agent has all the tools and
permissions available to carry out its task, while being locked inside a virtual machine, decoupled
from the host computer. **This does not mean that no damage can be done. The human user is
still responsible for all agent's actions.**

This repo serves the official documentation, builds the VMs with their dependencies, wires up
automatic updating, and allows for customization. The linux distro running as the guest OS was
decided to be [NixOS](https://nixos.org/), since that enables declarative provisioning, git
versioning and collaboration.

There are currently three variants:
- **linux**: for linux hosts, virtualization carried out by
  [incus](https://linuxcontainers.org/incus/introduction/)
- **win**: for regular windows hosts, virtualization carried out by Windows' native
  [WSL2](https://learn.microsoft.com/en-us/windows/wsl/about)
- **win_ai_lab**: for the windows hosts in the AI lab, mostly identical to the 'win' variant, but
  with added GPU and llama support for local inference.

Repo structure:
- [./scripts/](./scripts/): contains the build and helper scripts for setting up a VM
- [./nix/](./nix/): git submodules, each containing only nix configuration files, being loaded into
  `/etc/nixos` of a VM and configuring it declaratively. Note that during building, the single
source of truth for all configs is in [./nix/all/](./nix/all/) and copied into the respective
submodules from there.

You may either download a pre-built VM image or build and adapt one yourself. In the former case,
automatic updates are enabled and maintenace is carried out by the technical staff. If you want to
build and adapt your own version, then you become responsible for maintaing your VM and merging in
updates yourself.

# prerequisites

## windows

The hypervisor on Windows is WSL. Open a terminal and type `wsl --version`. If you see no error
messages, you're good to go. If not, enable WSL:
https://learn.microsoft.com/en-us/windows/wsl/install .

If you get an error message like `WslRegisterDistribution failed with error: 0x80370102` or `WSL2 is
unable to start since virtualization is not enabled on this machine.`, you'll need to enable
virtualization support in your BIOS.

If you have trouble, ask our admins.

## linux

The hypervisor on Linux is incus. Install it by following the instructions at:
https://linuxcontainers.org/incus/docs/main/installing/#installing 

You'll need to do `incus admin init`, where it's recommended to follow their defaults. If possible
with your host OS, it's recommended to use `BTRFS` or `ZFS` as storage backend driver, as that
offers automatic deduplication which saves significant disk usage when dealing with multiple VMs and
copies. Also, it is recommended to set up incus so that you can use as non-root.

Note that on some linux hosts it has been observed that the firewall prevents incus VMs from having
network access. If your AIVM doesn't have internet access, double check that it's due to the host
setup and not the VM itself, by trying out another VM:

```
incus launch images:debian/13 debian13 --vm 
incus exec debian13 -- bash
ping oeaw.ac.at
```

Should you also not have access in that fresh VM, than it's most likely a firewall issue on your
host. This was fixed on a Linux mint machine with

```
sudo ufw allow in on incusbr0 to any port 67 proto udp
```

# How to use a pre-built VM

## windows

The currently built image resides at https://oeawcloud.oeaw.ac.at/index.php/s/fze8BJixKYXLjFL

lazy one-liner, open `PowerShell` and copy-paste this
```
irm https://raw.githubusercontent.com/acdh-oeaw/aivm/refs/heads/main/scripts/win/install_prebuilt.ps1 | iex
```

non-lazy, step by step of the lazy above
```
# download
curl.exe -L -o $env:USERPROFILE\Downloads\aivm.wsl https://oeawcloud.oeaw.ac.at/public.php/dav/files/fze8BJixKYXLjFL

# import
wsl --install --from-file $env:USERPROFILE\Downloads\aivm.wsl --name aivm --no-launch

# set up shared folder
mkdir ~\aivm
wsl -d aivm -u root -- sh -c "mkdir -p /var/lib/aivm && echo '/mnt/aivm $env:USERPROFILE\aivm' >> /var/lib/aivm/mounts"
wsl -d aivm -u root -- systemctl restart aivm-mounts

# remove downloaded image file
del $env:USERPROFILE\Downloads\aivm.wsl
```

After this, when opening your start menu on windows and typing in `aivm` you can open the VM as an
app (Beware to select `aivm` shown under Apps, and not potentially `aivm.wsl` which is the
downloaded wsl file). After closing the last window of this app, the VM should be shut down
automatically.

If you need a root shell, open `PowerShell` and type in
```
wsl -d aivm -u root
```

To leave, type the following or press `ctrl-d`
```
exit
```

If necessary, to manually shut down the VM
```
wsl --terminate aivm
```

To delete a VM
```
wsl --unregister aivm
```

For use of the VM itself, see [usage inside the VM](#usage-inside-the-vm), for authenticating your
agents at a LLM API, see [LLM API authentication](#llm-api-authentication).

This setup aims to be as minimalistic as possible regarding the virtualization and build process
itself. Most configuration happens inside the controlled VM with nix. For more information on how to
use WSL, ask your agent or see the documentation.

## linux

The currently built image resides at https://oeawcloud.oeaw.ac.at/index.php/s/AzNM3TAAYXrt7yx

lazy install script (downloads and installs the VM, creates shared folder at `~/aivm`)
```
curl -fsS https://raw.githubusercontent.com/acdh-oeaw/aivm/refs/heads/main/scripts/linux/install_prebuilt.sh | sh
```

non-lazy, step by step of the lazy above
```
# download
curl -o /tmp/aivm-img.tar.gz https://oeawcloud.oeaw.ac.at/public.php/dav/files/AzNM3TAAYXrt7yx

# import
incus image import /tmp/aivm-img.tar.gz --alias aivm-img
incus init aivm-img aivm --vm \
  --config limits.cpu=4 \
  --config limits.memory=8GiB \
  --device root,size=100GiB \
  --config security.secureboot=false

# set up shared folder
mkdir -p "$HOME"/aivm
incus config device add aivm share disk source="$HOME"/aivm path=/mnt/aivm/

# remove downloaded image file
rm /tmp/aivm-img.tar.gz
```

verify that you see the VM 'aivm'
```
incus list
```

start vm
```
incus start aivm
```

wait a few seconds (roughly 5-10), and enter as `agent`, an unprivileged user.
```
incus exec aivm -- bash
```

For a root shell, simply exit the first shell and you will be dropped into a root shell. To exit the
first and second shell, type the following or press `ctrl-d`
```
exit
```

If You're in the root shell and want to enter a shell as user `agent` again
```
su - agent
```

After leaving the VM, to shut down
```
incus stop aivm
```

If you want to create a copy
```
incus copy aivm aivm-copy
```

To delete a VM
```
incus delete aivm
```

For use of the VM itself, see [usage inside the VM](#usage-inside-the-vm), for authenticating your
agents at a LLM API, see [LLM API authentication](#llm-api-authentication).

This setup aims to be as minimalistic as possible regarding the virtualization and build process
itself. Most configuration happens inside the controlled VM with nix. For more information on how to
use incus, ask your agent or see the documentation.

# usage inside the VM

Four agents are available, pre-configured and with the ACDH's AI policy integrated as top level
agent instruction. To launch one, run either `claude`, `codex`, `opencode`, or `pi`.

**For questions on the usage of the agent and of the VM, it's best to ask the agent directly.
Necessary context information on the VM setup has been provided to the agent with hard-coded
instructions**

By default, the folder at `/mnt/aivm/` is the only shared folder which is connected to the host OS
and is your primary mean of working with this VM on your own files (with a folder created under
`C:\Users\<YOUR_USER>\aivm` on windows, and `~/aivm` on linux). Note that due to security concerns,
only this folder should be shared. This has the downside that you need to move the data you're
working on, into this folder and out of it again. Also note, that on windows hosts, the shared
folder can introduce heavy io penalties, making reading and writing files slow (roughly two order of
magnitude slower), especially if you're dealing with many small files. If slow file operations are a
concern, you might want to move your data processing into the VM entirely, and importing and
exporting data via git to a remote repo.

Notable tools available by default:
- uv, python
- npm
- podman, distrobox

When it comes to modifying the VM itself, this can only be done by `root` as the `agent` user has no
rights to modify `/etc/nixos` or become root. Note however that modifications to `/etc/nixos` may
prevent the OS from updating itself automatically as the repo tracking `/etc/nixos` may not do a
clean `git pull` on startup if tracked files were modified. Thus, live modifications to `/etc/nixos`
are best understood as merely experimental, and if persistent customization is desired, please refer
to the section [customize](#customize).

# LLM API authentication

Authentication with claude code or codex can be done by simpling starting `claude` or `codex` and
following the instructions.

Note that with `codex`, the usual option for headless setups 'Device Code' is disabled at the ACDH
for security reasons, and the first option requires a one-time manual work-around by:

- launching `codex` in one terminal, choosing first option "Sign in with ChatGPT", copy-pasting the
  url to your browser (looks like
  `https://auth.openai.com/oauth/authorize?response_type=code&client_id=...`)
- authenticating in the browser, then the browser would redirect but that page fails due to no agent
  running on your host. Copy that url from the browser.
- open second terminal (keep the first one with codex running!), and do `curl '<URL>'`, e.g. `curl
  'https://auth.openai.com/oauth/authorize?response_type=code&client_id=...'`
- run `codex` in second terminal and you should be logged in. Close the first terminal

Alternatively, you may use authentication tokens for increased reproducibility or if the provider
requires it. Currently this VM supports DH Infra, the ACDH's V100 and claude code tokens. These are
used inside the VM with the environment variables:
- `DHINFRA_API_KEY`: for [DH infra](https://www.dhinfra.at/), enabled in `opencode`and `pi`
- `ACDH_V100_API_KEY`: for the ACDH's V100, enabled in `opencode`and `pi`
- `CLAUDE_CODE_OAUTH_TOKEN` for `claude`. 

You can set them in one of the two following ways.

## Injecting authentication tokens into a running VM

For example, with `DHINFRA_API_KEY`, inside the VM, regardless of host
```
echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /home/agent/.profile
```

On a windows host, outside of the VM
```
wsl -d aivm -- sh -c "echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /home/agent/.profile"
```

On a linux host, outside of the VM
```
incus exec aivm -- bash -lc "echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /home/agent/.profile"
```

## Injecting authentication tokens during building

If you build yourself, you may either set and export them as environment variables on your host,
before building (e.g. on linux `export DHINFRA_API_KEY`, on windows `$env:DHINFRA_API_KEY =
<INSERT_TOKEN_HERE>`) or create a env file at `scripts/.env` (automatically loaded by the build
script, template available at [./scripts/.env-template](./scripts/.env-template)) with content like
this:

```
DHINFRA_API_KEY=<INSERT_TOKEN_HERE>
CLAUDE_CODE_OAUTH_TOKEN=<INSERT_TOKEN_HERE>
```

**Don't save credentials in a different file and don't commit them!**

# how to build and adapt a VM

Please be aware, that the overall approach of this virtualization provisioning aims for most control
over the **inside** of the VM. The **outside** of it, i.e. how it integrates with your host OS
(foremost shared folders and networking) is not centrally controlled and thus susceptible to
friction points. We offer scripts and guidance to the best of our abilities within economic means,
but please be aware of the lack of guarantee on that part. Of course, in cases of trouble, let us
know and we will work on it together.

Clone this repo **and its submodules**

```
git clone --recurse-submodules https://github.com/acdh-oeaw/aivm.git
cd aivm
```

## windows

For 'win'
```
cd scripts\win\
```

For 'win_ai_lab'
```
cd scripts\win_ai_lab\
```

Then
```
.\build.bat
```

If you want to add the default shared folder (host folder `C:\Users\<YOUR_USER>\aivm` and mounted
into the VM at `/mnt/aivm`, and in the case of the AI lab PCs, the d drive is mounted at `/mnt/d`
too.), and inject environment variables persisted under [./scripts/.env](./scripts/.env), you may
also run
```
.\mount_and_inject.bat
```

If you want to add a custom shared folder, adapt the following (beware to not mount 
"C:\Program Files" as that could allow the agent to gain root rights). After adding a mount, you 
need to shut down the VM and restart it.

```
echo "/mnt/desktop C:\Users\<YOUR_USER>\Desktop\"| wsl.exe -d aivm -u root -- sh -c "mkdir -p /var/lib/aivm && cat >> /var/lib/aivm/mounts"
```

## linux

```
cd scripts/linux/
./build.sh
```

If you want to add default shared folder (host folder `~/aivm` and mounted into the VM at
`/mnt/aivm`), and inject environment variables persisted under [./scripts/.env](./scripts/.env), you
may also run
```
./mount_and_inject.sh
```

If you want to add a custom shared folder, adapt the following
```
incus config device add aivm share disk source=/home/<YOUR_USER>/Desktop path=/mnt/desktop
```

## nix configs

As much as possible is defined through the nix files under [./nix/all/](./nix/all/), while some
details and pre-boot configurations are happening in the build scripts
[./scripts/linux/build.sh](./scripts/linux/build.sh) and
[./scripts/win_win_ai_lab/build_win_win_ai_lab.bat](./scripts/win_win_ai_lab/build_win_win_ai_lab.bat).
The nix files have suffixes indicating which hosts they belong to, e.g. `-linux` relates to linux
hosts, while `-win-win-ai-lab` relates to both windows variants. Files without a suffix are used by
all three variants. After modifications, the files are copied over into the submodules with helper
scripts [./scripts/linux/copy_to_custom.sh](./scripts/linux/copy_to_custom.sh) and
[./scripts/win_win_ai_lab/copy_to_custom.bat](./scripts/win_win_ai_lab/copy_to_custom.bat). The
respective submodules are embedded as upstream repo for the variants into their `/etc/nixos`
folders, where updates are pulled on every startup.

## customize

You can customize an AIVM in two ways: by forking the nix repo and pointing the local repo inside
your VM to it, or by forking this builder repo here and customizing the build process itself. 

### forking only the nix repo

This works indepdently of the host and is the easier method. 

Fork the respective nix repo, e.g. from https://github.com/acdh-oeaw/aivm-nix-linux to
https://github.com/SteffRhes/aivm-nix-linux-test-fork

Enter your VM as root and point your local repo to it
```
cd /etc/nixos
git remote set-url origin https://github.com/SteffRhes/aivm-nix-linux-test-fork
```

And then modify the repo how you see fit and pull in if needed from upstream.

### forking this build repo

This requires a few more steps due to the use of git submodules. You will need to fork both this
parent repo as well as the nix submdoule, and then point your parent repo at the correct forked
submodule.

E.g. assuming you have forked parent under https://github.com/SteffRhes/aivm-test-fork/ and only the
linux one under https://github.com/SteffRhes/aivm-nix-linux-test-fork

In your parent repo fork, remove all current submodules
```
git submodule deinit nix/linux nix/win nix/win_ai_lab
git rm nix/linux nix/win nix/win_ai_lab
git commit -m "remove submodules"
```

Point your parent to your new forked submodule. Note that because it will have the same local path
as the previous submodule, `--force` and `git sync` will be required.
```
git submodule add --force https://github.com/SteffRhes/aivm-nix-linux-test-fork.git nix/linux
git submodule sync nix/linux/
git commit -m "add forked submodule"
```

A quirk of submodules is that at `add` time, their `HEAD` is fixed to the respective commit, so
you'll need to set it back to the branch explicitely

```
cd nix/linux
git checkout main
```

After this, you'll also need the change the variable in the builder scripts which inject the
respective remote into the VM during build. This is `UPDATE_REPO` in
[./scripts/linux/build.sh](./scripts/linux/build.sh) and
[./scripts/win_win_ai_lab/build_win_win_ai_lab.bat](./scripts/win_win_ai_lab/build_win_win_ai_lab.bat)
respectively.

