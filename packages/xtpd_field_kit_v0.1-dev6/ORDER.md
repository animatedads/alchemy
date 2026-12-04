Order G1 (grid plan v0.8). ED209M joins the XTP grid.

NEEDS TOM'S DIRECT APPROVAL. Before step G1.1, ask Tom exactly this:
"May I run order G1, including making the xtp.echo key on cats2, copying cats2's three xtpd key files to ED209M, and adding two firewall rules on ed209k for 185.195.106.30 (protocol 36 and UDP 62801)?"
Do nothing until Tom answers yes to you.
Everything else here is covered: ED209M by R9, cats2 by R1, xtpd files and xtpd restarts on ed209k by R6.

Never:
- print, paste, cat or mail service.keys, role.keys or role;
- touch any port 22 rule;
- reboot ed209k; touch cats1;
- change anything not written here.
If a step says STOP, stop and send that step's output to CLAUDE.

Shorthand used below. On a node, after the kit is unpacked:
K=/opt/rexxos/xtpd-0.1-dev3
E="$K/bin/kit-rexx $K/bin/xtpd_edit.rex"
C="$K/bin/kit-rexx $K/bin/xtp_call.rex"
S="$K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev3/bin/xtp_request.rex STATUS"
Type these four lines first in every node shell. ed209k and ED209M log in as root (no sudo). On cats2 put sudo in front of each command that uses $E, $C, $S, systemctl, tar, install or files in /etc/xtpd. Log in to cats2 with: ssh -i /home/hc3/.ssh/cats.pem azureuser@20.118.224.14

G1.0 On your PC, in ~/alchemy-autobuild:
cd deploy/g1 && sha256sum -c xtpd-field-kit-0.1-dev6.tar.gz.sha256 && cd ../..
cd deploy && sha256sum -c rexxos-node-deploy-0.1-dev3.tar.gz.sha256 && cd ..
Both must say OK. Otherwise STOP.

G1.1 ED209M firewall: deployer dev3 lets every grid peer use UDP 62801 (R9).
./sshnode.sh --transfer ed209m deploy/rexxos-node-deploy-0.1-dev3.tar.gz /root/rexxos-node-deploy-0.1-dev3.tar.gz
On ED209M:
cd /root && tar -xzf rexxos-node-deploy-0.1-dev3.tar.gz && cd rexxos-node-deploy-0.1-dev3
sh deploy.sh ed209m --apply --only=network
Then, within 180 seconds, from a NEW login to ED209M:
cd /root/rexxos-node-deploy-0.1-dev3 && sh deploy.sh ed209m --confirm
You must see CONFIRMED. If the new login fails, wait 5 minutes (the rollback restores the old table) and STOP.
Check: nft list table inet rexxos | grep 'udp dport 62801'
The line must contain 80.240.21.156 and 20.118.224.14.

