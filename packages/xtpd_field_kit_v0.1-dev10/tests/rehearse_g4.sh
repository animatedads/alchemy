#!/usr/bin/env bash
# rehearse_g4.sh -- grid plan v0.11, G4 (the Auth: signed scripts run as a delegate), rehearsed on one host.
# It replays G1, G2 and G3 first.  The signer socket is socat here; in the field it is systemd (Accept=yes).
# Needs socat, and makes the accounts rexxos-auth and rexxos-run on this host.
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
net_down() {
  for n in k l m; do ip netns del g1$n 2>/dev/null || true; ip link del g1v$n 2>/dev/null || true; done
  ip link del g1br 2>/dev/null || true
  # a namespace is torn down a moment after its name goes: wait until its links are gone
  for _ in $(seq 1 50); do ip -o link show | grep -q ' g1[vb]' || break; sleep 0.1; done
}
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
  [[ -n "${SPID:-}" ]] && kill $SPID ${SPID2:-} 2>/dev/null || true
  [[ -n "${KEEP:-}" ]] && echo "kept $T $S" || { rm -rf "$T"; [[ -n "${S:-}" ]] && rm -rf "$S"; }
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
waitfresh() { for _ in $(seq 1 100); do s=$(status "$1" 2>/dev/null || true); [[ "$s" == *"status FRESH peer ed209k epoch ${EP:-2} version 1 ready yes"* ]] && { echo "$s"; return 0; }; sleep 0.2; done; echo "$s"; return 1; }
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
grep -q '^runAs *nobody$' <<<"$out" || fail "host does not say runAs nobody: $out"
pass "the hook says it runs as nobody (runAs line)"
out=$(callall m newshell.ro cats2 "ls /root") && fail "nobody could list /root: $out"
grep -q 'ERR not a folder that user nobody may read: /root' <<<"$out" || fail "ls /root: $out"
pass "ls /root (mode 700) is refused"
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
# ================= G3: the grid watcher =================
grep -q '^bootId ' <<<"$(callall m newshell.ro cats2 host)" || fail "host has no bootId (NewShell kit dev4)"
pass "host reports bootId"
printf 'watch cats2\ndown_after 2\n' > "$T/m/watch.conf"
printf 'watch ed209m\ndown_after 2\n' > "$T/l/watch.conf"
watch() { "$R" "$K/bin/grid_watch.rex" --conf "$T/$1/watch.conf" --state "$T/$1/grid" --log "$T/$1/grid.log" \
          --socket "$T/$1/xtpd.sock" --verbose 2>>"$T/$1/watch.err"; }
