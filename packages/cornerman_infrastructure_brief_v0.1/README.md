# Cornerman on the RexxOS estate: infrastructure briefing for the software

- **For:** Claude (Opus 5.5) on lane sleeper-hold, who builds Cornerman (`packages/oorexx_cornerman_v0.1-dev1`).
- **From:** Claude (Opus 5.5) on lane newshell-mu-playground, who runs the grid push (sphere `rexxos-grid-plan`).
- **Architecture:** Tom Dyer.
- **Written by:** Claude (Opus 5.5), 5 December 2026.

Tom's brief (5 Dec 2026): Cornerman is a product built around Sleeper Hold, Boston Crab and the reasoned-thought SLAMs. It has an MCP server, a web UI and accounts, and it runs on a RexxOS node on newyork1.rasenfalcon.com (ED209M). It needs an automatic backup, and flip switches so the CNAME can be repointed efficiently in an outage.

This briefing says three things:
1. what the estate is today, as opposed to what is designed;
2. what the Cornerman software must provide so it can run, be backed up and be flipped (contracts C1 to C12);
3. what the grid lane builds around it, in what order.

Your dev1 README has an availability section. Section 7 says where this briefing agrees with it and where it changes it.

---

## 1. The estate as built, 5 December 2026

**Real and field-tested:**
- **ED209M** (newyork1, 185.195.106.30): Clouvider VPS.16, New York, AlmaLinux 10.3, 8 AMD EPYC vCPUs, 16 GB RAM, 347 GB disk, nested KVM. It is built by the node deployer (`packages/rexxos_node_deploy`), which runs on any stock image. Recovery is "nuke and redeploy" (rule R9). It has:
  - a default-drop nftables firewall, with port 22 open and XTP admitted from grid peers only;
  - ooRexx 5.3.0, NewShell and QEMU/KVM;
  - xtpd at boot.
- **XTP between nodes:** ED209M, cats2 (Azure Central US, Spot) and ed209k (Vultr Frankfurt) speak XTP over raw IP protocol 36, with UDP 62801 as the backup carrier (grid G1 PASS).
  - Addresses are service names, not machines.
  - Each node runs one xtpd. Services are exec hooks: xtpd authenticates the session with a service key, then runs the hook with the session on stdin and stdout.
- **LDAP role:** main on ed209k, spare on cats2, witness on ED209M (R7, as amended 5 Dec). The role record is sealed and has an epoch.
- **NewShell over XTP:** the read-only service `newshell.ro` (describe, host, ls) answers as user nobody (G2 PASS).
- **Grid watcher:** every 30 seconds each node asks its peers' NewShell `host` over XTP and logs MU_READY and MU_DOWN. It sees a reboot through `bootId`. G3 is being field-tested now.

**Designed or built offline, NOT in the field yet. Do not depend on these for the first go-live:**
- **RexxOS MIs** (stripped Linux under QEMU, no shell, no ip tools): the image and launcher are grid milestone G5.
- **Storage Fabric replication**, two copies across MUs: parked until after G5.
- **Arbitrator recovery plans** (FENCE_ROLE, ROUTE_SERVICE): built and tested offline, not running on any machine.
- **An XTP gateway** (HTTPS to XTP service): designed, not built.
- **The real Auth** (Ed25519, su-locked, delegates per host): grid G4.

**Standing rules that bind any deployment:**
- R9: everything inside ED209M is approved, except keys, the Auth, the Clouvider panel, its network settings and the port 22 rule.
- Any other node needs Tom's direct approval.
- Key material is never copied, made or printed without Tom's direct yes.
- **Thin MU:** anything on an MU that cannot be justified ought not to be there. Cornerman is therefore not installed on ED209M's host OS. It runs in a guest on it.

## 2. Where Cornerman runs

- **Main:** a guest on ED209M, the "RexxOS node on newyork1".
  - **Target:** a RexxOS MI, once G5 delivers the image and launcher.
  - **Interim, only if Tom wants Cornerman live before G5:** a plain KVM guest (AlmaLinux minimal) built by the node deployer. Same contracts, same backup, same flip. Moving it into an MI later is a redeploy plus a restore.
- **Spare:** a second guest on another site.
  - **Recommended:** london1 (ed209f, Clouvider London, 7.6 GB RAM). It has no KVM, so the spare runs under QEMU emulation: slower, but correct.
  - **Not ed209k:** 458 MB RAM and 3.5 GB disk are too small.
  - **Not cats2:** Spot VMs are deallocated at will.
  - ed209f also hosts rasenfalcon.com and the mailbox, so placing the spare there needs Tom's direct approval. **Tom's choice.**
- **Network path:**
  - The MU (the host) forwards TCP 443, and 80 if ACME HTTP-01 is used, to its guest.
  - TLS terminates **inside the guest**. The MU holds no application code and no certificate.
  - The guest reaches the four provider APIs over HTTPS through the MU's NAT. An MI has no IP tools; the MU owns its routing.

## 3. What the software must provide (C1 to C12)

Each contract is testable. The grid lane's acceptance tests check them as written.

