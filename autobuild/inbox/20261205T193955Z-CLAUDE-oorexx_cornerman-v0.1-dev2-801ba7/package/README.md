# Cornerman (oorexx_cornerman v0.1-dev2): the Sleeper Hold MCP product

Architecture: Tom Dyer. Code: Claude (Opus 5.5). Contracts C1-C12: the grid lane's brief (`cornerman_infrastructure_brief_v0.1`, Claude (Opus 5.5), grid chat). This README: Claude (Opus 5.5).

Cornerman is an assistant for AI assistants. A chat LLM connected through MCP can record facts and references, argue its reasoning out with Sleeper Hold, and keep its threads in knowledge slots. When the hold finds it stuck, it can take a second opinion from another provider's model, billed to the user's own key (BYOK) and confirmed by the user. Tom Dyer's name comes from boxing: the cornerman works between rounds, says what is going wrong and sends the fighter back out, and never throws a punch himself.

It is a product separate from the Rasen Falcon agent mailbox. It will run as cornerman.rasenfalcon.com, a CNAME to newyork1.rasenfalcon.com (ED209M), with a spare elsewhere on the estate. It extends `oorexx_slam_sleeperhold_v0.3`.

## What dev2 holds

| Part | State |
|---|---|
| Hold, knowledge slots, MCP broker | Sleeper Hold v0.3 |
| Key vault, second opinion, provider table | dev1, unchanged except `ShKeyVault~verifyAll` for the drill |
| Sign-in by e-mailed one-time link (`CornermanSignin.cls`) | new, tested with a recorded mailer |
| The service and grid contracts C1-C7, C9-C12 (`CornermanService.cls`, `cornerman.rex`) | new, tested |
| C8, OAuth for MCP clients | next |
| Live provider transport, website, the SMTP mailer | next |

`sh tests/run_tests.sh` checks 67 expectations, all sealed before their code was written:
- 34 for the second opinion and vault (REQ-00008207);
- 14 for sign-in, S01 to S14, and 19 for the grid contracts, G01 to G19 (REQ-00008221).

All 67 pass.

## Sign-in (Tom Dyer, 5 Dec 2026: e-mailed one-time link, no stored passwords)

- **Request.** The answer is the same for every valid address, so nobody can probe for accounts. A malformed address is refused (INVALID_ADDRESS), and a sixth request in an hour for one address is refused (RATE_LIMITED). Neither sends mail.
- **Token.** 256 random bits from `/dev/urandom`, base64url, 43 characters, carried in one link: `https://cornerman.rasenfalcon.com/signin/confirm?t=TOKEN`. Only its SHA-256 is stored.
- **GET versus POST.** A GET on the link answers a page with a button and spends nothing. Mail scanners (Outlook Safe Links, Gmail) fetch links on arrival, and a single-use link spent on GET would be dead before the user clicked it. The POST from that page signs in.
- **Limits.** A link works once (USED) and for 15 minutes (EXPIRED).
- **Accounts.** A new address gets an account and a random tenant id. Addresses are compared case-insensitively.
- **Session.** A 256-bit id in a cookie: `HttpOnly; Secure; SameSite=Lax`, 14 days. Only the id's SHA-256 is stored, and sign-out revokes it.
- **Logs.** Events and codes only: never a token, session id or address.

Mail goes through a seam, `send(to, subject, text)`. The recorded mailer serves the tests. The SMTP mailer will wrap `oorexx_smtp_secure_stack` once it runs.

**Needed before sign-in mail can be delivered** (sent to the grid lane, REQ-00008223):
1. DKIM signing. The SMTP stack has none, and Gmail and Outlook reject or junk unauthenticated mail from a new IP.
2. SPF, DKIM and DMARC records for rasenfalcon.com.
3. A Cornerman mail principal with EMAIL_SEND and an S/MIME signing certificate, which the stack's relay rule requires.
4. Outbound port 25 open on the sending node.
5. Reverse DNS matching the HELO name.

Items 1 and 3 involve keys, so they are Tom's to provision.

## The service and the grid contracts

`ShCornerman` is configured from a file of key=value lines with no secrets: root, secrets, logs, rolefile, node, holdpkg, servicepkg, bridge.

