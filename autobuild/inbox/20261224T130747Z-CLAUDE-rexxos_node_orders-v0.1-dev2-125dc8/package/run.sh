#!/bin/sh
# run.sh ORDER -- run one whole node order from a checked file.   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
#
# The person or agent who runs an order types plain words only: no quotes, no pipes, no redirections (dev1 says why).
#
#   sh run.sh G11_A   on ed209m: Cornerman dev36, grid kit G11, second opinions LIVE; then the check order; rolls back by itself
#   sh run.sh P11_A   on ed209f: the grid (a lone MU, one MI) on london1; then the check order; takes its own units down by itself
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
bundle() {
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
G11_A)
  [ "$(hostname -s)" = ed209m ] || end STOP "this is $(hostname -s) and not ed209m; nothing was changed"
  WAS=$(current)
  say "release now: $WAS"
  case "$WAS" in
    ed209m-g10-1|ed209m-g11-1) ;;
    *) end STOP "the release now is '$WAS', not ed209m-g10-1 or ed209m-g11-1; nothing was changed" ;;
  esac
  say "update the checkout (Cornerman dev36 and the two packages that are new in its kit)"
  ( cd "$REPO" && timeout 300 git sparse-checkout add packages/oorexx_cornerman_v0.1-dev36 packages/oorexx_api_client_v0.4.1 packages/oorexx_work_load_units_v0.12 && timeout 600 git pull -q --ff-only ) || end STOP "the checkout could not be updated; the grid was not changed"
  bundle
  if [ "$WAS" = ed209m-g11-1 ]; then
    say "release ed209m-g11-1 is active already: only the check order is run"
  else
    order "$HERE/orders/G11_A_APPLY.order"
    case "$LAST" in
      "ORDER PASS"*) ;;
      *) if [ "$(current)" = "$WAS" ]; then end STOP "$LAST in G11_A_APPLY; release $WAS is still the current one"; fi ;;
    esac
  fi
  case "${LAST:-ORDER PASS}" in
    "ORDER PASS"*) order "$B/orders/G11_A.order"; WHERE=G11_A ;;
    *) WHERE=G11_A_APPLY ;;
  esac
  case "$LAST" in
    "ORDER PASS"*) end PASS "$LAST" ;;
    "ORDER STOP AT "[789]" "*|"ORDER STOP AT 1"[01]" "*) [ "$WHERE" = G11_A ] && end STOP "$LAST in G11_A; release $(current) stays (no rollback for this step)" ;;
  esac
  STOPPED=$LAST
  say "$STOPPED in $WHERE: the MIs' own words, then the rollback"
  for n in MN1-ED209M MN2-ED209M MN3-ED209M; do
    echo "== $n"
    journalctl -u "rexxos-mi@$n" --no-pager -o cat --since "-40min" | grep -E "PLATFORM|QEMU_|SERVICE|selftest|outsidecheck|^listen |GRID MI REG|FAIL|denied|rror" | cut -c1-200 | tail -25
  done
  # --rollback goes to the release before the CURRENT one, so it is right only while g11-1 is the current one.
  [ "$(current)" = ed209m-g11-1 ] || end STOP "$STOPPED in $WHERE; the current release is '$(current)', so no rollback was run"
  [ "$WAS" = ed209m-g11-1 ] && end STOP "$STOPPED in $WHERE; ed209m-g11-1 ran before this order too, so no rollback was run"
  ( cd "$B" && timeout 1800 sh deploy.sh ed209m --apply --only=grid --rollback 2>&1 | tail -25 )
  sleep "${ORDERS_SETTLE:-90}"
  end STOP "$STOPPED in $WHERE; rolled back, the release now is $(current) (it was $WAS)"
  ;;
