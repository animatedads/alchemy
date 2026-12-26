Order G4 (grid plan v0.12). The Auth: a signed script runs on another node.

NEEDS TOM'S DIRECT APPROVAL. Before step G4.1, ask Tom exactly this:
"May I run order G4? It makes the Auth's signing key on ED209M. It makes the newshell.run key on cats2 and copies cats2's service.keys to ED209M and ed209k. On ed209k it installs field kit dev9, the account rexxos-run, the Auth's public key, and the newshell.run service, which runs signed scripts as rexxos-run."
Do nothing until Tom answers yes to you.
Everything else here is covered: ED209M by R9, cats2 by R1, xtpd files and xtpd restarts on ed209k by R6.

Never:
- print, paste, cat or mail service.keys, role.keys, role, or /var/lib/rexxos-auth/auth.key;
- run deploy.sh on ed209k;
- touch any port 22 rule; reboot any node; touch cats1;
- change anything not written here.
If a step says STOP, stop and send that step's output to CLAUDE. Do not try to repair it.

Logins. ED209M and ed209k log in as root (no sudo). Log in to cats2 with ./sshnode.sh ed209l. On cats2 put sudo in front of each command that uses $E, $A, $S, systemctl, tar, install, cp, tail, sh deploy.sh, or files in /etc/xtpd.
Shorthand. Type these five lines first in every node shell:
K=/opt/rexxos/xtpd-0.1-dev3
E="$K/bin/kit-rexx $K/bin/xtpd_edit.rex"
S="$K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev3/bin/xtp_request.rex STATUS"
A="$K/bin/kit-rexx $K/bin/auth_admin.rex"
N="$K/bin/kit-rexx $K/bin/nsh_remote.rex"

G4.0 Checks before anything changes.
On your PC, in ~/alchemy-autobuild:
cd deploy/g4 && sha256sum -c xtpd-field-kit-0.1-dev9.tar.gz.sha256 && sha256sum -c rexxos-node-deploy-0.1-dev7.tar.gz.sha256 && cd ../..
Both must say OK. Otherwise STOP.
On each of ED209M, cats2 and ed209k:
date -u +%H:%M:%S
The three clocks must agree within 10 seconds, allowing for the time you take to type. Otherwise STOP.

G4.1 Field kit dev9 on ED209M and cats2, through node deployer dev7. Only the xtpd step.
./sshnode.sh --transfer ed209m deploy/g4/rexxos-node-deploy-0.1-dev7.tar.gz /root/rexxos-node-deploy-0.1-dev7.tar.gz
On ED209M:
cd /root && tar -xzf rexxos-node-deploy-0.1-dev7.tar.gz && cd rexxos-node-deploy-0.1-dev7
sh deploy.sh ed209m --only=xtpd
This is the PLAN. It must show these three CHANGE lines and no other CHANGE line and no STOP line:
- directory /opt/rexxos
- install the xtpd field kit to /opt/rexxos/xtpd-0.1-dev3
- kit marker /opt/rexxos/xtpd-0.1-dev3/.kit.sha256
Otherwise STOP and send the PLAN.
sh deploy.sh ed209m --apply --only=xtpd
sh deploy.sh ed209m --only=xtpd
The last run must show NO CHANGE.
cd $K && sha256sum -c --quiet SHA256SUMS && echo KIT-OK
ls $K/bin/auth_sign.rex $K/bin/nsh_run.rex
You must see KIT-OK and both file names. Otherwise STOP.
Then the same on cats2:
./sshnode.sh --transfer ed209l deploy/g4/rexxos-node-deploy-0.1-dev7.tar.gz /tmp/rexxos-node-deploy-0.1-dev7.tar.gz
On cats2:
cd /tmp && tar -xzf rexxos-node-deploy-0.1-dev7.tar.gz && cd rexxos-node-deploy-0.1-dev7
sudo sh deploy.sh ed209l --only=xtpd
The same three CHANGE lines and no other. Otherwise STOP and send the PLAN.
sudo sh deploy.sh ed209l --apply --only=xtpd
sudo sh deploy.sh ed209l --only=xtpd
The last run must show NO CHANGE.
cd $K && sudo sha256sum -c --quiet SHA256SUMS && echo KIT-OK

