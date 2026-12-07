#!/bin/sh
# Native qualification, NOT a deployer. No shared source modifications.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${OOREXX_RUNTIME_ROOT:?r13196 extracted usr/local}"
: "${WIRE3D_ROOT:?dev29.25 archive root}"
: "${INSTRUMENTATION_ROOT:?Instrumentation dev8 package root}"
: "${TIME_ROOT:?exact v0.10 src directory}"
: "${SECURED_PACKAGES_ROOT:?directory containing exact Git packages}"
export PATH="$OOREXX_RUNTIME_ROOT/bin:$PATH"
export LD_LIBRARY_PATH="$OOREXX_RUNTIME_ROOT/lib"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
python3 - "$ROOT" "$SECURED_PACKAGES_ROOT" "$TIME_ROOT" <<'PY'
import json,hashlib,sys,pathlib
r,p,t=map(pathlib.Path,sys.argv[1:])
pins=json.loads((r/'qualification/DEV4_PINS.json').read_text())
assert hashlib.sha256((t/'TimeValidityWindow.cls').read_bytes()).hexdigest()==pins['time']['sha256']
for f in pins['securedFiles']:
 b=(p/f['path'].removeprefix('packages/')).read_bytes()
 assert hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==f['sha'],f['path']
print('PASS exact native source pins (55 security files + Time v0.10)')
PY
export REXX_PATH="$TIME_ROOT:$OOREXX_RUNTIME_ROOT/bin"
rexx -v
if rexx "$ROOT/tests/repro_time_interval.rex" > "$TMP/time-original.log" 2>&1; then
  echo 'UNEXPECTED: original Time source passed; requalify before changing pins'; exit 1
fi
cat "$TMP/time-original.log"
grep -q 'does not understand message "LOWER="' "$TMP/time-original.log"
echo 'REPRODUCED original Time constructor fault'
if [ "${ALLOW_TIME_CANDIDATE:-0}" != 1 ]; then
  echo 'BLOCKED: approved estate correction needed; set ALLOW_TIME_CANDIDATE=1 only for isolated qualification'; exit 1
fi
cp "$TIME_ROOT/TimeValidityWindow.cls" "$TMP/"
patch -d "$TMP" -p1 < "$ROOT/qualification/patches/time-v010-readonly-init.patch"
echo 'c60b97ca4297bec8808bbe7cca9c742f687c478c31cb6344d06bd1aa128371ec  '"$TMP/TimeValidityWindow.cls" | sha256sum -c -
# Explicit ordered source paths; no loose inherited REXX_PATH.
P=''
for pkg in alchemy_secured_dispatch_v0.1-dev4/src oorexx_access_roles_v0.1-dev2/src oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_crypto_v0.8.5/src runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx institutional_policy_v0.8/src security_effect_v0.14/src wire_ui_server_v0.17/src; do
 P="$P:$SECURED_PACKAGES_ROOT/$pkg"
done
export REXX_PATH="$ROOT/src:$ROOT/tests:$TMP:$WIRE3D_ROOT/src:$INSTRUMENTATION_ROOT/src:$OOREXX_RUNTIME_ROOT/bin$P"
rexx "$ROOT/tests/repro_time_interval.rex"
rexx "$ROOT/tests/test_keynote_read_model.rex" "$TMP/world-noc.json"
python3 - "$TMP/world-noc.json" "$ROOT/web/noc/world-noc.json" <<'PY'
import json,sys
assert json.load(open(sys.argv[1]))==json.load(open(sys.argv[2]))
print('PASS native output equals bundled fixture semantically')
PY
rexx "$ROOT/tests/test_keynote_secured_read.rex"
node "$ROOT/tests/test_keynote_renderer.mjs"
echo 'PASS dev4 qualification fixture candidate; production admission NOT qualified'
