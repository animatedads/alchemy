#!/usr/bin/env bash
# rehearse_mi.sh STAGE NODE [SECONDS] -- one MU and one MI of machine-install candidate3,
# in network namespace "mu", with a local TEST authority (never estate keys).
# Uses candidate3's own prepare_l2.sh, grid_mu_xtp_server.sh and run_mi_foreground.sh.
# Architecture: Tom Dyer. MU/MI code: ChatGPT (candidates 1-3). Rehearsal: Claude (Opus 5.5).
set -u
STAGE=${1:?staging tree from build_host.sh}; NODES=${2:-MN1-ED209T}; SECS=${3:-240}; NODE=${NODES%% *}
H=/home/claude/g5/mi; G=$H/work/grid; A=$H/test-authority; MU=MU-ED209T
R=$H/run-$(date +%H%M%S); mkdir -p "$R"
export GRID_AUTHORITY=$A GRID_MU_ID=$MU
ip netns del mu 2>/dev/null; ip netns add mu
ip netns exec mu ip link set lo up
echo "== L2" | tee "$R/steps.log"
ip netns exec mu env GRID_AUTHORITY=$A GRID_MU_ID=$MU bash "$G/installer/prepare_l2.sh" 2>&1 | tee -a "$R/steps.log"
ip netns exec mu ip -br link | tee -a "$R/steps.log"

echo "== MU queue server" | tee -a "$R/steps.log"
mkdir -p "$R/mu-root"; chmod 700 "$R/mu-root"
ip netns exec mu env -i PATH=/usr/local/bin:/usr/bin:/bin HOME=/root \
  GRID_ROOT="$R/mu-root" GRID_MU_ID=$MU GRID_XTP_INTERFACE=rexxos-xtp0 GRID_ID=REXXOS-GRID-1 \
  GRID_MU_ADMISSION_MANIFEST="$A/mus/$MU/admission.manifest" GRID_AUTHORITY="$A" \
  QF_XTP_PACKAGE_ROOT="$G" QF_XTP_BIN="$G/xtp/qf-xtp-rpc" REXX=/usr/local/bin/rexx \
  LD_LIBRARY_PATH="$G/xtp/upstream-dev18/lib:$G/deps/fast/native" \
  bash "$G/scripts/grid_mu_xtp_server.sh" > "$R/mu.log" 2>&1 &
MUPID=$!
sleep 2
ip netns exec mu tcpdump -i rexxos-xtp0 -nn -e -s 160 'ether proto 0x817d' -w "$R/bridge.pcap" > /dev/null 2>&1 &
TD1=$!
TAP=$(sed -n 's/^GRID_TAP=//p' "$A/nodes/$NODE/node.env")
ip netns exec mu tcpdump -i "$TAP" -nn -e -s 160 'ether proto 0x817d' -w "$R/tap.pcap" > /dev/null 2>&1 &
TD2=$!

MIPIDS=""
for N in $NODES; do
  echo "== MI $N (QEMU)" | tee -a "$R/steps.log"
  ip netns exec mu env -i PATH=/usr/local/bin:/usr/bin:/bin HOME=/root \
    GRID_AUTHORITY="$A" GRID_MU_ID=$MU GRID_KERNEL="$STAGE/kernel/bzImage" GRID_IMAGE_ROOT="$STAGE/images" \
    bash "$G/installer/run_mi_foreground.sh" "$N" > "$R/mi-$N.log" 2>&1 &
  MIPIDS="$MIPIDS $!"
done
MIPID=${MIPIDS# }; MIPID=${MIPID%% *}
for i in $(seq 1 "$SECS"); do
  sleep 1
  kill -0 $MIPID 2>/dev/null || break
done
echo "== stop after ${i}s" | tee -a "$R/steps.log"
kill $MIPIDS $MUPID 2>/dev/null; sleep 1
pkill -f "qemu-system-x86_64" 2>/dev/null
kill $TD1 $TD2 2>/dev/null; sleep 1
ip netns pids mu | xargs -r kill 2>/dev/null
echo "== results in $R" | tee -a "$R/steps.log"
echo "$R"
