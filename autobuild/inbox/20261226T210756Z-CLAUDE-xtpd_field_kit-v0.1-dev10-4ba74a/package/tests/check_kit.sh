#!/bin/sh
# Checks the field kit as published: the tarball's checksum, the checksums of every file
# inside it, the kit's own selftest, and the Auth signer's test (16 checks), all from a
# scratch unpack.  Claude (Fable 5.2).  Needs no root.
set -eu
cd "$(dirname "$0")/.."
sha256sum -c xtpd-field-kit-0.1-dev10.tar.gz.sha256
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT HUP INT TERM
tar -C "$W" -xzf xtpd-field-kit-0.1-dev10.tar.gz
(cd "$W/xtpd-0.1-dev3" && sha256sum -c --quiet SHA256SUMS) && echo "PASS every file in the kit matches SHA256SUMS"
env -i HOME="$W" "$W/xtpd-0.1-dev3/bin/selftest" | tail -1
cp tests/test_signer.rex "$W/xtpd-0.1-dev3/bin/"
out=$(env -i HOME="$W" TMPDIR="$W" "$W/xtpd-0.1-dev3/bin/kit-rexx" "$W/xtpd-0.1-dev3/bin/test_signer.rex" 2>&1) || true
echo "$out" | tail -4
echo "$out" | grep -q '^RESULT pass=16 fail=0$' || { echo "FAIL the Auth signer test"; exit 1; }
