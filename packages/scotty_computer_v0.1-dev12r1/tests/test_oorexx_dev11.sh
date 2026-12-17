#!/usr/bin/env bash
# Native dev11: killed controller -> orphan -> job stop; journalled plan with
# failure and rollback.  Real ooRexx Computer + IntentionService; no live SSH.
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

register() {  # register NAME SCRIPT
  quiet "job draft $1 local --timeout 30 -- $py $2"
  [[ $rc == 3 ]] || { echo "$out"; exit 1; }
  local tok; tok=$(printf '%s\n' "$out" | sed -nE 's/.*job approve ([a-zA-Z0-9_-]{32}) -- .*/\1/p' | head -1)
  quiet "job approve $tok -- $py $2"
  local act; act=$(printf '%s\n' "$out" | sed -n 's/^NOT REGISTERED until: Computer confirm //p')
  quiet "confirm $act"
  [[ $rc == 0 && $out == *JOB_REGISTERED* ]] || { echo "$out"; exit 1; }
}
step() {  # step NAME WORD RC
  printf 'import sys\nopen("%s/order.log","a").write("%s\\n")\nsys.exit(%s)\n' "$T" "$2" "$3" > "$T/$1.py"
  register "$1" "$T/$1.py"
}

# 1. Controller killed with SIGKILL while a job runs.
printf 'import time, pathlib\ntime.sleep(4)\npathlib.Path("%s/slow.done").write_text("x")\n' "$T" > "$T/slow.py"
register slow "$T/slow.py"
quiet 'job run slow'
[[ $rc == 3 && $out == *RUN_ID=computer-job-slow-* ]]
rid=$(printf '%s\n' "$out" | sed -n 's/^RUN_ID=//p')
ex=$(printf '%s\n' "$out" | sed -n 's/^CONFIRM_RUN=Computer confirm //p')
setsid "$rexx" "$root/Computer" "confirm $ex" > "$T/controller.out" 2>&1 &
ctl=$!
for _ in $(seq 1 100); do grep -q '"status": "RUNNING"' "$T/config/scotty-computer/jobs/inflight/$rid.json" 2>/dev/null && break; sleep 0.05; done
kill -KILL -- "-$ctl"
wait "$ctl" 2>/dev/null || true
quiet "job status $rid"
[[ $rc == 3 && $out == *RUN_STATE=ORPHANED* && $out == *CHILD_GROUP=ALIVE* ]] || { echo "$out"; exit 1; }
quiet 'job orphans'
[[ $rc == 3 && $out == *ORPHANS=1* ]]
quiet "job stop $rid"
[[ $rc == 3 && $out == *'NOT STOPPED'* ]]
stop=$(printf '%s\n' "$out" | sed -n 's/^Computer confirm //p')
quiet "confirm $stop"
[[ $rc == 0 && $out == *status=ABANDONED* ]] || { echo "$out"; exit 1; }
sleep 4.3
[[ ! -e $T/slow.done ]]
quiet "job explain $rid"
[[ $out == *'RESULT status=ABANDONED child_rc=-1'* ]]

# 2. Plan: step b fails, rollback runs undo jobs newest first.
step a a 0; step b b 3; step c c 0; step ua undo-a 0; step ub undo-b 0
quiet 'job plan draft p step a undo ua step b undo ub step c noundo'
[[ $rc == 3 && $out == *'NOTHING EXECUTED'* ]]
act=$(printf '%s\n' "$out" | sed -n 's/^NOT REGISTERED until: Computer confirm //p')
quiet "confirm $act"
[[ $rc == 0 && $out == *PLAN_REGISTERED* ]]
quiet 'job plan run p'
[[ $rc == 3 && $out == *'NOT EXECUTED'* ]]
prun=$(printf '%s\n' "$out" | grep -oE 'computer-plan-p-[a-f0-9]{16}' | head -1)
tok=$(printf '%s\n' "$out" | sed -n 's/^CONFIRM_PLAN=Computer confirm //p')
quiet "confirm $tok"
[[ $rc == 5 && $out == *'PLAN_STATE=FAILED at STEP 2'* ]] || { echo "$out"; exit 1; }
quiet "job plan status $prun"
[[ $rc == 3 && $out == *'PLAN_STATE=FAILED'* && $out == *"job plan rollback $prun"* ]]
quiet "job plan rollback $prun"
[[ $rc == 3 ]]
tok=$(printf '%s\n' "$out" | sed -n 's/^CONFIRM_ROLLBACK=Computer confirm //p')
quiet "confirm $tok"
[[ $rc == 0 && $out == *PLAN_STATE=ROLLED_BACK* ]] || { echo "$out"; exit 1; }
[[ $(tr '\n' ' ' < "$T/order.log") == 'a b undo-b undo-a ' ]] || { cat "$T/order.log"; exit 1; }
echo 'PASS native ooRexx dev11 killed-controller recovery and journalled plan rollback'
