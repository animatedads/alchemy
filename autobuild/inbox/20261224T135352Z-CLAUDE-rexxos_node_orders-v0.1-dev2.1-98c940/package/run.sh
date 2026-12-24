#!/bin/sh
# run.sh ORDER -- run one whole node order from a checked file.   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
#
# The person or agent who runs an order types plain words only: no quotes, no pipes, no redirections (dev1 says why).
#
#   sh run.sh P11_B   on ed209f: the grid (a lone MU, one plain MI, deployer dev45) in place of the idle RTO2 smoke release of
#                     October; then the check order; takes its own units down and puts the old release back by itself
#
# Steps are run by order_run.sh of the deployer bundle (its guard, its log, its report).  The last line is always
#   RUN RESULT ORDER ...       and nothing is run after it.
# ORDERS_ROOT, ORDERS_REPO, ORDERS_GRID, ORDERS_ETC and ORDERS_SETTLE are for the tests.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${ORDERS_ROOT:-/root}
REPO=${ORDERS_REPO:-/root/alchemy}
GRID=${ORDERS_GRID:-/opt/rexxos-grid}
ETC=${ORDERS_ETC:-/etc}
ORDER=$1
VERSION=dev45
SUM=ede448c8b3842811b4a77c9d28a182934d5ae5f23667b3e23abcd26422df1c78
say() { echo "[run] $(date -u +%H:%M:%SZ) $*"; }
end() { echo "RUN RESULT $ORDER $*"; case "$1" in PASS) exit 0;; *) exit 1;; esac; }
current() { readlink "$GRID/current" 2>/dev/null | sed 's|.*/||'; }

# the deployer bundle out of git, without touching the files of the checkout
bundle() { # [VERSION SUM]: another bundle than this package's own
  [ -z "$1" ] || { VERSION=$1; SUM=$2; }
  B=$ROOT/rexxos-node-deploy-0.1-$VERSION
  T=$B.tar.gz
  say "get the deployer bundle $VERSION from git"
  timeout 300 git -C "$REPO" show "origin/main:packages/rexxos_node_deploy_v0.1-$VERSION/rexxos-node-deploy-0.1-$VERSION.tar.gz" > "$T" || end STOP "the bundle $VERSION is not in git here; nothing was changed"
  S=$(sha256sum "$T" | cut -c1-64)
  [ "$S" = "$SUM" ] || end STOP "the bundle $VERSION has the wrong sha256 $S; nothing was changed"
  tar -xzf "$T" -C "$ROOT" || end STOP "the bundle $VERSION does not unpack; nothing was changed"
  say "bundle $VERSION checked and unpacked"
}
# order FILE: run one order file with the bundle's runner; LAST is its last ORDER line
order() {
  R=$ROOT/run-$ORDER-$(basename "$1" .order).txt
  say "order file $(basename "$1")"
  { sh "$B/order_run.sh" "$1"; echo "runner rc=$?"; } 2>&1 | tee "$R"
  LAST=$(grep -E '^ORDER (PASS|STOP|FILE REFUSED)' "$R" | tail -1)
  [ -n "$LAST" ] || LAST='ORDER STOP AT 0 (the runner gave no result)'
}

