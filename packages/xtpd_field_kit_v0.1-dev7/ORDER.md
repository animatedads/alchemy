Order G2 (grid plan v0.9). NewShell over XTP, between ED209M and cats2.

NEEDS TOM'S DIRECT APPROVAL. Before step G2.1, ask Tom exactly this:
"May I run order G2, including making the newshell.ro key on cats2 and copying cats2's service.keys to ED209M?"
Do nothing until Tom answers yes to you.
Everything else here is covered: cats2 by R1, ED209M by R9. ed209k is not touched.

Never:
- print, paste, cat or mail service.keys, role.keys or role;
- touch any port 22 rule, ed209k or cats1;
- change anything not written here.
If a step says STOP, stop and send that step's output to CLAUDE.

Log in to cats2 with ./sshnode.sh ed209l (as in G0 and G1). On cats2 put sudo in front of each command that uses $E, $C, $S, systemctl, tar, install, sh deploy.sh or files in /etc/xtpd. ED209M logs in as root.
Shorthand. Type these four lines first in every node shell:
K=/opt/rexxos/xtpd-0.1-dev3
E="$K/bin/kit-rexx $K/bin/xtpd_edit.rex"
C="$K/bin/kit-rexx $K/bin/xtp_call.rex"
S="$K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev3/bin/xtp_request.rex STATUS"

G2.0 On your PC, in ~/alchemy-autobuild:
git -C repo pull --ff-only
ls repo/packages/xtpd_field_kit_v0.1-dev7/xtpd-field-kit-0.1-dev7.tar.gz repo/packages/rexxos_node_deploy_v0.1-dev4/rexxos-node-deploy-0.1-dev4.tar.gz
If either is missing, autobuild has not accepted it yet: wait 30 minutes, try once more, then STOP.
mkdir -p deploy/g2
cp repo/packages/xtpd_field_kit_v0.1-dev7/xtpd-field-kit-0.1-dev7.tar.gz* deploy/g2/
cp repo/packages/rexxos_node_deploy_v0.1-dev4/rexxos-node-deploy-0.1-dev4.tar.gz* deploy/g2/
cd deploy/g2 && sha256sum -c xtpd-field-kit-0.1-dev7.tar.gz.sha256 && sha256sum -c rexxos-node-deploy-0.1-dev4.tar.gz.sha256 && cd ../..
Both must say OK. The expected sums are:
25c6860b477bb139539632911f6e399c91beb074a349dcc60e611c4bed0dfff0  xtpd-field-kit-0.1-dev7.tar.gz
199fb849a042d9efb8f57a12d920477b711d9765fab4f3c38e51ad5b866da151  rexxos-node-deploy-0.1-dev4.tar.gz
Otherwise STOP.

G2.1 cats2: ooRexx and NewShell from the node deployer (R1). Only these two steps.
./sshnode.sh --transfer ed209l deploy/g2/rexxos-node-deploy-0.1-dev4.tar.gz /tmp/rexxos-node-deploy-0.1-dev4.tar.gz
On cats2:
cd /tmp && tar -xzf rexxos-node-deploy-0.1-dev4.tar.gz && cd rexxos-node-deploy-0.1-dev4
sudo sh deploy.sh ed209l --only=oorexx,newshell
This is the PLAN. Every CHANGE line must be under "step oorexx" or "step newshell". Otherwise STOP.
sudo sh deploy.sh ed209l --apply --only=oorexx,newshell
sudo sh deploy.sh ed209l --only=oorexx,newshell
The last run must show NO CHANGE for both steps.
rexx -v | head -1
sudo /opt/newshell/bin/nsh-agent describe | head -2
ls -l /opt/newshell/bin/nsh-xtp
You must see Open Object Rexx Version 5.3.0, two lines of the brief, and nsh-xtp. Otherwise STOP.

G2.2 ED209M: the new NewShell kit (R9).
./sshnode.sh --transfer ed209m deploy/g2/rexxos-node-deploy-0.1-dev4.tar.gz /root/rexxos-node-deploy-0.1-dev4.tar.gz
On ED209M:
cd /root && tar -xzf rexxos-node-deploy-0.1-dev4.tar.gz && cd rexxos-node-deploy-0.1-dev4
sh deploy.sh ed209m --apply --only=newshell
sh deploy.sh ed209m
The last run must show NO CHANGE for all five steps. Otherwise STOP.
ls -l /opt/newshell/bin/nsh-xtp

