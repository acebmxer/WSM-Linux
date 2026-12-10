#!/usr/bin/env bash
# Builds the .rpm and .deb for a release inside a Fedora container. The release workflow runs this;
# to reproduce it locally (the output directory must be writable):
#   podman run --rm -v "$PWD:/src:ro" -v "$PWD/dist:/out" fedora:latest \
#       bash /src/packaging/ci/build-packages-fedora.sh 0.3.2 /out/WSML-x86_64.AppImage /out
# A beta's version is written 0.4.0~beta.1 (see packaging/build-packages.sh).
set -euo pipefail

dnf -y -q install --setopt=install_weak_deps=False rpm-build dpkg cpio tar >/dev/null
bash "$(dirname "${BASH_SOURCE[0]}")/../build-packages.sh" "$@"
