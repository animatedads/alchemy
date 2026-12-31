#!/bin/sh
# run.sh ORDER -- run one whole node order from a checked file.   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
#
# The person or agent who runs an order types plain words only: no quotes, no pipes, no redirections (dev1 says why).
#
#   sh run.sh G13_A   on ed209m: Cornerman dev45, grid kit G13, no second opinions; then the check order; rolls back by itself
#   sh run.sh P11_C   on ed209f: the grid (a lone MU, one plain MI, deployer dev55) in place of the idle RTO2 smoke release of
#                     October; then the check order; takes its own units down and puts the old release back by itself
#   sh run.sh P12_R   on ed209f: only reads what the mail release has to know
#   sh run.sh P12_A   on ed209f: the mail server in the MI (no port is opened to the outside); rolls back by itself
#   sh run.sh U1      on ed209m, or on ed209a or ed209b with Tom's yes for that node: can it run µMIs, with KVM, and how fast?
#                     Installs nothing that stays, starts no unit that stays, opens no port
#
# Steps are run by order_run.sh of the deployer bundle (its guard, its log, its report).  The last line is always
#   RUN RESULT ORDER ...       and nothing is run after it.
# ORDERS_ROOT, ORDERS_REPO, ORDERS_GRID, ORDERS_ETC and ORDERS_SETTLE are for the tests.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${ORDERS_ROOT:-/root}
REPO=${ORDERS_REPO:-/root/alchemy}
GRID=${ORDERS_GRID:-/opt/rexxos-grid}
ETC=${ORDERS_ETC:-/etc}
OOREXX=${ORDERS_OOREXX:-/opt/rexxos/oorexx}
ORDER=$1
VERSION=dev46
SUM59=10b7051172ffc44978ad16c76d4f91116e9a41031268539ef5585e0435a55d98
SUM55=f38761a29796f081f03b6d5e2165280b93e9a815354f921a2fb653b99465f7fc
SUM48=55385822edd305a34d6d895195e579c59b0e86d39be7a7c9afa5bc13ecedc021
SUM=6668f752ac491144804a0529fc45b9de7517af3999fd899a361db316ad2e0080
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
G13_A)
  [ "$(hostname -s)" = ed209m ] || end STOP "this is $(hostname -s) and not ed209m; nothing was changed"
  WAS=$(current)
  say "release now: $WAS"
  case "$WAS" in
    ed209m-g10-1|ed209m-g13-1) ;;
    *) end STOP "the release now is '$WAS', not ed209m-g10-1 or ed209m-g13-1; nothing was changed" ;;
  esac
  say "update the checkout (Cornerman dev45 and the packages that are new in its kit)"
  ( cd "$REPO" && timeout 300 git sparse-checkout add packages/oorexx_cornerman_v0.1-dev45 packages/oorexx_queue_fabric_v0.9-dev15 packages/oorexx_api_client_v0.4.1 packages/oorexx_work_load_units_v0.12 && timeout 600 git pull -q --ff-only ) || end STOP "the checkout could not be updated; the grid was not changed"
  bundle dev59 "$SUM59"
  if [ "$WAS" = ed209m-g13-1 ]; then
    say "release ed209m-g13-1 is active already: only the check order is run"
  else
    order "$HERE/orders/G13_A_APPLY.order"
    case "$LAST" in
      "ORDER PASS"*) ;;
      *) if [ "$(current)" = "$WAS" ]; then end STOP "$LAST in G13_A_APPLY; release $WAS is still the current one"; fi ;;
    esac
  fi
  case "${LAST:-ORDER PASS}" in
    "ORDER PASS"*) order "$B/orders/G13_A.order"; WHERE=G13_A ;;
    *) WHERE=G13_A_APPLY ;;
  esac
  case "$LAST" in
    "ORDER PASS"*) end PASS "$LAST" ;;
    "ORDER STOP AT "[789]" "*|"ORDER STOP AT 1"[01]" "*) [ "$WHERE" = G13_A ] && end STOP "$LAST in G13_A; release $(current) stays (no rollback for this step)" ;;
  esac
  STOPPED=$LAST
  say "$STOPPED in $WHERE: the MIs' own words, then the rollback"
  for n in MN1-ED209M MN2-ED209M MN3-ED209M; do
    echo "== $n"
    journalctl -u "rexxos-mi@$n" --no-pager -o cat --since "-40min" | grep -E "PLATFORM|QEMU_|SERVICE|selftest|outsidecheck|^listen |GRID MI REG|FAIL|denied|rror" | cut -c1-200 | tail -25
  done
  # --rollback goes to the release before the CURRENT one, so it is right only while g13-1 is the current one.
  [ "$(current)" = ed209m-g13-1 ] || end STOP "$STOPPED in $WHERE; the current release is '$(current)', so no rollback was run"
  [ "$WAS" = ed209m-g13-1 ] && end STOP "$STOPPED in $WHERE; ed209m-g13-1 ran before this order too, so no rollback was run"
  ( cd "$B" && timeout 1800 sh deploy.sh ed209m --apply --only=grid --rollback 2>&1 | tail -25 )
  sleep "${ORDERS_SETTLE:-90}"
  end STOP "$STOPPED in $WHERE; rolled back, the release now is $(current) (it was $WAS)"
  ;;
