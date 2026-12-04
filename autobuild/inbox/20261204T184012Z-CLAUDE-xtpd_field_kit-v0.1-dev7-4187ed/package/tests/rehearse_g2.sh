#!/usr/bin/env bash
# rehearse_g2.sh -- grid plan v0.8, G2 (NewShell over XTP), rehearsed on one host.
# It first replays G1 (the state order G1 left on 4 Dec), then runs the G2 order's steps.
# Three xtpd daemons, each in its own network namespace on one bridge, stand in for the nodes:
#   ed209k 10.36.0.2  LDAP.main, as item 1 left it (kit item1_files.rex + LDAP fixture)
#   cats2  10.36.0.3  LDAP.spare, as item 1 left it
#   ed209m 10.36.0.4  the new node, joined with xtpd_edit.rex from cats2's copied files
# Then the G1 exit test: ed209m resolves LDAP.main FRESH, also after a restart, and
# xtp.echo answers both ways over raw IP 36 and over UDP 62801.
# The steps are the order's steps; only the socket, routes and log paths differ.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026.
# Needs NewShell at /opt/newshell (with bin/nsh-xtp) and the deployer's ooRexx at /opt/rexxos/oorexx.
# Usage (root): rehearse_g2.sh KITDIR TOOLSDIR     (makes namespaces g1k g1l g1m, bridge g1br)
set -euo pipefail
K="$1"; TOOLS="${2:-}"   # no TOOLSDIR: use the tools already in the kit
[[ $(id -u) -eq 0 ]] || { echo "SKIP needs root"; exit 77; }
net_up() {
  ip link add g1br type bridge && ip link set g1br up
  local a=2
  for n in k l m; do
    ip netns add g1$n
    ip link add g1v$n type veth peer name g1e$n
    ip link set g1e$n netns g1$n
    ip link set g1v$n master g1br up
    ip netns exec g1$n ip addr add 10.36.0.$a/24 dev g1e$n
    ip netns exec g1$n ip link set g1e$n up
    ip netns exec g1$n ip link set lo up
    a=$((a+1))
  done
}
net_down() { for n in k l m; do ip netns del g1$n 2>/dev/null || true; done; ip link del g1br 2>/dev/null || true; }
net_down; net_up
[[ -n "$TOOLS" ]] && cp "$TOOLS"/xtpd_edit.rex "$TOOLS"/xtp_echo.rex "$TOOLS"/xtp_call.rex "$K/bin/"
R="$K/bin/kit-rexx"; X="$K/pkg/oorexx_xtpd_v0.1-dev3"
E() { local n="$1"; shift; ip netns exec g1$n "$R" "$K/bin/xtpd_edit.rex" --dir "$T/$n" "$@"; }
T="$(mktemp -d /tmp/g1.XXXXXX)"; PIDS=()
declare -A PID
cleanup() {
  for p in "${PID[@]}" ${LPID:-}; do kill "$p" 2>/dev/null || true; done
  sleep 1
  for p in "${PID[@]}" ${LPID:-}; do kill -9 "$p" 2>/dev/null || true; done
  net_down
  [[ -n "${KEEP:-}" ]] && echo "kept $T" || rm -rf "$T"
}
trap cleanup EXIT
n=0
pass() { n=$((n+1)); echo "PASS $*"; }
fail() { echo "FAIL $*"; for d in k l m; do echo "--- $d log"; tail -25 "$T/$d/xtpd.log" 2>/dev/null || true; done; exit 1; }
mkdir -p "$T/k" "$T/l" "$T/m"
# per-node socket, routes and log (the field uses /run/xtpd and /var/log/xtpd.log on each node)
localise() { sed -i "s#^socket .*#socket $T/$1/xtpd.sock#; s#^routes .*#routes $T/$1/routes.tsv#; s#^log .*#log $T/$1/xtpd.log#" "$T/$1/xtpd.conf"; }
start() {
  : > "$T/$1/xtpd.log.mark"; local before; before=$(grep -c 'running:' "$T/$1/xtpd.log" 2>/dev/null || true)
  ip netns exec g1$1 "$R" "$X/bin/xtpd.rex" "$T/$1/xtpd.conf" 2>"$T/$1/stderr" & PID[$1]=$!
  for _ in $(seq 1 150); do [[ $(grep -c 'running:' "$T/$1/xtpd.log" 2>/dev/null || echo 0) -gt ${before:-0} ]] && break; sleep 0.1; done
}
stop() { kill "${PID[$1]}"; for _ in $(seq 1 50); do kill -0 "${PID[$1]}" 2>/dev/null || break; sleep 0.1; done; unset "PID[$1]"; }
status() { "$R" "$X/bin/xtp_request.rex" --socket "$T/$1/xtpd.sock" STATUS; }
waitfresh() { for _ in $(seq 1 100); do s=$(status "$1" 2>/dev/null || true); [[ "$s" == *"status FRESH peer ed209k epoch 2 version 1 ready yes"* ]] && { echo "$s"; return 0; }; sleep 0.2; done; echo "$s"; return 1; }
call() { timeout ${CALL_TIMEOUT:-30} "$R" "$K/bin/xtp_call.rex" --socket "$T/$1/xtpd.sock" "$2" "$3" "$4"; }

