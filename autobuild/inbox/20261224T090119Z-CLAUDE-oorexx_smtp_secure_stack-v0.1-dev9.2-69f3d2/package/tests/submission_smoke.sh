#!/usr/bin/env bash
# Sending, on the real service program: submission (587) and the outbound workers, against mail servers of a small Internet
# of our own.  Scratch keys made here.  Coding: Claude (Opus 5.6), 23 Dec 2026, dev9.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; source "$ROOT/tests/runtime_env.sh"; REXX_BIN="${REXX_BIN:-rexx}"
T="$(mktemp -d)"; PORT="${SMTP_TEST_PORT:-25835}"; SUB=$((PORT+1)); MX=$((PORT+2)); P=""; M=""
trap '[ -n "$P" ] && kill -9 $P 2>/dev/null; [ -n "$M" ] && kill $M 2>/dev/null; [ -n "${KEEP:-}" ] && echo "kept $T" || rm -rf "$T"' EXIT
rc=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }; q() { "$@" >/dev/null 2>&1; }
for v in ${!RF_SMTP_@}; do [ $v = RF_SMTP_BRIDGE_DIR ] || unset $v; done
export SEC="$T/sec"; mkdir -p "$SEC" "$T/store" "$T/mx"
for ca in ca other pub; do q openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=$ca" -addext keyUsage=critical,keyCertSign,cRLSign -keyout "$SEC/$ca.key" -out "$SEC/$ca.pem"; done
issue() { q openssl req -newkey rsa:2048 -nodes -subj "/CN=$1" -keyout "$SEC/$1.key" -out "$SEC/$1.csr"
  printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=%s\nsubjectAltName=%s\n' "$4" "$3" >"$SEC/x"
  q openssl x509 -req -in "$SEC/$1.csr" -CA "$SEC/$2.pem" -CAkey "$SEC/$2.key" -CAcreateserial -days 2 -extfile "$SEC/x" -out "$SEC/$1.pem"; }
issue server ca DNS:mail.rasenfalcon.com serverAuth,clientAuth; for w in tom cornerman; do issue $w ca email:$w@rasenfalcon.com emailProtection,clientAuth; done
issue mallory other email:tom@rasenfalcon.com emailProtection,clientAuth; issue smimeonly ca email:tom@rasenfalcon.com emailProtection
issue mx1 pub DNS:mx1.good.test serverAuth; issue mxdrop pub DNS:mx.drop.test serverAuth
q openssl genrsa -out "$SEC/dkim.key" 2048; q openssl rsa -in "$SEC/dkim.key" -pubout -out "$SEC/dkim.pub"
export PWTOM=test-word-only-1
python3 - >"$T/users" <<'P'
import hashlib,os
for a in ('tom','reader'):
    s=os.urandom(16); print(a+'@rasenfalcon.com rw pbkdf2-sha512$10000$'+s.hex()+'$'+hashlib.pbkdf2_hmac('sha512',os.environ['PWTOM'].encode(),s,10000).hex())
P
printf '# who may send\ntom@rasenfalcon.com GLOBAL\ncornerman@rasenfalcon.com GLOBAL\n' >"$T/senders"
export RF_SMTP_HOST=127.0.0.1 RF_SMTP_PORT=$PORT RF_SMTP_LOCAL_DOMAINS=rasenfalcon.com RF_SMTP_STORE_ROOT="$T/store" RF_SMTP_CATALOGUE_PATH="$T/catalogue.tsv" RF_SMTP_CERT_FILE="$SEC/server.pem" RF_SMTP_KEY_FILE="$SEC/server.key" \
  RF_SMTP_READY_FILE="$T/ready" RF_SMTP_SMIME_CA_FILE="$SEC/ca.pem" RF_SMTP_BRIDGE_DIR="$ROOT/bridge" RF_SMTP_MAILBOXES="tom@rasenfalcon.com cornerman@rasenfalcon.com postmaster@rasenfalcon.com=tom@rasenfalcon.com" \
  RF_SMTP_SUBMIT_PORT=$SUB RF_SMTP_SENDERS_FILE="$T/senders" RF_SMTP_USERS_FILE="$T/users" RF_SMTP_PUBLIC_CA_FILE="$SEC/pub.pem" RF_SMTP_DKIM_SELECTOR=s1 RF_SMTP_DKIM_KEY_FILE="$SEC/dkim.key" RF_SMTP_NODE=TESTHOST RF_SMTP_COUNTRY=GB RF_SMTP_WATCH_SECONDS=1
