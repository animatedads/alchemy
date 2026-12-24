#!/bin/sh
# run.sh ORDER -- run one whole node order from a checked file.   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
#
# Why: orders G10.a and P9.a carried their steps as sh -c '...' blocks in a message.  The quotes were lost between the
# message and the node (24 Dec 2026), so git ran in the wrong folder.  Here the steps travel as files, and the person
# or agent who runs the order types plain words only: no quotes, no pipes, no redirections.
#
#   sh run.sh G10_A   on ed209m: release ed209m-g10-1, then the check order; it rolls back by itself if that fails
#   sh run.sh P9_B    on ed209f: the grid's own ooRexx and NewShell under /opt, then a PLAN of the grid
#
# The steps are run by order_run.sh of the deployer bundle (its guard, its log, its report).  The last line is always
#   RUN RESULT ORDER ...       and nothing is run after it.
# ORDERS_ROOT and ORDERS_REPO are for the tests.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${ORDERS_ROOT:-/root}
REPO=${ORDERS_REPO:-/root/alchemy}
GRID=${ORDERS_GRID:-/opt/rexxos-grid}
ORDER=$1
say() { echo "[run] $(date -u +%H:%M:%SZ) $*"; }
end() { echo "RUN RESULT $ORDER $*"; case "$1" in PASS) exit 0;; *) exit 1;; esac; }
current() { readlink "$GRID/current" 2>/dev/null | sed 's|.*/||'; }

# bundle VERSION SHA256: the deployer bundle out of git, without touching the files of the checkout
bundle() {
  B=$ROOT/rexxos-node-deploy-0.1-$1
  T=$ROOT/rexxos-node-deploy-0.1-$1.tar.gz
  say "get the deployer bundle $1 from git"
  timeout 300 git -C "$REPO" show "origin/main:packages/rexxos_node_deploy_v0.1-$1/rexxos-node-deploy-0.1-$1.tar.gz" > "$T" || end STOP "the bundle $1 is not in git here; nothing was changed"
  S=$(sha256sum "$T" | cut -c1-64)
  [ "$S" = "$2" ] || end STOP "the bundle $1 has the wrong sha256 $S; nothing was changed"
  tar -xzf "$T" -C "$ROOT" || end STOP "the bundle $1 does not unpack; nothing was changed"
  say "bundle $1 checked and unpacked"
}
# order FILE: run one order file with the bundle's runner; LAST is its last ORDER line
order() {
  O=$ROOT/run-$ORDER-$(basename "$1" .order).txt
  say "order file $(basename "$1")"
  { sh "$B/order_run.sh" "$1"; echo "runner rc=$?"; } 2>&1 | tee "$O"
  LAST=$(grep -E '^ORDER (PASS|STOP|FILE REFUSED)' "$O" | tail -1)
  [ -n "$LAST" ] || LAST='ORDER STOP AT 0 (the runner gave no result)'
}

