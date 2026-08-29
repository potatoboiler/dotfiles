#!/usr/bin/env bash
# Build the fedora-dev image, create the distrobox, and enter it.
set -euo pipefail

IMAGE=localhost/fedora-dev:44
CONTAINER=fedora-dev
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

command -v distrobox >/dev/null 2>&1 || {
    echo "distrobox is not installed. Run: sudo dnf install -y distrobox" >&2
    exit 1
}

podman build -t "$IMAGE" -f "$DIR/Containerfiles/base-dev.Containerfile" "$DIR"

if distrobox list | grep -q "^${CONTAINER} "; then
    echo "Distrobox '$CONTAINER' already exists — entering."
else
    distrobox create --name "$CONTAINER" --image "$IMAGE" --yes
fi

distrobox enter "$CONTAINER"