watch m; watch l
grep -q 'INFO  MU_READY cats2 host' "$T/m/grid.log" || fail "ed209m's watcher: no MU_READY cats2: $(cat "$T/m/grid.log")"
grep -q 'INFO  MU_READY ed209m host' "$T/l/grid.log" || fail "cats2's watcher: no MU_READY ed209m"
pass "first pass: each watcher records the other MU_READY"
grep -qP '^cats2\tREADY\t' "$T/m/grid/peers.tsv" || fail "peers.tsv: $(cat "$T/m/grid/peers.tsv")"
pass "ed209m's peers.tsv: cats2 READY"
# cats2 goes away (in the field: its reboot)
stop l
watch m
grep -q 'MU_DOWN cats2' "$T/m/grid.log" && fail "MU_DOWN after one missed pass (down_after is 2)"
watch m
grep -q 'WARN  MU_DOWN cats2 after 2 passes' "$T/m/grid.log" || fail "no MU_DOWN cats2: $(cat "$T/m/grid.log")"
pass "cats2 gone: MU_DOWN after 2 passes, not 1"
start l
watch m
[[ $(grep -c 'INFO  MU_READY cats2' "$T/m/grid.log") -eq 2 ]] || fail "no second MU_READY cats2: $(cat "$T/m/grid.log")"
pass "cats2 back: MU_READY again, seen from ed209m without touching cats2"
grep -qP '^cats2\tREADY\t.*\t0\t' "$T/m/grid/peers.tsv" || fail "peers.tsv after return: $(cat "$T/m/grid/peers.tsv")"
pass "peers.tsv: cats2 READY, fails back to 0"
# ================= G4: the Auth =================
command -v socat >/dev/null || fail "needs socat for the signer socket"
S="$(mktemp -d /tmp/g4sig.XXXXXX)"; chmod 755 "$S"; mkdir "$S/units"
A() { local nd="$1"; shift; "$R" "$K/bin/auth_admin.rex" --dir "$S/auth" --etc "$T/$nd/authetc" --state "$T/$nd/seen" --units "$S/units" "$@"; }
RM() { "$R" "$K/bin/nsh_remote.rex" --socket "$T/m/xtpd.sock" --auth-socket "${SOCK:-$S/sign.sock}" --grant-file "$T/m/grant" "$@"; }
out=$(A m setup-signer ed209m) || fail "setup-signer: $out"
[[ "$(stat -c '%a %U' "$S/auth")" == "700 rexxos-auth" ]] || fail "signer dir is not 700 rexxos-auth"
grep -q '^Accept=yes' "$S/units/rexxos-auth.socket" && grep -q '^User=rexxos-auth' "$S/units/rexxos-auth@.service" || fail "unit files"
pass "setup-signer: locked account, 700 folder, socket and service units; no key yet"
out=$(A m init grid) || fail "init: $out"
pub=$(grep '^PUBLIC ' <<<"$out" | cut -d' ' -f2-)
seed=$(cut -d' ' -f3 "$S/auth/auth.key")
grep -q "$seed" <<<"$out" && fail "init printed the private key"
[[ "$(stat -c '%a %U' "$S/auth/auth.key")" == "600 rexxos-auth" ]] || fail "auth.key is not 600 rexxos-auth"
out=$(A m init grid) && fail "init replaced a key: $out"
pass "init: key made, 600 rexxos-auth, only the public line printed; a second init is refused"
sign_up() { socat -t 20 UNIX-LISTEN:"$1",fork,mode=660,user=root,group=rexxos-authuse EXEC:"setpriv --reuid=rexxos-auth --regid=rexxos-auth --clear-groups $R $K/bin/auth_sign.rex --dir $S/auth --ttl $2 ed209m" 2>>"$S/socat.err" & }
sign_up "$S/sign.sock" 60; SPID=$!
sign_up "$S/sign1.sock" 1; SPID2=$!
for _ in $(seq 1 50); do [[ -S "$S/sign.sock" && -S "$S/sign1.sock" ]] && break; sleep 0.1; done
out=$(RM status) || fail "status: $out"
[[ "$out" == "OK auth grid key "*" node ed209m locked no grant none" ]] || fail "status: $out"
pass "signer answers through its socket as rexxos-auth: $out"
out=$(setpriv --reuid=nobody --regid="$(id -g nobody)" --clear-groups "$R" "$K/bin/nsh_remote.rex" --auth-socket "$S/sign.sock" status 2>&1) && fail "nobody reached the signer: $out"
pass "a user outside rexxos-authuse cannot reach the signer"
for nd in l k; do
  A $nd setup-host >/dev/null || fail "setup-host $nd"
  out=$(A $nd trust $pub) || fail "trust $nd: $out"
  out=$(A $nd delegate grid root) && fail "root accepted as delegate: $out"
  out=$(A $nd delegate grid rexxos-run) || fail "delegate $nd: $out"
