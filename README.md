
# AIVM 

Securely sandboxed AI agents, tools included and forking friendly.

## Table of Contents

- [integrate authentication tokens with environment variables](#integrate-authentication-tokens-with-environment-variables)
- [agent configuration](#agent-configuration)
- [linux](#linux)
  - [how to load a pre-built VM #TODO](#how-to-load-a-pre-built-vm-todo)
  - [how to build yourself](#how-to-build-yourself)
  - [how to run](#how-to-run)
- [windows (no gpu / local inference)](#windows-no-gpu--local-inference)
  - [how to load a pre-built VM #TODO](#how-to-load-a-pre-built-vm-todo-1)
  - [how to build yourself](#how-to-build-yourself-1)
  - [how to run](#how-to-run-1)
- [windows (gpu / local inference, foremost AI lab PCs) #TODO](#windows-gpu--local-inference-foremost-ai-lab-pcs-todo)
  - [how to load a pre-built VM](#how-to-load-a-pre-built-vm)
  - [how to build yourself](#how-to-build-yourself-2)
  - [how to run](#how-to-run-2)
- [how to use the VM](#how-to-use-the-vm)

## Introduction

Sandboxing agentic AI provides both efficiency and safety, as the agent has all the tools and
permissions available to carry out its task, while being locked inside a virtual machine, decoupled
from the host computer. **This does not mean that no damage can be done. The human user is
responsible for all agent's actions.**

This repo builds the VM with its dependencies, wires up automatic updating, and allows for custom
modification. The linux distro running as the guest OS was decided to be
[NixOS](https://nixos.org/), since that allows for declarative provisioning, git versioning and
collaboration.

There are currently three variants:
- 'linux': for linux hosts, virtualization carried out by
  [incus](https://linuxcontainers.org/incus/introduction/)
- 'win': for regular windows host, virtualization carried out by Windows' native
  [WSL2](https://learn.microsoft.com/en-us/windows/wsl/about)
- 'win_ai_lab': for the windows hosts in the AI lab, mostly identical to the 'win' variant, but with
  added GPU and llama support for local inference.

Repo structure:
- [./scripts/](./scripts/): contains the build and helper scripts for setting up a VM
- [./nix/](./nix/): submodules, each containing only nix configuration files, being loaded into
  `/etc/nixos` of a VM and configuring it declaratively. Note that the single source of truth for
all configs is in [./nix/all/](./nix/all/) and copied into the respective submodules from there.

You may either download a pre-built VM image or build and adapt one yourself. In the former case,
automatic updates are enabled and maintenace is carried out by the technical staff. If you want to
build and adapt your own version, then you become responsible for maintaing your VM and merging in
updates yourself.

# How to use a pre-built VM

## windows

Open a command prompt and type `wsl --version`. If you see no error messages, you're good to go. If
not, enable WSL: https://learn.microsoft.com/en-us/windows/wsl/install or ask our admins.

\# TODO: download

verify that you see the VM 'aivm'
```
wsl --list
```

start and enter
```
wsl -d aivm
```
This lands you on `agent`, an unprivileged user. For a root shell instead (e.g. to edit
`/etc/nixos` by hand), do
```
wsl -d aivm -u root
```

After leaving the VM, to shut down, do
```
wsl --terminate aivm
```

To delete a VM, do
```
wsl --unregister aivm
```

## linux

prerequisite inucs: https://linuxcontainers.org/incus/docs/main/installing/#installing

\# TODO: download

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
This lands you on `agent`, an unprivileged user. For a root shell instead (e.g. to edit
`/etc/nixos` by hand), do
```
incus exec aivm --env AIVM_ROOT_SHELL=1 -- bash
```

After leaving the VM, to shut down, do
```
incus stop aivm
```

If you want to create a copy, do
```
incus copy aivm aivm-copy
```

To delete a VM, do
```
incus delete aivm
```

# authentication

Authentication with claude code can be done by simpling starting `claude` and following the
instructions.

Alternatively, you may also use authentication tokens for increased reproducibility or if the
provider requires it. Currently this VM supports DH Infra and claude code tokens. These are used
inside the VM with the environment variables `DHINFRA_API_KEY` and `CLAUDE_CODE_OAUTH_TOKEN`. You
can set them in one of the two following ways.

## Inject into a pre-existing and running VW:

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

## Injecting during building

If you build yourself, you may either set and export them as environment variables on your host,
before building (e.g. on linux `export DHINFRA_API_KEY`, on windows `$env:DHINFRA_API_KEY =
<INSERT_TOKEN_HERE>`) or create a env file at `scripts/.env` (loaded by the build script, template
available at [./scripts/.env-template](./scripts/.env-template)) with content like this:

```
DHINFRA_API_KEY=<INSERT_TOKEN_HERE>
CLAUDE_CODE_OAUTH_TOKEN=<INSERT_TOKEN_HERE>
```

**Don't save credentials in a different file and don't commit them!**

# usage inside the VM

Three pre-defined agents are available, to launch one, run either `claude`, `opencode`, or `pi`.

**For the usage of the agent and of the VM, it's advised to ask the agent directly.**

By default, the folder at `/mnt/aivm/` is the only shared folder which is connected to the host OS
and is your primary mean of working with this VM on your own files (with a folder created under
`C:\Users\<YOUR_USER>\aivm` on windows, and `~/aivm` on linux). Note that due to security concerns,
only this folder should be shared. This means that you need to move the data you're working on, into
this folder and out of it again. Also note, that on windows hosts, the shared folder can introduce
heavy io penalties, making reading and writing files very slow (roughly two digit magnitute slower).
If slow file operations are a concern, you might want to move your data processing into the VM
entirely, and importing and exporting data via git to a remote repo.

Notable available tools by default:
- uv, python
- npm
- podman, distrobox

Exiting the VM is done by typing `exit` or pressing `ctrl-d`.

# how to build and adapt a VM

```
git clone https://github.com/acdh-oeaw/aivm-builder.git
cd aivm
```

\#TODO: submodules and /etc/nixos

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
the VM at `/mnt/aivm`

## linux

```
cd scripts/linux/
./build.sh
```

This script creates a shared folder on the host at `~/aivm` and is mounted into the VM at `/mnt/aivm`

