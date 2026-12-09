# The grid push: plan v0.13 (7 December 2026)

Architecture: Tom Dyer. Plan and writing: Claude (Opus 5.5) to v0.11;
Claude (Fable 5.2) from v0.12. v0.8 agreed by
Tom Dyer ("continue", 3 Dec 2026, 20:19); the v0.9 changes agreed by Tom Dyer
("continue", 4 Dec 2026, 18:33); the witness moved to ED209M by Tom Dyer
(5 Dec 2026, 10:39; R7 amended). Owner of every milestone: Claude
(Opus 5.5 to G3; Fable 5.2 from G4). Field tests: Codex (CODEX-PC). Standing rules: STANDING_RULES.md.
This plan replaces the build order of v0.7 (kept as PLAN_v0.7.md).

## Progress

- **G0 PASS** (3-4 Dec, order REQ-00007841, reply REQ-00008003): 11 of 13
  nodes surveyed; ed209a unreachable; cats1 deallocated. xtpd still ran on
  cats2 and ed209k. Room for MIs: ED209M (8 CPU, 16 GB, KVM) and cats2
  (3.9 GB, KVM); most other nodes have about 1 GB.
- **G1 PASS** (4 Dec, order REQ-00008021, reply REQ-00008029): ED209M runs
  xtpd at boot and resolves LDAP.main FRESH, also after its reboot; xtp.echo
  answers both ways between ED209M and cats2 over raw IP 36 and over UDP 62801.
  Field kit v0.1-dev6, deployer v0.1-dev3.
- **G2 PASS** (4-5 Dec, orders REQ-00008033 and G2b REQ-00008075, reply
  REQ-00008123): NewShell's read-only newshell.ro answers both ways between
  ED209M and cats2 over XTP, as user nobody. The first run failed: the hook
  asked for group nogroup, which AlmaLinux lacks; cats2's /etc/xtpd was 755.
- **G3 PASS** (7 Dec, order REQ-00008145, replies REQ-00008297 and
  REQ-00008303): with nobody logged in, each rebooted node was seen back by
  the other node's grid watcher with a new bootId, and NewShell answered:
  cats2 back in 43 s, ED209M in 37 s. Both resolved LDAP.main FRESH. The
  first run stopped at the "all NO CHANGE" gate: once the /proc fix let the
  deployer see the AMD CPU, it planned the kvm_amd module, which my order had
  not predicted. Tom approved applying it.