P11_A)
  systemctl cat rasenfalcon-public-https >/dev/null 2>&1 || end STOP "this node has no unit rasenfalcon-public-https, so it is not ed209f; nothing was changed"
  [ -f "$ROOT/p9b-rexx-before.txt" ] || end STOP "order P9.b has not run here; nothing was changed"
  WAS=$(current)
  say "release now: ${WAS:-none}"
  case "$WAS" in ''|ed209f-g11-1) ;; *) end STOP "the release now is '$WAS'; nothing was changed" ;; esac
  bundle
  LAST='ORDER PASS'
  if [ -z "$WAS" ]; then
    # An old grid commissioning folder is here.  The deployer renames it and keeps it.  First: nothing may use it.
    # Names and counts only: no file in it is opened.
    say "who uses the old $ETC/grid (names and counts only)"
    OLD=$(find "$ETC/grid" -maxdepth 2 2>/dev/null | wc -l)
    FDS=$(ls -l /proc/[0-9]*/fd 2>/dev/null | grep -c -- "-> $ETC/grid/")
    CMDS=0; for p in /proc/[0-9]*; do [ "${p#/proc/}" = "$$" ] || { tr '\0' ' ' < "$p/cmdline" 2>/dev/null | grep -q -- "$ETC/grid/" && CMDS=$((CMDS+1)); }; done
    UNITS=$(grep -l -r -- "$ETC/grid/" "$ETC/systemd/system" 2>/dev/null | wc -l)
    ACTIVE=$(systemctl list-units "rexxos-*" --state=active --no-legend --no-pager 2>/dev/null | wc -l)
    echo "old-names=$OLD open-files=$FDS commands=$CMDS unit-files=$UNITS rexxos-units-active=$ACTIVE"
    [ -d "$ETC/grid" ] && ls -ld --time-style=long-iso "$ETC/grid"/* 2>/dev/null | cut -c1-120
    [ "$FDS$CMDS$UNITS$ACTIVE" = 0000 ] || end STOP "something on this node uses $ETC/grid or a rexxos unit runs; nothing was changed"
    order "$HERE/orders/P11_A_BEFORE.order"
    case "$LAST" in "ORDER PASS"*) ;; *) end STOP "$LAST in P11_A_BEFORE; nothing was changed" ;; esac
    # The keys are made on this node by the deployer; they are not read, printed or copied.  Lowest priority: this node is live.
    say "install and start the grid: the MI kernel is built here (10 to 60 minutes), then the MI starts without KVM"
    ( cd "$B" && nice -n 19 ionice -c 3 timeout 9000 sh deploy.sh ed209f --apply --only=grid --grid-keys 2>&1; echo "deploy rc=$?" ) | tee "$ROOT/run-P11_A-apply.txt" | cut -c1-220 | grep --line-buffered -E "apply:|STOP|WARN|ERROR|FAIL|  MI |GRID|summary|grid  |deploy rc="
    grep -q '^deploy rc=0$' "$ROOT/run-P11_A-apply.txt" || { LAST="deploy failed: $(tail -1 "$ROOT/run-P11_A-apply.txt")"; tail -40 "$ROOT/run-P11_A-apply.txt" | cut -c1-260; }
  else
    say "release ed209f-g11-1 is active already: only the check order is run"
  fi
  FAILED=''; case "$LAST" in "ORDER PASS"*) ;; *) FAILED=$LAST ;; esac
  order "$B/orders/P11_A.order"
  case "$FAILED$LAST" in "ORDER PASS"*) end PASS "$LAST" ;; esac
  # Take down only what this order started.  The units are not enabled, so nothing comes back after a restart of the node.
  say "take the grid's own units down again"
  echo "== the MI's own words"; journalctl -u rexxos-mi@MN1-ED209F --no-pager -o cat --since "-90min" | grep -E "PLATFORM|QEMU|GRID MI|FAIL|denied|rror" | cut -c1-200 | tail -30
  [ -n "$WAS" ] && end STOP "${FAILED:-$LAST}; the grid ran before this order too and was left as it is"
  timeout 300 systemctl stop rexxos-mi@MN1-ED209F.service rexxos-mu-queue.service rexxos-mu-l2.service
  echo "units=$(echo $(systemctl is-active rasenfalcon-public-https rasenfalcon-preview rasenfalcon-http-redirect)) site=$(curl -s -m 20 -o /dev/null -w "%{http_code}" https://www.rasenfalcon.com/)"
  end STOP "${FAILED:-$LAST}; the grid's own units were stopped, its files stay; look at the units= and site= line above"
  ;;
*) echo "usage: sh run.sh G11_A | P11_A"; exit 64 ;;
esac