P11_C)
  systemctl cat rasenfalcon-public-https >/dev/null 2>&1 || end STOP "this node has no unit rasenfalcon-public-https, so it is not ed209f; nothing was changed"
  [ -f "$ROOT/p9b-rexx-before.txt" ] || end STOP "order P9.b has not run here; nothing was changed"
  WAS=$(current)
  say "release now: ${WAS:-none}"
  # An RTO2 smoke test of October 2026 left a release here (found by order P11.a).  It may be replaced only when nothing of it runs.
  case "$WAS" in ''|ed209f-rto2-smoke-20261022|ed209f-g13-1) ;; *) end STOP "the release now is '$WAS'; nothing was changed" ;; esac
  bundle dev55 "$SUM55"
  cp "$B/examples/ed209f-grid-only.conf" "$B/etc/nodes/ed209f.conf" || end STOP "the bundle has no node file for the grid alone; nothing was changed"
  LAST='ORDER PASS'
  if [ "$WAS" != ed209f-g13-1 ]; then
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
    order "$HERE/orders/P11_C_BEFORE.order"
    case "$LAST" in "ORDER PASS"*) ;; *) end STOP "$LAST in P11_C_BEFORE; nothing was changed" ;; esac
    # The keys are made on this node by the deployer; they are not read, printed or copied.  Lowest priority: this node is live.
    say "install and start the grid: the MI kernel is built here (10 to 60 minutes), then the MI starts without KVM"
    ( cd "$B" && nice -n 19 ionice -c 3 timeout 9000 sh deploy.sh ed209f --apply --only=grid --grid-keys 2>&1; echo "deploy rc=$?" ) | tee "$ROOT/run-P11_C-apply.txt" | cut -c1-220 | grep --line-buffered -E "apply:|STOP|WARN|ERROR|FAIL|  MI |GRID|summary|grid  |deploy rc="
    grep -q '^deploy rc=0$' "$ROOT/run-P11_C-apply.txt" || { LAST="deploy failed: $(tail -1 "$ROOT/run-P11_C-apply.txt")"; tail -40 "$ROOT/run-P11_C-apply.txt" | cut -c1-260; }
  else
    say "release ed209f-g13-1 is active already: only the check order is run"
  fi
  FAILED=''; case "$LAST" in "ORDER PASS"*) ;; *) FAILED=$LAST ;; esac
  order "$B/orders/P11_C.order"
  case "$FAILED$LAST" in "ORDER PASS"*) end PASS "$LAST" ;; esac
  # Take down only what this order started.  The units are not enabled, so nothing comes back after a restart of the node.
  say "take the grid's own units down again"
  echo "== the MI's own words"; journalctl -u rexxos-mi@MN1-ED209F --no-pager -o cat --since "-90min" | grep -E "PLATFORM|QEMU|GRID MI|FAIL|denied|rror" | cut -c1-200 | tail -30
  [ "$WAS" = ed209f-g13-1 ] && end STOP "${FAILED:-$LAST}; the grid ran before this order too and was left as it is"
  timeout 300 systemctl stop rexxos-mi@MN1-ED209F.service rexxos-mu-queue.service rexxos-mu-l2.service
  if [ -n "$WAS" ] && [ "$(current)" != "$WAS" ]; then ln -sfn "releases/$WAS" "$GRID/current"; echo "release now: $(current) (as before, not running)"; fi
  echo "units=$(echo $(systemctl is-active rasenfalcon-public-https rasenfalcon-preview rasenfalcon-http-redirect)) site=$(curl -s -m 20 -o /dev/null -w "%{http_code}" https://www.rasenfalcon.com/)"
  end STOP "${FAILED:-$LAST}; the grid's own units were stopped, its files stay; look at the units= and site= line above"
  ;;