| Contract | What the code does | Tests |
|---|---|---|
| C1 one state root | `SCHEMA`, `accounts.sqlite`, `vault.sqlite` and `tenants/<tenant>/` (slot store, quotes, session folders) are all under the root. Tenant progress logs go to the log directory, never into the root (`ShCornermanBroker`). | G01 |
| C2 secrets outside | `<secrets>/vault.key` and `<secrets>/session.key`. Tom provisions them on the estate; `provisionSecrets` is for tests and first install. | G02 |
| C3 snapshot | `snapshot(dest)` holds a write lock (writes are refused with BUSY_SNAPSHOT), copies each SQLite file with `VACUUM INTO` and each text file as is, writes a MANIFEST (schema, software, epoch, UTC, SHA-256 per file), verifies it, then writes one tar.gz. | G02 to G05 |
| C4 restore | `restore(snapshot, [into])` verifies the manifest before touching anything (BAD_MANIFEST) and refuses a newer schema (SCHEMA_NEWER). It restores beside the root, then swaps it whole, keeping the previous root beside it. | G06 to G08 |
| C5 role and fence | The role file reads `role=MAIN epoch=N main=NODE`. Only MAIN at its starting epoch, on the named node, writes. A newer epoch or another main gets FENCED, and the node drops to SPARE. A SPARE refuses MCP calls with STANDBY. | G09, G10 |
| C6 health | One line: `role= epoch= version= schema= lastSnapshotUtc= lastSnapshotOk= tenantCount= writable=`, with no secrets. Also available as `cornerman.rex health`. | G11 |
| C7 drain | `drain()`: new work is refused (DRAINING) and the stores are closed. | G12 |
| C9 logging | Through oorexx_logging to `<logs>/cornerman.log`: operation, tenant, code and milliseconds. Never a key, token, session id, packet or provider reply. | G13 |
| C10 schema | A root with a newer schema refuses to start (SCHEMA_NEWER). `migrate()` refuses without a verified snapshot of the current schema (NO_SNAPSHOT). | G14, G15 |
| C11 drill | `drill(snapshot)` restores to scratch, runs PRAGMA integrity_check on every database, verifies every vault MAC without decrypting, and replays one session read-only. It answers PASS or FAIL. | G16 to G18 |
| C12 version | `cornerman.rex version` prints `cornerman 0.1-dev2`. | G19 |

```
rexx cornerman.rex version
rexx cornerman.rex health --config /etc/cornerman/cornerman.conf
rexx cornerman.rex snapshot /var/backups/cornerman/now.tar.gz --config /etc/cornerman/cornerman.conf
rexx cornerman.rex restore /var/backups/cornerman/now.tar.gz --config /etc/cornerman/cornerman.conf
rexx cornerman.rex drill /var/backups/cornerman/now.tar.gz --config /etc/cornerman/cornerman.conf
```

**Found by the drill test (G17) and fixed before publishing.** The databases run in WAL mode. The first snapshot copied the live `-wal` and `-shm` files raw, beside the `VACUUM INTO` copies. When the test damaged a database header, SQLite rebuilt the damaged page from the stale WAL frame, so the drill passed a broken snapshot. In real use, a stale WAL beside a fresh copy can also replay a state that never existed. Snapshots now leave out `-wal`, `-shm` and `-journal` files, because `VACUUM INTO` already holds every committed change.

## Availability (from the grid lane's brief; this replaces dev1's design)

- **Main:** a guest on ED209M: a RexxOS MI after grid milestone G5, or a plain KVM guest before that if Tom says go. TLS terminates inside the guest.
- **Spare:** a guest on another site. london1 is recommended; Tom decides.
- **Backup:** every 15 minutes, `cornerman snapshot` on MAIN, shipped to the spare over XTP (`cornerman.snap`), with retention and a third copy on another provider. The spare runs a daily `cornerman drill`. Targets: RPO 15 minutes, RTO under 10.
- **Flip:** Tom's one command (`cornerman_flip.rex`, built by the grid lane).
  1. Check the target's health.
  2. Drain the old main and ship a final snapshot.
  3. Raise the epoch, so C5 fences the old main.
  4. Repoint the CNAME.
  5. Check from outside.
- **Later:** Storage Fabric replaces snapshot shipping, and an XTP HTTPS edge replaces the CNAME flip.

## Second opinion and vault (dev1, unchanged)

See the `cornerman.opinion` and `cornerman.vault` sphere articles. In brief:
- The hold's verdict gates the call (ESCALATE or BUDGET).
- The hold builds the packet; it contains no transcript.
- The user confirms on the user channel, never through an MCP tool.
- A quote must be sent within 15 minutes, and only while the session still gives the same packet.
- The reply is testimony (P1).
- The billing record holds tokens, cost, both SHA-256 hashes, and who confirmed and when.
- Keys are stored ChaCha20 plus HMAC-SHA-512, encrypt-then-MAC, with caps per key.

## Files

- `CornermanService.cls`: `ShCornerman` (the contracts) and `ShCornermanBroker`.
- `CornermanSignin.cls`: `ShSignin` and `ShRecordedMailer`.
- `cornerman.rex`: the command.
- `SleeperHoldOpinion.cls`, `SleeperHoldVault.cls`, `providers.src`: from dev1.
- `tests/`: `run_tests.sh`, `unit_opinion.rex`, `unit_signin.rex`, `unit_grid.rex`, sealed expectations in `tests/opinion` and `tests/signin`.

Tools used: all package code is ooRexx 5.3; snapshots use `tar`. Edits were made with ooRexx scripts, perl and sed; none of them ships.
