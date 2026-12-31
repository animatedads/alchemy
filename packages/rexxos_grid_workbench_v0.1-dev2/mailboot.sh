#!/bin/bash
# mailboot.sh NAME -- boots the mail server's MI three times and sends and reads mail, with scratch keys made new at each run.  Claude (Opus 5.6)
#   . env.sh first.  Log: $BENCH/logs/NAME.log, last line RC=0 when all is well.  About 20 minutes; run it in the background.
#   The service is the deployer's services/mail.service with one change: the test's own CA in place of the public ones.  Nothing leaves this machine.
set -uo pipefail
: "${BENCH:?. env.sh first}"; NAME=${1:?name}; LOG=$BENCH/logs/$NAME.log; S=$BENCH/scratch/mail; rm -rf "${S:?}"; mkdir -p "$S"; cd "$S" || exit 1; umask 077
P=$ALCHEMY_REPO_ROOT/packages; SV=$BUNDLE/services/mail.service
IMAP=$P/$(sed -n 's/^package=//p' "$SV"); SMTP=$P/$(grep -oE 'oorexx_smtp_secure_stack_v[0-9.]+-dev[0-9]+(\.[0-9]+)?' "$SV" | sort -V | tail -1)
ca() { openssl req -x509 -newkey rsa:2048 -nodes -days 5 -subj "/CN=$1" -keyout "$1.key" -out "$1.pem" -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign,cRLSign; }
crt() { openssl req -newkey rsa:2048 -nodes -subj "/CN=$1" -keyout "$1.key" -out "$1.csr"; printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=%s\nsubjectAltName=%s\n' "$3" "$4" > x; openssl x509 -req -in "$1.csr" -CA "$2.pem" -CAkey "$2.key" -CAcreateserial -days 5 -extfile x -out "$1.pem"; }
{ ca ca; ca other; ca pub
crt server ca serverAuth,clientAuth DNS:mail.rasenfalcon.com,DNS:localhost,IP:10.209.1.2
for u in alice tom cornerman; do crt $u ca emailProtection,clientAuth email:$u@rasenfalcon.com; done
crt mallory other emailProtection,clientAuth email:alice@rasenfalcon.com
crt smimeonly ca emailProtection email:tom@rasenfalcon.com
crt tlsalice ca serverAuth email:alice@rasenfalcon.com
crt mx1 pub serverAuth DNS:mx1.good.test; crt mxdrop pub serverAuth DNS:mx.drop.test
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out dkim.key; } >"$BENCH/logs/$NAME-keys.log" 2>&1
python3 - <<'X'
import hashlib,os
w=[('tom','rw','scratch-tom-1'),('reader','rw','scratch-reader-1'),('cornerman','ro','scratch-cm-1')]
with open('users','w') as f:
    for u,m,p in w:
        s=os.urandom(16); f.write(f"{u}@rasenfalcon.com {m} pbkdf2-sha512$210000${s.hex()}${hashlib.pbkdf2_hmac('sha512',p.encode(),s,210000).hex()}\n")
open('senders','w').write('tom@rasenfalcon.com GLOBAL\ncornerman@rasenfalcon.com GLOBAL\n')
X
sed 's/^layer=.*/layer=mail-scratch/; s#^setenv=RF_SMTP_PUBLIC_CA_FILE .*#setenv=RF_SMTP_PUBLIC_CA_FILE /etc/mail/secrets/pub.pem#' "$SV" > mail-scratch.service
L=$(bash "$BENCH_KIT/layer.sh" "$S/mail-scratch.service") || { echo "$L"; exit 1; }
env GRID_SERVICE_SHARE_TRANSPORT=virtiofs KIT="$BENCH/kit/grid" REXX_BIN="$BUNDLE/runtime/oorexx/bin/rexx" BUSYBOX="$(ls "$BUNDLE"/grid/busybox-static-*3.1)" GRID_KERNEL="$BENCH/rexxos-bzImage" G54_HOME="$BUNDLE" \
  LAYERS="$BENCH/layers/cornerman-native.cpio $BENCH/layers/libffi.cpio $L" MI_BUILD="$BUNDLE/mi_build.sh" TLS_CRT="$S/server.pem" TLS_KEY="$S/server.key" MAIL_CA="$S/ca.pem" SEC="$S" SENDERS="$S/senders" DKIM_KEY="$S/dkim.key" \
  PUB_CA="$S/pub.pem" SUBMISSION="$SMTP/tests" DUALITY="$SMTP/tests/duality_client.py" IMAPCLIENT="$IMAP/tests/service_client.py" USERS="$S/users" PWTOM=scratch-tom-1 PWCM=scratch-cm-1 MEMORY=1024M WAIT="${WAIT:-600}" \
  timeout 5400 bash "$BUNDLE/tests/qualify/it_boot_mail.sh" > "$LOG" 2>&1
rc=$?; echo "RC=$rc" >> "$LOG"; grep -E "^FAIL|^RC=" "$LOG"; grep -c "^PASS" "$LOG"; exit $rc