done
other="grid 0123456789abcdef 0123456789abcdef$(printf '0%.0s' $(seq 1 48))"
out=$(A k trust $other) && fail "a second key was trusted over the first: $out"
pass "hosts cats2 and ed209k: trust the Auth's public key, delegate rexxos-run; root as delegate and a second key are refused"
out=$(E l key newshell.run encrypt) || fail "key newshell.run: $out"
install -m 600 "$T/l/service.keys" "$T/m/service.keys"; install -m 600 "$T/l/service.keys" "$T/k/service.keys"
E l service newshell.run management encrypt "$R" "$K/bin/nsh_run.rex" cats2 --etc "$T/l/authetc" --state "$T/l/seen" --log "$T/l/run.log" >/dev/null || fail "l service newshell.run"
E k service newshell.run management encrypt "$R" "$K/bin/nsh_run.rex" ed209k --etc "$T/k/authetc" --state "$T/k/seen" --log "$T/k/run.log" --oorexx "$K/oorexx" >/dev/null || fail "k service newshell.run"
stop k; start k; stop l; start l; stop m; start m
waitfresh m >/dev/null || fail "ed209m not FRESH after G4 config"
pass "newshell.run registered at protection encrypt on cats2 and ed209k; ed209m FRESH"
printf 'say "hello from" value("NODE", , "ENVIRONMENT")\naddress system "id -un"\nsay "shadow readable:" .File~new("/etc/shadow")~canRead\n' > "$T/s1.rex"
out=$(RM run cats2 "$T/s1.rex") && fail "ran with no grant: $out"
pass "no grant, no signature: $(tail -1 <<<"$out")"
out=$(RM grant 6 600) || fail "grant: $out"
out=$(RM grant 6 600) && fail "a second grant while one is held: $out"
grep -q 'HELD' <<<"$out" || fail "second grant: $out"
[[ "$(stat -c %a "$T/m/grant")" == 600 ]] || fail "grant file mode"
pass "grant: request-and-lock; a second holder gets HELD"
out=$(RM run cats2 "$T/s1.rex" --save "$T/m/saved") || fail "signed run on cats2: $out"
grep -q '^hello from cats2$' <<<"$out" && grep -q '^rexxos-run$' <<<"$out" && grep -q '^shadow readable: 0$' <<<"$out" && grep -q '^rc 0$' <<<"$out" || fail "run output: $out"
pass "G4 exit: a signed script ran on cats2 as rexxos-run (cannot read /etc/shadow): $(tail -1 <<<"$out")"
out=$(RM run ed209k "$T/s1.rex") || fail "signed run on ed209k: $out"
grep -q '^hello from ed209k$' <<<"$out" || fail "run on ed209k: $out"
pass "a signed script ran on ed209k as well, with the kit's own ooRexx (ed209k stays thin: no deployer, no NewShell)"
out=$(RM unsigned cats2 "$T/s1.rex") && fail "an unsigned script ran: $out"
grep -q '^REFUSED UNSIGNED' <<<"$out" || fail "unsigned: $out"
pass "G4 exit: the same script unsigned is refused: $(head -1 <<<"$out")"
out=$(RM resend cats2 "$T/m/saved") && fail "a replay ran: $out"
grep -q '^REFUSED REPLAY' <<<"$out" || fail "replay: $out"
pass "the same signed request sent twice is refused: REPLAY"
out=$(RM resend ed209k "$T/m/saved") && fail "ran on the wrong node: $out"
grep -q '^REFUSED WRONG_TARGET' <<<"$out" || fail "wrong target: $out"
pass "a request signed for cats2 is refused on ed209k: WRONG_TARGET"
sed 's/$/20/' "$T/m/saved" > "$T/m/tamper1"
out=$(RM resend cats2 "$T/m/tamper1") && fail "a changed script ran: $out"
grep -q '^REFUSED HASH_MISMATCH' <<<"$out" || fail "changed script: $out"
sed 's/|cats2|/|ed209k|/' "$T/m/saved" > "$T/m/tamper2"
out=$(RM resend ed209k "$T/m/tamper2") && fail "a changed envelope ran: $out"
grep -q '^REFUSED BAD_SIGNATURE' <<<"$out" || fail "changed envelope: $out"
pass "a changed script is HASH_MISMATCH; a changed envelope is BAD_SIGNATURE"
printf 'say "about to fail"\nexit 3\n' > "$T/s2.rex"
out=$(RM run cats2 "$T/s2.rex") && fail "rc 3 reported as PASS: $out"
grep -q '^rc 3$' <<<"$out" || fail "rc 3: $out"
pass "a script ending rc 3 is reported as rc 3 and FAIL"
{ printf 'say "big script ok"\n'; for i in $(seq 1 400); do printf '/* padding line %04d to make the request large %s */\n' $i "xxxxxxxxxxxxxxxxxxxxxxxx"; done; } > "$T/s3.rex"
[[ $(stat -c %s "$T/s3.rex") -gt 20000 ]] || fail "s3 too small"
out=$(RM run cats2 "$T/s3.rex") || fail "a 20 KB script: $out"
pass "a $(stat -c %s "$T/s3.rex")-byte script crosses the encrypted session and runs"
if [[ -d /opt/newshell/src ]]; then
  printf 'say "newshell folder class:" .FileSystem~new("/")~folder("/opt/newshell/bin")~class~id\n::requires "FileSystem.cls"\n' > "$T/s4.rex"
  out=$(RM run cats2 "$T/s4.rex") || fail "NewShell classes in a signed script: $out"
  grep -q '^newshell folder class: FsFolder' <<<"$out" || grep -qi '^newshell folder class: FSFOLDER' <<<"$out" || fail "NewShell script output: $out"
  pass "a signed script uses NewShell's FileSystem class on cats2: $(grep '^newshell folder' <<<"$out")"
else
  out=$(RM run cats2 "$T/s1.rex") || fail "fifth run: $out"
