#!/usr/bin/env bash
# The mail server as it will run: the SMTP gateway and the IMAP service, two programs on one store, with scratch keys.
# Real mail programs (mbsync, mutt, curl, fetchmail) are used where they are installed.
# Coding: Claude (Opus 5.6), 23 Dec 2026, dev20.  SMTP_STACK=<folder of oorexx_smtp_secure_stack>  [BIG=1000] [KEEP=1]
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; : "${SMTP_STACK:?}"; REXX_BIN="${REXX_BIN:-rexx}"; source "$SMTP_STACK/tests/runtime_env.sh"
T="$(mktemp -d)"; export SEC="$T/sec"; mkdir -p "$SEC" "$T/store"; SPORT="${SMTP_TEST_PORT:-25826}"; IPORT="${IMAP_TEST_PORT:-25827}"; SPID=""; IPID=""
stop() { for p in $SPID $IPID; do kill -9 "$p" 2>/dev/null; wait "$p" 2>/dev/null; done; SPID=""; IPID=""; }
trap 'stop; [ -n "${KEEP:-}" ] && echo "kept $T" || rm -rf "$T"' EXIT
rc=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }; q() { "$@" >/dev/null 2>&1; }
q openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=ca" -addext keyUsage=critical,keyCertSign,cRLSign -keyout "$SEC/ca.key" -out "$SEC/ca.pem"
issue() { q openssl req -newkey rsa:2048 -nodes -subj "/CN=$1" -keyout "$SEC/$1.key" -out "$SEC/$1.csr"; printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=%s\nsubjectAltName=%s\n' "$3" "$2" >"$SEC/x"
  q openssl x509 -req -in "$SEC/$1.csr" -CA "$SEC/ca.pem" -CAkey "$SEC/ca.key" -CAcreateserial -days 2 -extfile "$SEC/x" -out "$SEC/$1.pem"; }
issue server DNS:localhost,IP:127.0.0.1 serverAuth; issue alice email:alice@rasenfalcon.com emailProtection
export RF_SMTP_HOST=127.0.0.1 RF_SMTP_PORT=$SPORT RF_SMTP_LOCAL_DOMAINS=rasenfalcon.com RF_SMTP_STORE_ROOT="$T/store" RF_SMTP_CATALOGUE_PATH="$T/catalogue.tsv" RF_SMTP_CERT_FILE="$SEC/server.pem" RF_SMTP_KEY_FILE="$SEC/server.key" \
  RF_SMTP_READY_FILE="$T/sready" RF_SMTP_SMIME_CA_FILE="$SEC/ca.pem" RF_SMTP_BRIDGE_DIR="$SMTP_STACK/bridge" RF_SMTP_MAILBOXES="tom@rasenfalcon.com cornerman@rasenfalcon.com postmaster@rasenfalcon.com=tom@rasenfalcon.com"
export RF_IMAP_HOST=127.0.0.1 RF_IMAP_PORT=$IPORT RF_IMAP_STORE_ROOT="$T/store" RF_IMAP_CATALOGUE_PATH="$T/catalogue.tsv" RF_IMAP_STATE_DIR="$T/state" RF_IMAP_UIDVALIDITY=20261223 RF_IMAP_USERS_FILE="$T/users" RF_IMAP_CERT_FILE="$SEC/server.pem" \
  RF_IMAP_KEY_FILE="$SEC/server.key" RF_IMAP_TLS_BRIDGE_DIR="$SMTP_STACK/bridge" RF_IMAP_NODE=TESTHOST RF_IMAP_COUNTRY=GB RF_IMAP_READY_FILE="$T/iready" RF_IMAP_WATCH_SECONDS=2