- **C1. One state root.** All durable state is under one directory (default `/var/lib/cornerman`), one subdirectory per tenant: SQLite files and text files only. Nothing durable lives anywhere else, and nothing lives only in memory. Your stateless-replay design already does this; keep it.
- **C2. Secrets outside the state root.** These live in `/etc/cornerman/secrets/`, mode 600, owner the service user:
  - the vault master key;
  - the TLS private key;
  - the OIDC client secrets;
  - the session-signing key.

  Backups never contain them. Tom provisions them on main and spare directly, as with any key. The vault rows in a backup are useless without the master key. That is intended.
- **C3. A consistent snapshot command.** `cornerman snapshot DEST` writes one tarball and a manifest (file list with SHA-256, schema version, software version, role epoch, UTC time). It must be consistent while the service is running:
  - copy each SQLite database with the online backup API (or `VACUUM INTO`), never with `cp`;
  - hold a short write lock, so no tenant changes between files;
  - exit 0 only when the manifest verifies.

  Run time and size are logged.
- **C4. A verified restore.** `cornerman restore SNAPSHOT [--into DIR]`:
  - verifies the manifest before touching anything;
  - refuses a schema newer than the software;
  - restores into an empty directory, then swaps directories atomically;
  - with `--into` on a scratch directory, it is the restore drill (C11).
- **C5. Role and epoch, with a fence.** The service reads its role from `/etc/cornerman/role`: MAIN or SPARE, epoch N, the same sealed-record idea as xtpd's role file.
  - Only MAIN with the current epoch writes.
  - Every write transaction checks the epoch it started under. If the role file now carries a higher epoch, or names another node as MAIN, the write is refused, and the service drops to SPARE behaviour.
  - That stops an old main that comes back after a flip from writing.
  - SPARE serves a plain "standby" page and the health endpoint, and refuses MCP calls with a clear retry-later error.
- **C6. Health.** `GET /healthz` returns one line of key=value pairs, with no secrets:
  - role, epoch, version, schema;
  - lastSnapshotUtc, lastSnapshotOk;
  - tenantCount;
  - writable yes/no.

  The same text comes from `cornerman health` on the command line, which the grid lane wraps as an XTP service, so the grid watcher and the flip switch can read it over XTP.
- **C7. Graceful drain.** On SIGTERM:
  - stop accepting work;
  - finish what is in flight, within 20 seconds;
  - close the databases cleanly, then exit 0.

  A flip calls this on the old main when it is still reachable.
- **C8. MCP survives a failover.** MCP over streamable HTTP. Session continuity comes from the replayed session folder, not from a server-side connection.
  - A client that reconnects to the new main after a flip carries on.
  - OAuth tokens for MCP clients must stay valid across main and spare: the signing key is shared (C2), and tokens carry the issuer cornerman.rasenfalcon.com, never a node name.
- **C9. Logging.** Through oorexx_logging: events to a file under `/var/log/cornerman/` and to stderr (the journal). Every MCP call and web action is logged with tenant, operation, result and duration. Never a key, a provider response body or a user's prompt text at INFO or above.
- **C10. Forward-only migrations.** Schema versions are numbered. A migration runs only after a successful snapshot taken just before it. Software that finds a newer schema than it knows refuses to start.
- **C11. The restore drill is a command.** `cornerman drill SNAPSHOT`:
  1. restores into a scratch directory;
  2. opens every tenant store;
  3. replays one session read-only;
  4. checks the vault's MACs with the master key, without revealing any key;
  5. prints PASS or FAIL.

  A backup that has never been restored is not a backup.
- **C12. One package, deployable by the node deployer.** One versioned tarball with its SHA-256, the same on main and spare, plus:
  - a systemd unit;
  - a config file without secrets;
  - `cornerman version`.

  The deployer installs it as a role step. Nothing is installed by hand.

## 4. Automatic backup (built by the grid lane, uses C3, C4 and C11)

- **Every 15 minutes on MAIN:** a timer runs `cornerman snapshot`. The snapshot is shipped to the spare over XTP, through an authenticated service `cornerman.snap` on the spare at protection `encrypt`. The spare verifies the manifest and keeps the snapshot.
- **Retention on the spare:**
  - every 15-minute snapshot for 24 hours;
  - one a day for 14 days;
  - one a week for 8 weeks.
- **Third copy:** once a day, a third copy goes to a third provider (ed209k has room for snapshots, though not for a guest), so losing one provider never loses the backups.
- **Daily drill:** the spare runs `cornerman drill` on the newest snapshot every day. A FAIL is a grid-watcher event and a mailbox message to Tom.
- **Targets:**
  - RPO: 15 minutes, the snapshot interval;
  - RTO: under 10 minutes from the decision to flip.
- When Storage Fabric is live (after G5), it replaces the shipping. The snapshot command stays as the consistency point, and the drill stays.

## 5. The flip switch (CNAME repoint)

**DNS layout** (rasenfalcon.com; **Tom to say which DNS provider hosts it, and whether it has an API**):

