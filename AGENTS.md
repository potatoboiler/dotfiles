# AGENTS.md

Dotfiles for potatoboiler's machines. Plain git, no dotfile manager; topic directories (e.g. `fedora-toolbx/`).

## fedora-toolbx

Fedora dev-container environment (distrobox + podman + VS Code devcontainers). Full docs: `fedora-toolbx/README.md`.

- Images: `localhost/fedora-dev:44` (lean base — git, curl, ripgrep, jq, tmux), `localhost/python-dev:44` (adds uv/uvx)
- Containerfiles: `fedora-toolbx/Containerfiles/` — lean base + per-toolchain concern stacks (dnf groups commented out)
- Box: `distrobox create/enter fedora-dev`; VS Code attaches via Dev Containers → Attach to Running Container
- Scripts (thin wrappers over native podman/distrobox): `fedora-toolbx/setup-container.sh` (one-time host setup), `fedora-toolbx/create.sh` (build + create + enter), `fedora-toolbx/experiment.sh <name>` (disposable isolated box: private home + `--unshare-all`; wipe via `distrobox rm -f <name> && rm -rf ~/.local/share/fedora-toolbx/experiments/<name>`)`
- Nix evaluated for this role and declined (rationale in README)