P12_R)
  # Only reads: what the mail release of london1 has to know.  Names, numbers and dates; no address and no key.
  systemctl cat rasenfalcon-public-https >/dev/null 2>&1 || end STOP "this node has no unit rasenfalcon-public-https, so it is not ed209f"
  bundle
  order "$HERE/orders/P12_R.order"
  case "$LAST" in "ORDER PASS"*) end PASS "$LAST" ;; *) end STOP "$LAST" ;; esac
  ;;
P12_A)
  systemctl cat rasenfalcon-public-https >/dev/null 2>&1 || end STOP "this node has no unit rasenfalcon-public-https, so it is not ed209f; nothing was changed"
  WAS=$(current)
  say "release now: ${WAS:-none}"
  case "$WAS" in ed209f-g13-1|ed209f-m12-1) ;; *) end STOP "the release now is '${WAS:-none}', not ed209f-g13-1 (order P11.c) or ed209f-m12-1; nothing was changed" ;; esac
  # Tom's files: names and modes only.  Nothing in them is opened.
  MISS=''; for f in tls.crt tls.key mail-ca.pem users senders dkim.key; do [ -s "$ETC/mail/secrets/$f" ] || MISS="$MISS $f"; done
  [ -z "$MISS" ] || end STOP "Tom's folder $ETC/mail/secrets lacks:$MISS; nothing was changed"
  [ ! -e "$ETC/mail/secrets/ca.key" ] || end STOP "the key of the mail CA is in $ETC/mail/secrets: Tom must take it away; nothing was changed"
  [ -z "$(find "$ETC/mail/secrets" -perm /077)" ] || end STOP "others can read something in $ETC/mail/secrets; nothing was changed"
  bundle
  LAST='ORDER PASS'; FAILED=''
  if [ "$WAS" = ed209f-g13-1 ]; then
    # The packages of the two mail programs, out of git and beside the checkout: this checkout is not to be changed.
    A=$ROOT/mail-kit-$VERSION
    say "get the mail packages from git"
    mkdir -p "$A"; : > "$A/needs"
    git -C "$REPO" archive origin/main packages/oorexx_imap_v0.1-dev23 packages/oorexx_smtp_secure_stack_v0.1-dev9.2 | tar -x -C "$A" || end STOP "the mail packages are not in git here; nothing was changed"
    sh "$B/service_layer.sh" --alchemy "$A" needs mail > "$A/needs" || end STOP "the kit of the mail service cannot be read; nothing was changed"
    # shellcheck disable=SC2046
    git -C "$REPO" archive origin/main $(cat "$A/needs") | tar -x -C "$A" || end STOP "a package of the mail service is not in git here; nothing was changed"
    export MAIL_KIT="$A"
    order "$HERE/orders/P12_A_APPLY.order"
    case "$LAST" in "ORDER PASS"*) ;; *) [ "$(current)" = "$WAS" ] && end STOP "$LAST in P12_A_APPLY; release $WAS is still the current one"; FAILED=$LAST ;; esac
  else
    say "release ed209f-m12-1 is active already: only the check order is run"
  fi
  order "$B/orders/P12_A.order"
  case "$FAILED$LAST" in "ORDER PASS"*) end PASS "$LAST" ;; esac
  STOPPED=${FAILED:-$LAST}
  echo "== the MI's own words"; journalctl -u rexxos-mi@MN1-ED209F --no-pager -o cat --since "-90min" | grep -E "PLATFORM|QEMU|SERVICE|Rasen Falcon|CONFIGURATION|GRID MI REG|FAIL|denied|rror" | grep -v "@" | cut -c1-200 | tail -30
  [ "$WAS" = ed209f-m12-1 ] && end STOP "$STOPPED; ed209f-m12-1 ran before this order too, so no rollback was run"
  [ "$(current)" = ed209f-m12-1 ] || end STOP "$STOPPED; the current release is '$(current)', so no rollback was run"
  ( cd "$B" && timeout 3000 sh deploy.sh ed209f --apply --only=grid --rollback 2>&1 | tail -25 )
  sleep "${ORDERS_SETTLE:-90}"
  end STOP "$STOPPED; rolled back, the release now is $(current) (it was $WAS)"
  ;;