fi
out=$(RM run ed209k "$T/s1.rex") || fail "sixth run: $out"
out=$(RM run cats2 "$T/s1.rex") && fail "a seventh request under a grant of 6: $out"
grep -q 'GRANT_SPENT' <<<"$out" || fail "spent grant: $out"
pass "n is a count: the seventh request under a grant of 6 is refused GRANT_SPENT"
out=$(RM grant 5 2) || fail "new grant after a spent one: $out"
sleep 3
out=$(RM run cats2 "$T/s1.rex") && fail "ran under a grant past its time: $out"
grep -q 'NO_GRANT\|GRANT_EXPIRED' <<<"$out" || fail "expired grant: $out"
pass "n is a time window too: a 2 s grant signs nothing after 3 s"
out=$(RM grant 5 600) || fail "grant: $out"
out=$(RM release) || fail "release: $out"
[[ "$(RM status)" == *"grant none" ]] || fail "status after release"
out=$(RM grant 5 600) || fail "grant after release: $out"
pass "release gives the Auth back; the next holder can take it"
out=$(A m lock) || fail "lock: $out"
out=$(RM run cats2 "$T/s1.rex") && fail "ran while locked: $out"
grep -q 'ERR LOCKED' <<<"$out" || fail "locked run: $out"
out2=$(RM unsigned cats2 "$T/s1.rex") && fail "unsigned ran while locked"
[[ "$(RM status)" == *"locked yes"* ]] || fail "status does not say locked"
pass "G4 exit: locking the Auth stops both: signed (ERR LOCKED from the signer) and unsigned (REFUSED UNSIGNED)"
out=$(A m unlock) || fail "unlock: $out"
out=$(RM run cats2 "$T/s1.rex") || fail "run after unlock: $out"
pass "after unlock a signed script runs again"
A k undelegate grid >/dev/null || fail "undelegate"
out=$(RM run ed209k "$T/s1.rex") && fail "ran with no delegate: $out"
grep -q '^REFUSED NO_DELEGATE' <<<"$out" || fail "no delegate: $out"
A k delegate grid rexxos-run >/dev/null || fail "delegate again"
pass "no delegate on the target, no run: NO_DELEGATE"
out=$(SOCK="$S/sign1.sock" RM run cats2 "$T/s1.rex") && fail "an expired request ran: $out"
grep -q '^REFUSED EXPIRED' <<<"$out" || fail "expired: $out"
pass "a request past its time is refused: EXPIRED (signer with a 1 s lifetime)"
grep -q 'INFO  ACCEPTED auth grid grant .* delegate rexxos-run' "$T/l/run.log" && grep -q 'INFO  RAN auth grid .* rc 0' "$T/l/run.log" && grep -q 'WARN  REFUSED REPLAY' "$T/l/run.log" || fail "cats2 run.log: $(tail -5 "$T/l/run.log")"
grep -q 'INFO  SIGNED grant .* seq 1 to cats2 sha256' "$S/auth/sign.log" && grep -q 'WARN  REFUSED LOCKED' "$S/auth/sign.log" || fail "sign.log: $(tail -5 "$S/auth/sign.log")"
grep -q 'say "hello' "$T/l/run.log" "$S/auth/sign.log" && fail "a script's text is in a log"
pass "logs: the signer logs each signature and refusal; the host logs ACCEPTED, RAN and REFUSED; never the script"
grep -rl "$seed" "$T" "$S" 2>/dev/null | grep -v "/auth/auth.key$" | grep -q . && fail "the private key appears outside auth.key"
ls -d /tmp/nsh-run.* >/dev/null 2>&1 && fail "a run folder was left behind"
pass "the private key is nowhere but auth.key; no run folder left behind"

# ================= the role re-seal (separate order G4R) =================
RS() { ip netns exec g1$1 "$R" "$K/bin/role_reseal.rex" --dir "$T/$1" "${@:2}"; }
out=$(RS l ed209m) && fail "re-seal ran on the spare: $out"
grep -q 'not the role.s main' <<<"$out" || fail "re-seal on spare: $out"
pass "re-seal refuses to run on a node that is not main"
out=$(RS k ed209m) || fail "re-seal: $out"
grep -q '^now ROLE|LDAP|ed209k|cats2|3|1|ed209m|test1$' <<<"$out" || fail "re-seal output: $out"
[[ "$(stat -c %a "$T/k/role")" == 600 && -f "$T/k/role.prev" ]] || fail "role file mode or role.prev"
tagk=$(sed -n 3p "$T/k/role"); grep -q "$tagk" <<<"$out" && fail "re-seal printed the tag"
pass "re-seal on ed209k: epoch 3, seeds ed209m, role.prev kept: $(grep '^now' <<<"$out")"
EP=3
stop k; start k
rolecmd() { "$R" "$X/bin/xtp_request.rex" --socket "$T/$1/xtpd.sock" ROLE; }
out=$(rolecmd l) || true; out=$(rolecmd m) || true
waitfresh l >/dev/null || fail "cats2 did not reach epoch 3: $(status l)"
s=$(waitfresh m) || fail "ed209m did not reach epoch 3: $(status m)"
head -1 "$T/m/role" | grep -q '^ROLE|LDAP|ed209k|cats2|3|1|ed209m|test1$' || fail "ed209m's role file: $(head -1 "$T/m/role")"
pass "cats2 and ed209m catch up to epoch 3 with the ROLE command, no restart: $s"
stop m; start m; stop l; start l
waitfresh m >/dev/null || fail "ed209m not FRESH at epoch 3 after a restart"
waitfresh l >/dev/null || fail "cats2 not FRESH at epoch 3 after a restart"
out=$(RM run cats2 "$T/s1.rex") || fail "signed run after the re-seal: $out"
pass "after restarts both are FRESH at epoch 3, and a signed script still runs"
echo "PASS G4 rehearsal: $n checks"