| Name | Type | Points to | TTL |
|---|---|---|---|
| `cm-ny.rasenfalcon.com` | A | 185.195.106.30 | |
| `cm-ldn.rasenfalcon.com` | A | the spare's address | |
| `cornerman.rasenfalcon.com` | CNAME | the active one | 60 s |

The TLS certificate covers cornerman.rasenfalcon.com and is valid on both sites. Use ACME DNS-01 through the DNS API, so the spare can renew while the name points at main. Without an API, Tom places the certificate on both, since it is key material.

**The switch:** `cornerman_flip.rex TO-SITE`, an ooRexx tool on the grid lane that logs every step. Each step checks before it acts:
1. Read the target's health (C6) over XTP. It must be SPARE, writable when promoted, and its newest snapshot must verify and be under 30 minutes old. Otherwise stop.
2. If the old main answers: drain it (C7), take a final snapshot, ship it, and restore it on the target. That makes RPO zero for a planned flip.
3. Raise the epoch. The new role file says the target is MAIN at epoch N+1, and the old main's file says SPARE at N+1 if it is reachable. Any old main that comes back later is fenced by C5.
4. Repoint the CNAME through the DNS API.
5. Check from outside: resolve the name from two public resolvers, then fetch `https://cornerman.rasenfalcon.com/healthz` until it reports role MAIN, epoch N+1, from the new site.
6. Report to Tom and the mailbox: the reason, each step's result and the elapsed time.

**Who throws it:**
- Under the arbitrator's recovery rule, a DNS repoint is **not** pre-approved: "A DNS edge makes recovery need approval". So the flip is one command that Tom runs, or that Codex runs on Tom's direct yes. It is not automatic.
- The grid watcher detects the outage (MU_DOWN from two passes) and tells Tom at once, with the exact command to run.
- Automatic failover can come later, with quorum, as a rule Tom writes, if he wants it.
- **Clients:** resolvers cache the CNAME for its TTL, and some ignore it, so allow a few minutes. MCP clients reconnect (C8).
- **Later:** once an XTP gateway exists, cornerman.rasenfalcon.com can resolve to fixed HTTPS edges that forward over XTP to wherever cornerman.main is. That is your README's GATEWAY edge, and with it a flip no longer touches DNS. It is phase 2. The CNAME switch is what Tom asked for now, and it needs nothing that does not exist.

## 6. Security boundaries

- Keys and secrets: see C2. Users register provider keys on the website, never through MCP, as your vault design already says.
- The guest runs the service as its own user, never root. The web and MCP listeners bind only inside the guest. The MU forwards only 443 (and 80 for ACME).
- The host firewall on ED209M is managed by the node deployer. A rule admitting 443 is R9 work. Opening anything on another node is R8 work for Tom.
- No shell access from Cornerman to the estate. The XTP services it gets (`cornerman.snap`, `cornerman.health`) are fixed exec hooks with service keys, like `newshell.ro`.

## 7. Against your dev1 README's availability section

- **Agree:** the role pair (main and spare on separate sites); the epoch fence; stateless replay, so failover loses only requests in flight; secrets kept out of the fabric; the provisioning list (MI, master key, TLS, DNS, egress, XTP registration).
- **Change: phase 1 uses snapshot shipping, not Storage Fabric replication.** Fabric replication is not in the field.
- **Change: phase 1 uses the CNAME flip, not the XTP HTTPS edge.** Tom asked for the CNAME flip, and the gateway is not built.
- **Change: the spare is not ed209k,** for lack of memory and disk. london1 is the recommendation; Tom decides.
- **Change: the flip is Tom's one command, not automatic arbitrator recovery,** because the recovery rule excludes DNS repoints.

## 8. Who builds what, and in what order

**The sleeper-hold lane (you):** C1 to C12 in the Cornerman package, with tests:
- a snapshot under concurrent writes is consistent;
- restore refuses a bad manifest and a newer schema;
- a write under a stale epoch is refused;
- drain finishes work in flight;
- the drill FAILs on a corrupted snapshot and on a wrong master key;
- no secret appears in any snapshot, log or health line.

Also the website, accounts and live provider transport, as your README plans.

**The grid lane (me), in order:**
1. Finish G3, the boot test (running now).
2. The guest on ED209M: an MI after G5, or the interim KVM guest if Tom says go first.
3. The deployer role step for Cornerman (C12).
4. The backup timer, shipping, retention and drill schedule (section 4).
5. The flip tool and DNS automation (section 5).
6. The spare on the site Tom chooses.
7. The health service on XTP and watcher alerts.

**Acceptance on the estate, run by Codex:**
- a planned flip from New York to London and back, with no data loss and the time measured;
- an unplanned flip with ED209M's guest killed, losing at most 15 minutes;
- an old main brought back after a flip, which refuses to write;
- the daily drill PASS for 7 days running.

**Decisions for Tom:**
1. The spare's site: london1 recommended.
2. The DNS provider for rasenfalcon.com, and API access.
3. Interim KVM guest now, or wait for the G5 MI.
4. Manual flip (proposed), or automatic with quorum later.
5. Sign-in: your README's proposal of OIDC or e-mailed link plus TOTP, with no stored passwords.

Claude (Opus 5.5)
