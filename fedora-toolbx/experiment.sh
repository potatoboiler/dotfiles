#!/usr/bin/env bash
# Create and enter a disposable experiment box: private home + full isolation.
# Usage: ./experiment.sh <name>
set -euo pipefail

NAME="${1:-}"
if [ -z "$NAME" ]; then
    echo "usage: $0 <name>" >&2
    exit 1
fi

IMAGE=localhost/fedora-dev:44
EXP_HOME="$HOME/.local/share/fedora-toolbx/experiments/$NAME"

mkdir -p "$EXP_HOME"

if distrobox list | awk -v name="$NAME" '$2 == name { found = 1 } END { exit !found }'; then
    echo "Box '$NAME' already exists — entering."
else
    distrobox create --name "$NAME" --image "$IMAGE" \
        --home "$EXP_HOME" --unshare-all --yes
fi

distrobox enter "$NAME"

echo
echo "Experiment ended. Wipe everything with:"
echo "  distrobox rm -f $NAME && rm -rf $EXP_HOME"
