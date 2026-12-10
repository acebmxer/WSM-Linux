#!/usr/bin/env bash
# Builds the .rpm and .deb around a stand-in AppImage inside a Fedora container and checks what they
# contain and require. The CI workflow runs this; to reproduce it locally:
#   podman run --rm -v "$PWD:/src:ro" fedora:latest bash /src/packaging/ci/check-packages-fedora.sh
# Nothing here installs or runs the packages: the stand-in is not a real AppImage. Installing them is
# tested by hand on each supported release (README, Installing).
set -euo pipefail

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
printf '#!/bin/sh\nexit 0\n' > "$WORK/WSML-x86_64.AppImage"

bash /src/packaging/ci/build-packages-fedora.sh 9.8.7 "$WORK/WSML-x86_64.AppImage" "$WORK/out"

RPM="$WORK/out/wsml-9.8.7-1.x86_64.rpm"
DEB="$WORK/out/wsml_9.8.7-1_amd64.deb"
fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { # expect <what> <text> <pattern>
    grep -qE -- "$3" <<<"$2" || fail "$1: no match for '$3' in:"$'\n'"$2"
}

rpm_files="$(rpm -qpl "$RPM")"
deb_files="$(dpkg-deb -c "$DEB")"
for f in /opt/wsml/WSML-x86_64.AppImage /usr/bin/wsml /usr/share/applications/wsml.desktop \
         /usr/share/icons/hicolor/256x256/apps/wsml.png; do
    expect "rpm files" "$rpm_files" "^${f}\$"
    expect "deb files" "$deb_files" " \.${f}\$"
done
expect "rpm licence" "$rpm_files" '^/usr/share/licenses/wsml/LICENSE$'
expect "rpm notice" "$rpm_files" '^/usr/share/licenses/wsml/NOTICE$'
expect "deb licence" "$deb_files" ' \./usr/share/doc/wsml/copyright$'
expect "deb notice" "$deb_files" ' \./usr/share/doc/wsml/NOTICE$'

# Both packages refuse systems older than the AppImage's QEMU can run on, and pull in the GTK stack.
expect "rpm requires" "$(rpm -qpR "$RPM")" '^glibc >= [0-9.]+$'
expect "rpm requires" "$(rpm -qpR "$RPM")" '^webkit2gtk4\.1$'
expect "rpm requires" "$(rpm -qpR "$RPM")" '^openssh-clients$'
expect "deb depends" "$(dpkg-deb -f "$DEB" Depends)" 'libc6 \(>= [0-9.]+\)'
expect "deb depends" "$(dpkg-deb -f "$DEB" Depends)" 'libwebkit2gtk-4\.1-0'
expect "deb depends" "$(dpkg-deb -f "$DEB" Depends)" 'openssh-client'

# The command runs the installed AppImage and tells the setup window how to remove the package.
rpm2cpio "$RPM" | cpio -i --to-stdout ./usr/bin/wsml 2>/dev/null > "$WORK/wsml.rpm"
dpkg-deb --fsys-tarfile "$DEB" | tar -xO ./usr/bin/wsml > "$WORK/wsml.deb"
expect "rpm wrapper" "$(cat "$WORK/wsml.rpm")" "^export WSML_PACKAGE_REMOVE='sudo dnf remove wsml'$"
expect "deb wrapper" "$(cat "$WORK/wsml.deb")" "^export WSML_PACKAGE_REMOVE='sudo apt remove wsml'$"
for w in "$WORK/wsml.rpm" "$WORK/wsml.deb"; do
    expect "wrapper" "$(cat "$w")" '^exec /opt/wsml/WSML-x86_64\.AppImage "\$@"$'
    sh -n "$w" || fail "wrapper is not valid shell"
done

echo "packages OK"