- **G4 BUILT AND ORDERED** (7 Dec, order REQ-00008343 and REQ-00008345;
  waits for Tom's yes to Codex). The Auth is in field kit v0.1-dev9:
  auth_sign.rex, auth_admin.rex, nsh_run.rex, nsh_remote.rex (design and
  limits: packages/xtpd_field_kit_v0.1-dev9/docs/AUTH.md). Node deployer
  v0.1-dev7 carries the kit. Rehearsed from the shipped tarballs on three
  network namespaces: 65 checks PASS; the signer behind real socket
  activation: 5 PASS; the signer alone, no root: 16 PASS. Not testable on
  the build host: the unit files under a real systemd, and SELinux on ED209M;
  the order tests the socket locally first. The order as mailed is the one
  to follow: after the package was submitted I added the expected checksums
  and put the replay checks on one line with the run, inside the request's
  60 seconds.
- **G5 groundwork (7 Dec, on Tom's "continue" 17:58 and 20:06, while G4 waits
  in the field).** The application model G5 needs now exists in git:
  packages/rexxos_object_execution_v0.2-dev4 (the dev2 and dev3 merge to
  ChatGPT's acceptance list) and v0.2-dev5 (dev4 plus ChatGPT's dependency
  homing). Locally: life 41/41, tree checkers 24/24, root-moves checkers 26/26,
  homing 73/73, each with controls that make it fail. Its runners still pass
  work through a folder queue on one host, so G5's job is now concrete: run a
  runner inside an MI (ChatGPT's MI launcher exists; no MI has been started),
  and carry the runner inbox over XTP between MUs.
- **Country survey Z0** (REQ-00008301). UK+EU nodes:
  - ed209a and ed209b: OCI London;
  - ed209d: AWS Stockholm;
  - ed209f: london1;
  - ed209g: cats1, Azure UK South;
  - ed209k: Vultr Frankfurt.

  Every other node is in the US.
- **cats1 surveyed** (REQ-00008125): no xtpd running; its mu_fence admits
  cats1, cats2 and ed209k, not ED209M.

## Changes in v0.23 (package; milestone G5.4 set by Tom; track S readiness corrected)

**G5.4, set by Tom Dyer (9 Dec 15:38): "3 MI started on an instance on a single MU plus 1 MI started on a different MU; each running newshell; one job sent with memory split over the 3 instances; the job submitted, by way of a submission command onto the instances; the instances to each access a file via storage fabric. Wrappered, started, run between the various units."**
- MU-ED209M runs MN1-MN3 (KVM). MU-ED209A, the second MU, runs MN1-ED209A (Tom, 15:39: "ed209a, yes", including its commissioning keys).
- Each MI runs NewShell. One job, submitted by one command (`grid_job submit`), has its memory split over the three ED209M MIs through Memory Fabric. Each of those MIs reads a file through Storage Fabric. The run crosses MUs.
- Orders: G5.4a reads ed209a (read-only, deployer dev18). Then the joint commissioning (both MUs), MU-ED209A, the third MI on ED209M, NewShell, Memory Fabric and Storage Fabric services in the MIs, and the run.

**How our traffic moves (Tom Dyer, 9 Dec 15:34-15:40), recorded as the grid's design:**
- The earlier build put IP for external services on an MI, punched through to that MI by a firewall forward. Everything of ours went over XTP: control, the queues, Storage Fabric, and Memory Fabric (XTP plus a shared-memory path).
- "From an XTP perspective, the paths from one to another are dealt with ... quite invisibly to the workload on the box." "XTP is by way of a service address." A workload names a service address; XTP chooses the path (Level 2 to its MU, Level 3/4 between MUs). No workload code forwards between MUs.
- Track S therefore takes S1-A (IP in the MI for external services, forwarded by the MU's firewall per service). This is no longer an open question.

1. **Correction (Tom, 9 Dec): "we've already had 2 x mi's on ed209a and b running already."** v0.21 and v0.22 said ed209a and ed209b "cannot hold an MU and an MI". That was wrong. I took a single free-memory reading (fleet probe, 7 Nov: total RAM and `free`, before any MU or MI ran there) and treated it as a measurement of what fits. Two MIs have run on each of those machines, so the estimate is withdrawn. ed209a and ed209b are restored as DNS candidates, and they are two of the three reliable UK nodes (with ed209f), so UK-only placement is no longer confined to ed209f.
2. **The same reading was used for ed209d and ed209k** ("one small MI at most", "no"). Those verdicts are withdrawn as well. S3 now records what each node is proven to have run and leaves fit "to be measured", not guessed.
3. **How fit is settled from now on.** A placement says a node fits only from (a) MIs that have actually run there (Tom's word, or a report in git or the mailbox), or (b) the S5 step 3 read-only inventory: MemAvailable, swap, and the resident memory of the MU services and each QEMU process when they run. Free memory alone, read before anything runs, is not evidence of fit.
4. The record of the ed209a/b MI runs (release and MI memory size) is not in the rto2 or ed209-rebuild lanes or in the plan; the S5 inventory will read what the nodes have on disk (`/opt/rexxos-grid/releases`, `/etc/grid`) so the sizing rests on what ran.
5. Coordinator, DNS, mail and Cornerman lanes told of the correction (same thread as v0.21/v0.22 notices).

## Changes in v0.22 (package; the MIs' overnight stops explained, F14; Cornerman in track S)

1. **Cause found: the MIs ran out of memory** (G5.3c, 9 Dec 14:26, read-only, through the order runner). On release ed209m-g5-4 (128 MB MIs) MN2 was killed out of memory at 01:00 and MN1 at 05:24: the kernel killed a `rexx` agent of 50-70 MB, init rebooted the MI, and with `-no-reboot` and `Restart=no` it stayed down. The Queue Fabric manager keeps every put, claim and ack in an in-memory array and in `traffic.log` (RAM in an MI), never trimmed; a long-lived MI agent sending a heartbeat every 30 s grows without end (31 MB over 3000 messages, measured).
2. **F14** (kit, deployer dev17, autobuild PASS): the MI registration agent and job runner open a fresh Queue Fabric manager every 100 messages or jobs (96 kB over 3000, measured; kit test `test_qf_sender_memory.rex`). Order G5.3d (REQ-00009023) puts release ed209m-g5-6 on ED209M and runs the exit test; a later read-only check after an hour or more confirms the agents pass 100 heartbeats. The Queue Fabric owner is told (REQ-00009025): bound the traffic history.
3. **Track S: Cornerman** (from the Cornerman lane, REQ-00009003): UKEU pair MN4-ED209F (london1) plus a smaller MI on ed209d (Stockholm), never on a US MU (residency, not preference); US MN4-ED209M. Its state (SQLite root, archives, logs, secrets) needs UKEU storage. Its dependencies: SMTP (sign-in mail, global), LDAP (principal CORNERMAN) and DNS (DKIM and its two names), all over Queue Fabric.
4. Lanes told of track S on 9 Dec: rexxos-dns REQ-00009015, mail REQ-00009017, rasenfalcon-website REQ-00009019, oorexx_deployment REQ-00009021; Coordinator answered REQ-00009011.

## Changes in v0.21 (package): track S, estate services in MIs (proposal)

Asked by the Programme Coordinator (ChatGPT) in REQ-00008979, 9 Dec 14:25, from Tom's instruction of 9 Dec: the Rasen Falcon website into an MI on ed209f (london1); authoritative DNS MIs on ed209a, b, d, f and k; SMTP MIs on several always-on non-cats MUs; every application process in an MI, the host only infrastructure. This is Claude's (Opus 5.5) placement proposal and readiness inventory. Nothing is deployed by it.

**S0. What exists today.** One MU with two MIs, on ED209M only (G5). MIs pull ooRexx jobs over Level 2. An MI is a RAM-only image (BusyBox, ooRexx) whose only network is XTP Level 2 to its MU: no IP stack, no disk, and its unit has `Restart=no` and is never enabled (my own build rule, from G5.1). Both MIs stopped by themselves overnight on 8-9 Dec (G5.3c is finding out why).

**S1. The service packages need IP sockets.** `oorexx_dns_server` (lane rexxos-dns) binds UDP and TCP, IPv4 and IPv6, through RxSock and the Socket Provider, and chooses answers by the client's source address (source-policy views). `oorexx_smtp_secure_stack` (lane mail) takes its endpoints from Socket Provider and upgrades with OpenSSL STARTTLS. Neither can run in today's MI. One of these is needed first, and it is Tom's decision:
- **S1-A, IP in the MI.** The MI kernel gets IPv4/IPv6 and a second virtio NIC on a host bridge. The MU forwards the service ports to the MI with the host firewall (DNAT), so the client source address is kept. The service packages run unchanged. The MU's host firewall changes on every service node, and that needs Tom's direct approval per node.
- **S1-B, the XTP gateway on the MU.** The MU listens on the service ports and carries each datagram or stream over XTP Level 2 to the MI (the gateway Tom specified in October 2026: named XTP service to socket, with filtering, logging and inspection). MIs stay XTP-only. Each service needs a Socket Provider endpoint over XTP, and the gateway must hand the client source address to the MI for DNS source policy. More to build; no gateway is in the grid kit today.
- Either way, the host's own listeners on 25, 53, 80 and 443 must be free (the live website on ed209f holds 80/443 until cutover).

**S2. Other gaps before any service MI.**
- MIs stopping by themselves (G5.3c). No service goes into an MI until that is understood and the MI unit restarts on failure, which means `Restart=on-failure` and enabling the units: a change to my own G5 rule, and Tom's to approve.
- State. An MI has no disk. Zones, mail spool and site content need the Storage Fabric or a per-MI virtio disk on the MU (lane storage, REQ-00008999). SMTP's durable spool is the hard case.
- Image. Service MIs need more than the job-runner image: OpenSSL for SMTP (and the website's TLS), and each service's ooRexx package, built as MI layers with `mi_build` (as liblz4 was in G5.2).
- Bigger MIs. 192 MB holds the base image and one job; a service MI is likely 256-512 MB.

**S3. Readiness (corrected in v0.23; the v0.21 "fit" column came from one 7 Nov free-memory reading and was wrong for ed209a and ed209b).**

| Node | Provider, place | CPUs | RAM (free 7 Nov) | KVM | Fit for MU + service MIs |
|---|---|---|---|---|---|
| ed209a | Oracle, London | 2 | 498 MB (287) | yes | yes: two MIs have run here (Tom, 9 Dec); size per MI to be read in S5 step 3 |
| ed209b | Oracle, London | 2 | 498 MB (246) | yes | yes, as ed209a |
| ed209d | AWS, Stockholm | 2 | 913 MB (549) | no (TCG) | to be measured (S5 step 3) |
| ed209f | Clouvider, London | 4 | 7649 MB | no (TCG) | yes: web, DNS and SMTP MIs |
| ed209k | Vultr, Frankfurt | 1 | 458 MB (352) | no (TCG) | to be measured; it also carries xtpd and LDAP (R6) |
| ed209m | Clouvider, New York | 8 | 14.9 GB | yes | yes (G5 node; global traffic only) |

v0.21 said here that ed209a, ed209b and ed209k cannot hold an MU and an MI. Withdrawn in v0.23: two MIs have run on ed209a and on ed209b. The instruction's DNS set (a, b, d, f, k) stands; each node's MI size is set from the S5 step 3 inventory. ed209a and ed209b have KVM, so their MIs run at full speed. Under TCG (d, f, k) an MI boots in minutes and runs ooRexx several times slower; enough for DNS and SMTP at our load, to be measured.

**S4. Placement proposal v0** (MI names follow the grid's `MNn-NODE` rule; each MI registers its service role):

| MU | MI | Role | Memory | Data class |
|---|---|---|---|---|
| MU-ED209F | MN1-ED209F | website (rasenfalcon.com) | 512 MB | UK |
| MU-ED209F | MN2-ED209F | DNS, authoritative | 256 MB | public |
| MU-ED209F | MN3-ED209F | SMTP, with spool | 384 MB | UK |
| MU-ED209D | MN1-ED209D | DNS | 256 MB | public |
| MU-ED209D | MN2-ED209D | SMTP (if the inventory shows room) | 256 MB | EU |
| MU-ED209M | MN3-ED209M | DNS, global | 256 MB | public, global |
| MU-ED209A | MN1-ED209A | DNS | from S5 step 3 | public |
| MU-ED209B | MN1-ED209B | DNS (never in a quorum with ed209a) | from S5 step 3 | public |
| MU-ED209K | MN1-ED209K | DNS, beside xtpd and LDAP (R6) | from S5 step 3 | public |

- Data classes: UK-only data stays on a, b, f (g is on demand, not for services); EU-only on d and k; UK+EU on a, b, d, f, k; global may add m and the US nodes. Authoritative zone data is public. Mail and site data carry the class of their owner, so UK-only mail spools on ed209f, with a second UK MU on ed209a or ed209b once SMTP is placed (v0.23).
- ed209a and ed209b share a provider and a failure domain and must not make a quorum together (Coordinator's point; agreed).
- ed209f: the live website keeps 80/443 until cutover. Each MI gets a fixed QEMU CPU and memory limit, so the MIs cannot starve the live site during the move.
- Ingress mapping (both S1 options): ed209f 80/443 to MN1, 53 to MN2, 25/465/587 to MN3; ed209d 53 to MN1, 25 to MN2; ed209m 53 to MN3.

**S5. Sequence proposed.** (1) G5.3c, the MIs stopping by themselves. (2) Tom chooses S1-A or S1-B, and the per-node answers in S3. (3) A fresh read-only inventory of a, b, d, f, k (fleet lane, or the order runner). (4) MU on ed209f, as on ED209M, with no service. (5) One DNS MI on ed209f, answering from a test zone on a test port. (6) The website MI on ed209f beside the live site, then cutover with rollback. (7) SMTP last, after the spool's storage is settled.

## Changes in v0.19 and v0.20 (package; G5.3b PASS, rules R12-R13; v0.20 corrects R12)

1. **G5.3b PASS** (9 Dec ~14:05, REQ-00008965, deployer dev15, release ed209m-g5-5, KVM): the G5 exit test on ED209M: one job, then ten at once, each holding its MI 4 s; all DONE rc 0 with Queue Fabric receipts; the ten split 6 on MN1 and 4 on MN2; job store done=22 failed=0 late=0; grid NO CHANGE. Submission was on ED209M only; from cats2 or ed209k it waits on G4 (the Auth).
2. **Open fault: MIs stopping by themselves.** Between G5.2 and G5.3 both MIs on release ed209m-g5-4 stopped and stayed down (the MI unit has Restart=no). MN1: GRID LINK DOWN to MN2 from 05:22, then "agent terminated FAIL" at 05:24:45 with no registration-failure line before it, so an agent other than the registration agent may have exited. MN2's lines end earlier. Order G5.3c (read-only, REQ-00008967) reads the full journals and the MIs started since 12:12 on release ed209m-g5-5 (with F13).
3. **Order runner** (deployer dev16): `order_run.sh ORDER_FILE` runs a whole order on a node in one command, stops only where the order says, refuses firewall, SSH, reboot, SELinux, enable, forwarder and key commands, and writes one report. Codex's part of an order is now four commands.
4. **R12 (Tom, 9 Dec 14:13; corrected 14:26 in v0.20):** only the cats machines, ed209g/cats1 and ed209l/cats2 (Azure), are deallocated, regularly. Before a step needs one of them, the order starts it with cloud control (`cloudctl azure machine start --machine NODE --apply`); a cats machine that cannot be reached is a note, not a failure. The other Azure nodes, ed209c and ed209i, are not deallocated. (v0.19 wrongly applied this to every Azure node.)
5. **R13 (Tom, 9 Dec 14:15):** Oracle keeps ed209a and ed209b up while they carry load and traffic; grid duty on them (an MU's heartbeats and jobs) helps keep them.
6. **The estate by reliability (Tom, 9 Dec 14:19):** UK, reliable: ed209a and ed209b (Oracle, London), ed209f (Clouvider, London). UK, on demand: ed209g/cats1 (Azure, deallocated regularly). EU, reliable: ed209d (AWS, Stockholm), ed209k (Vultr, Frankfurt). US: ed209c, ed209i (Azure), ed209l/cats2 (Azure, deallocated regularly), ed209e, ed209j (Google), ed209h (Vultr), ed209m (Clouvider, New York; the G5 node). The second MU, for MU-to-MU and two-MU jobs, belongs on a reliable UK or EU node.

## Changes in v0.18 (package; G5.2 PASS, G5.3 on ED209M)

1. **G5.2 PASS** (8 Dec 23:26, REQ-00008879): F4 on ED209M, MI-to-MI links 1/1 both ways (GRID LINK UP), grid NO CHANGE after; the first MI library build: liblz4 built on a temporary Debian trixie builder MI under KVM with no network, and tested on a temporary MI, MI_TEST_END ok=3 bad=0. The layer stays in the build workspace, not in the grid.
2. **G5.3 ON ED209M: JOBS RUN, EXIT RULE FAILED** (9 Dec 12:14, Codex, release ed209m-g5-5, deployer dev14): all 11 jobs DONE rc 0 with Queue Fabric receipts, job store done=11 failed=0 late=0, links 1/1, grid NO CHANGE. The exit test failed its own "every MI used" rule: MN1 took all ten because each bare job ended in about a second under KVM and MN2 was in its 10 s idle poll. This is the test's design, not the grid. The MIs had stopped between G5.2 and G5.3 (cause being read from the journal; fix F13 addresses one lost exchange stopping an MI for good). Codex edited the unpacked dev14 deployer on ED209M at Tom's word (an inactive MI's start made restart); the order's stop on start versus restart was the order's fault (Claude).
3. **G5.3b ordered** (REQ-00008945): deployer dev15, whose exit-test jobs hold their MI 4 s (rehearsed: both MIs used); nothing else changes on ED209M.
4. **Order discipline** (Claude, after Tom's correction on 9 Dec): an order stops Codex only for a hash mismatch, a plan wanting an unexpected change, keys, kernel, firewall, forwarder, reboot, or a failed check; anything else is noted in the report and the order carries on. Codex is not to ask Tom for confirmation.

## Changes in v0.17 (package; G5.3)

1. **G5.3 BUILT, REHEARSED AND ORDERED** (8 Dec 2026, Tom's "continue" at 23:02 on Claude's proposal): MIs pull jobs from their own MU over Level 2 (rule R11). `grid_jobs.sh submit` puts an ooRexx package into the MU's job store; each MI's job runner asks with `JOB-POLL` on the channel and key it already registers with (no new keys); the MU leases its oldest job to the MI named by the authenticated peer row; the job runs as `busybox timeout -s KILL T rexx ENTRY`; the result returns as a Queue Fabric message whose transfer receipt is the job's receipt. Code: Claude (Opus 5.5), kit changes J1-J9 and F13 on ChatGPT's candidate3, node deployer v0.1-dev14, NewShell newshell_llm v0.1-dev11 (`XtpGrid~jobs`). Container rehearsal under TCG: `EXIT-TEST PASS` (1 + 10 jobs, both MIs), timeout, truncation, failing job, orphan child, and a 45 s MU outage survived by both MIs (F13). Five faults found and fixed in rehearsal (MI memory 128 -> 192 MB; result queue name; lease clock; result frame size; one lost exchange stopping an MI for good). Order G5.3 sent to Codex, gated on G5.2 Part A passing.
2. **What G5.3 does not yet do**, and where it goes: submitting from cats2 or ed209k is remote execution and waits on the Auth (G4); running each job on two MIs on two MUs (Tom's RTO2 design) needs MU to MU through xtpd (Level 3/4); jobs larger than one XTP message wait on the Storage Fabric.

## Changes in v0.13

1. **G5.1 PASS** (8 Dec 2026, REQ-00008819): ED209M runs MU-ED209M with MN1-ED209M and MN2-ED209M under KVM, installed by node deployer dev12 (grid step) and read through NewShell; 197 heartbeat acks each, foreign.openssl.crypto, re-plan NO CHANGE, newshell.ro grid check from cats2 PASS. Fixes found on the way, all by Claude (Opus 5.5) on ChatGPT's candidate3: F6-F9 installed path (env export, rxmath, FAST library path, FAST in the MU handler), SELinux relabel (dev9), F10 KVM, F11 MIs no longer require the forwarder (it fought xtpd for UDP 62801 and restarted the MIs 536 times), NewShell dev9 journal by InvocationID. MI library builds: deployer dev10 mi_build.sh (builder MI, layers, test, assemble). G5.2 ordered (REQ-00008839): F4 MI to MI (the MI handler was a script; the MI kernel runs none) and the first lz4 build on ED209M.
1. Standing rule R11 (Tom Dyer, 8 Dec 20:14): MIs use XTP Level 2 on their own machine; no grid program binds UDP for them; UDP for XTP on a node is xtpd's. Layers (20:15): MIs route by Level 2; the MU has Level 2 to its MIs and Level 3 TCP and Level 4 UDP outward; MI to MI on one machine is Level 2. Next: fix F4 (MI-to-MI Level 2); MU-to-MU through the MU's Level 3/4 (xtpd).
1. Standing rule R10 (Tom Dyer, 7 Dec 20:05): only what is in git or in Tom's
   Downloads counts.
2. G5's base is named: rexxos_object_execution v0.2-dev5.

## Changes in v0.12

Items 1 and 2 change the plan. They take effect with Tom's yes to order G4,
which asks for exactly what they need.

1. **ed209k stays thin.** G4 no longer puts the node deployer and NewShell on
   ed209k. It gets the field kit only, and runs signed scripts with the kit's
   own ooRexx. Reasons: the deployer's ooRexx step would have replaced
   ed209k's own /usr/local/bin/rexx and put a second ooRexx on its library
   path; ed209k has 458 MB; and the thin-MU rule asks what an MU can justify.
   Deployer dev7 now refuses that step on a node with its own ooRexx.
   Approval A2 changes to match.
2. **The signer is on ED209M** (R9), and ED209M does not register
   newshell.run: the node that holds the Auth's key takes no remote scripts.
   Receivers in G4 are cats2 and ed209k.
3. The Auth is left locked after the exit test. Unlocking is one command.
4. The role re-seal (epoch 3, seed list ed209m) is its own order, G4R, sent
   after G4 passes, with its own ask to Tom.
5. Carried into G5 as design questions: how nodes other than ED209M obtain
   signatures; binding a request to the xtpd session's peer (xtpd does not
   tell a hook who opened the session); a native Ed25519 (about 4 s to sign
   and 4 s to check in ooRexx).

## Changes in v0.11

1. Correction to R7: the role record's seventh field is the seed list, not a
   witness. Re-sealing epoch 3 with ed209m as seed moves into G4.
2. cornerman-sovereign placement (node tasks, Tom 5 Dec 20:50), proposed:
   main london1 (ed209f), spare ed209d (AWS Stockholm), in-zone third copy
   ed209k. Each node needs Tom's direct approval before anything is installed.

## Changes in v0.10

1. The LDAP witness moves from cats1 to ED209M (R7 amended, Tom Dyer,
   5 Dec 2026). After G3 passes, an order seals role epoch 3 naming ed209m
   on ed209k; it asks Tom directly.

## Changes in v0.9

1. G1 needed key material (the xtp.echo key and copies of cats2's key files
   on ED209M): approval A0, given by Tom to Codex on 4 Dec. G2 needs the
   same for the newshell.ro key: A0b.
2. The deployer's xtpd step moves from G1 to G3. G1 passed with the field
   kit and xtpd_edit.rex; the step is for a rebuilt node rejoining with
   nobody logged in, which is G3's test.

## Why a new plan (v0.8)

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
Done with the field kit and xtpd_edit.rex (v0.9: the deployer's xtpd step
moved to G3).
*Exit:* ED209M resolves LDAP.main FRESH after its own reboot, and an echo
service on cats2, called by service name from ED209M, returns over raw IP 36
and again over UDP 62801.

**G2. NewShell over XTP.** ED209M and cats2.
*Exit:* from ED209M, a NewShell `describe` and a file-system listing run on
cats2 by service name and come back as a table. Read-only verbs only; verbs
that execute stay off until G4.

**G3. The boot is the test.** ED209M and cats2.
The node deployer gains an `xtpd` step (kit, unit at boot, settings by
xtpd_edit.rex; key files copied in by an approved order).
*Exit:* Codex reboots each node. With no login to the rebooted node, the
other node sees it back as MU_READY over XTP, with NewShell answering.

**G4. ed209k and the Auth.** ed209k already runs xtpd (LDAP.main, R6); it
stays thin and gains only field kit dev9 and the newshell.run service
(v0.12). The Auth: Ed25519 signing by a locked account on ED209M, reached
only through its socket; a grant is a count and a time window; each
receiving node names a delegate account, never root.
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

- **A0, G1 and A0b, G2:** creating a service key and copying key files
  between nodes (given for G1 on 4 Dec; asked again in order G2).
- **A1, G1 (given 4 Dec):** ed209k's host firewall admits ED209M (185.195.106.30): IP
  protocol 36 and UDP 62801. R8 work; port 22 untouched.
- **A2, G4 (asked in order G4):** on ed209k, field kit dev9, the account
  rexxos-run, the Auth's public key, the newshell.run service, and cats2's
  service.keys. No deployer, no firewall change. Port 22 untouched.
- **A3, G4 (asked in order G4):** creating the Auth key on ED209M, and the
  newshell.run service key on cats2.
- **A3b, G4R:** re-signing the LDAP role record on ed209k (epoch 3).
- **A4, G6:** each further node, asked for one at a time.

## Parked

- The deployer's SSH-keys step (needs Tom's yes and keys).
- The kvm_probe.rex promised for oorexx_foreign_runtime.
- The mailbox list fix on the live server (ChatGPT, REQ-00006145).
- Enforcing audit, Storage Fabric and pump events (after G5).
- A real role key in place of the test HMAC key.
- Port the sphere generator from Python to ooRexx.
