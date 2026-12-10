# shellcheck shell=bash
# Sourced by the AppImage's AppRun (packaging/build-appimage.sh copies it to usr/share/wsml/fallback-libs.sh).
#
#   wsml_fallback_libs <dir>
#
# <dir> holds one subdirectory per bundled library, named after its soname and containing that file
# (usr/lib/wsml-fallback/libbz2.so.1.0/libbz2.so.1.0). Only the subdirectories whose library the system
# does not already provide are added to LD_LIBRARY_PATH, so a bundled library is a real fallback.
# Adding the whole bundle would not be one: the dynamic loader searches every LD_LIBRARY_PATH
# directory before the system's, so a bundled copy would win over the system's, and the bundled
# libspice-server.so.1 (built against OpenSSL 4) then stops QEMU on systems that ship OpenSSL 3.
#
# "Provides" is what ldconfig's cache lists for x86-64. Without ldconfig or its cache, every bundled
# library is added, as before.
wsml_fallback_libs() {
    local root="$1" ldconfig known dir soname
    ldconfig="$(command -v ldconfig 2>/dev/null || true)"
    [[ -n "$ldconfig" ]] || ldconfig=/sbin/ldconfig
    known=""
    if [[ -x "$ldconfig" ]]; then
        known="$("$ldconfig" -p 2>/dev/null | awk '/x86-64/ { print $1 }' || true)"
    fi
    for dir in "$root"/*/; do
        [[ -d "$dir" ]] || continue
        dir="${dir%/}"
        soname="${dir##*/}"
        if [[ -n "$known" && $'\n'"$known"$'\n' == *$'\n'"$soname"$'\n'* ]]; then
            continue
        fi
        LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$dir"
    done
    export LD_LIBRARY_PATH
}
