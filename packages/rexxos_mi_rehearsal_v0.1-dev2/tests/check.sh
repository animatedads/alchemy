#!/bin/sh
# Checks the package's files. If CANDIDATE3 names an unpacked candidate3 tree, also
# checks that every patch applies to a copy of it. Claude (Opus 5.5).
set -eu
cd "$(dirname "$0")/.."
sha256sum -c --quiet SHA256SUMS && echo "PASS checksums"
for p in patches/*.patch; do
  head -1 "$p" | grep -q '^--- grid/' || { echo "FAIL $p is not a patch against grid/"; exit 1; }
done
echo "PASS patch headers"
! grep -l 'decode-error\|INSTRUMENTATION' patches/*.patch || { echo "FAIL rehearsal instrumentation in a patch"; exit 1; }
echo "PASS no instrumentation in the patches"
grep -q 'REGISTERED' evidence/MN1-ED209T.json && grep -q 'REGISTERED' evidence/MN2-ED209T.json && echo "PASS both registration records say REGISTERED"
[ "$(grep -c HEARTBEAT-ACK evidence/mi-MN1-ED209T.log)" -ge 3 ] && [ "$(grep -c HEARTBEAT-ACK evidence/mi-MN2-ED209T.log)" -ge 3 ] && echo "PASS heartbeats acknowledged on both MIs"
grep -q REGISTERED evidence/units/MN1-ED209T.json && grep -q REGISTERED evidence/units/MN2-ED209T.json && echo "PASS installed path: both registration records say REGISTERED"
[ "$(grep -c HEARTBEAT-ACK evidence/units/mi-MN1-ED209T.log)" -ge 3 ] && [ "$(grep -c HEARTBEAT-ACK evidence/units/mi-MN2-ED209T.log)" -ge 3 ] && echo "PASS installed path: heartbeats acknowledged on both MIs"
grep -q '"crypto_provider":"foreign.openssl.crypto"' evidence/units/mi-MN1-ED209T.log && echo "PASS installed path: MI reports FAST crypto"
awk '/^start/{s=$2} /^end/{if ($2-s>2) bad=1} END{exit bad}' evidence/units/handler-times.txt && echo "PASS installed path: every MU request under 2 s"
if [ -n "${CANDIDATE3:-}" ] && [ -d "$CANDIDATE3/grid" ]; then
  T=$(mktemp -d); cp -a "$CANDIDATE3/." "$T/"
  for p in patches/*.patch; do (cd "$T" && patch -p0 --dry-run < "$OLDPWD/$p" >/dev/null) || { echo "FAIL $p does not apply"; exit 1; }; done
  rm -rf "$T"; echo "PASS patches apply to candidate3"
else
  echo "SKIP patch application (set CANDIDATE3 to an unpacked candidate3)"
fi
