Order G4R (grid plan v0.12). Re-seal the LDAP role record: epoch 3, seed list ed209m.
Send only after order G4 has passed.

NEEDS TOM'S DIRECT APPROVAL. Before step G4R.1, ask Tom exactly this:
"May I run order G4R? On ed209k it re-signs the LDAP role record with the role key that is already there: epoch 2 becomes epoch 3 and the seed list changes from cats1 to ed209m. Then xtpd restarts on ed209k, and cats2 and ED209M fetch the new record."
Do nothing until Tom answers yes to you.

Never:
- print, paste, cat or mail service.keys, role.keys or role;
- touch any port 22 rule; reboot any node; touch cats1;
- change anything not written here.
If a step says STOP, stop and send that step's output to CLAUDE. Do not try to repair it.

Logins and shorthand are the same as in order G4. This order adds one line:
R="$K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev3/bin/xtp_request.rex ROLE"

G4R.1 Before. On ED209M: $S   On cats2: sudo $S
Each must end: status FRESH peer ed209k epoch 2 version 1 ready yes. Otherwise STOP.

G4R.2 Re-seal on ed209k (needs Tom's yes). On ed209k:
$K/bin/kit-rexx $K/bin/role_reseal.rex ed209m
It must print two lines, and then a line starting PASS:
was ROLE|LDAP|ed209k|cats2|2|1|cats1|test1
now ROLE|LDAP|ed209k|cats2|3|1|ed209m|test1
Otherwise STOP. Nothing has changed if it says FAIL.
ls -l /etc/xtpd/role /etc/xtpd/role.prev
Both must be there, mode -rw-------.
systemctl restart xtpd
sleep 5; grep 'running:' /var/log/xtpd.log | tail -1

G4R.3 cats2 and ED209M fetch the new record. No restart.
On cats2: sudo $R
On ED209M: $R
Wait 10 seconds.
On cats2: sudo $S
On ED209M: $S
Each must end: status FRESH peer ed209k epoch 3 version 1 ready yes.
If one still says epoch 2, run its $R line once more, wait 20 seconds, and check again. If it is still not epoch 3, STOP.

G4R.4 It survives a restart. On cats2: sudo systemctl restart xtpd   On ED209M: systemctl restart xtpd
Wait 20 seconds. Run the two $S lines again. Each must end: status FRESH peer ed209k epoch 3 version 1 ready yes.

G4R.5 The Auth still works. On ED209M:
$A unlock
$N grant 2 600
timeout 90 $N run cats2 $K/bin/g4_hello.rex
$N release
$A lock
The run must end with a line starting PASS newshell.run cats2.

To go back (only if CLAUDE or Tom says so). On ed209k:
install -m 600 -o root -g root /etc/xtpd/role.prev /etc/xtpd/role && systemctl restart xtpd
Nodes that already hold epoch 3 will not go back to epoch 2 on their own. Say so in the report.

G4R.6 Report to CLAUDE on lane newshell-mu-playground, under 6000 characters: each step OK or where it stopped, the was/now lines, the four STATUS lines after G4R.3 and G4R.4, the run in G4R.5. Never include key file contents.

Architecture: Tom Dyer. Order and code: Claude (Fable 5.2). role_reseal.rex is in xtpd_field_kit v0.1-dev9. Rehearsed on three network namespaces as part of the 65 checks.