case "$ORDER" in
P11_B)
  systemctl cat rasenfalcon-public-https >/dev/null 2>&1 || end STOP "this node has no unit rasenfalcon-public-https, so it is not ed209f; nothing was changed"
  [ -f "$ROOT/p9b-rexx-before.txt" ] || end STOP "order P9.b has not run here; nothing was changed"
  WAS=$(current)
  say "release now: ${WAS:-none}"
  # An RTO2 smoke test of October 2026 left a release here (found by order P11.a).  It may be replaced only when nothing of it runs.
  case "$WAS" in ''|ed209f-rto2-smoke-20261022|ed209f-g11-1) ;; *) end STOP "the release now is '$WAS'; nothing was changed" ;; esac
  bundle
  LAST='ORDER PASS'
  if [ "$WAS" != ed209f-g11-1 ]; then
    # An old grid commissioning folder is here.  The deployer renames it and keeps it.  First: nothing may use it.
    # Names and counts only: no file in it is opened.
    say "who uses the old $ETC/grid (names and counts only)"
    OLD=$(find "$ETC/grid" -maxdepth 2 2>/dev/null | wc -l)
    FDS=$(ls -l /proc/[0-9]*/fd 2>/dev/null | grep -c -- "-> $ETC/grid/")
    CMDS=0; for p in /proc/[0-9]*; do [ "${p#/proc/}" = "$$" ] || { tr '\0' ' ' < "$p/cmdline" 2>/dev/null | grep -q -- "$ETC/grid/" && CMDS=$((CMDS+1)); }; done
    UNITS=$(grep -l -r -- "$ETC/grid/" "$ETC/systemd/system" 2>/dev/null | grep -v -c "/rexxos-[^/]*$")
    ACTIVE=$(systemctl list-units "rexxos-*" --state=active --no-legend --no-pager 2>/dev/null | wc -l)
    ENABLED=$(systemctl list-unit-files "rexxos-*" --state=enabled --no-legend --no-pager 2>/dev/null | wc -l)
    echo "old-names=$OLD open-files=$FDS commands=$CMDS other-unit-files=$UNITS rexxos-units-active=$ACTIVE rexxos-units-enabled=$ENABLED"
    echo "releases here: $(ls "$GRID/releases" 2>/dev/null | tr '\n' ' ')"; echo "grid unit files here: $(ls "$ETC/systemd/system" 2>/dev/null | grep '^rexxos-' | tr '\n' ' ')"
    QEMUS=0; for p in "${ORDERS_PROC:-/proc}"/[0-9]*; do case "$(readlink "$p/exe" 2>/dev/null)" in *qemu*) tr '\0' ' ' < "$p/cmdline" 2>/dev/null | grep -q rexxos && QEMUS=$((QEMUS+1));; esac; done; echo "QEMU processes of the grid: $QEMUS"
    [ -d "$ETC/grid" ] && ls -ld --time-style=long-iso "$ETC/grid"/* 2>/dev/null | cut -c1-120
    [ "$FDS$CMDS$UNITS$ACTIVE$ENABLED$QEMUS" = 000000 ] || end STOP "something on this node uses $ETC/grid, or a rexxos unit runs or is enabled, or a QEMU of the grid runs; nothing was changed"
    order "$HERE/orders/P11_B_BEFORE.order"
    case "$LAST" in "ORDER PASS"*) ;; *) end STOP "$LAST in P11_B_BEFORE; nothing was changed" ;; esac
    # The keys are made on this node by the deployer; they are not read, printed or copied.  Lowest priority: this node is live.
    say "install and start the grid: the MI kernel is built here (10 to 60 minutes), then the MI starts without KVM"
    ( cd "$B" && nice -n 19 ionice -c 3 timeout 9000 sh deploy.sh ed209f --apply --only=grid --grid-keys 2>&1; echo "deploy rc=$?" ) | tee "$ROOT/run-P11_B-apply.txt" | cut -c1-220 | grep --line-buffered -E "apply:|STOP|WARN|ERROR|FAIL|  MI |GRID|summary|grid  |deploy rc="
    grep -q '^deploy rc=0$' "$ROOT/run-P11_B-apply.txt" || { LAST="deploy failed: $(tail -1 "$ROOT/run-P11_B-apply.txt")"; tail -40 "$ROOT/run-P11_B-apply.txt" | cut -c1-260; }
  else
    say "release ed209f-g11-1 is active already: only the check order is run"
  fi
  FAILED=''; case "$LAST" in "ORDER PASS"*) ;; *) FAILED=$LAST ;; esac
  order "$B/orders/P11_A.order"
  case "$FAILED$LAST" in "ORDER PASS"*) end PASS "$LAST" ;; esac
  # Take down only what this order started.  The units are not enabled, so nothing comes back after a restart of the node.
  say "take the grid's own units down again"
  echo "== the MI's own words"; journalctl -u rexxos-mi@MN1-ED209F --no-pager -o cat --since "-90min" | grep -E "PLATFORM|QEMU|GRID MI|FAIL|denied|rror" | cut -c1-200 | tail -30
  [ "$WAS" = ed209f-g11-1 ] && end STOP "${FAILED:-$LAST}; the grid ran before this order too and was left as it is"
  timeout 300 systemctl stop rexxos-mi@MN1-ED209F.service rexxos-mu-queue.service rexxos-mu-l2.service
  if [ -n "$WAS" ] && [ "$(current)" != "$WAS" ]; then ln -sfn "releases/$WAS" "$GRID/current"; echo "release now: $(current) (as before, not running)"; fi
  echo "units=$(echo $(systemctl is-active rasenfalcon-public-https rasenfalcon-preview rasenfalcon-http-redirect)) site=$(curl -s -m 20 -o /dev/null -w "%{http_code}" https://www.rasenfalcon.com/)"
  end STOP "${FAILED:-$LAST}; the grid's own units were stopped, its files stay; look at the units= and site= line above"
  ;;
*) echo "usage: sh run.sh P11_B"; exit 64 ;;
esac
