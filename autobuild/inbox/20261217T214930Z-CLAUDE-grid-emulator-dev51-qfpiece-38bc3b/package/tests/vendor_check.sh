#!/usr/bin/env bash
# vendor_check.sh -- the files this package carries from the grid kit are still byte for byte the kit's, in the
# package they were taken from; and a NOTE when a newer rexxos_node_deploy carries a different version of any of them.
# rexxos_grid_emulator v0.1-dev23; dev26: QueueXtpSessionService.cls from the G7.2 kit (dev33).  Architecture: Tom Dyer ("supply chain": a copy must not drift from its source
# unseen).  Coding: Claude (Opus 5.5), 13 Dec 2026.
set -uo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
PIN=rexxos_node_deploy_v0.1-dev31
KIT=grid/rexxos-machine-install-candidate3-g5.tar.gz
IN=ed209_rexxos_machine_install_candidate3_g5/grid
FILES="host/RexxOSPlatform.cls deps/qf/ObjectQueueXTPTransport.cls deps/qf/QueueXtpSessionWire.cls deps/qf/QueueXtpMonotonicClock.cls deps/qf/monotonic-linux-x86_64.bridge.json"
PIN2=rexxos_node_deploy_v0.1-dev33     # dev26: the receiver, with G7.2's unguarded stop
FILES2="deps/qf/QueueXtpSessionService.cls"
T="$(mktemp -d "${TMPDIR:-/tmp}/grid-emu.vendor.XXXXXX")"; trap 'rm -rf "$T"' EXIT
unpack() {  # $1 package dir -> $T/<pkg>/... ; inner bundle first, then the kit
  local d="$REPO_ROOT/packages/$1" b
  b=$(ls "$d"/rexxos-node-deploy-*.tar.gz 2>/dev/null | head -1); [ -n "$b" ] || return 1
  mkdir -p "$T/$1" && tar -xzf "$b" -C "$T/$1" || return 1
  local k; k=$(ls -d "$T/$1"/rexxos-node-deploy-*/"$KIT" 2>/dev/null | head -1); [ -n "$k" ] || return 1
  mkdir -p "$T/$1/kit" && tar -xzf "$k" -C "$T/$1/kit" || return 1
}
unpack "$PIN" || { echo "FAIL vendor_check: cannot unpack the grid kit from packages/$PIN"; exit 1; }
bad=0
for f in $FILES; do
  mine="$PKG/src/$(basename "$f")"; [ -f "$mine" ] || mine="$PKG/carrier/kit/$(basename "$f")"; theirs="$T/$PIN/kit/$IN/$f"   # dev28: the transport is in carrier/kit
  if cmp -s "$mine" "$theirs"; then echo "PASS src/$(basename "$f") is the kit's $f in $PIN ($(sha256sum "$mine" | cut -c1-16))"
  else echo "FAIL src/$(basename "$f") differs from the kit's $f in $PIN"; bad=1; fi
done
unpack "$PIN2" || { echo "FAIL vendor_check: cannot unpack the grid kit from packages/$PIN2"; exit 1; }
for f in $FILES2; do
  mine="$PKG/src/$(basename "$f")"; theirs="$T/$PIN2/kit/$IN/$f"
  if cmp -s "$mine" "$theirs"; then echo "PASS src/$(basename "$f") is the kit's $f in $PIN2 ($(sha256sum "$mine" | cut -c1-16))"
  else echo "FAIL src/$(basename "$f") differs from the kit's $f in $PIN2"; bad=1; fi
done
# dev28: carrier/stream is ChatGPT's queue.transport.stream, unchanged
SP=oorexx_queue_fabric_xtp_multipacket_v0.1-dev1
for f in ObjectQueueXTPTransport.cls QueueXtpCompactFrame.cls QueueXtpListener.cls; do
  if cmp -s "$PKG/carrier/stream/$f" "$REPO_ROOT/packages/$SP/src/$f"; then echo "PASS carrier/stream/$f is $SP's ($(sha256sum "$PKG/carrier/stream/$f" | cut -c1-16))"
  else echo "FAIL carrier/stream/$f differs from $SP/src/$f"; bad=1; fi
done
# dev29: carrier/qgraph2 is ChatGPT's queue.transport.qgraph2, unchanged
QP=oorexx_queue_fabric_xtp_qgraph2_v0.1-dev1
for f in ObjectQueueXTPTransport.cls QueueBinaryDeliver.cls QueueXtpCompactFrame.cls QueueXtpListener.cls; do
  if cmp -s "$PKG/carrier/qgraph2/$f" "$REPO_ROOT/packages/$QP/src/$f"; then echo "PASS carrier/qgraph2/$f is $QP's ($(sha256sum "$PKG/carrier/qgraph2/$f" | cut -c1-16))"
  else echo "FAIL carrier/qgraph2/$f differs from $QP/src/$f"; bad=1; fi
done
NEW=$(cd "$REPO_ROOT/packages" && ls -d rexxos_node_deploy_v0.1-dev* 2>/dev/null | sort -V | tail -1)
if [ -n "$NEW" ] && [ "$NEW" != "$PIN" ] && unpack "$NEW"; then
  for f in $FILES; do
    cmp -s "$T/$PIN/kit/$IN/$f" "$T/$NEW/kit/$IN/$f" || echo "NOTE $NEW carries a different $f than $PIN: re-take it and re-pin when the emulator should follow"
  done
fi
[ $bad -eq 0 ] && echo "PASS vendor_check: every file taken from the grid kit is unchanged" || exit 1
