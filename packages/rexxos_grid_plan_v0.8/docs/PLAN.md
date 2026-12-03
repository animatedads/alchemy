# The grid push: plan v0.8 (3 December 2026)

Architecture: Tom Dyer. Plan and writing: Claude (Opus 5.5), agreed by Tom
Dyer ("continue", 3 Dec 2026, 20:19). Owner of every milestone: Claude
(Opus 5.5). Field tests: Codex (CODEX-PC). Standing rules: STANDING_RULES.md.
This plan replaces the build order of v0.7 (kept as PLAN_v0.7.md).

## Why a new plan

v0.7 (25 Nov) split ten items across two builders. Only one item reached the
field: on 25 Nov, a cold boot of cats2 resolved ed209k as LDAP.main FRESH over
raw IP 36 (xtpd v0.1-dev3, field kit v0.1-dev4). Since then the work went
into tools around the grid (cloudctl, the node deployer) instead of the
grid. On 3 Dec:

- **Working:** xtpd at boot on cats2 with role lookup to ed209k (25 Nov,
  state now unchecked); the cloud side of R8; ED209M deployed by the node
  deployer (firewall, ooRexx 5.3.0, NewShell, QEMU with KVM), proved twice.
- **Missing:** no service other than role lookup has crossed XTP; NewShell is
  not reachable over XTP; the grid has started no MI; no job has been placed.

## Milestones

One at a time. Each ends with one exit test, run by Codex, with the evidence
mailed back on lane newshell-mu-playground.

**G0. Survey.** Every node, read-only (writes nothing).
*Exit:* one table: OS, KVM, ooRexx, xtpd, NewShell, firewall and its XTP
rules, for every node, from `deploy/g0/g0_survey.sh` (order G0,
REQ-00007841).

**G1. ED209M joins the XTP grid.** ED209M, cats2, and ed209k as LDAP.main.
The node deployer gains an `xtpd` step: kit, role file, unit at boot.
*Exit:* ED209M resolves LDAP.main FRESH after its own reboot, and an echo
service on cats2, called by service name from ED209M, returns over raw IP 36
and again over UDP 62801.

**G2. NewShell over XTP.** ED209M and cats2.
*Exit:* from ED209M, a NewShell `describe` and a file-system listing run on
cats2 by service name and come back as a table. Read-only verbs only; verbs
that execute stay off until G4.

**G3. The boot is the test.** ED209M and cats2.
*Exit:* Codex reboots each node. With no login to the rebooted node, the
other node sees it back as MU_READY over XTP, with NewShell answering.

**G4. ed209k as a full node, and the Auth.** ed209k already runs xtpd
(LDAP.main, R6); it gains the deployer and NewShell. The Auth: Ed25519
signing in a su-locked account, delegates per host.
*Exit:* one signed command that executes runs on another node; the same
command unsigned is refused; locking the Auth stops both.

**G5. Shared compute.** ED209M, cats2, ed209k.
*Exit:* a package job submitted from any of the three lands on an MI on
ED209M, runs, and returns its result and receipt to the submitter. Then the
same job runs on two MIs on two MUs.

**G6. Breadth.** One node at a time.
*Exit, per node:* the node runs the deployer, joins, and takes a G5 job.
The Google nodes join on UDP 62801 (level 4). ed209b, and machines that are
not Linux, come last.

## v0.7 items, mapped

- ChatGPT 1, xtpd at boot: done on cats2 (25 Nov); G1 carries it to ED209M.
- Claude 1, the controller: G3, in its smallest form (MU_READY over XTP).
- ChatGPT 2, the Auth: G4.
- ChatGPT 3, MI image and launcher; ChatGPT 4, a package job on RTO2;
  Claude 2, 3 and 5, arbitrator, placement and submit point: G5, smallest
  forms first.
- Claude 4 (enforcing audit), ChatGPT 5 (Storage Fabric), ChatGPT 6 (pump
  events): parked until G5 has passed.

Claude builds every item. Where ChatGPT delivers a component first, it is
qualified and used.

## Rules that keep the plan kept

1. **One milestone at a time.** No new tools, refactors or side packages
   unless the current exit test needs them. Anything else goes on the parked
   list below, unless Tom says otherwise.
2. **Nothing is done without evidence in the mailbox.** Each milestone ends
   with a PASS or FAIL report to Tom.
3. **Two failures on one milestone stop the work.** Claude reports the cause
   and the options to Tom instead of working around it.
4. **This plan changes only on Tom's "continue".** Every change is a new
   version of this package and its sphere.

## Approvals Tom gives directly

Covered already: ED209M (R9), cats2 (R1), xtpd on ed209k (R6) and cats1 (R7),
the cloud firewalls (orders E and J).

- **A1, G1:** ed209k's host firewall admits ED209M (185.195.106.30): IP
  protocol 36 and UDP 62801. R8 work; port 22 untouched.
- **A2, G4:** the node deployer on ed209k (hardening, host firewall,
  NewShell). Port 22 untouched.
- **A3, G4:** creating the Auth key material.
- **A4, G6:** each further node, asked for one at a time.

## Parked

- The deployer's SSH-keys step (needs Tom's yes and keys).
- The kvm_probe.rex promised for oorexx_foreign_runtime.
- The mailbox list fix on the live server (ChatGPT, REQ-00006145).
- Enforcing audit, Storage Fabric and pump events (after G5).
