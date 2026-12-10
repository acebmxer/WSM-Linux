#!/usr/bin/env bash
# The WSML version lives in CMakeLists.txt and is repeated in the three places the program shows it.
#   packaging/ci/version.sh                 prints the version, after checking all four agree
#   packaging/ci/version.sh stamp <label>   writes <label> (e.g. 0.4.0-beta.2) into the three places
#                                           the program shows, so a beta build reports its beta number
# The release workflow runs this; stamping is only done in its throwaway checkout, never committed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
cd "$ROOT"

version="$(sed -n 's/^project(WSML VERSION \([0-9.]*\) .*/\1/p' CMakeLists.txt)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "no version found in CMakeLists.txt" >&2; exit 1; }

# <file> <text before the version> <text after it>, as fixed strings
SHOWN=(
    "src/wsm-runtime/src/wsm_cli.cpp|(CLI v|)"
    'src/wsm-runtime/src/wsmd.cpp|\"version\":\"|\"'
    "src/wsm-manager/index.html|<span id=\"about\">WSML | ·"
)

for entry in "${SHOWN[@]}"; do
    IFS='|' read -r file before after <<<"$entry"
    if ! grep -qF -- "$before$version$after" "$file"; then
        echo "$file does not show version $version (CMakeLists.txt); set the same version in both" >&2
        exit 1
    fi
done

case "${1:-}" in
    "")
        echo "$version"
        ;;
    stamp)
        label="${2:?label, e.g. $version-beta.1}"
        [[ "$label" =~ ^$version(-beta\.[0-9]+)?$ ]] || { echo "bad label for $version: $label" >&2; exit 2; }
        for entry in "${SHOWN[@]}"; do
            IFS='|' read -r file before after <<<"$entry"
            # Fixed-string replace: perl's \Q...\E quotes the dots and brackets in the version text.
            OLD="$before$version$after" NEW="$before$label$after" \
                perl -0pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/' "$file"
            grep -qF -- "$before$label$after" "$file" || { echo "stamping $file failed" >&2; exit 1; }
        done
        echo "stamped $label"
        ;;
    *)
        echo "usage: $0 [stamp <label>]" >&2
        exit 2
        ;;
esac
