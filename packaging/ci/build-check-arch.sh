#!/usr/bin/env bash
# Builds every WSML C++ target from a clean checkout inside an archlinux container and runs the
# CLI's help as a smoke test. The CI workflow runs this; to reproduce it locally:
#   podman run --rm -v "$PWD:/src:ro" archlinux:latest bash /src/packaging/ci/build-check-arch.sh
# The tree is copied first, so /src can be read-only. wsm_core_tests is built but not run: it needs
# /dev/kvm, /dev/udmabuf, a Vulkan GPU and a Wayland session, which a CI container does not have.
set -euo pipefail

pacman -Syu --noconfirm --needed \
    base-devel git cmake ninja pkgconf \
    gtk3 webkit2gtk-4.1 vulkan-headers vulkan-icd-loader wayland wayland-protocols \
    libxkbcommon libpng libpulse

id ci >/dev/null 2>&1 || useradd -m ci
rm -rf /home/ci/work
cp -a /src /home/ci/work
chown -R ci /home/ci/work

su ci -c '
    set -euo pipefail
    cd /home/ci/work
    cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
    cmake --build build -j"$(nproc)"
    for bin in wsml wsmld wsml-manager wsmllaunch wsm_core_tests; do
        test -x "build/bin/$bin" || { echo "missing build/bin/$bin" >&2; exit 1; }
    done
    build/bin/wsml help | head -1
'