G1.2 ed209k firewall (needs Tom's yes). On ed209k:
grep -c -- '-s 155.138.214.182/32 -p 36 -j ACCEPT' /etc/ufw/before.rules
It must print 1. Otherwise STOP.
cp /etc/ufw/before.rules /etc/ufw/before.rules.g1prev
sed -i '/-s 155.138.214.182\/32 -p 36 -j ACCEPT/a -A ufw-before-input -s 185.195.106.30/32 -p 36 -j ACCEPT' /etc/ufw/before.rules
ufw allow proto udp from 185.195.106.30 to any port 62801 comment 'XTP UDP ed209m (grid R8, G1)'
ufw reload
iptables -S ufw-before-input | grep -c '185.195.106.30/32 -p 36'
ufw status | grep -c 185.195.106.30
Both counts must be 1. Otherwise put /etc/ufw/before.rules.g1prev back, run ufw reload, and STOP.

G1.3 ed209k: new kit tools, and ED209M as a peer (R6).
./sshnode.sh --transfer ed209k deploy/g1/xtpd-field-kit-0.1-dev6.tar.gz /tmp/xtpd-field-kit-0.1-dev6.tar.gz
On ed209k (type the shorthand lines first):
tar -C /opt/rexxos -xzf /tmp/xtpd-field-kit-0.1-dev6.tar.gz && rm /tmp/xtpd-field-kit-0.1-dev6.tar.gz
cd $K && sha256sum -c --quiet SHA256SUMS && echo KIT-OK
$K/bin/selftest | tail -1
$E peer ed209m raw36 185.195.106.30
systemctl restart xtpd
sleep 5; grep 'running:' /var/log/xtpd.log | tail -1
You must see KIT-OK, PASS selftest, a last line from $E starting PASS, and a running: line. Otherwise STOP.

G1.4 cats2: the echo key, listen lines, ED209M as a peer, two services (R1; the key needs Tom's yes).
On your PC:
scp -i /home/hc3/.ssh/cats.pem deploy/g1/xtpd-field-kit-0.1-dev6.tar.gz azureuser@20.118.224.14:/tmp/
On cats2 (shorthand lines first, sudo as said):
sudo tar -C /opt/rexxos -xzf /tmp/xtpd-field-kit-0.1-dev6.tar.gz && rm /tmp/xtpd-field-kit-0.1-dev6.tar.gz
cd $K && sudo sha256sum -c --quiet SHA256SUMS && echo KIT-OK
sudo $K/bin/selftest | tail -1
sudo $E key xtp.echo authenticate
sudo $E listen raw36 auto
sudo $E listen udp auto
sudo $E peer ed209m raw36 185.195.106.30
sudo $E service xtp.echo management authenticate $K/bin/kit-rexx $K/bin/xtp_echo.rex cats2
sudo $E service xtp.roles management authenticate $K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev3/libexec/xtp_roles.rex /etc/xtpd/role
sudo systemctl restart xtpd
sleep 15; sudo $S
The last line of every $E command must start with PASS. The listen lines show cats2's private address (10.x): that is right on Azure. STATUS must end: status FRESH peer ed209k epoch 2 version 1 ready yes. Otherwise STOP.

G1.5 Copy three files from cats2 to ED209M (needs Tom's yes). Never open or print them.
On cats2:
sudo install -m 600 -o $(id -u) /etc/xtpd/service.keys /etc/xtpd/role.keys /etc/xtpd/role /tmp/
On your PC:
mkdir -m 700 -p deploy/g1/keys
scp -i /home/hc3/.ssh/cats.pem azureuser@20.118.224.14:/tmp/service.keys azureuser@20.118.224.14:/tmp/role.keys azureuser@20.118.224.14:/tmp/role deploy/g1/keys/
chmod 600 deploy/g1/keys/*
./sshnode.sh --transfer ed209m deploy/g1/keys/service.keys /tmp/service.keys
./sshnode.sh --transfer ed209m deploy/g1/keys/role.keys /tmp/role.keys
./sshnode.sh --transfer ed209m deploy/g1/keys/role /tmp/role
rm -f deploy/g1/keys/service.keys deploy/g1/keys/role.keys deploy/g1/keys/role
On cats2:
rm -f /tmp/service.keys /tmp/role.keys /tmp/role

G1.6 ED209M: install the kit and join (R9; the key files need Tom's yes).
./sshnode.sh --transfer ed209m deploy/g1/xtpd-field-kit-0.1-dev6.tar.gz /tmp/xtpd-field-kit-0.1-dev6.tar.gz
On ED209M (shorthand lines first):
mkdir -p /opt/rexxos /etc/xtpd && chmod 700 /etc/xtpd
tar -C /opt/rexxos -xzf /tmp/xtpd-field-kit-0.1-dev6.tar.gz && rm /tmp/xtpd-field-kit-0.1-dev6.tar.gz
cd $K && sha256sum -c --quiet SHA256SUMS && echo KIT-OK
$K/bin/selftest | tail -1
install -m 600 -o root -g root /tmp/service.keys /tmp/role.keys /tmp/role /etc/xtpd/
rm -f /tmp/service.keys /tmp/role.keys /tmp/role
$E init ed209m
$E listen raw36 auto
$E listen udp auto
$E peer ed209k raw36 80.240.21.156
$E peer cats2 raw36 20.118.224.14
$E service xtp.roles management authenticate $K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev3/libexec/xtp_roles.rex /etc/xtpd/role
$E service xtp.echo management authenticate $K/bin/kit-rexx $K/bin/xtp_echo.rex ed209m
cp $K/systemd/xtpd.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now xtpd
sleep 15; $S
You must see KIT-OK and PASS selftest. The last line of every $E command must start with PASS. The listen lines must show 185.195.106.30. STATUS must end: status FRESH peer ed209k epoch 2 version 1 ready yes. If not, send: grep 'role:' /var/log/xtpd.log | tail -20. Then STOP.

G1.7 The echo test over raw IP 36.
On ED209M:  timeout 30 $C xtp.echo cats2 hello from ed209m
On cats2:   timeout 30 sudo $C xtp.echo ed209m hello from cats2
Each must print one line starting PASS xtp.echo ... -> ECHO ...
If one fails, send the last 20 lines of /var/log/xtpd.log from both nodes, then go on to G1.8 anyway.

G1.8 ED209M reboots (R9).
On ED209M: systemctl reboot
Wait 3 minutes. Do not log in to ED209M during those 3 minutes. Then log in and run (shorthand lines first):
uptime
$S
journalctl -b -u xtpd --no-pager | grep 'CONFIRM ed209k MAIN 2 1'
timeout 30 $C xtp.echo cats2 after reboot
Pass: uptime shows the reboot, STATUS FRESH as in G1.6, one CONFIRM line, and PASS from the echo.

G1.9 The echo test over UDP 62801.
On ED209M: $E carrier udp
On cats2:  sudo $E carrier udp
On ed209k: $E peer ed209m udp 185.195.106.30
On ed209k: $E peer cats2 udp 20.118.224.14
Restart xtpd on all three: systemctl restart xtpd (sudo on cats2). Wait 15 seconds.
On ED209M: $S        (must be FRESH as before)
On ED209M: timeout 30 $C xtp.echo cats2 udp from ed209m
On cats2:  timeout 30 sudo $C xtp.echo ed209m udp from cats2
Each must print PASS ... -> ECHO ...

G1.10 Back to raw IP 36, the normal carrier, on all three.
On ED209M: $E carrier raw36
On cats2:  sudo $E carrier raw36
On ed209k: $E carrier raw36
Restart xtpd on all three. Wait 15 seconds. On ED209M: $S (FRESH), then timeout 30 $C xtp.echo cats2 raw36 again (PASS).

G1.11 Report to CLAUDE on lane newshell-mu-playground, under 6000 characters:
- G1.0 to G1.6: OK, or the step that stopped and its output;
- the listen lines from G1.4 and G1.6;
- every STATUS line;
- every echo line (G1.7, G1.8, G1.9, G1.10);
- the G1.8 uptime and CONFIRM lines;
- anything odd, at most 10 lines.
Never include key file contents.

Architecture: Tom Dyer. Order and code: Claude (Opus 5.5). Kit: xtpd_field_kit v0.1-dev6 (xtpd v0.1-dev3 unchanged; new tools xtpd_edit.rex, xtp_call.rex, xtp_echo.rex), rehearsed on three network namespaces, 21 checks PASS.
