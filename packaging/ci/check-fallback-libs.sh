#!/usr/bin/env bash
# Checks wsml_fallback_libs (packaging/appimage/fallback-libs.sh), the part of the AppImage's AppRun that
# decides which bundled libraries QEMU may load. The CI workflow runs this; to reproduce it locally
# (it only writes to a temporary directory):
#   podman run --rm -v "$PWD:/src:ro" fedora:latest bash /src/packaging/ci/check-fallback-libs.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=../appimage/fallback-libs.sh
source "$HERE/../appimage/fallback-libs.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

# A bundle with: a library the system has, one it lacks, one it has only for another ABI (x32), and one
# whose name merely starts like a system library's.
BUNDLE="$WORK/wsml-fallback"
for so in libpresent.so.1 libmissing.so.2 libx32only.so.1 libpresent.so.10; do
    mkdir -p "$BUNDLE/$so"
    : > "$BUNDLE/$so/$so"
done

# 1. Against a fixed ldconfig listing, so the result does not depend on the machine running this.
mkdir -p "$WORK/bin"
cat > "$WORK/bin/ldconfig" <<'STUB'
#!/bin/sh
echo "2 libs found in cache \`/etc/ld.so.cache'"
echo "	libpresent.so.1 (libc6,x86-64) => /usr/lib64/libpresent.so.1"
echo "	libx32only.so.1 (libx32) => /usr/libx32/libx32only.so.1"
STUB
chmod +x "$WORK/bin/ldconfig"

got="$(PATH="$WORK/bin:$PATH" LD_LIBRARY_PATH=/already/set bash -c '
    source "$1"; wsml_fallback_libs "$2"; printf "%s" "$LD_LIBRARY_PATH"' _ \
    "$HERE/../appimage/fallback-libs.sh" "$BUNDLE")"
want="/already/set:$BUNDLE/libmissing.so.2:$BUNDLE/libpresent.so.10:$BUNDLE/libx32only.so.1"
[[ "$got" == "$want" ]] || fail "stub ldconfig: got '$got', want '$want'"

# 2. Against this machine's real ldconfig: libc is always there, a made-up name never is.
mkdir -p "$WORK/real/libc.so.6" "$WORK/real/libwsml-not-a-real-lib.so.9"
: > "$WORK/real/libc.so.6/libc.so.6"
: > "$WORK/real/libwsml-not-a-real-lib.so.9/libwsml-not-a-real-lib.so.9"
got="$(env -u LD_LIBRARY_PATH bash -c 'source "$1"; wsml_fallback_libs "$2"; printf "%s" "$LD_LIBRARY_PATH"' _ \
    "$HERE/../appimage/fallback-libs.sh" "$WORK/real")"
[[ "$got" == "$WORK/real/libwsml-not-a-real-lib.so.9" ]] || fail "real ldconfig: got '$got'"

# 3. No bundle directory at all leaves the variable alone.
got="$(LD_LIBRARY_PATH=/already/set bash -c 'source "$1"; wsml_fallback_libs "$2"; printf "%s" "$LD_LIBRARY_PATH"' _ \
    "$HERE/../appimage/fallback-libs.sh" "$WORK/nothing-here")"
[[ "$got" == "/already/set" ]] || fail "empty bundle: got '$got'"

echo "fallback libs OK"
