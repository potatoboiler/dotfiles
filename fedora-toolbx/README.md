# fedora-toolbx

A Fedora dev environment on Fedora: a **lean base image** with toolchains added as
**concern images** stacked on it. One environment, two consumers:

- **distrobox** — a mutable Fedora 44 box for terminal work; VS Code attaches to it (daily driver)
- **VS Code Dev Containers** — the same image family as a devcontainer, for reproducible per-project environments

The spirit of dev containers: tools are declared in files (`Containerfiles/`), the
environment is disposable, and `dnf` is available inside for anything else.

> Nix was evaluated for this role (works on Fedora via the [Determinate installer](https://github.com/DeterminateSystems/nix-installer); `thrix/nix-toolbox:44` exists) and declined — containers only.

## Host prerequisites

```bash
sudo dnf install -y distrobox podman-docker
```

- podman (rootless) ships with Fedora Workstation.
- `podman-docker` provides the `docker` CLI shim some tools expect. Never install `docker-cli` — it conflicts.
- VS Code: install the **Dev Containers** extension and set `"dev.containers.dockerPath": "podman"` in **User** settings (workspace scope is ignored).
- `./setup-container.sh` does all of this for a fresh box.

## Quick start

```bash
./create.sh          # build the base image, create the box, enter it
```

Inside the box you are your host user with passwordless `sudo`, your `$HOME` is mounted, and `dnf install` works for anything extra.

## Workflow & native commands

```
Containerfile  →  image  →  box  →  enter
  (declared)     (built)   (created)  (live)
```

Declare tools in `Containerfiles/`, build an image, create a mutable box from it, live inside. The scripts above are thin wrappers — the native commands are:

| Task | Command |
|---|---|
| Build base image | `podman build -t localhost/fedora-dev:44 -f Containerfiles/base-dev.Containerfile .` |
| Build a concern image | `podman build -t localhost/python-dev:44 -f Containerfiles/python-dev.Containerfile .` |
| Create a box | `distrobox create --name fedora-dev --image localhost/fedora-dev:44` |
| Enter a box | `distrobox enter fedora-dev` |
| One-off command in a box | `distrobox enter fedora-dev -- bash -c 'git log --oneline -5'` |
| List / remove boxes | `distrobox list` · `distrobox rm -f fedora-dev` |
| Ephemeral throwaway container | `podman run --rm -it <image> bash` |
| Transfer an environment | `podman save <image> \| gzip > img.tar.gz` → `podman load < img.tar.gz` |

Authoritative references: [distrobox.it](https://distrobox.it), `man distrobox`, `man podman`.

## Daily workflow: VS Code attach (Path A)

1. Keep the box running — `distrobox enter fedora-dev` in a terminal.
2. VS Code → Command Palette → **Dev Containers: Attach to Running Container** → pick `fedora-dev`.
3. VS Code installs its server inside the box once, then the editor runs inside it. Every `dnf install` you make in the box's terminal is immediately visible to the IDE. (Helper: `vscode-distrobox fedora-dev <path>` from distrobox's extras.)

Attach mode runs the mutable box as-is — no `devcontainer.json` lifecycle, no Features. That's the point: live in the box, IDE follows.

## Reproducible per-project flow: devcontainer rebuild (Path B)

Copy `.devcontainer/devcontainer.json` into `<project>/.devcontainer/` and `Containerfiles/` into the project root, then **Dev Containers: Reopen in Container** — a fresh environment per project, built from the declared files. The container runs as root mapped to your host user (`--userns=keep-id`), project mounted at `/workspace` (SELinux via the `,Z` mount option). Swap `build.dockerfile` for a concern image (e.g. `python-dev.Containerfile`) to add a toolchain. Projects that shouldn't rebuild can use `"image": "localhost/fedora-dev:44"` with the same `runArgs` and mounts.

## Concern images

Stack a toolchain onto the lean base instead of fattening it:

```bash
podman build -t localhost/python-dev:44 -f Containerfiles/python-dev.Containerfile .
distrobox create --name py-dev --image localhost/python-dev:44
```

- `python-dev.Containerfile` — **uv** (and `uvx`) copied from its official image; Pythons come from uv itself (`uv python install 3.12`), no system python3/pip.

## Experiments: disposable, isolated boxes

For trying things without fear — installs, builds, worktrees — fully isolated from your real home and the host, wiped in two commands. Each experiment gets its own private home and its own namespaces:

```bash
./experiment.sh exp1          # wrapper: create + enter
# native equivalent:
distrobox create --name exp1 --image localhost/fedora-dev:44 \
  --home ~/.local/share/fedora-toolbx/experiments/exp1 --unshare-all --yes
distrobox enter exp1
```

Isolated: home dir, network namespace (host's IP not used inside), PID/IPC namespaces, host `/dev`/`/sys`, host groups. Still works: your user with passwordless sudo, git, GUI apps, outbound internet. Shared with the host and other experiments: only the immutable image layers.

Wipe everything:

```bash
distrobox rm -f exp1 && rm -rf ~/.local/share/fedora-toolbx/experiments/exp1
```

If a dev server inside the box must be reachable from the host, add `--publish 3000:3000` to the create command.

## What's inside

The lean base is deliberately small:

- git, curl, ripgrep, jq, tmux
- sudo + wheel (from the fedora-toolbox base), dnf for everything else

The C build toolchain (gcc, g++/cpp, make, autoconf, automake, bison, flex, binutils, gdb, glibc-devel, libtool, valgrind — Fedora's build-essential equivalent, ~270 MB) is documented as a commented block in `base-dev.Containerfile`; uncomment it only if you build C/C++.

## Design notes

- **Base is `registry.fedoraproject.org/fedora-toolbox:44`**, not plain `fedora:44` — it ships sudo + wheel preconfigured and the toolbox labels distrobox expects.
- **No `USER` in the Containerfile** — distrobox-init must run as root to inject the host user at first enter; the devcontainer relies on `--userns=keep-id`.
- **The built image is the lockfile** — dnf has none; a built image is a frozen snapshot. Rebuilds from the same Containerfile are deterministic enough for one person.
- **Pinned `:44` tag** — bump to the new release tag on Fedora upgrades.

## Replicating on another Fedora box

```bash
git clone <this repo> && cd fedora-toolbx
./setup-container.sh   # host packages + VS Code config (sudo once)
./create.sh            # build the image, create the box, enter it
```

Carry the exact environment (including everything installed since) with `podman save localhost/fedora-dev:44 | gzip > fedora-dev-44.tar.gz` on one box and `podman load` on the other — or push to a registry. The host surface is two dnf packages, one VS Code setting, one extension.

Escalation path: if the *host* config ever grows (services, kernel modules, many machines), Nix (home-manager) or NixOS becomes worth it — the fedora-dev image and distrobox work unchanged there (distrobox is packaged for NixOS).

## Gotchas

- **Host environment leaks** — noise at every shell start in the box:
  - `environment-modules` (host `/etc/profile.d/modules.sh`) exports bash functions (`BASH_FUNC_module%%` etc.) that leak into the container and fail to re-parse: `/bin/sh: module: line 1: syntax error: unexpected end of file from '{'`. Enter cleanly with `env -u 'BASH_FUNC_module%%' -u 'BASH_FUNC_ml%%' -u 'BASH_FUNC__module_raw%%' distrobox enter fedora-dev`.
  - Any unconditional `source` in `~/.bashrc` pointing at host-only paths (e.g. Xilinx `/opt/xilinx/xrt/setup.sh`) fails inside the box, which shares `$HOME`. Guard with `[ -f /path/script ] && source /path/script`.
- Attach mode requires the box to be **running**; the first attach downloads the VS Code server into the box (internet needed once; re-downloaded if you recreate the box).
- Workspace unreadable in devcontainer mode → check `--userns=keep-id` in `runArgs` and the `,Z` mount flag; `chcon -R -t container_file_t <project>` for SELinux denials.
- `forwardPorts` doesn't publish with podman → add `"runArgs": ["--publish=3000:3000"]`.
- `sudo` prompts inside the box → ensure `/etc/sudoers.d/90-distrobox` has `%wheel ALL=(ALL) NOPASSWD: ALL`.
- "subuid" exhaustion errors → inspect `/etc/subuid`; `podman system migrate`.

## Verification

```bash
podman build -t localhost/fedora-dev:44 -f Containerfiles/base-dev.Containerfile .
podman run --rm localhost/fedora-dev:44 bash -c 'git --version && rg --version && jq --version'
podman build -t localhost/python-dev:44 -f Containerfiles/python-dev.Containerfile .
podman run --rm localhost/python-dev:44 bash -c 'uv --version && uvx --version && uv python install 3.12 && uv python list'
distrobox create --name fedora-dev --image localhost/fedora-dev:44 --yes
distrobox enter fedora-dev -- bash -c 'whoami && sudo -n true && dnf --version | head -1'
```
