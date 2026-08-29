#!/usr/bin/env bash
# Bootstrap a new Fedora box for fedora-toolbx: host packages + VS Code config.
# Replicates this machine's setup on any Fedora 44 box.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Installing host packages (sudo will prompt)"
sudo dnf install -y distrobox podman-docker

if command -v code >/dev/null 2>&1; then
    echo "==> Installing VS Code Dev Containers extension"
    code --install-extension ms-vscode-remote.remote-containers

    # VS Code has no CLI/mechanism to merge a settings fragment into the User
    # settings file (only runtime scope layering, Profiles, and Settings Sync),
    # so merge the repo fragment in: per-key overlay, fragment wins, everything
    # else in the local file is preserved.
    echo "==> Merging vscode/settings.json into VS Code User settings"
    FRAGMENT="$DIR/vscode/settings.json" python3 - <<'EOF'
import json, os
src = os.environ["FRAGMENT"]
dst = os.path.expanduser("~/.config/Code/User/settings.json")
with open(src) as f:
    fragment = json.load(f)
os.makedirs(os.path.dirname(dst), exist_ok=True)
data = {}
if os.path.exists(dst):
    with open(dst) as f:
        data = json.load(f)
changed = {k: v for k, v in fragment.items() if data.get(k) != v}
data.update(fragment)
with open(dst, "w") as f:
    json.dump(data, f, indent=4)
    f.write("\n")
print("  set/updated:", ", ".join(sorted(changed)) or "(already up to date)")
EOF
else
    echo "==> VS Code CLI not found — install VS Code + the Dev Containers extension,"
    echo "    and set User setting \"dev.containers.dockerPath\": \"podman\"."
fi

echo "==> Done. Next: ./create.sh   (build the image, create the box, enter it)"
