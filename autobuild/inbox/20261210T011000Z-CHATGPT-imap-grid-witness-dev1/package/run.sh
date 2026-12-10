#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$ALCHEMY_REPO_ROOT"
export REPO_ROOT
P="$REPO_ROOT/packages"
GRID="$P/rexxos_grid_emulator_v0.1-dev2"
IMAP="$P/oorexx_imap_v0.1-dev18"
export REXX_PATH="$IMAP/src"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export GRID_EVENTS="$WORK/events.log"
export GRID_WORK="$WORK"
echo "Exact accepted IMAP and grid sources: $IMAP $GRID"
rexx -v
bash "$GRID/bin/grid-emulator" "$ROOT/imap.scn" --quiet | tee "$WORK/out"
cat "$GRID_EVENTS"
python3 - "$GRID_EVENTS" <<'PY'
import re,sys
s=open(sys.argv[1]).read()
k=re.search(r'\bKILL (MI-[A-Z]+)',s)
p=re.search(r'PROMOTED: now RUNNING MAIL\.P1 at epoch 2 from committed step (\d+)',s)
assert k and p and k.start()<p.start() and 5<=int(p[1])<32, (k,p)
f=re.search(r'MAIL\.P1 steps 1-32 each committed once, run by ([^\n;]+)',s)
assert f and len(set(re.findall(r'MI-[A-Z]+',f[1])))>=2,f
assert 'NEW BACKUP for MAIL.P1' in s
assert 'PASS MAIL UK-RESIDENT transactions=32 idSum=528 receiptMask=4294967295' in s
assert 'AUDIT UK-RESIDENT items on non-UK MIs: 0' in s
assert 'REFUSED STORE-PROBE PROBE UK-RESIDENT' in s
print('PASS actual emulator: planned kill, nonzero takeover, all 32 IMAP transactions, new backup and denied US probe')
PY