# ---- the state item 1 left on 25 Nov (raw36 after pass 2) ----
"$R" "$K/bin/item1_files.rex" ed209k 10.36.0.2 "$T/k" >/dev/null
E k peer cats2 raw36 10.36.0.3 >/dev/null
localise k
install -m 600 "$T/k/service.keys" "$T/k/role.keys" "$T/k/role-for-cats2" "$T/l/"
"$R" "$K/bin/item1_files.rex" cats2 10.36.0.2 "$T/l" >/dev/null
E l peer ed209k raw36 10.36.0.2 >/dev/null
localise l
( cd "$K/pkg/oorexx_ldap_identity_v0.1-dev9" && exec ip netns exec g1k "$R" "$X/tests/ldap_fixture.rex" 1389 "$T/ldap.ready" ) >"$T/ldap.out" 2>&1 & LPID=$!
for _ in $(seq 1 100); do [[ -s "$T/ldap.ready" ]] && break; sleep 0.1; done
[[ -s "$T/ldap.ready" ]] || fail "LDAP fixture did not start"
start k; start l
waitfresh l >/dev/null || fail "item 1 state: cats2 is not FRESH"
pass "item 1 state rebuilt: cats2 resolves ed209k FRESH over raw36"

# ---- G1 step: the echo key on cats2 (key material: Tom's direct approval in the field) ----
out=$(E l key xtp.echo authenticate) || fail "key: $out"
[[ "$out" == *"PASS key for xtp.echo"* ]] || fail "key: $out"
grep -qE '[0-9a-f]{64}' <<<"$out" && fail "the key verb printed a secret"
[[ $(stat -c %a "$T/l/service.keys") == 600 ]] || fail "service.keys is not 600 after the key verb"
out=$(E l key xtp.echo authenticate); [[ "$out" == *"already has a key"* ]] || fail "second key run: $out"
pass "key: xtp.echo key added on cats2, mode 600, never printed; a second run changes nothing"