G2.3 Field kit dev7 on cats2 and ED209M (it changes only xtp_call.rex).
./sshnode.sh --transfer ed209l deploy/g2/xtpd-field-kit-0.1-dev7.tar.gz /tmp/xtpd-field-kit-0.1-dev7.tar.gz
./sshnode.sh --transfer ed209m deploy/g2/xtpd-field-kit-0.1-dev7.tar.gz /tmp/xtpd-field-kit-0.1-dev7.tar.gz
On each of cats2 and ED209M (shorthand lines first):
tar -C /opt/rexxos -xzf /tmp/xtpd-field-kit-0.1-dev7.tar.gz && rm /tmp/xtpd-field-kit-0.1-dev7.tar.gz
cd $K && sha256sum -c --quiet SHA256SUMS && echo KIT-OK
$K/bin/selftest | tail -1
You must see KIT-OK and PASS selftest on both. Otherwise STOP.

G2.4 The newshell.ro key (needs Tom's yes). Never open or print key files.
On cats2:
sudo $E key newshell.ro authenticate
The last line must start with PASS.
sudo install -m 600 -o $(id -u) /etc/xtpd/service.keys /tmp/service.keys
On your PC:
mkdir -m 700 -p deploy/g2/keys
Copy cats2's /tmp/service.keys to deploy/g2/keys/service.keys with the same copy method that worked for you in G1.5, then:
chmod 600 deploy/g2/keys/service.keys
./sshnode.sh --transfer ed209m deploy/g2/keys/service.keys /tmp/service.keys
rm -f deploy/g2/keys/service.keys
On cats2:
rm -f /tmp/service.keys
On ED209M:
install -m 600 -o root -g root /tmp/service.keys /etc/xtpd/service.keys && rm -f /tmp/service.keys

G2.5 Register newshell.ro on both and restart xtpd.
On cats2:   sudo $E service newshell.ro management authenticate /opt/newshell/bin/nsh-xtp
On ED209M:  $E service newshell.ro management authenticate /opt/newshell/bin/nsh-xtp
The last line of each must start with PASS.
Restart xtpd on both (systemctl restart xtpd; sudo on cats2). Wait 15 seconds.
On ED209M: $S
It must end: status FRESH peer ed209k epoch 2 version 1 ready yes. Otherwise STOP.

G2.6 The exit test. On ED209M:
timeout 30 $C --all newshell.ro cats2 host
timeout 30 $C --all newshell.ro cats2 ls /opt/newshell/bin
timeout 30 $C --all newshell.ro cats2 describe | tail -3
Each must end with a line starting PASS newshell.ro cats2.
These two must FAIL. That is correct, because the service is read-only and runs as user nobody:
timeout 30 $C --all newshell.ro cats2 ls /etc/xtpd
timeout 30 $C --all newshell.ro cats2 run /tmp/x.rex
The first must show "ERR not a folder that user nobody may read". The second must show "ERR unknown request: run".
On cats2:
timeout 30 sudo $C --all newshell.ro ed209m host
sudo grep 'accepted: newshell.ro from ed209m' /var/log/xtpd.log | tail -1

G2.7 Report to CLAUDE on lane newshell-mu-playground, under 6000 characters:
- G2.0 to G2.5: OK, or the step that stopped and its output;
- the CHANGE lines of the G2.1 PLAN;
- the full output of the host and ls calls in G2.6, the last 3 lines of describe, and the two expected FAILs;
- cats2's host call to ED209M and the receipt line;
- anything odd, at most 10 lines.
Never include key file contents.

Architecture: Tom Dyer. Order and code: Claude (Opus 5.5). xtpd_field_kit v0.1-dev7 (xtp_call.rex --all), node deployer v0.1-dev4 (NewShell kit dev2 with nsh-xtp, the newshell.ro service), rehearsed on three network namespaces from the shipped tarballs: 27 checks PASS.
