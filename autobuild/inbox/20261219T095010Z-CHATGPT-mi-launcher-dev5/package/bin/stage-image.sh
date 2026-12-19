#!/bin/sh
# R3: release images built in Jammy only. mi-image seal is the offline primitive.
set -eu
[ "$#" = 3 ] || { echo 'usage: stage-image.sh prepared-root output.tar runner-sha256' >&2; exit 64; }
. /etc/os-release
[ "${ID:-}" = ubuntu ] && [ "${VERSION_ID:-}" = 22.04 ] || { echo 'R3 requires Ubuntu 22.04 build host' >&2; exit 77; }
root=$(readlink -f -- "$1"); out=$(readlink -m -- "$2")
exec "$(dirname -- "$0")/mi-image" seal "$root" "$out" "$3"
