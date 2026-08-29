# Python dev box: the lean base + uv as the Python toolchain manager.
#
# Stacked on the base:  podman build -t localhost/python-dev:44 .
# Use for a box:        distrobox create --name py-dev --image localhost/python-dev:44
# Use as a devcontainer: point devcontainer.json's build.dockerfile here instead.
#
# uv manages Python itself (`uv python install 3.12`, `uv venv`, `uvx`), so no
# system python3/pip is needed. Pin the astral image tag for reproducibility.
FROM localhost/fedora-dev:44

COPY --from=ghcr.io/astral-sh/uv:latest /uv  /usr/local/bin/uv
COPY --from=ghcr.io/astral-sh/uv:latest /uvx /usr/local/bin/uvx
RUN uv --version && uvx --version

# Optional for building native extensions: dnf install -y gcc python3-devel
