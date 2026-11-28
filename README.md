
# AIVM 

**\*work in progress\***

```
git clone https://github.com/acdh-oeaw/aivm.git
cd aivm
```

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

# integrate authentication tokens with environment variables

If you build yourself, and have authentication tokens that you want to integrate into the VM, either
set and export them as environment variables (e.g. on linux `export DHINFRA_API_KEY`, on windows
`$env:DHINFRA_API_KEY = <INSERT_TOKEN_HERE>`) or create a env file at `scripts/.env` (loaded by the
build script) with content like this:
```
CLAUDE_CODE_OAUTH_TOKEN=<INSERT_TOKEN_HERE>
DHINFRA_API_KEY=<INSERT_TOKEN_HERE>
```
**Don't save credentials in a different file and don't commit them at all cost!**

Alternatively, you can add a var into a pre-existing VM by entering the VM (not host!) and running
for example (as root; see "how to run" below for how to get a root shell):
```
echo 'export DHINFRA_API_KEY=<INSERT_TOKEN_HERE>' >> /etc/profile.local
```

# agent configuration

The folder `configs/` in this repo *is* the home directory of the VM's user `agent`: its
entire content is copied into `/home/agent/` while the VM is built. It holds the
configuration of the three agents, for example

```
configs/.claude/CLAUDE.md                 instructions Claude Code reads
configs/.pi/agent/models.json             pi's model providers
configs/.config/opencode/opencode.json    OpenCode's model providers
```

To change or add something, edit or place the file where it belongs *relative to the home
directory* and build the VM again. Inside a running VM these are ordinary files and can be
edited there as well, but those edits are gone together with the VM.

A folder that is supposed to exist but stay empty needs a `.gitkeep` file inside it (git
cannot store an empty folder); the marker file itself is removed again in the VM.

**Don't put credentials in here, it is a git repository** — see the section above for
tokens.

# linux

install incus: https://linuxcontainers.org/incus/docs/main/installing/#installing

## how to load a pre-built VM \#TODO

## how to build yourself

```
cd scripts/linux/
./build.sh
```

This script creates a shared folder on the host at `~/aivm` and is mounted into the VM at `/mnt/aivm`

## how to run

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

# windows (no gpu or local inference)

enable WSL: https://learn.microsoft.com/en-us/windows/wsl/install

## how to load a pre-built VM \#TODO

## how to build yourself

```
cd scripts\linux\
.\build.bat
```

This script creates a shared folder on the host at `C:\Users\<YOUR_USER>\aivm` and is mounted into 
the VM at `/mnt/aivm`

## how to run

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

# windows (gpu or local inference, foremost AI lab PCs) \#TODO

## how to load a pre-built VM

## how to build yourself

## how to run

# how to use the VM

Three pre-defined agents are available, to launch one, run either `claude`, `opencode`, or `pi`.

Exiting the VM is done by typing `exit` or pressing `ctrl-d`.