cd "$ROOT"; IPROG=bin/rasenfalcon_imap_service.rex
smtp() { rm -f "$T/sready"; (cd "$SMTP_STACK" && exec "$REXX_BIN" bin/rasenfalcon_smtp_inbound_service.rex) >>"$T/smtp.log" 2>&1 & SPID=$!; for _ in $(seq 100); do [ -s "$T/sready" ] && return; sleep .1; done; fail "SMTP did not start"; cat "$T/smtp.log"; }
imap() { rm -f "$T/iready"; "$REXX_BIN" $IPROG >>"$T/imap.log" 2>&1 & IPID=$!; for _ in $(seq 150); do [ -s "$T/iready" ] && return; sleep .1; done; fail "IMAP did not start"; cat "$T/imap.log"; }
code() { "$REXX_BIN" $IPROG >"$T/c" 2>&1; echo $?; }
[ "$(code)" = 78 ] && pass "no users file: exit 78" || { fail "no users file"; cat "$T/c"; }
"$REXX_BIN" bin/imap_user.rex tom@rasenfalcon.com "$T/users" >"$T/p1" && "$REXX_BIN" bin/imap_user.rex cornerman@rasenfalcon.com ro "$T/users" >"$T/p2" || fail "imap_user.rex"
export PWTOM="$(sed -n 's/^password //p' "$T/p1")" PWCM="$(sed -n 's/^password //p' "$T/p2")" SMTP=127.0.0.1:$SPORT IMAP=127.0.0.1:$IPORT
grep -q "$PWTOM\|$PWCM" "$T/users" && fail "a password is in the users file" || pass "the users file holds hashes only"
smtp; imap
C="python3 tests/service_client.py"; $C first || rc=1
kill -9 $IPID; wait $IPID 2>/dev/null; imap; $C again || rc=1; $C doors || rc=1
if command -v curl >/dev/null; then n=$(curl -s --cacert "$SEC/ca.pem" -u "tom@rasenfalcon.com:$PWTOM" "imaps://localhost:$IPORT/INBOX;UID=1" | grep -c '^Subject: S1 signed'); [ "$n" = 1 ] && pass "curl reads the signed mail" || fail "curl"; fi
if command -v mbsync >/dev/null; then
  mkdir -p "$T/md"; printf 'IMAPAccount a\nHost localhost\nPort %s\nUser tom@rasenfalcon.com\nPass %s\nSSLType IMAPS\nCertificateFile %s\n\nIMAPStore r\nAccount a\n\nMaildirStore l\nPath %s/\nInbox %s/INBOX\nSubFolders Verbatim\n\nChannel c\nFar :r:\nNear :l:\nPatterns *\nCreate Near\nSync All\nExpunge None\n' $IPORT "$PWTOM" "$SEC/ca.pem" "$T/md" "$T/md" >"$T/mbsyncrc"
  export MBH="$T"; mbsync() { HOME="$MBH" command mbsync "$@"; }; mbsync -c "$T/mbsyncrc" c >"$T/mb1" 2>&1; a=$?; mbsync -c "$T/mbsyncrc" c >"$T/mb2" 2>&1; b=$?; n=$(find "$T/md" -type f -path '*/[cn]*/*' | wc -l)
  [ $a = 0 ] && [ $b = 0 ] && [ "$n" = 3 ] && pass "mbsync copies both mailboxes, twice, $n mails" || { fail "mbsync $a $b $n"; cat "$T/mb1" "$T/mb2"; }; fi
if command -v mutt >/dev/null; then
  printf 'set ssl_ca_certificates_file="%s"\nset ssl_verify_dates=no\nset ssl_verify_host=no\nset imap_user="tom@rasenfalcon.com"\nset imap_pass="%s"\nset mbox_type=mbox\nset header_cache=""\nset copy=no\nset quit=yes\nset confirmcreate=no\nset confirmappend=no\nset delete=no\n' "$SEC/ca.pem" "$PWTOM" >"$T/muttrc"
  (HOME="$T" python3 "$ROOT/tests/in_terminal.py" 40 mutt -F "$T/muttrc" -f "imaps://localhost:$IPORT/INBOX-UNSIGNED" -e "push <tag-pattern>.<enter><tag-prefix><copy-message>^U$T/mbox<enter><quit>" >"$T/mutt.out" 2>&1);
  grep -a -q 'Msgs:2 New:1 Flag:1' "$T/mutt.out" && grep -q '^Subject: ' "$T/mbox" && pass "mutt lists INBOX-UNSIGNED with its flag and its new mail, and copies a mail" || { fail "mutt"; tail -c 600 "$T/mutt.out"; }; fi
if command -v fetchmail >/dev/null; then
  printf 'poll localhost protocol imap port %s user "tom@rasenfalcon.com" password "%s" ssl sslcertck sslcertfile "%s" folder INBOX keep no rewrite mda "cat >>%s/fm"\n' $IPORT "$PWTOM" "$SEC/ca.pem" "$T" >"$T/fmrc"; chmod 600 "$T/fmrc"
  HOME="$T" FETCHMAILHOME="$T" timeout 60 fetchmail -f "$T/fmrc" -a --nosyslog >"$T/fm.out" 2>&1; grep -q '^Subject: S1 signed' "$T/fm" 2>/dev/null && pass "fetchmail reads INBOX" || { fail "fetchmail"; cat "$T/fm.out"; }; fi
$C big || rc=1; [ -r /proc/$IPID/status ] && echo "     IMAP service memory: $(awk '/VmHWM/{printf "%d MB at most", $2/1024}' /proc/$IPID/status)"
c() { awk '{print $14+$15}' /proc/$IPID/stat; }; a=$(c); sleep 3; b=$(c); [ $((b-a)) -le 6 ] && pass "idle: $((b-a)) ticks of CPU in 3 s" || fail "busy when idle: $((b-a)) ticks"
grep -q "rasenfalcon.com\|$PWTOM" "$T/imap.log" && fail "an address or password is in the log" || pass "no address and no password in the log ($(grep -c 'IMAP login' "$T/imap.log") logins)"
echo "# changed" >>"$T/users"; for _ in $(seq 80); do kill -0 $IPID 2>/dev/null || break; sleep .1; done; wait $IPID; r=$?; IPID=""; [ $r = 75 ] && pass "a changed users file: exit 75, to start again" || fail "changed users file: exit $r"
f=$(ls "$T"/state/*-INBOX.state | head -1); mv "$f" "$f.lost"; [ "$(code)" = 78 ] && grep -q 'lost or damaged' "$T/c" && pass "a lost mailbox state: exit 78, not a new numbering" || { fail "lost state"; cat "$T/c"; }; mv "$f.lost" "$f"
echo "broken line" >>"$T/users"; [ "$(code)" = 78 ] && pass "a bad line in the users file: exit 78" || fail "bad users line"
[ $rc = 0 ] && echo "service_smoke: PASS" || { tail -20 "$T/imap.log"; echo "service_smoke: FAIL"; }; exit $rc