G4.2 Field kit dev9 on ed209k, by hand (needs Tom's yes). No deployer on ed209k.
./sshnode.sh --transfer ed209k deploy/g4/xtpd-field-kit-0.1-dev9.tar.gz /tmp/xtpd-field-kit-0.1-dev9.tar.gz
On ed209k:
tar -C /opt/rexxos -xzf /tmp/xtpd-field-kit-0.1-dev9.tar.gz --no-same-owner && rm /tmp/xtpd-field-kit-0.1-dev9.tar.gz
cd $K && sha256sum -c --quiet SHA256SUMS && echo KIT-OK
$K/bin/selftest | tail -1
You must see KIT-OK and PASS selftest. Otherwise STOP.

G4.3 The Auth on ED209M (the key needs Tom's yes). On ED209M:
$A setup-signer ed209m
$A init grid
$A start
The last line of each must start with PASS. Otherwise STOP.
"init grid" also prints one line that starts with PUBLIC. That line is a public key. It is safe to mail. Keep it for G4.6.
ls -l /run/rexxos-auth/sign.sock
It must start: srw-rw---- and show root and rexxos-authuse.
$N status
It must print: OK auth grid key (16 hex digits) node ed209m locked no grant none
If it does not, STOP and send the output of these three commands:
systemctl status rexxos-auth.socket --no-pager | head -12
journalctl -u 'rexxos-auth@*' -n 30 --no-pager
ausearch -m avc -ts recent 2>/dev/null | tail -6

G4.4 The newshell.run key (needs Tom's yes). Never open or print key files.
On cats2:
sudo $E key newshell.run encrypt
The last line must start with PASS.
On each of cats2, ED209M and ed209k (sudo on cats2) run this one line. It prints key names and key ids only:
$E show | sed -n '/service.keys (names only)/,$p' | tail -n +2 | awk '{print $1":"$2}' | sort | tr '\n' ' '; echo
Every word that ED209M prints must also be in what cats2 prints. Every word that ed209k prints must also be in what cats2 prints. Otherwise STOP and send the three lines. Do not copy anything.
On cats2:
sudo install -m 600 -o $(id -u) /etc/xtpd/service.keys /tmp/service.keys
On your PC:
mkdir -m 700 -p deploy/g4/keys
Copy cats2's /tmp/service.keys to deploy/g4/keys/service.keys with the same copy method that worked for you in G1.5 and G2.4, then:
chmod 600 deploy/g4/keys/service.keys
./sshnode.sh --transfer ed209m deploy/g4/keys/service.keys /tmp/service.keys
./sshnode.sh --transfer ed209k deploy/g4/keys/service.keys /tmp/service.keys
rm -f deploy/g4/keys/service.keys
On cats2:
rm -f /tmp/service.keys
On ED209M, and then on ed209k:
cp -p /etc/xtpd/service.keys /etc/xtpd/service.keys.g4prev
install -m 600 -o root -g root /tmp/service.keys /etc/xtpd/service.keys && rm -f /tmp/service.keys

G4.5 Register newshell.run on cats2 and ed209k. Not on ED209M: the node that holds the Auth key takes no remote scripts.
On cats2:
sudo $E service newshell.run management encrypt $K/bin/kit-rexx $K/bin/nsh_run.rex cats2
On ed209k:
$E service newshell.run management encrypt $K/bin/kit-rexx $K/bin/nsh_run.rex ed209k --oorexx $K/oorexx
The last line of each must start with PASS. Otherwise STOP.

G4.6 Trust and delegate on cats2 and ed209k. Take the PUBLIC line from G4.3 (or run "$A pub" on ED209M to see it again).
On cats2, and then on ed209k (sudo on cats2):
$A setup-host
$A trust grid KEYID PUBLICKEY
$A delegate grid rexxos-run
In the trust line, put the last two words of the PUBLIC line in place of KEYID PUBLICKEY (16 hex digits, then 64 hex digits).
The last line of each must start with PASS. Otherwise STOP.

G4.7 Restart xtpd on all three, ed209k first.
On ed209k: systemctl restart xtpd
Wait 10 seconds.
On cats2: sudo systemctl restart xtpd
On ED209M: systemctl restart xtpd
Wait 20 seconds.
On ED209M: $S
On cats2: sudo $S
Each must end: status FRESH peer ed209k epoch 2 version 1 ready yes. Otherwise STOP.

G4.8 The exit test. All on ED209M. Send the full output of every line.
$N grant 12 1800
The last line must start with PASS grant.
(a) A signed script runs on another node:
timeout 90 $N run cats2 $K/bin/g4_hello.rex --save /root/g4.req
timeout 90 $N run ed209k $K/bin/g4_hello.rex
Each must show these lines and end with a line starting PASS newshell.run:
hello from cats2   (or: hello from ed209k)
rexxos-run
shadow readable: 0
xtpd keys readable: 0
rc 0
(b) The same script unsigned is refused. These two must FAIL. That is correct:
timeout 90 $N unsigned cats2 $K/bin/g4_hello.rex
timeout 90 $N unsigned ed209k $K/bin/g4_hello.rex
Each must show a line starting REFUSED UNSIGNED.
(c) A used request, and a request for another node, are refused. These two must FAIL. That is correct:
timeout 90 $N resend cats2 /root/g4.req
timeout 90 $N resend ed209k /root/g4.req
The first must show REFUSED REPLAY. The second must show REFUSED WRONG_TARGET.
(d) Locking the Auth stops both:
$A lock
$N status
timeout 90 $N run cats2 $K/bin/g4_hello.rex
timeout 90 $N unsigned cats2 $K/bin/g4_hello.rex
status must say locked yes. The run must FAIL with: the signer refused: ERR LOCKED. The unsigned one must show REFUSED UNSIGNED.
(e) Unlock, and it works again:
$A unlock
timeout 90 $N run cats2 $K/bin/g4_hello.rex
It must end with a line starting PASS newshell.run cats2.
(f) Give the Auth back and leave it locked:
$N release
rm -f /root/g4.req
$A lock
$N status
status must end: locked yes grant none

G4.9 Logs (no secrets are in them).
On ED209M: tail -8 /var/lib/rexxos-auth/sign.log
On cats2: sudo tail -6 /var/log/rexxos-run.log
On ed209k: tail -4 /var/log/rexxos-run.log

G4.10 Report to CLAUDE on lane newshell-mu-playground. If it is over 6000 characters, send it as two messages.
- G4.0 to G4.7: OK, or the step that stopped and its output;
- the PUBLIC line;
- the three key-name lines from G4.4;
- the full output of G4.8;
- the log lines of G4.9;
- anything odd, at most 10 lines.
Never include key file contents.

Architecture: Tom Dyer. Order and code: Claude (Fable 5.2). xtpd_field_kit v0.1-dev9 (the Auth: auth_sign.rex, auth_admin.rex, nsh_run.rex, nsh_remote.rex), node deployer v0.1-dev7. Rehearsed from the shipped tarballs on three network namespaces: 65 checks PASS; the signer behind real socket activation: 5 checks PASS.
