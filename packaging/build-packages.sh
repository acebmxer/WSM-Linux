#!/usr/bin/env bash
# Wraps a release WSML AppImage in an .rpm and a .deb, the way packaging/aur/wsml-bin wraps it for Arch:
#   packaging/build-packages.sh <version> <path to WSML-x86_64.AppImage> [output dir (default dist)]
# Writes <out>/wsml-<version>-1.x86_64.rpm and <out>/wsml_<version>-1_amd64.deb. Needs rpmbuild and
# dpkg-deb (Fedora: dnf install rpm-build dpkg). The AppImage is copied, never run or unpacked.
# A beta is given as <version>~beta.<n> (e.g. 0.4.0~beta.1): dnf and apt sort it below the release
# <version>, so the release replaces it. Its file names use "-beta.<n>" instead of the "~".
# The release workflow runs this through packaging/ci/build-packages-fedora.sh.
set -euo pipefail

# The AppImage's QEMU is built on current Arch Linux and needs this glibc or newer, so both packages
# refuse to install on an older system instead of installing something that cannot start the VM.
# Recheck on each release:  objdump -T <qemu-system-x86_64 from the AppImage> | grep -o 'GLIBC_[0-9.]*' | sort -V | tail -1
MIN_GLIBC="2.43"

VERSION="${1:?version, e.g. 0.3.2}"
APPIMAGE="${2:?path to WSML-x86_64.AppImage}"
OUT="${3:-dist}"
[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+)*(~beta\.[0-9]+)?$ ]] || { echo "bad version: $VERSION" >&2; exit 2; }
FILE_VERSION="${VERSION/\~/-}"
[[ -f "$APPIMAGE" ]] || { echo "no such file: $APPIMAGE" >&2; exit 2; }
for tool in rpmbuild dpkg-deb; do
    command -v "$tool" >/dev/null || { echo "$tool is required (Fedora: dnf install rpm-build dpkg)" >&2; exit 2; }
done

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(dirname "$HERE")"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)"
APPIMAGE="$(cd "$(dirname "$APPIMAGE")" && pwd -P)/$(basename "$APPIMAGE")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# deps <rpm|deb> <requires|recommends>: package names from depends.txt, one per line
deps() { awk -v f="$1" -v k="$2" '$1 == f && $2 == k { print $3 }' "$HERE/native/depends.txt"; }

# stage <dir> <package manager's remove command>: the files both packages install
stage() {
    local dir="$1" remove_cmd="$2"
    install -Dm755 "$APPIMAGE" "$dir/opt/wsml/WSML-x86_64.AppImage"

    # Running the AppImage itself (not an extracted copy) keeps $APPIMAGE pointing at a stable path,
    # which the launchers WSML writes for Mac apps rely on. WSML_PACKAGE and WSML_PACKAGE_REMOVE make
    # the setup window tell the user how to remove the program with their package manager.
    install -Dm755 /dev/stdin "$dir/usr/bin/wsml" <<WRAP
#!/bin/sh
export WSML_PACKAGE=wsml
export WSML_PACKAGE_REMOVE='$remove_cmd'
exec /opt/wsml/WSML-x86_64.AppImage "\$@"
WRAP

    install -Dm644 /dev/stdin "$dir/usr/share/applications/wsml.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=WSML
GenericName=Subsystem for macOS on Linux
Comment=Run macOS apps in their own windows on Linux
Exec=wsml
Icon=wsml
Terminal=false
Categories=System;Emulator;
StartupWMClass=wsml
DESKTOP

    install -Dm644 "$ROOT/assets/brand/wsm-256.png" "$dir/usr/share/icons/hicolor/256x256/apps/wsml.png"
}

# ---- .rpm ----
RPM_STAGE="$WORK/rpm-stage"
stage "$RPM_STAGE" "sudo dnf remove wsml"
install -Dm644 "$ROOT/LICENSE" "$RPM_STAGE/usr/share/licenses/wsml/LICENSE"
install -Dm644 "$ROOT/NOTICE" "$RPM_STAGE/usr/share/licenses/wsml/NOTICE"

{
    deps rpm requires | sed 's/^/Requires:       /'
    deps rpm recommends | sed 's/^/Recommends:     /'
} > "$WORK/rpm-depends.txt"
sed -e "s/@VERSION@/$VERSION/" -e "s/@MIN_GLIBC@/$MIN_GLIBC/" \
    -e "/@DEPENDS@/{r $WORK/rpm-depends.txt" -e 'd}' \
    "$HERE/native/wsml.spec" > "$WORK/wsml.spec"

rpmbuild -bb --quiet "$WORK/wsml.spec" \
    --define "_topdir $WORK/rpmbuild" \
    --define "stage $RPM_STAGE" \
    --define "_rpmdir $OUT" \
    --define "_rpmfilename wsml-${FILE_VERSION}-1.x86_64.rpm"

# ---- .deb ----
DEB_STAGE="$WORK/deb-stage"
stage "$DEB_STAGE" "sudo apt remove wsml"
install -Dm644 "$ROOT/LICENSE" "$DEB_STAGE/usr/share/doc/wsml/copyright"
install -Dm644 "$ROOT/NOTICE" "$DEB_STAGE/usr/share/doc/wsml/NOTICE"

join_csv() { paste -sd, - | sed 's/,/, /g'; }
DEB_DEPENDS="$( { echo "libc6 (>= $MIN_GLIBC)"; deps deb requires; } | join_csv)"
DEB_RECOMMENDS="$(deps deb recommends | join_csv)"
mkdir -p "$DEB_STAGE/DEBIAN"
cat > "$DEB_STAGE/DEBIAN/control" <<CONTROL
Package: wsml
Version: $VERSION-1
Architecture: amd64
Maintainer: WSML release bot <wsml-release@users.noreply.github.com>
Section: utils
Priority: optional
Installed-Size: $(du -sk --exclude=DEBIAN "$DEB_STAGE" | cut -f1)
Depends: $DEB_DEPENDS
Recommends: $DEB_RECOMMENDS
Homepage: https://github.com/akitaonrails/WSM-Linux
Description: Subsystem for macOS on Linux: run Mac apps in their own Wayland windows
 WSML runs macOS apps in their own Wayland windows on Linux, in a KVM virtual
 machine with GPU acceleration through Vulkan. This package installs the
 release AppImage under /opt/wsml with a wsml command, an application menu
 entry and an icon.
CONTROL
# The AppImage is already compressed; xz level 1 keeps the build fast without growing the file.
dpkg-deb --root-owner-group -Zxz -z1 --build "$DEB_STAGE" "$OUT/wsml_${FILE_VERSION}-1_amd64.deb"

ls -l "$OUT/wsml-${FILE_VERSION}-1.x86_64.rpm" "$OUT/wsml_${FILE_VERSION}-1_amd64.deb"
