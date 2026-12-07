#!/bin/bash
# test_socket_activation.sh KIT -- the signer behind real socket activation (Accept=yes style).
# systemd-socket-activate --accept --inetd hands each connection to auth_sign.rex as its stdin and
# stdout, which is what rexxos-auth.socket + rexxos-auth@.service do in the field.  The signer runs
# as rexxos-auth with a bare environment, like a systemd service.  No XTP in this test.
# Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 December 2026.
set -u
K="${1:?usage: test_socket_activation.sh KIT}"; R="$K/bin/kit-rexx"
n=0; pass() { n=$((n+1)); echo "PASS $*"; }
fail() { echo "FAIL $*"; [[ -n "${PID:-}" ]] && kill "$PID" 2>/dev/null; exit 1; }
command -v systemd-socket-activate >/dev/null || { echo "SKIP no systemd-socket-activate here"; exit 0; }
S="$(mktemp -d /tmp/g4act.XXXXXX)"; chmod 755 "$S"; mkdir "$S/units"
A() { "$R" "$K/bin/auth_admin.rex" --dir "$S/auth" --units "$S/units" "$@"; }
RM() { "$R" "$K/bin/nsh_remote.rex" --auth-socket "$S/sign.sock" --grant-file "$S/grant" "$@"; }
A setup-signer ed209m >/dev/null || fail "setup-signer"
A init grid >/dev/null || fail "init"
home="$(getent passwd rexxos-auth | cut -d: -f6)"
systemd-socket-activate -l "$S/sign.sock" --accept --inetd -- \
  setpriv --reuid=rexxos-auth --regid=rexxos-auth --clear-groups \
  env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin HOME="$home" USER=rexxos-auth LOGNAME=rexxos-auth SHELL=/usr/sbin/nologin \
  "$R" "$K/bin/auth_sign.rex" --dir "$S/auth" ed209m 2>"$S/activate.err" &
PID=$!
for _ in $(seq 1 50); do [[ -S "$S/sign.sock" ]] && break; sleep 0.1; done
out=$(RM status) || fail "status through the activated socket: $out"
[[ "$out" == "OK auth grid key "*" locked no grant none" ]] || fail "status: $out"
pass "status through an activated socket (connection is the signer's stdin and stdout): $out"
for i in $(seq 1 20); do out=$(RM status) || fail "status $i of 20: $out"; done
pass "20 requests one after another, each its own signer process"
for i in 1 2 3 4 5 6; do RM status >"$S/par.$i" 2>&1 & done; wait $(jobs -p | grep -v "^$PID$") 2>/dev/null
ok=$(grep -l '^OK auth grid' "$S"/par.* | wc -l)
[[ "$ok" == 6 ]] || fail "6 at once: only $ok answered"
pass "6 requests at once all answered"
out=$(RM grant 2 60) || fail "grant: $out"
h=$(printf 'say 1\n' | sha256sum | cut -d' ' -f1)
id=$(cut -d' ' -f1 "$S/grant")
ans=$(printf 'SIGN %s cats2 %s\n' "$id" "$h" | socat -t 5 - UNIX-CONNECT:"$S/sign.sock")
[[ "$ans" == "OK NSRUN/1|grid|"*"|cats2|"*"|$h "* ]] || fail "SIGN: $ans"
sig=${ans##* }; [[ ${#sig} == 128 ]] || fail "signature is not 64 bytes of hex: ${#sig}"
pass "SIGN through the activated socket returns an envelope and a 64-byte signature"
A lock >/dev/null; out=$(RM status); [[ "$out" == *"locked yes"* ]] || fail "lock: $out"
ans=$(printf 'SIGN %s cats2 %s\n' "$id" "$h" | socat -t 5 - UNIX-CONNECT:"$S/sign.sock")
[[ "$ans" == "ERR LOCKED"* ]] || fail "locked signer answered: $ans"
A unlock >/dev/null
pass "lock is seen at once by the next activated signer: $ans"
out=$(RM release) || fail "release: $out"
[[ -s "$S/activate.err" ]] && grep -v "^Listening on\|^Communicating with\|^Execing\|^Spawned\|^Child .* died\|^Connection from" "$S/activate.err" | head -5
kill "$PID" 2>/dev/null
rm -rf "$S"
echo "PASS socket activation: $n checks"
