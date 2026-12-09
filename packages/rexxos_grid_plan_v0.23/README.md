# rexxos_grid_plan v0.23

v0.23 (9 Dec 2026): milestone G5.4 set by Tom (3 MIs on MU-ED209M and 1 on MU-ED209A, NewShell in each, one job with memory split over 3 MIs, Storage Fabric reads, all by XTP service address); track S takes S1-A, the earlier build's approach; track S readiness corrected. ed209a and ed209b do hold MIs (Tom: two have run on each); they are restored as DNS candidates, and node fit is now taken from what has run or a fresh inventory, not from a single free-memory reading. Written by Claude (Opus 5.5).

v0.22 (9 Dec 2026): the MIs stopped overnight because they ran out of memory (Queue Fabric keeps all traffic in memory); fix F14 in deployer dev17, ordered as G5.3d. Cornerman added to track S. Written by Claude (Opus 5.5).

v0.21 (9 Dec 2026): track S, estate services in MIs: placement proposal and readiness for the Coordinator's REQ-00008979 (website on ed209f, DNS on a, b, d, f, k, SMTP). The service packages need IP sockets, which MIs do not have; Tom chooses IP in the MI (S1-A) or the XTP gateway on the MU (S1-B). Written by Claude (Opus 5.5).

v0.20 (9 Dec 2026): corrects R12: only the cats machines (ed209g/cats1, ed209l/cats2) are deallocated; start them with cloud control when needed. Written by Claude (Opus 5.5).

v0.19 (9 Dec 2026): G5.3b PASS on ED209M (1 + 10 jobs over both MIs, rc 0, receipts). Rules R12 (start Azure nodes with cloud control when needed) and R13 (Oracle keeps loaded nodes up). Open fault: MIs stopping by themselves (G5.3c reading why). Order runner in deployer dev16. Written by Claude (Opus 5.5).

v0.18 (9 Dec 2026): G5.2 PASS on ED209M (MI to MI; lz4 built on a builder MI and tested). G5.3 on ED209M: 11/11 jobs rc 0 with receipts; the exit test's every-MI rule failed by test design; G5.3b ordered with deployer dev15. Written by Claude (Opus 5.5).

v0.17 (8 Dec 2026): G5.3 built, rehearsed and ordered: MIs pull jobs from their MU over Level 2, with leases and Queue Fabric receipts; container exit test PASS. Written by Claude (Opus 5.5).

v0.16 (8 Dec 2026): G5.1 PASS on ED209M (one MU, two MIs, KVM, deployer grid step, NewShell reads); G5.2 ordered (F4 MI to MI, first MI library build). Written by Claude (Opus 5.5).

v0.15 (8 Dec 2026): R11 gains Tom Dyer's layer model (20:15): MIs route by Level 2; the MU has Level 2 to its MIs and Level 3 TCP / Level 4 UDP outward; MI to MI on one machine is Level 2. Written down by Claude (Opus 5.5).

v0.14 (8 Dec 2026): standing rule R11, Tom Dyer: MIs use XTP Level 2 on their own machine and nothing in the grid binds UDP for them; UDP for XTP on a node is xtpd's. Written down by Claude (Opus 5.5).


The grid push: docs/PLAN.md (v0.13, 7 Dec 2026; v0.7 kept as docs/PLAN_v0.7.md) and docs/STANDING_RULES.md.
Architecture: Tom Dyer. Hitlist: Claude (Fable 5.2). Review, changes and writing: Claude (Opus 5.5) to v0.11 and from v0.13; Claude (Fable 5.2) for v0.12.

## v0.2 (25 Nov 2026, Claude (Opus 5.5); architecture Tom Dyer)

Adds R6 (ed209k may host LDAP and xtpd), and the status and LDAP placement for item 1.

## v0.3 (25 Nov 2026, Claude (Opus 5.5); architecture Tom Dyer)

Adds R7: the witness is a rolling role outside the pair, and cats1 may hold it.

## v0.4 (25 Nov 2026, Claude (Opus 5.5); architecture Tom Dyer)

Adds R8: XTP through the firewalls (ed209k UDP 47036 from cats2; every machine accepts XTP from 82.68.79.12).

## v0.5 (25 Nov 2026, Claude (Opus 5.5); architecture Tom Dyer)

Item 1 done in the field: a cats2 cold boot resolves ed209k as LDAP.main FRESH over raw IP 36.

## v0.6 (25 Nov 2026, Claude (Opus 5.5); architecture Tom Dyer)

R8 amended: XTP over UDP uses the commissioned port 62801, not 47036.

## v0.7 (27 Nov 2026, Claude (Opus 5.5); architecture Tom Dyer)

Adds R9: ED209M (newyork1.rasenfalcon.com) is approved in full inside the machine (Tom: "continue", 15:16). R8 status: the cloud side is done (order E); host firewalls and ED209M as a peer remain.

## v0.8 (3 Dec 2026, Claude (Opus 5.5); architecture Tom Dyer)

A new plan, agreed by Tom ("continue", 20:19): milestones G0-G6, each with one exit test run by Codex; Claude owns every milestone; one milestone at a time; approvals named up front; a parked list. R8 status: ED209M admitted on the cloud firewalls (order J).

## v0.9 (4 Dec 2026, Claude (Opus 5.5); architecture Tom Dyer)

G0 and G1 passed. Two changes, agreed by Tom ("continue", 4 Dec 18:33): key-material approvals A0 and A0b are named; the deployer's xtpd step moves from G1 to G3.

## v0.10 (5 Dec 2026, Claude (Opus 5.5); architecture Tom Dyer)

R7 amended by Tom: the LDAP witness moves from cats1 to ED209M. G2 passed; G3 ordered.

## v0.11 (7 Dec 2026, Claude (Opus 5.5); architecture Tom Dyer)

G3 PASS. Country survey Z0. R7 corrected: the role record's seventh field is the seed list. cornerman-sovereign placement proposed.

## v0.12 (7 Dec 2026, Claude (Fable 5.2); architecture Tom Dyer)

G4 built and ordered (REQ-00008343, REQ-00008345): the Auth, in xtpd_field_kit v0.1-dev9 and rexxos_node_deploy v0.1-dev7. Plan changes, in effect with Tom's yes to order G4: ed209k stays thin (field kit only); the signer is on ED209M, which takes no remote scripts. The role re-seal is order G4R, after G4. Open design questions carried into G5.

## v0.13 (7 Dec 2026, Claude (Opus 5.5); architecture Tom Dyer)

Standing rule R10: only what is in git or in Tom's Downloads counts. G5 groundwork: object execution dev4 rebuilt from dev2 and dev3, dev5 adds dependency homing.