# ---- copy cats2's three files to ed209m (through Tom's PC in the field) ----
install -m 600 "$T/l/service.keys" "$T/l/role.keys" "$T/l/role" "$T/m/"
out=$(E m init ed209m "$T/m" "$T/m/xtpd.log") || fail "init: $out"
pass "init: ed209m's xtpd.conf written from copied files"
out=$(E m init ed209m "$T/m" "$T/m/xtpd.log") && fail "init ran twice: $out"
pass "init refuses a node that already has xtpd.conf"
E m listen raw36 10.36.0.4 >/dev/null || fail "listen raw36"
E m listen udp 10.36.0.4 >/dev/null || fail "listen udp"
out=$(E m listen raw36 10.9.9.9) && fail "listen accepted an address not on an interface: $out"
pass "listen refuses an address that is not on this node"
E m peer ed209k raw36 10.36.0.2 >/dev/null || fail "peer ed209k"
E m peer cats2 raw36 10.36.0.3 >/dev/null || fail "peer cats2"
E m service xtp.roles management authenticate "$R" "$X/libexec/xtp_roles.rex" "$T/m/role" >/dev/null || fail "service xtp.roles"
E m service xtp.echo management authenticate "$R" "$K/bin/xtp_echo.rex" ed209m >/dev/null || fail "service xtp.echo"
out=$(E m service xtp.nokey management authenticate /bin/cat) && fail "service without a key accepted: $out"
pass "service refuses a protected service that has no key"
# a bad edit is put back: an unknown key word in xtpd.conf makes the set fail to parse
cp "$T/m/peers.txt" "$T/m/peers.before"
out=$(E m peer Bad_Name raw36 1.2.3.4) && fail "bad peer name accepted"
cmp -s "$T/m/peers.txt" "$T/m/peers.before" || fail "a refused edit changed peers.txt"
pass "a refused edit leaves the file as it was"

# ---- ed209k and cats2 learn ed209m (R6 and R1 in the field) ----
E k peer ed209m raw36 10.36.0.4 >/dev/null || fail "k peer ed209m"
stop k; start k
E l listen raw36 10.36.0.3 >/dev/null || fail "l listen raw36"
E l listen udp 10.36.0.3 >/dev/null || fail "l listen udp"
E l peer ed209m raw36 10.36.0.4 >/dev/null || fail "l peer ed209m"
E l service xtp.echo management authenticate "$R" "$K/bin/xtp_echo.rex" cats2 >/dev/null || fail "l service xtp.echo"
E l service xtp.roles management authenticate "$R" "$X/libexec/xtp_roles.rex" "$T/l/role" >/dev/null || fail "l service xtp.roles"
stop l; start l
waitfresh l >/dev/null || fail "cats2 not FRESH after learning ed209m"
pass "ed209k and cats2 restarted with ed209m as a peer; cats2 still FRESH"

# ---- G1 exit test, raw IP 36 ----
start m
s=$(waitfresh m) || fail "ed209m not FRESH: $s"
pass "ed209m resolves LDAP.main FRESH: $s"
grep -q 'role: probe of MAIN ed209k at 2.1 protection authenticate -> CONFIRM ed209k MAIN 2 1' "$T/m/xtpd.log" || fail "no authenticated CONFIRM in ed209m's log"
pass "ed209m's log holds the authenticated CONFIRM from ed209k"
grep -q 'role: fetched .* bytes from cats2' "$T/m/xtpd.log" || fail "ed209m did not fetch the role from cats2 (xtp.roles on cats2)"
pass "ed209m can also fetch the role record from cats2"
out=$(call m xtp.echo cats2 "hello from ed209m") || fail "echo m->cats2: $out"
[[ "$out" == "PASS xtp.echo cats2 -> ECHO cats2 hello from ed209m"* ]] || fail "echo m->cats2: $out"
pass "raw36: $out"
out=$(call l xtp.echo ed209m "hello from cats2") || fail "echo cats2->m: $out"
[[ "$out" == "PASS xtp.echo ed209m -> ECHO ed209m hello from cats2"* ]] || fail "echo cats2->m: $out"
pass "raw36: $out"
grep -q 'accepted: xtp.echo from ed209m key .* protection authenticate' "$T/l/xtpd.log" || fail "cats2 has no receipt for the echo session"
pass "cats2's receipt: accepted xtp.echo from ed209m at protection authenticate"
out=$(call m xtp.nothere cats2 "x") && fail "unregistered service answered: $out"
pass "an unregistered service is refused: $out"
out=$(call m xtp.echo ed209z "x") && fail "unknown peer answered: $out"
pass "an unknown peer is refused: $out"

