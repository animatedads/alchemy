#!/bin/sh
set -eu
[ "$#" -eq 1 ] || { echo 'Usage: verify_xtp_evidence.sh DIRECTORY' >&2; exit 2; }
cd "$1"
[ -f SHA256SUMS ] || { echo 'Incomplete evidence' >&2; exit 1; }
# Recompute fixed filenames so the manifest cannot select other paths.
actual=$(mktemp)
trap 'rm -f "$actual"' EXIT
sha256sum split.events failover.events fvey_xtp.events > "$actual"
cmp -s SHA256SUMS "$actual" || { echo 'Evidence checksum mismatch' >&2; exit 1; }
echo 'NELSON XTP evidence checksums PASS'