U1)
  NODE=$(hostname -s)
  case "$NODE" in ed209m|ed209a|ed209b) ;; *) end STOP "this is $NODE and not ed209m, ed209a or ed209b; nothing was changed" ;; esac
  FREE=$(awk '/^MemAvailable:/ {print int($2/1024)}' "${ORDERS_PROC:-/proc}/meminfo")
  [ "${FREE:-0}" -ge 450 ] || end STOP "only ${FREE:-0} MB of memory are free, 450 are needed; nothing was changed"
  [ -x "$OOREXX/bin/rexx" ] || end STOP "no ooRexx in $OOREXX; nothing was changed"
  states() { echo "units active: $(systemctl list-units 'rexxos-*' --state=active --no-legend --no-pager 2>/dev/null | awk '{print $1}' | LC_ALL=C sort | tr '\n' ' ')"; }
  bundle dev48 "$SUM48"
  K=${ORDERS_OPT:-/opt/rexxos}/umi-check
  rm -rf "${K:?}"; mkdir -p "$K"
  tar -xzf "$B/umistarter/umi-starter-kit.tar.gz" -C "$K" --strip-components=1 || end STOP "the starter kit does not unpack"
  ( cd "$K" && sha256sum -c --quiet MANIFEST.sha256 ) || { rm -rf "${K:?}"; end STOP "the starter kit is not the one its manifest names"; }
  BEFORE=$(states); echo "$BEFORE"; echo "kernel $(uname -r), load $(cut -d' ' -f1-3 "${ORDERS_PROC:-/proc}/loadavg"), free memory $FREE MB, kvm device: $(ls -l /dev/kvm 2>&1 | cut -c1-60)"
  GROUP=''; getent group kvm > /dev/null && GROUP='-p SupplementaryGroups=kvm'
  # A user of its own that ends with the program; no network; behind everything else on this node; gone after 10 minutes at the latest.
  say "start four µMIs, one after the other"
  # dev8: the output goes to the journal and is read back, as in u1/run.sh, which says why
  T0=$(date +%s); U="rexxos-umi-check-$$"
  # shellcheck disable=SC2086
  systemd-run --quiet --wait --collect --unit="$U" -p DynamicUser=yes $GROUP -p NoNewPrivileges=yes -p IPAddressDeny=any -p CPUWeight=20 -p IOWeight=20 -p MemoryMax=430M -p OOMScoreAdjust=900 -p RuntimeMaxSec=600 /bin/sh "$K/bin/umi-starter" check > "$ROOT/run-U1.err" 2>&1 < /dev/null; RC=$?
  journalctl --sync 2>/dev/null; { journalctl -u "$U" --since "@$T0" -o cat --no-pager 2>/dev/null; cat "$ROOT/run-U1.err"; echo "ended with $RC"; } | tee "$ROOT/run-U1.txt"
  rm -rf "${K:?}"
  AFTER=$(states); [ "$BEFORE" = "$AFTER" ] && echo "the same rexxos units are active as before" || { echo "$AFTER"; echo "ATTENTION: other rexxos units are active than before"; }
  R=$(grep -E '^UMI-CHECK ' "$ROOT/run-U1.txt" | tail -1); A=$(sed -n 's/^INFO processors .* accel \([a-z]*\) .*/\1/p' "$ROOT/run-U1.txt")
  [ "$R" = "UMI-CHECK PASS" ] || end STOP "${R:-the check gave no result}, accel ${A:-unknown}; the kit was taken away again"
  [ "$A" = kvm ] || end STOP "the µMIs run, but without KVM (accel ${A:-unknown}); the kit was taken away again"
  end PASS "µMIs run on $NODE with KVM; the kit was taken away again"
  ;;
*) echo "usage: sh run.sh G13_A | P11_C | P12_R | P12_A | U1"; exit 64 ;;
esac
