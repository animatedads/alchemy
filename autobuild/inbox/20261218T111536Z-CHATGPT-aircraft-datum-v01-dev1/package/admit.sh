#!/bin/sh
# The caller must authenticate the manifest independently.
set -eu
[ "$#" -eq 2 ] || { echo 'usage: sh admit.sh manifest.tsv dataset.tsv' >&2; exit 2; }
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v rexx >/dev/null || { echo 'native ooRexx required' >&2; exit 2; }
command -v sha256sum >/dev/null || { echo 'sha256sum required' >&2; exit 2; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -- "$1" "$tmp/manifest"
cp -- "$2" "$tmp/data"
digest=$(sha256sum "$tmp/data" | cut -d ' ' -f 1)
rexx "$root/src/AdmitAircraftDataset.rex" "$tmp/manifest" "$tmp/data" "$digest"