# ---- ed209m restarts (the reboot in the field): FRESH again with no help ----
stop m; rm -f "$T/m/routes.tsv"; start m
s=$(waitfresh m) || fail "ed209m not FRESH after restart: $s"
pass "after restart: ed209m FRESH again"

# ================= G2: NewShell over XTP =================
[[ -x /opt/newshell/bin/nsh-xtp ]] || fail "no /opt/newshell/bin/nsh-xtp"
# the newshell.ro key on cats2, then cats2's service.keys to ed209m (key material: Tom's yes in the field)
out=$(E l key newshell.ro authenticate) || fail "key newshell.ro: $out"
install -m 600 "$T/l/service.keys" "$T/m/service.keys"
out=$(E l service newshell.ro management authenticate /opt/newshell/bin/nsh-xtp) || fail "l service newshell.ro: $out"
out=$(E m service newshell.ro management authenticate /opt/newshell/bin/nsh-xtp) || fail "m service newshell.ro: $out"
stop l; start l; stop m; start m
waitfresh m >/dev/null || fail "ed209m not FRESH after G2 config"
pass "newshell.ro registered on cats2 and ed209m with a shared key; ed209m FRESH"
callall() { timeout ${CALL_TIMEOUT:-30} "$R" "$K/bin/xtp_call.rex" --socket "$T/$1/xtpd.sock" --all "$2" "$3" "$4"; }
out=$(callall m newshell.ro cats2 describe) || fail "describe: $out"
grep -q '^You write ooRexx 5 code for NewShell' <<<"$out" || fail "describe brief missing: $out"
[[ "$(tail -1 <<<"$out")" == "PASS newshell.ro cats2 ("* ]] || fail "describe: $(tail -3 <<<"$out")"
pass "describe on cats2 from ed209m: $(tail -1 <<<"$out")"
out=$(callall m newshell.ro cats2 host) || fail "host: $out"
grep -q '^hostname ' <<<"$out" || fail "host table missing: $out"
pass "host on cats2: $(grep '^hostname ' <<<"$out" | tr -s ' ')"
out=$(callall m newshell.ro cats2 "ls /opt/newshell/bin") || fail "ls: $out"
grep -q '^relPath' <<<"$out" && grep -q 'opt/newshell/bin/nsh-xtp' <<<"$out" || fail "ls table: $out"
pass "ls /opt/newshell/bin on cats2 comes back as a table ($(grep -c 'opt/newshell/bin/' <<<"$out") rows)"
out=$(callall m newshell.ro cats2 "ls $T/l") && fail "nobody could list cats2's xtpd directory: $out"
grep -q 'ERR not a folder that user nobody may read' <<<"$out" || fail "ls of a root-only folder: $out"
pass "the hook runs as nobody: a root-only folder (cats2's xtpd files) is refused"
out=$(callall m newshell.ro cats2 "run /tmp/x.rex") && fail "a run request was accepted: $out"
grep -q 'ERR unknown request: run' <<<"$out" || fail "run: $out"
pass "nothing runs code: 'run' is refused until G4"
out=$(callall l newshell.ro ed209m describe) || fail "describe cats2->m: $out"
pass "describe on ed209m from cats2: $(tail -1 <<<"$out")"
ls -d /tmp/nsh-xtp.* 2>/dev/null && fail "the hook left a state directory behind"
pass "no state directory left behind"
grep -q 'accepted: newshell.ro from ed209m key .* protection authenticate' "$T/l/xtpd.log" || fail "no receipt on cats2"
pass "cats2's receipt: accepted newshell.ro from ed209m at protection authenticate"
for d in k l m; do grep -qE '[0-9a-f]{64}' "$T/$d/xtpd.log" && fail "a 64-hex secret appears in $d's log"; done
pass "no secret in any log"
echo "PASS G2 rehearsal: $n checks"
