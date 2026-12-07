#!/usr/bin/env bash
# rehearse_units.sh SECONDS -- run the installed release exactly as its systemd units do:
# EnvironmentFile=/etc/rexxos-grid/host.env and the ExecStart lines of rexxos-mu-l2,
# rexxos-mu-queue and rexxos-mi@MN1/MN2, inside network namespace "mu".
# Architecture: Tom Dyer. MU/MI code: ChatGPT. Rehearsal: Claude (Opus 5.5).
set -u
SECS=${1:-150}
R=/home/claude/g5/mi/units-$(date +%H%M%S); mkdir -p "$R"
ENVV=$(grep -E '^[A-Z_]+=' /etc/rexxos-grid/host.env | tr '\n' ' ')
B=/opt/rexxos-grid/current/bin
MU=$(sed -n 's/^GRID_MU_ID=//p' /etc/rexxos-grid/host.env)
ip netns del mu 2>/dev/null; ip netns add mu; ip netns exec mu ip link set lo up
run() { ip netns exec mu env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin $ENVV "$@"; }
echo "== rexxos-mu-l2: $B/prepare_l2.sh" | tee "$R/steps.log"
run $B/prepare_l2.sh >> "$R/steps.log" 2>&1; echo "rc=$?" >> "$R/steps.log"
echo "== rexxos-mu-queue: $B/run_mu_foreground.sh queue" >> "$R/steps.log"
run $B/run_mu_foreground.sh queue > "$R/mu-queue.log" 2>&1 &
Q=$!
sleep 3
P=""
for n in MN1 MN2; do
  N=$n-${MU#MU-}
  echo "== rexxos-mi@$N: $B/run_mi_foreground.sh $N" >> "$R/steps.log"
  run $B/run_mi_foreground.sh "$N" > "$R/mi-$N.log" 2>&1 &
  P="$P $!"
done
sleep "$SECS"
kill $P $Q 2>/dev/null; sleep 1; pkill -f qemu-system-x86_64 2>/dev/null
ip netns pids mu | xargs -r kill 2>/dev/null
echo "$R"
