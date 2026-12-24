#!/bin/sh
# check.sh -- the tool from start to end in a scratch folder with scratch passphrases, then the mail server's own classes on the
# result.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  Needs ALCHEMY_REPO_ROOT, rexx, openssl.
P=$(cd "$(dirname "$0")/.." && pwd); R=${ALCHEMY_REPO_ROOT:?}; W=$(mktemp -d) || exit 1; trap 'rm -rf "${W:?}"' EXIT; bad=0
export MAIL_CA_PASS=scratch-ca-1 MAIL_P12_PASS=scratch-p12-1
T() { sh "$P/mail_commission.sh" "$@" > "$W/out" 2>&1; rc=$?; }
ok() { if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; sed 's/^/   | /' "$W/out" | tail -15 | cut -c1-200; fi; }
is() { [ "$rc" = "$2" ] && grep -qF -- "$3" "$W/out"; ok "$1" $?; }
F=$W/m; D=rasenfalcon.com
T init "$F" $D; is "init makes the mail CA and the DKIM key" 0 "OK "
T init "$F" $D; is "a second init changes nothing" 1 "is there already"
T check "$F"; is "check: nobody may send yet, no public certificate" 1 "RESULT   not ready: 2"
T person "$F" tom@$D Tom Dyer; is "a person" 0 "OK       tom@$D"; PW=$(sed -n 's/^password //p' "$W/out")
T service "$F" cornerman@$D Cornerman; is "a program" 0 "OK       cornerman@$D"
[ -f "$F/people/tom.p12" ] && [ ! -e "$F/people/tom.key" ] && [ -f "$F/people/cornerman.key" ] && [ ! -e "$F/people/cornerman.p12" ]; ok "a person's key is only in the locked .p12; a program's is a file" $?
printf 'tom@%s GLOBAL\ncornerman@%s GLOBAL\n' $D $D | cmp -s - "$F/server/senders"; ok "both may send" $?
[ "$(cut -d' ' -f1,2 "$F/server/users" | tr '\n' ';')" = "tom@$D rw;cornerman@$D ro;" ]; ok "mailbox access: the person rw, the program ro" $?
T person "$F" tom@$D Tom Dyer; is "a second certificate for the same person is refused" 1 "has a certificate already"
T person "$F" tom@example.org Tom; is "another domain is refused" 1 "must be NAME@$D"
T person "$F" "../x@$D" Tom; is "a path in the address is refused" 1 "must be NAME@$D"
T person "$F" eve@$D 'Eve"/CN=x'; is "a quote or slash in the name is refused" 1 "the name may have"
MAIL_CA_PASS=wrong-pass T person "$F" eve@$D Eve; is "a wrong CA passphrase: nothing is kept" 1 "Nothing was kept"
[ -z "$(ls "$F/people" | grep eve)" ] && ! grep -q eve "$F/server/senders" "$F/server/users"; ok "and no trace of that person is left" $?
[ -z "$(find "$F" -perm /077)" ]; ok "nobody else can read any of it" $?
[ ! -e "$F/server/ca.key" ] && grep -q ENCRYPTED "$F/ca/ca.key" && ! grep -q ENCRYPTED "$F/server/dkim.key"; ok "the CA key is locked and not in the folder for the server" $?
# the public certificate: a scratch one stands in
openssl req -x509 -newkey rsa:2048 -nodes -days 90 -subj /CN=x -addext subjectAltName=DNS:gateway.$D -keyout "$F/server/tls.key" -out "$F/server/tls.crt" 2>/dev/null; chmod 600 "$F"/server/tls.*
T check "$F"; is "check: ready" 0 "RESULT   ready"
[ "$(grep -c '^PASS     .*certificate for signing and for login' "$W/out")" = 2 ]; ok "check: both certificates are good for signing and for login" $?
grep -q "PRIVATE\|$PW" "$W/out"; [ $? = 1 ]; ok "check prints no key and no password" $?
openssl req -x509 -newkey rsa:2048 -nodes -days 5 -subj /CN=x -addext subjectAltName=DNS:other.$D -keyout "$W/k" -out "$F/server/tls.crt" 2>/dev/null
T check "$F"; is "check finds a certificate for another name" 1 "tls.crt is not for gateway.$D"; is "and its foreign key" 1 "tls.key does not belong"; is "and that it ends soon" 1 "tls.crt ends within 20 days"
chmod 644 "$F/server/users"; T check "$F"; is "check finds a file that others can read" 1 "others can read"; chmod 600 "$F/server/users"
T dns "$F"; is "the DNS records" 0 "NAME   rf1._domainkey.$D"
q=$(sed -n 's/^VALUE  "v=DKIM1; k=rsa; p=\(.*\)"$/\1/p' "$W/out" | sed 's/" "//'); w=$(openssl rsa -in "$F/server/dkim.key" -pubout 2>/dev/null | grep -v -- ----- | tr -d '\n'); [ -n "$q" ] && [ "$q" = "$w" ]; ok "the DKIM record holds the public half of the key" $?
[ -z "$(sed -n 's/^VALUE  "v=DKIM1/"v=DKIM1/p' "$W/out" | tr '"' '\n' | awk 'length>255')" ]; ok "no part of a record is longer than 255" $?
# the mail server's own classes
V() { sh -c '. "$0"' "$W/env" "$@"; }
sed "s|^exec rexx .*|exec rexx \"$P/tests/verify.rex\" \"\$@\"|; s|^HERE=.*|HERE=$P|" "$P/mail_commission.sh" > "$W/v.sh"
openssl pkcs12 -in "$F/people/tom.p12" -passin env:MAIL_P12_PASS -nodes -out "$W/tom.pem" 2>/dev/null
printf 'hello\r\n' > "$W/t"; openssl smime -sign -in "$W/t" -signer "$W/tom.pem" -inkey "$W/tom.pem" -from tom@$D -to postmaster@$D -subject x 2>/dev/null | sed 's/\r*$/\r/' > "$W/s"
sh "$W/v.sh" MAIL "$W/s" "$F/server/mail-ca.pem" tom@$D > "$W/out" 2>&1; rc=$?; is "the gateway takes Tom's mail as signed (this goes to INBOX)" 0 "mail present 1 verified 1 signer tom@$D"
sh "$W/v.sh" MAIL "$W/s" "$F/server/mail-ca.pem" cornerman@$D > "$W/out" 2>&1; rc=$?; is "the same mail in another person's name is not signed for the gateway" 0 "verified 0"
sh "$W/v.sh" LOGIN "$F/server/senders" "$F/server/users" tom@$D "$PW" "$R/packages/oorexx_smtp_secure_stack_v0.1-dev9.2/bridge" > "$W/out" 2>&1; rc=$?; is "the mailbox password works for sending, and a wrong one does not" 0 "login 1 wrong 0"
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
