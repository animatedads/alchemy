#!/usr/bin/env bash
# The mail duality at the gateway, on the real inbound program with real signatures (scratch keys made here).
# Then hostile clients: silent, half-done TLS, reset, many at once.  Coding: Claude (Opus 5.6), 23 Dec 2026, dev8.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; source "$ROOT/tests/runtime_env.sh"; REXX_BIN="${REXX_BIN:-rexx}"
T="$(mktemp -d)"; PORT="${SMTP_TEST_PORT:-25825}"; P=""; trap '[ -n "$P" ] && kill -9 $P 2>/dev/null; rm -rf "$T"' EXIT
rc=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }
q() { "$@" >/dev/null 2>&1; }
for v in ${!RF_SMTP_@}; do [ $v = RF_SMTP_BRIDGE_DIR ] || unset $v; done
export SEC="$T/sec"; mkdir -p "$SEC" "$T/store"
for ca in ca other; do q openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=$ca" -addext keyUsage=critical,keyCertSign,cRLSign -keyout "$SEC/$ca.key" -out "$SEC/$ca.pem"; done
issue() { # name ca san eku
  q openssl req -newkey rsa:2048 -nodes -subj "/CN=$1" -keyout "$SEC/$1.key" -out "$SEC/$1.csr"
  printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=%s\nsubjectAltName=%s\n' "$4" "$3" >"$SEC/x"
  q openssl x509 -req -in "$SEC/$1.csr" -CA "$SEC/$2.pem" -CAkey "$SEC/$2.key" -CAcreateserial -days 2 -extfile "$SEC/x" -out "$SEC/$1.pem"; }
issue server ca DNS:mail.rasenfalcon.com serverAuth; issue alice ca email:alice@rasenfalcon.com emailProtection
issue mallory other email:alice@rasenfalcon.com emailProtection; issue tlsalice ca email:alice@rasenfalcon.com serverAuth
export RF_SMTP_HOST=127.0.0.1 RF_SMTP_PORT=$PORT RF_SMTP_LOCAL_DOMAINS=rasenfalcon.com RF_SMTP_STORE_ROOT="$T/store" RF_SMTP_CATALOGUE_PATH="$T/catalogue.tsv" \
  RF_SMTP_CERT_FILE="$SEC/server.pem" RF_SMTP_KEY_FILE="$SEC/server.key" RF_SMTP_READY_FILE="$T/ready" RF_SMTP_SMIME_CA_FILE="$SEC/ca.pem" RF_SMTP_BRIDGE_DIR="$ROOT/bridge"
# tests/support holds a stand-in for the access authority; the real program needs the real one
REXX_PATH="${REXX_PATH//$ROOT\/tests\/support:/}"
export REXX_PATH="$ROOT:$ROOT/src${REXX_PATH:+:$REXX_PATH}"; cd "$ROOT"
PROG=bin/rasenfalcon_smtp_inbound_service.rex
"$REXX_BIN" $PROG >"$T/c" 2>&1; [ $? = 78 ] && pass "no RF_SMTP_MAILBOXES: exit 78" || fail "no RF_SMTP_MAILBOXES"
RF_SMTP_MAILBOXES="tom@rasenfalcon.com" "$REXX_BIN" $PROG >"$T/c" 2>&1; [ $? = 78 ] && pass "no postmaster: exit 78" || fail "no postmaster"
export RF_SMTP_MAILBOXES="tom@rasenfalcon.com postmaster@rasenfalcon.com=tom@rasenfalcon.com"
"$REXX_BIN" $PROG >"$T/out" 2>&1 & P=$!
for _ in $(seq 100); do [ -s "$T/ready" ] && break; sleep .1; done
python3 tests/duality_client.py $PORT 127.0.0.1 cases >"$T/said"
dec() { printf '%b' "${1//%/\\x}"; }
: >"$T/got"; while IFS=$'\t' read -r o r m; do o=$(dec "$o"); echo "$(grep -a -m1 '^Subject:' "$T/store/objects/$o.eml" | cut -c10-12) $(dec "$m") $(dec "$r")" >>"$T/got"; done <"$T/store/memberships.tsv"
while read -r id want what; do
  if [[ $want == 5* || $want == 4* ]]; then g=$(grep "^$id " "$T/said" | cut -d' ' -f2); [ "$g" = "$want" ] && ! grep -q "^$id " "$T/got" && pass "$id refused with $want: $what" || fail "$id wanted $want got ${g:-nothing}: $what"
  else g=$(grep "^$id " "$T/got"); [ "$g" = "$id $want tom@rasenfalcon.com" ] && pass "$id $want: $what" || fail "$id wanted $want got '${g:-nothing}' said '$(grep "^$id " "$T/said")': $what"; fi
done <<'L'
C01 INBOX signed by its sender (detached)
C02 INBOX-UNSIGNED not signed
C03 INBOX-UNSIGNED says it is from our own domain, not signed
C04 INBOX-UNSIGNED signed by alice, From says tom
C05 INBOX-UNSIGNED signed by alice, then changed
C06 INBOX-UNSIGNED signed by alice, two From lines
C07 INBOX-UNSIGNED signed by alice, two addresses in From
C08 INBOX-UNSIGNED a header claims a signature
C09 INBOX signed; recipient in capitals: the same mailbox
C10 550 no such mailbox
C11 550 relay
C12 INBOX signed by its sender (opaque)
C13 INBOX-UNSIGNED signed as alice by a CA that is not ours
C14 INBOX-UNSIGNED signed with a server certificate that names alice
C15 INBOX signed, display name with a comma
C16 INBOX postmaster, an alias of tom, signed
C17 INBOX-UNSIGNED DKIM and Authentication-Results headers say pass, not signed
C18 550 a lone LF in the text
C19 501 a recipient that is two addresses
C20 INBOX-UNSIGNED bounce (empty sender)
C21 INBOX-UNSIGNED no From at all, signed
C22 INBOX-UNSIGNED display name is tom, address is alice, not signed
C23 INBOX-UNSIGNED lines that only look like the end of the mail are text (SMTP smuggling)
C25 INBOX-UNSIGNED changed after signing, over TLS
C26 INBOX the next mail on the same TLS connection, signed
L
grep -q '^C24' "$T/got" && fail "a mail was smuggled in" || pass "no mail smuggled in"
n=$(cut -f1,2 "$T/store/memberships.tsv" | sort | uniq -d | wc -l); [ "$n" = 0 ] && pass "no mail is in two mailboxes" || fail "$n mails in two mailboxes"
grep -q 'rasenfalcon.com' <(grep '^SMTP ' "$T/out") && fail "an address is in the log" || pass "the log has a line for each decision and no address ($(grep -c '^SMTP ingress' "$T/out") lines)"
python3 tests/duality_client.py $PORT 127.0.0.1 hostile >"$T/h"; cat "$T/h"; [ "$(grep -c ^PASS "$T/h")" = 5 ] && ! grep -q ^FAIL "$T/h" || fail "hostile clients"
c() { awk '{print $14+$15}' /proc/$P/stat; }; a=$(c); sleep 2; b=$(c); [ $((b-a)) -le 5 ] && pass "idle after all that: $((b-a)) ticks of CPU in 2 s" || fail "busy when idle: $((b-a)) ticks in 2 s"
[ $rc = 0 ] && echo "duality_smoke: PASS" || { grep -v '^SMTP ingress' "$T/out" | tail -15; echo "duality_smoke: FAIL"; }; exit $rc
