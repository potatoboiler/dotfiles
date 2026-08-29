# Fedora 44 base dev box.
#
# One image, three consumers:
#   1. distrobox:            distrobox create --name fedora-dev --image localhost/fedora-dev:44
#   2. VS Code Dev Container: .devcontainer/devcontainer.json (template alongside this file)
#   3. plain podman:          podman run --rm -it localhost/fedora-dev:44
#
# NOTE: deliberately no USER instruction. distrobox-init must run as root to
# inject the host user at first enter; the devcontainer side runs as root with
# --userns=keep-id (container root maps to the host user).
FROM registry.fedoraproject.org/fedora-toolbox:44

# Lean base: just CLI basics. Languages/toolchains come from stacked concern
# images (see python-dev.Containerfile) or `dnf install` inside the box.
RUN dnf -y install \
        git \
        curl \
        ripgrep \
        jq \
        tmux \
 && dnf clean all \
 && rm -rf /var/cache/dnf

# Optional: the C build toolchain (Fedora's build-essential equivalent) — only
# if you build C/C++ in the box. ~270 MB of packages; uncomment to include:
#   RUN dnf -y --setopt=group_package_types=mandatory,default group install \
#           development-tools \
#           c-development
#   (development-tools -> git, patch, subversion, doxygen, systemtap; c-development
#    -> gcc, gcc-c++, make, autoconf, automake, bison, flex, binutils, gdb,
#       glibc-devel, libtool, pkgconf, valgrind, ...)
