# aivm

Nix configurations and host-side scripts for **disposable VMs that run coding agents**.
A VM is created from a base image, used, and discarded. The only state that survives it
is a folder shared in from the host and mounted at `/mnt/aivm`: that folder is the agent's
workspace and holds the files it is meant to work on.

This repo is the source for building those VMs; it is not itself that shared folder. The
share defaults to `aivm` in the user's home directory on the Windows variants, and is
whichever directory `scripts/linux/aivm.sh` is launched from on the Linux variant.

## Variants

Three target environments, each a NixOS system:

- **`linux`** — Incus VM on a Linux host. The agent runs as the unprivileged user `agent`
  (root reachable via `incus exec --env AIVM_ROOT_SHELL=1`); beyond that, isolation rests
  on the hypervisor boundary, so no mount/network restrictions are applied inside the VM.
- **`win`** — NixOS-WSL on a Windows host. The agent runs as the unprivileged user
  `agent`. WSL shares a kernel with Windows and provides interop, so every other boundary
  has to be established explicitly in the configuration.
- **`win_ai_lab`** — `win` plus NVIDIA GPU passthrough (using the Windows driver) and a
  CUDA llama.cpp server, exposed to OpenCode as a local model provider.

## Layout

    nix/all/             source of truth for every Nix module
    nix/linux/          ─┐
    nix/win/             ├ generated — do not edit
    nix/win_ai_lab/     ─┘
    nix/original/        reference configs extracted from a fresh VM
    scripts/all/         copy_to_custom.sh (regenerates the variant directories)
    scripts/linux/       host-side: build the base VM, create and enter session VMs
                         (sharing the launch directory in as /mnt/aivm)
    scripts/win/         host-side: build the WSL distribution
    scripts/win_ai_lab/  host-side: build the WSL distribution (GPU variant)
    test/                test fixtures

`nix/all` holds one file per concern, suffixed with the variants that use it (`-linux`,
`-win-win-ai-lab`, ...). `scripts/all/copy_to_custom.sh` clears the three variant
directories and copies the relevant subset in, renaming `configuration-<variant>.nix` to
`configuration.nix`. This filename-based templating is deliberate: the target is
`/etc/nixos`, which requires a flat directory of files, and Nix imports are relative
paths.

**Workflow: edit `nix/all/`, then run `scripts/all/copy_to_custom.sh` from its own
directory.** The variant directories are committed, so they have to be regenerated as
part of the same change. Edits made in them directly are overwritten on the next run.

## Design

**Agent configuration is a single Nix module, fully shared.** `nix/all/agents.nix` declares
an `options.agents` interface — instructions, which OpenCode package, extra model
providers — and renders one instructions string into the config locations of every
installed agent. There used to be per-variant `agents-*.nix` files on top of it; now that
every variant has the same unprivileged `agent` user (see below), nothing in it needs to
differ per variant, so those are gone. The one real per-platform difference that remains —
OpenCode's nixos-26.05 build segfaults at startup under WSL — is handled inside agents.nix
itself: it picks nixos-unstable's build automatically when that channel happens to be
registered (which only `win`/`win_ai_lab`'s build scripts do), rather than branching per
variant.

**The VM rebuilds itself.** `autobuild.nix` runs `nixos-rebuild switch` on every boot, from
`/etc/nixos` only. `linux` used to additionally import `/mnt/aivm/additions.nix` when that
file existed, so an agent could make a package change permanent by writing to the shared
folder; removed, since agent can write there and additions.nix is applied as root, that was
a way back to root on the next restart, undoing user-separation.nix entirely. Nothing
agent-writable is auto-applied on any variant now: a permanent change means editing this
repo's nix/all/ as the human.

**Agent vs root is shared; everything else is variant-specific and security-relevant.**
`nix/all/user-separation.nix` makes `agent` an unprivileged user with no way to root (no
sudo/doas/su, no wheel, no docker group) on every variant; `linux-isolation.nix` and
`windows-isolation-win-win-ai-lab.nix` import it and add how root stays reachable despite
that, variant-specific since Incus and WSL have no common mechanism for it. On
`win`/`win_ai_lab`, `windows-isolation-win-win-ai-lab.nix` additionally restricts access to
Windows and the LAN: interop disabled, Windows drives root-only, nftables rules, DNS
pinned. Its header documents the reasoning, the manual verification steps, and the gaps it
does not close. Read it before modifying it; several settings appear redundant but are not.

For the file-by-file breakdown of an installed WSL system and its first-time setup
sequence, see the header of `nix/all/configuration-base-win-win-ai-lab.nix`.

## Conventions

- **Line endings.** `.gitattributes` pins `*.nix` and `*.sh` to LF and `*.bat` to CRLF. A
  stray CR inside a Nix `''` string ends up in a generated shell script and breaks the
  build, which is why the Windows build script strips CRs from `*.nix`. Keep each file's
  endings uniform when editing.
- Commits go on the `agent` branch, never `main`.
- Commit subjects are usually `path: lowercase description`.
- Kept out of git: the host build's `.env`, plus the per-session `.aivm` and `.claude/`
  that `aivm.sh` creates in whichever directory it is launched from.
- The WSL variants cannot be evaluated from inside a `linux` VM, since they need
  `<nixos-wsl>`. There, `nix-instantiate --parse` is the available check.

## Maintaining this file

Update it only when the **architecture** changes: a new variant, a change to how configs
are generated or shared, a new module interface, a different isolation model, a new
top-level directory. Do not record completed work, fixes or decisions over time here —
this file describes the current structure, it is not a log. Git history is the log.
