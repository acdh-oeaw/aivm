
# AIVM 

Securely sandboxed AI agents, tools included and forking friendly.

## Table of Contents

- [Introduction](#introduction)
- [How to use a pre-built VM](#how-to-use-a-pre-built-vm)
  - [windows](#windows)
  - [linux](#linux)
- [usage inside the VM](#usage-inside-the-vm)
- [authentication](#authentication)
  - [Injecting vars into a pre-existing and running VW](#injecting-vars-into-a-pre-existing-and-running-vw)
  - [Injecting vars during building](#injecting-vars-during-building)
- [how to build and adapt a VM](#how-to-build-and-adapt-a-vm)
  - [windows](#windows-1)
  - [linux](#linux-1)
  - [nix configs](#nix-configs)
  - [customize](#customize)

# Introduction

Sandboxing agentic AI provides both efficiency and safety, as the agent has all the tools and
permissions available to carry out its task, while being locked inside a virtual machine, decoupled
from the host computer. **This does not mean that no damage can be done. The human user is
still responsible for all agent's actions.**

This repo builds the VM with its dependencies, wires up automatic updating, and allows for
customization. The linux distro running as the guest OS was decided to be
[NixOS](https://nixos.org/), since that allows for declarative provisioning, git versioning and
collaboration.

There are currently three variants:
- 'linux': for linux hosts, virtualization carried out by
  [incus](https://linuxcontainers.org/incus/introduction/)
- 'win': for regular windows hosts, virtualization carried out by Windows' native
  [WSL2](https://learn.microsoft.com/en-us/windows/wsl/about)
- 'win_ai_lab': for the windows hosts in the AI lab, mostly identical to the 'win' variant, but with
  added GPU and llama support for local inference.

Repo structure:
- [./scripts/](./scripts/): contains the build and helper scripts for setting up a VM
- [./nix/](./nix/): git submodules, each containing only nix configuration files, being loaded into
  `/etc/nixos` of a VM and configuring it declaratively. Note that the single source of truth for
all configs is in [./nix/all/](./nix/all/) and copied into the respective submodules from there.

You may either download a pre-built VM image or build and adapt one yourself. In the former case,
automatic updates are enabled and maintenace is carried out by the technical staff. If you want to
build and adapt your own version, then you become responsible for maintaing your VM and merging in
updates yourself.

# How to use a pre-built VM

## windows

Open a terminal and type `wsl --version`. If you see no error messages, you're good to go. If
not, enable WSL: https://learn.microsoft.com/en-us/windows/wsl/install or ask our admins.

The currently built image resides at 

To download:

```
curl.exe -L -o aivm.wsl https://oeawcloud.oeaw.ac.at/public.php/dav/files/fze8BJixKYXLjFL
```

install 

```
wsl --install --from-file .\aivm.wsl --name aivm --no-launch
```

Download and run this script to create a shared folder (On your host under
`C:\Users\<YOUR_USER>\aivm`)

```
curl.exe -fsSLo "$env:TEMP\mount_aivm.bat" https://raw.githubusercontent.com/acdh-oeaw/aivm/main/scripts/win_win_ai_lab/mount_aivm.bat; & "$env:TEMP\mount_aivm.bat"
```

verify that you see the VM 'aivm'
```
wsl --list
```

start and enter
```
wsl -d aivm
```
This logs you in as `agent`, an unprivileged user. For a root shell instead (e.g. to edit
`/etc/nixos` by hand)
```
wsl -d aivm -u root
```

After leaving the VM, to shut down
```
wsl --terminate aivm
```

To delete a VM
```
wsl --unregister aivm
```

This setup aims to be as minimalistic as possible regarding the virtualization itself. Most
configuration happens inside the controlled VM with nix. For more information on how to use WSL, ask
your agent or see the documentation.

## linux

prerequisite: have incus installed: https://linuxcontainers.org/incus/docs/main/installing/#installing

The currently built image resides at https://oeawcloud.oeaw.ac.at/index.php/s/b3kWTGRgrpt2sPR 

To download:
```
curl -L -o aivm.tar.xz https://oeawcloud.oeaw.ac.at/public.php/dav/files/jsjkRarXL6RYtMt
```

import
```
incus import aivm.tar.xz aivm
```

add shared folder
```
mkdir ~/aivm
incus config device add aivm share disk source=~/aivm path=/mnt/aivm/
```

verify that you see the VM 'aivm'
```
incus list
```

start vm
```
incus start aivm
```

wait a few seonds (roughly 10-20)
```
incus exec aivm -- bash
```
This logs you in as `agent`, an unprivileged user. For a root shell instead (e.g. to edit
`/etc/nixos` by hand), simply exit the first shell and you will be dropped into a root shell
```
exit # or ctrl-d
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

This setup aims to be as minimalistic as possible regarding the virtualization itself. Most
configuration happens inside the controlled VM with nix. For more information on how to use incus,
ask your agent or see the documentation.

# usage inside the VM

Three pre-defined agents are available, to launch one, run either `claude`, `opencode`, or `pi`.

**For questions on the usage of the agent and of the VM, it's best to ask the agent directly.
Necessary context information on the VM setup has been provided to the agent with hard-coded
instructions**

By default, the folder at `/mnt/aivm/` is the only shared folder which is connected to the host OS
and is your primary mean of working with this VM on your own files (with a folder created under
`C:\Users\<YOUR_USER>\aivm` on windows, and `~/aivm` on linux). Note that due to security concerns,
only this folder should be shared. This has the downside that you need to move the data you're
working on, into this folder and out of it again. Also note, that on windows hosts, the shared
folder can introduce heavy io penalties, making reading and writing files slow (roughly two digit
magnitude slower), especially if you're dealing with many small files. If slow file operations are a
concern, you might want to move your data processing into the VM entirely, and importing and
exporting data via git to a remote repo.

Notable available tools by default:
- uv, python
- npm
- podman, distrobox

Exiting the VM is done by typing `exit` or pressing `ctrl-d` (on linux hosts do this twice as the
second shell is automatically root).

# authentication

Authentication with claude code can be done by simpling starting `claude` and following the
instructions.

Alternatively, you may also use authentication tokens for increased reproducibility or if the
provider requires it. Currently this VM supports DH Infra and claude code tokens. These are used
inside the VM with the environment variables `DHINFRA_API_KEY` and `CLAUDE_CODE_OAUTH_TOKEN`. You
can set them in one of the two following ways.

## Injecting vars into a pre-existing and running VW:

inside the VM, regardless of host:
```
echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /home/agent/.profile
```

On a windows host, outside of the VM:
```
wsl -d aivm -- sh -c "echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /home/agent/.profile"
```

On a linux host, outside of the VM:
```
incus exec aivm -- bash -lc "echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /home/agent/.profile"
```

## Injecting vars during building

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

Pull this repo and its submodules

```
git clone --recurse-submodules https://github.com/acdh-oeaw/aivm-builder.git
cd aivm
```

## windows

For 'win':
```
cd scripts\win\
```

For 'win_ai_lab':
```
cd scripts\win_ai_lab\
```

Then:
```
.\build.bat
```

This script creates a shared folder on the host at `C:\Users\<YOUR_USER>\aivm` and is mounted into 
the VM at `/mnt/aivm`. It also shares the two VS Code folders `C:\Users\<YOUR_USER>\.vscode\extensions`
and `C:\Users\<YOUR_USER>\vscode-remote-wsl` read-only, at the same paths under `/mnt/c` so in-VM
VS Code resolves them as on Windows; the rest of `C:` stays invisible (WSL drive automount is off).
On `win_ai_lab`, `D:\LMStudio\models` is shared read-only at `/mnt/d/LMStudio/models` if the host
has a `D:` drive.

The shared folders are listed in `/var/lib/aivm/mounts` inside the VM, one per line as
`<mount point> <Windows path>`, or `ro <mount point> <Windows path>` for a read-only folder,
and mounted on every start. To share a different or an
additional folder, edit that file as root (e.g. add `/mnt/data E:\data`) and restart the VM
with `wsl --shutdown`. Mount points must be below `/mnt/`.

## linux

```
cd scripts/linux/
./build.sh
```

This script creates a shared folder on the host at `~/aivm` and is mounted into the VM at `/mnt/aivm`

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

If you want to customize the VM yourself, fork this repo and the respective submodule for your host.
The build scripts read the update repo from that submodule, so point it at your fork, e.g.
`git config -f .gitmodules submodule.nix/win.url <fork-url>` (and commit), or
`git remote set-url origin <fork-url>` inside the initialized submodule.

You may also only change the repo remote in an imported VM without building, by entering as root
into the VM and changing the remote of the local repo at `/etc/nixos`.