cd "$ROOT"; PROG="tests/submission_server.rex"
code() { "$REXX_BIN" $PROG $MX >"$T/c" 2>&1; echo $?; }
up() { rm -f "$T/ready" "$T/ready.submit"; "$REXX_BIN" $PROG $MX >>"$T/out" 2>&1 & P=$!; for _ in $(seq 200); do [ -s "$T/ready" ] && [ -s "$T/ready.submit" ] && return; sleep .1; done; fail "did not start"; tail "$T/out"; exit 1; }
[ "$(RF_SMTP_SENDERS_FILE=$T/none code)" = 78 ] && pass "no senders file: exit 78" || { fail "no senders file"; tail -3 "$T/c"; }
printf 'tom@rasenfalcon.com\n' >"$T/bad"; [ "$(RF_SMTP_SENDERS_FILE=$T/bad code)" = 78 ] && grep -q 'line 1 is not' "$T/c" && pass "a sender without GLOBAL: exit 78" || fail "bad senders file"
printf 'x@example.net GLOBAL\n' >"$T/bad"; [ "$(RF_SMTP_SENDERS_FILE=$T/bad code)" = 78 ] && pass "a sender of another domain: exit 78" || fail "foreign sender"
python3 tests/submission_mx.py $MX "$T/mx" & M=$!; up
C="python3 tests/submission_client.py $SUB 127.0.0.1"; $C doors || { rc=1; tail -5 "$T/out"; }; $C send || rc=1
dec() { printf '%b' "${1//%/\\x}"; }
box() { : >"$T/got"; while IFS=$'\t' read -r o r m; do o=$(dec "$o"); echo "$(grep -a -m1 '^Subject:' "$T/store/objects/$o.eml" | cut -c10- | tr -d '\r' | tr ' ' _) $(dec "$r") $(dec "$m")" >>"$T/got"; done <"$T/store/memberships.tsv"; }
arrived() { grep -la "^Subject: $1" "$T"/mx/*.eml 2>/dev/null | wc -l; }
for _ in $(seq 150); do grep -qs DATA_OUTCOME_UNKNOWN "$T/store/spool-recipient-state.tsv" && [ "$(arrived S23)" = 1 ] && [ "$(cat "$T/store/notices.tsv" 2>/dev/null | wc -l)" -ge 4 ] && break; sleep .2; done; sleep 1; box
for w in "S01 1" "S02 0" "S03 0" "S04 0" "S05 0" "S06 0" "S07 0" "S08 0" "S09 0" "S10 1" "S12 1" "S13 1" "S16 0" "S17 0" "S18 1" "S20 0" "S21 1" "S22 1" "S23 1"; do set -- $w; n=$(arrived $1); [ "$n" = "$2" ] && pass "$1 reached another server $2 times" || fail "$1 reached another server $n times, wanted $2"; done
grep -L '^TLS$' "$T"/mx/*.env | grep . && fail "a mail went without TLS" || pass "every mail went over TLS"
f=$(grep -la '^Subject: S01' "$T"/mx/*.eml); python3 - "$f" "$SEC/dkim.pub" <<'P' && pass "DKIM is right, and a changed mail fails it" || fail "DKIM"
import sys,re; sys.path.insert(0,'tests'); src=open('tests/dkim_verify_fixture.py').read().split('assert verify(wire)')[0]; exec(src)
assert verify(wire); assert not verify(wire.replace(b'hello',b'HELLO')); assert not verify(wire.replace(b'Subject: S01',b'Subject: X01'))
P
python3 - "$f" >"$T/s01" <<'P'
import sys; b=open(sys.argv[1],'rb').read(); i=b.index(b'\r\nFrom: '); sys.stdout.buffer.write(b[i+2:])
P
openssl cms -verify -in "$T/s01" -CAfile "$SEC/ca.pem" >/dev/null 2>&1 && pass "the person's own signature arrives whole" || fail "the signature is damaged"
[ "$(cat "$(grep -la '^Subject: S23' "$T"/mx/*.eml)" | tr -d '\r' | grep -c '^\.dot$\|^\.\.two$\|^ \.$')" = 3 ] && pass "lines with dots arrive as they were" || fail "dots"
want() { grep -qx "$1" "$T/got" && pass "$2" || { fail "$2"; grep "${1%% *}" "$T/got"; }; }
want "S09 cornerman@rasenfalcon.com INBOX" "S09 is in cornerman's INBOX"; want "S10 cornerman@rasenfalcon.com INBOX" "S10 is in cornerman's INBOX"; want "S10 tom@rasenfalcon.com INBOX" "S10 is in postmaster's (tom's) INBOX"
n=$(grep -c '^Mail_not_delivered tom@rasenfalcon.com INBOX-UNSIGNED$' "$T/got"); [ "$n" = 4 ] && pass "four notices to the sender, in INBOX-UNSIGNED" || { fail "$n notices"; cat "$T/store/notices.tsv"; }
grep -la 'Mail not delivered' "$T"/store/objects/* | xargs cat | tr -d '\r' >"$T/n"; for x in 'nobody@good.test' 'a@nothere.test' 'a@nomail.test' 'a@drop.test'; do grep -q "^  $x" "$T/n" && pass "notice names $x" || fail "no notice for $x"; done
grep -q 'not known whether it arrived' "$T/n" && pass "S18: the notice says that nobody knows" || fail "S18 notice"
LC_ALL=C grep -q '[^ -~]' "$T/n" && fail "a notice holds raw bytes of another server" || pass "the notices are plain text"
for w in "dead.test DEFERRED" "badname.test DEFERRED" "plain.test DEFERRED" "later@good.test DEFERRED"; do d="${w% *}"; grep -a "$d" "$T/store/spool-recipient-state.tsv" | tail -1 | cut -f3 | grep -qx DEFERRED && pass "$d: kept, to be tried again" || { fail "$d"; grep -a "$d" "$T/store/spool-recipient-state.tsv"; }; done
$C crowd || rc=1; for _ in $(seq 100); do [ "$(arrived X)" = 20 ] && break; sleep .2; done; [ "$(arrived X)" = 20 ] && pass "all 20 delivered" || fail "$(arrived X) of 20 delivered"
grep -a 'rasenfalcon.com\|good.test\|test-word' "$T/out" | grep -v 'starting host' | head -3 | grep . && fail "an address or a password is on the console" || pass "no address and no password on the console"
grep -i 'fault' "$T/out" && fail "a fault on the console" || pass "no fault on the console"
c() { awk '{print $14+$15}' /proc/$P/stat; }; a=$(c); sleep 3; b=$(c); [ $((b-a)) -le 12 ] && pass "idle: $((b-a)) ticks of CPU in 3 s" || fail "busy when idle: $((b-a)) ticks"
echo "     memory: $(awk '/VmHWM/{printf "%d MB at most", $2/1024}' /proc/$P/status)"
kill -9 $P; wait $P 2>/dev/null; before=$(ls "$T"/mx/*.eml | wc -l); up; sleep 4; [ "$(ls "$T"/mx/*.eml | wc -l)" = "$before" ] && pass "after a power cut nothing is sent twice" || fail "sent twice after a restart"
n=$(grep -ac . "$T/store/notices.tsv"); [ "$n" = 4 ] && pass "and no notice comes twice" || fail "$n notices after a restart"
[ "$($C gone)" = 250 ] || fail "G01"; sleep 2; printf 'cornerman@rasenfalcon.com GLOBAL\n' >"$T/senders"; for _ in $(seq 100); do kill -0 $P 2>/dev/null || break; sleep .1; done; wait $P; r=$?; P=""; [ $r = 75 ] && pass "a changed senders file: exit 75, to start again" || fail "exit $r"
# what waits for tom is due now: move its times into the past
sed -i 's/2026-12-2[34]T[0-9:.%A-Fa-f]*Z\?/2026-12-01T00:00:00.000000Z/g' "$T/store/spool-recipient-state.tsv"; up
for _ in $(seq 60); do grep -q HELD "$T/store/notices.tsv" && break; sleep .5; done
grep -aq 'HELD' "$T/store/notices.tsv" && [ "$(arrived G01)" = 0 ] && pass "tom is taken out of the file: what waited for him is not sent" || { fail "taken out"; tail -3 "$T/store/spool-recipient-state.tsv"; }
kill -9 $P; wait $P 2>/dev/null; printf 'tom@rasenfalcon.com GLOBAL\n' >"$T/senders"; export RF_SMTP_SUBMIT_HOURLY=4; up; $C limit || rc=1
[ $rc = 0 ] && echo "submission_smoke: PASS" || { tail -25 "$T/out"; echo "submission_smoke: FAIL"; }; exit $rc
