#!/usr/bin/env bash
# Adversarial tests for rexxos_object_execution v0.1-dev1
# Usage: adversarial.sh <pkg_src_dir> <work_dir>
set -uo pipefail
pkgsrc=$1; base=$2
rm -rf "$base"; mkdir -p "$base"
waitfile(){ for ((i=0;i<500;i++)); do [[ -f "$1" ]] && return 0; sleep .02; done; echo "TIMEOUT $1"; return 1; }

setup(){ # mode srcdir
  run="$base/$1"; src=$2; pids=()
  mkdir -p "$run/fabric" "$run/submit"; ln -s "$src" "$run/submit/source"
}
start(){ local node=$1 role=$2 cap=$3; mkdir "$run/$node"; ln -s "$src" "$run/$node/source"
  (cd "$run/$node"; exec rexx source/runner.rex "$node" "$role" "maxobj=$cap" "$run/fabric") >"$run/$node/log" 2>&1 & last=$!; pids+=("$last"); }
submit(){ printf '%s\n' "$1" >"$run/fabric/topology"
  (cd "$run/submit"; exec rexx source/submit.rex "$run/fabric") >"$run/submit/log" 2>&1 & sub=$!; }
finish(){ for p in "${pids[@]}"; do kill -CONT "$p" 2>/dev/null; kill "$p" 2>/dev/null; done; wait 2>/dev/null; }

echo "=== A: hung node (SIGSTOP instead of SIGKILL)"
setup hang "$pkgsrc"
start Node1 LIVE 100; victim=$last; start Node2 LIVE 10000; start Node3 SPARE 10000
submit 3
waitfile "$run/fabric/ack.Node3.P1.1" >/dev/null
kill -STOP "$victim"; t0=$(date +%s)
wait "$sub"; rc=$?; t1=$(date +%s)
echo "submit rc=$rc after $((t1-t0))s"; tail -3 "$run/submit/log"
echo "Node3 promoted? $(grep -c PROMOTED "$run/Node3/log")"
finish

echo "=== B: checkpoint reader ignores epoch (stale writer after takeover)"
cat > "$base/epoch_probe.rex" <<'EOF'
parse arg root
f = .LocalFabric~new(root)
f~publish(root'/cp.P9.1','2 100 5250')   -- new owner, epoch 2
f~publish(root'/cp.P9.2','1 100 9999')   -- stale owner, epoch 1, writes later step
cp = f~checkpoint('P9',5)
say 'checkpoint step='cp[1] 'total='cp[2] 'epoch='cp[3]
if cp[3] < 2 then say 'FAIL stale epoch-1 write accepted after epoch-2 owner'
::requires 'Fabric.cls'
EOF
mkdir -p "$base/probe"
(cd "$pkgsrc"; rexx "$base/epoch_probe.rex" "$base/probe") 2>&1 | sed 's/^/  /'

echo "=== C: job whose state is not recomputable from (index, step)"
alt="$base/altsrc"; cp -r "$pkgsrc" "$alt"
# advance becomes history-dependent; restore codec unchanged
sed -i 's/obj~value = obj~value + 1/obj~value = (obj~value * 3 + 7) \/\/ 1000003/' "$alt/DemoJob.cls"
grep -n "obj~value =" "$alt/DemoJob.cls" | sed 's/^/  /'
setup recompute "$alt"
start Node1 LIVE 100; victim=$last; start Node2 LIVE 10000; start Node3 SPARE 10000
submit 3
waitfile "$run/fabric/ack.Node3.P1.1" >/dev/null
waitfile "$run/fabric/cp.P1.2" >/dev/null   # let Node1 commit a history-dependent step
kill -KILL "$victim"
wait "$sub"; rc=$?
echo "submit rc=$rc"; tail -3 "$run/submit/log" | sed 's/^/  submit: /'
tail -3 "$run/Node3/log" | sed 's/^/  Node3: /'
n3=$(pgrep -f "runner.rex Node3" >/dev/null && echo running || echo exited)
echo "Node3 process: $n3"
finish
echo "=== done"
