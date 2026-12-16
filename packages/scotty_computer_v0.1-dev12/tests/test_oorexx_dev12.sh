#!/usr/bin/env bash
# Native dev12: the preauthorised policy through the real ooRexx Computer front and IntentionService.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 16 Dec 2026 (REQ-00012119).  No live SSH.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
T=$(mktemp -d)
cleanup() { pkill -KILL -f "$T/" 2>/dev/null || true; rm -rf -- "$T"; }
trap cleanup EXIT
export HOME="$T" XDG_CONFIG_HOME="$T/config"
rexx=${REXX_BIN:-rexx}
run() { "$rexx" "$root/Computer" "$*"; }
quiet() { set +e; out=$(run "$@" 2>&1); rc=$?; set -e; }
py=$(command -v python3)
mkdir -p "$T/kit/lib" "$T/work"
printf 'import sys\nprint("suite: 3 passed")\nsys.exit(0)\n' > "$T/kit/run_tests.py"
printf 'X = 1\n' > "$T/kit/lib/helper.py"

# 1. Register with --cwd and --pin-tree; grant preauthorised (preview then confirm).
quiet "job draft suite local --cwd $T/work --timeout 600 --pin-tree $T/kit -- $py $T/kit/run_tests.py"
[[ $rc == 3 && $out == *PINNED_TREES=* ]] || { echo "$out"; exit 1; }
tok=$(printf '%s\n' "$out" | sed -nE 's/.*job approve ([a-zA-Z0-9_-]{32}) -- .*/\1/p' | head -1)
quiet "job approve $tok -- $py $T/kit/run_tests.py"
act=$(printf '%s\n' "$out" | sed -n 's/^NOT REGISTERED until: Computer confirm //p')
quiet "confirm $act"
[[ $rc == 0 && $out == *JOB_REGISTERED* ]] || { echo "$out"; exit 1; }
quiet 'job help'
[[ $out == *'REUSE: Computer job policy NAME preauthorised'* ]] || { echo "$out"; exit 1; }
quiet 'job policy suite preauthorised'
[[ $rc == 3 && $out == *'CHECK script-pin PASS'* && $out == *'CHECK cwd PASS'* ]] || { echo "$out"; exit 1; }
g=$(printf '%s\n' "$out" | sed -n 's/^Computer confirm //p')
quiet "confirm $g"
[[ $rc == 0 && $out == *'mode=preauthorised grant=grant-'* ]] || { echo "$out"; exit 1; }

# 2. Unattended run with a caller label: no token, PASS, receipt carries policy, grant and caller.
set +e; out=$(COMPUTER_CALLER="ALCHEMYTEST REQ-NATIVE" "$rexx" "$root/Computer" 'job run suite' 2>&1); rc=$?; set -e
[[ $rc == 0 && $out == *'JOB_POLICY_RUN name=suite policy=preauthorised'* && $out == *'CALLER=ALCHEMYTEST REQ-NATIVE'* && $out == *'RESULT status=EXITED rc=0'* ]] || { echo "$out"; exit 1; }
rid=$(printf '%s\n' "$out" | sed -n 's/^JOB_EXECUTE name=suite run_id=//p')
grep -q '"policy": "preauthorised"' "$T/config/scotty-computer/jobs/$rid.json"
grep -q '"caller": "ALCHEMYTEST REQ-NATIVE"' "$T/config/scotty-computer/jobs/$rid.json"

# 3. A file added to the pinned tree refuses the next run, naming the tree.
printf '' > "$T/kit/lib/new.py"
quiet 'job run suite'
[[ $rc == 4 && $out == *'POLICY_BINDING_CHANGED'* && $out == *'pinned trees'* ]] || { echo "$out"; exit 1; }
quiet 'job policy list'
[[ $out == *'state=BINDING_CHANGED(pinned trees)'* ]] || { echo "$out"; exit 1; }

# 4. Revoke at once; the next run previews.
quiet 'job policy suite manual'
[[ $rc == 0 && $out == *'revoked=preauthorised'* ]] || { echo "$out"; exit 1; }
rm "$T/kit/lib/new.py"
quiet 'job run suite'
[[ $rc == 3 && $out == *CONFIRM_RUN=* ]] || { echo "$out"; exit 1; }

# 5. The plan grammar reaches the plan handler through the front.
quiet 'job plan help'
[[ $out == *'POLICY: Computer job plan policy NAME preauthorised'* ]] || { echo "$out"; exit 1; }
grep -q '"action":"GRANT"' "$T/config/scotty-computer/policy-journal.jsonl"
grep -q '"action":"REVOKE"' "$T/config/scotty-computer/policy-journal.jsonl"
echo 'PASS native dev12 preauthorised policy'