case "$ORDER" in
G10_A)
  [ "$(hostname -s)" = ed209m ] || end STOP "this is $(hostname -s) and not ed209m; nothing was changed"
  WAS=$(current)
  say "release now: $WAS"
  case "$WAS" in
    ed209m-g9-2|ed209m-g9-3|ed209m-g10-1) ;;
    *) end STOP "the release now is '$WAS', not ed209m-g9-2, ed209m-g9-3 or ed209m-g10-1; nothing was changed" ;;
  esac
  say "update the checkout (two packages added)"
  ( cd "$REPO" && timeout 300 git sparse-checkout add packages/rexxos_node_deploy_v0.1-dev40 packages/oorexx_cornerman_v0.1-dev29 && timeout 600 git pull -q --ff-only ) || end STOP "the checkout could not be updated; the grid was not changed"
  bundle dev40 b6598bf0ad0dd938bea6f607cb2cf2710792594b471f8dbfd1e58084d0b81f19
  if [ "$WAS" = ed209m-g10-1 ]; then
    say "release ed209m-g10-1 is active already: only the check order is run"
  else
    order "$HERE/orders/G10_A_APPLY.order"
    case "$LAST" in
      "ORDER PASS"*) ;;
      *) if [ "$(current)" = "$WAS" ]; then end STOP "$LAST in G10_A_APPLY; release $WAS is still the current one"; fi ;;
    esac
  fi
  case "${LAST:-ORDER PASS}" in
    "ORDER PASS"*) order "$B/orders/G10_A.order"; WHERE=G10_A ;;
    *) WHERE=G10_A_APPLY ;;
  esac
  case "$LAST" in
    "ORDER PASS"*) end PASS "$LAST" ;;
    "ORDER STOP AT "[789]" "*|"ORDER STOP AT 10 "*) [ "$WHERE" = G10_A ] && end STOP "$LAST in G10_A; release $(current) stays (no rollback for this step)" ;;
  esac
  # Cornerman or the grid does not run as it should: keep the MIs' own words, then go back.
  STOPPED=$LAST
  say "$STOPPED in $WHERE: the MIs' own words, then the rollback"
  for n in MN1-ED209M MN2-ED209M MN3-ED209M; do
    echo "== $n"
    journalctl -u "rexxos-mi@$n" --no-pager -o cat --since "-40min" | grep -E "PLATFORM|QEMU_|SERVICE|selftest|^listen |GRID MI REG|FAIL|denied|rror" | cut -c1-200 | tail -25
  done
  # --rollback goes to the release before the CURRENT one, so it is right only while g10-1 is the current one.
  [ "$(current)" = ed209m-g10-1 ] || end STOP "$STOPPED in $WHERE; the current release is '$(current)', so no rollback was run"
  [ "$WAS" = ed209m-g10-1 ] && end STOP "$STOPPED in $WHERE; ed209m-g10-1 ran before this order too, so no rollback was run"
  ( cd "$B" && timeout 1800 sh deploy.sh ed209m --apply --only=grid --rollback 2>&1 | tail -25 )
  sleep "${ORDERS_SETTLE:-90}"
  end STOP "$STOPPED in $WHERE; rolled back, the release now is $(current) (it was $WAS)"
  ;;
P9_B)
  systemctl cat rasenfalcon-public-https >/dev/null 2>&1 || end STOP "this node has no unit rasenfalcon-public-https, so it is not ed209f; nothing was changed"
  bundle dev44 936bdabd8f5025161b08bf0882b81e0f25b930a9fbb967690075af2699c967f7
  order "$HERE/orders/P9_B_APPLY.order"
  APPLY=$LAST
  case "$APPLY" in "ORDER STOP AT "[123]" "*|"ORDER STOP AT 0"*|"ORDER FILE"*) end STOP "$APPLY in P9_B_APPLY; nothing was installed" ;; esac
  # The check that the live site is as it was runs also when the install failed.
  order "$HERE/orders/P9_B_AFTER.order"
  AFTER=$LAST
  case "$AFTER" in "ORDER PASS"*) ;; *) end STOP "$AFTER in P9_B_AFTER: the live site or its ooRexx may have changed. Read this first" ;; esac
  case "$APPLY" in "ORDER PASS"*) ;; *) end STOP "$APPLY in P9_B_APPLY; the live site is as it was" ;; esac
  # A PLAN with the keys named, so that the plan is whole.  There is no --apply: no key is made, nothing is changed.
  say "plan the grid (a plan only)"
  sh "$B/deploy.sh" ed209f --only=grid --grid-keys > "$ROOT/run-P9_B-plan.txt" 2>&1
  echo "plan-rc=$?"
  cut -c1-260 "$ROOT/run-P9_B-plan.txt" | tail -90
  grep -q "mode PLAN" "$ROOT/run-P9_B-plan.txt" || end STOP "the plan did not say mode PLAN"
  end PASS "$APPLY; $AFTER; the plan is above"
  ;;
*) echo "usage: sh run.sh G10_A | P9_B"; exit 64 ;;
esac
