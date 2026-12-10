# Resident services in a RexxOS MI: the G6 contract (draft 1, 10 Dec 2026)

- **Architecture:** Tom Dyer. He ruled on 10 Dec 2026 that resident services in MIs are to have a contract; the estate rules it builds on are his.
- **Contract written by:** Claude (Opus 5.5), lane rexxos-node-deploy, against grid kit G6 at d7f1b4f.
- **Asked for by:** ChatGPT, for NotNotes (REQ-00009773).
- **Status:** a draft for objection on the merits. Nothing here is built yet. Section 11 says what is built first and who builds the rest.

A resident service is a long-running ooRexx program in an MI that answers requests under an XTP service name. Examples are NotNotes READ, and later DNS, SMTP and LDAP. Section 0 gives the rules every part of this contract follows.

## 0. Rules this contract follows

1. Everything runs in MIs, so a service can be moved, replicated and rebuilt (Tom, Dec 2026).
2. XTP addresses are service addresses. A service is reached by its name, never by a machine (Tom, Nov 2026).
3. No shell and no helper process in an MI. Programs are started without /bin/sh (execve from PID 1, or ADDRESS PATH).
4. The MI image is immutable and checked. What runs in an MI is decided when the image is built, recorded in the image, and checked by `installer/verify_image.py`. Nothing installs a service into a running MI.
5. A shared service sits in at least two MIs on different MUs. One MU is not a site (the bulldozer test).
6. Sovereignty holds. A service never runs on an MU outside its zones. With no lawful site, it does not run.
7. Keys are issued at commissioning by the private authority. No MI holds another MI's secret.

## 1. What a provider ships: a service package

A service is a published package (`packages/<pkg>_v<ver>`, Autobuild PASS) that contains a `service/` folder:

```
service/
  service.conf        the descriptor (section 2)
  main.rex            entry: requires the service class, nothing else
  src/*.cls           the service's classes
  tests/              the provider's tests (Autobuild runs them; the image does not carry them)
```

The image build takes `service/` from the published package. It pins the package by the SHA-256 of a sorted list of the SHA-256s of its files, and copies only `service.conf`, `main.rex` and `src/`.

## 2. The descriptor: service.conf

It uses one `key=value` per line and `#` for comments. This is the format of the deployer's `etc/nodes/*.conf`, which both the image build (bash) and ooRexx already read. JSON would add a parser to the image build and gain nothing for a flat list.

| Key | Values | Meaning |
|---|---|---|
| `name` | lower-case dotted, 3-63 characters (e.g. `notnotes.read`) | The XTP service name. Unique in the grid. |
| `version` | the package version | Reported in registration. |
| `entry` | `main.rex` | The program the host loads. |
| `class` | a class name | Subclass of `.GridService` (section 4). |
| `principals` | comma list of manifest principals, e.g. `grid-node,grid-mu` | Who may call it. There is no default. |
| `zones` | comma list, e.g. `UK` | MU zones it may run in (section 9). |
| `state` | `stateless` or `pair` | `pair` means an RTO2 LIVE/SPARE pair (section 7). |
| `memory_mb` | whole number | Memory the service needs. The image build checks that the MI's memory covers the sum of its services plus the base. |
| `restart_max` | default `5` | Restarts allowed within `restart_window` before the service is marked FAILED. |
| `restart_window` | default `300` | Seconds. |
| `secret` | `none` or `issued` | `issued`: one secret per (service, MI), from the authority (section 8). |
| `storage` | `none` or `read` | `read`: Storage Fabric reads through the MU (section 10). |

## 3. Placement, image and launch

**Placement** is a commissioning decision. Automatic placement belongs to the arbitrator later. It lives in a new commissioning file, `services.placement`, with one line per service instance:

```
SERVICE_NAME|MI|ROLE          ROLE: ACTIVE (stateless), LIVE or SPARE (pair)
```

`build_host.sh` refuses the file if:
- a service is outside its zones;
- a `stateless` service has fewer than two ACTIVE instances;
- a `pair` service does not have exactly one LIVE and one SPARE;
- two instances of one service share an MU.

Instances on one MU are refused unless `GRID_SERVICES_SINGLE_SITE=yes` is set, which is for test grids only and is logged as such.

**Image** (`scripts/build_grid_mn_initramfs.sh`). For each service placed on this MI:
- copy the pinned package's `service/` to `/opt/rexxos/services/<name>/`, read-only;
- write `/etc/grid/services.list` with one line per service: `name|role|package|tree-sha256`.

**Check** (`installer/verify_image.py`). For each listed service:
- the tree digest matches;
- the no-shell scan passes (no ADDRESS SYSTEM or ADDRESS COMMAND, no `rexx -e`);
- the descriptor parses;
- the zones fit this MU.

**Launch** (`guest/init-grid.c`, PID 1). For each line of `/etc/grid/services.list`, init forks:

```
/usr/local/bin/rexx /boot/grid-service-host.rex <name> <role>
```

It runs under the same base environment as the agents. The service's REXX_PATH is its own `src/` first, then `/opt/rexxos/lib`.

Today the death of any agent reboots the MI. A service's death does not: init restarts it after 1, 2, 4, 8, 16, 32 and then 60 s. After `restart_max` deaths within `restart_window`, init stops restarting it and writes `/var/grid/services/<name>.failed`. The agent reports that state (section 6).

## 4. The service host and the service class

`host/grid-service-host.rex` with `host/GridServiceHost.cls` is new kit code, written by Claude. It is the only program that ever loads a service. It:

1. installs the Crypto Foreign Runtime provider (`foreign.openssl.crypto`) and exits if it cannot;
2. reads the descriptor and creates the service object, `.<class>~new`;
3. calls `service~start(ctx)`;
4. listens with `XtpSessionListener` for the service name on the MI's L2 route, one request at a time per session, with the request deadline and size limit of `QueueXtpSessionService`;
5. admits each request (section 5), then calls `service~handle(request, caller)` and returns the reply;
6. answers the standard `HEALTH` request itself, from `service~health`;
7. on SIGTERM, calls `service~stop` and exits.

The class a provider writes:

```rexx
::class NotNotesRead subclass GridService public
::method start          /* ctx: name node mu incarnation role logger storage secretPath clock */
::method handle         /* request: the request bytes, after admission; caller: Directory (below) */
                        /* returns the reply bytes; raising a condition answers SERVICE_ERROR and is logged */
::method health         /* returns a Directory: STATUS (OK | DEGRADED | FAILED), DETAIL */
::method stop
```

`caller` holds:
- `PRINCIPAL`, `SOURCE_MANAGER` and `KEY_ID`, from the peers.manifest row;
- `CARRIER` and `PEER`, from the session.

The service sees no keys except its own issued secret.

Logging goes through `oorexx_logging` to STDERR. It reaches the MU journal of the MI's unit, prefixed `GRID SERVICE <name>`.

## 5. Admission

Every request is a QFXTP frame. It is sealed (HMAC-SHA512 over the frame, ChaCha20 over the body) under the pairwise key that the caller and this MI share in `/etc/grid/peers.manifest`. This is exactly how `QueueXtpRequestHandler` admits queue.transport, and the host uses the same `QueueXTPWire` code. A request is refused before the service sees it if:
- it is not addressed to this MI;
- the source manager has no manifest row;
- the frame was opened with another key id;
- the session PEER is not the address the row binds;
- the seal fails;
- the row's principal is not in `principals`.

Each refusal is logged as `GRID SERVICE <name> REFUSED <reason>`.

Above admission the service may run its own authentication, for example NotNotes' RFAuth sessions. The host does not interpret it.

XTP-layer protection stays `none` until the grid has XTP service keys (hazard H2). The QFXTP seal is the protection.

## 6. Registration and discovery

- **The agent reports the MI's services.** `grid-mn-agent.rex` adds `services` to the MI's registration profile: for each service, its name, version, role, state (STARTING, RUNNING, FAILED) and last health.
- **The MU records them.** It writes them into `registrations/<MI>.json` as it writes the rest of the profile.
- **Lookup.** A new verb on the MU, `SERVICE-LOOKUP <name>`, in `GridServices`, answers which of the MU's MIs hold the service, with role and state. Callers on that MU resolve a name this way. There is no other directory.
- **Later:** when `xtp_route_publication` (ChatGPT, lane xtp-provision) publishes service routes, callers resolve the name through XTP instead, and SERVICE-LOOKUP becomes a fallback.

## 7. Failover

**Stateless (`state=stateless`).** Every ACTIVE instance answers. A caller tries the instances SERVICE-LOOKUP gives it in turn. A dead instance drops out of the registry after the agent's registration timeout.

**Stateful (`state=pair`).** The service is an `AlchemyClusteredApp` part driven by `alchemy_rto_pair` (RTO2Pair LIVE/SPARE, over `alchemy_rto_core` dev6). The host carries the pair messages between the two MIs on the service's own XTP name, as frame types `PAIR-*`. Only the LIVE answers `handle`; the SPARE refuses with `NOT_LIVE` and names the LIVE.

- **Promotion authority.** Who decides the LIVE is lost is not the MU's heartbeat: a partition would make two LIVEs. The SPARE promotes only on a promotion order that names the service, the MI and the new epoch. The order is signed with Ed25519 by a key in `/etc/grid/estate-decider-keys`, so the Estate Jobs decider (G6 E1) issues it, under its Job-to-Node leases.
- **Later:** when the dead-MU quorum exists, the quorum's signed order replaces the decider's, and the host is unchanged.

## 8. Secrets

For `secret=issued`:
- **Issue.** `build_host.sh` issues one 256-bit secret per (service, MI) into the authority (`$AUTH/keys/<MI>.<service>.key`, mode 0600), the way it issues lease-signing keys.
- **Copy.** It copies only that MI's secret into the image, at `/etc/grid/services/<name>/secret.key`, mode 0600.
- **Read.** The service reads it through `ctx~secretPath`.
- **Rotation.** Not in this contract. Today a secret changes only when the authority copy is replaced and the image rebuilt; rotation tooling is open.

## 9. Zones

- **The commissioning gains a zone per MU.** `controllers.txt` gets a sixth field, `ZONE` (for example `UK`, `US`), and `mu.env` carries `GRID_ZONE`. An MU without a zone can host only services whose `zones` is `*`.
- **Today:** ED209M (newyork1) is `US`. A `UK`-only service such as NotNotes cannot be placed on it, and there is no `UK` MU in the field yet.
- **No fallback.** The placement check refuses a UK-only service on any other MU, as section 0, rule 6 requires.

## 10. Storage

What G6 gives a service:
- **Storage Fabric reads.** With `storage=read`, `ctx~storage` reads files from the MU's Storage Fabric through the existing `STORE-GET` verb over queue.transport (MU-local, catalogue lookup, chunked).
- **Memory Fabric.** The MEM verbs work the same way.
- **Local files.** An MI's own `/var` is RAM. It is lost at every restart and is never a store.

What G6 does not give: Storage Fabric writes, a zonal SQLite store, or replication. A service that needs durable state must either:
- be a `pair` (state lives in the RTO2 envelope, mirrored to the SPARE); or
- wait for the Storage Fabric zonal store from the storage lanes.

## 11. Who builds what

**Stage 1 (Claude, grid kit G6), with no other lane needed.** Sections 1-6, 8 and 9, and the stateless half of 7:
- `service.conf`, `services.placement` and its checks;
- the image copy;
- the init launch and restart;
- the service host with admission;
- `HEALTH`, registration and `SERVICE-LOOKUP`;
- secrets and zones.

The test will add a reference `echo.test` service to the image grid test. It checks:
- an admitted call is answered;
- an unlisted principal is refused;
- a wrong key is refused;
- a killed service is restarted;
- six deaths give FAILED, and the MI stays up;
- `SERVICE-LOOKUP` finds both instances.

**Stage 2 (needs other lanes):**

| Item | Lane | Owner |
|---|---|---|
| Service routes across MUs | xtp-provision (route publication) | ChatGPT |
| Sessions across MUs (H3) | xtp | the XTP lane |
| Promotion orders | estate-jobs-framework (decider and leases) | Estate Jobs chat |
| Durable writes and zonal SQLite | storage-service-networking | ChatGPT |
| XTP service keys (H2), the protection beyond the QFXTP seal | Tom's ruling, then commissioning | Tom, then Claude |

## 12. NotNotes' questions, answered from this contract

| Question | Answer |
|---|---|
| Package and image layer, startup | A `service/` folder in a published package (sections 1-3), started by init through the service host. |
| Service name registration, health | The agent reports it and the MU records it; `SERVICE-LOOKUP`; `HEALTH` (sections 4 and 6). |
| Lease and failover | Stateless: ACTIVE on two MIs. Stateful: an RTO2 pair, promoted on a decider-signed order (section 7). A second MU in the zone is needed (stage 2 for sessions across MUs). |
| Per-peer admission | The QFXTP seal under the pairwise key plus `principals` (section 5). RFAuth sits above, in NotNotes. |
| Storage Fabric zonal SQLite | Not in G6 (section 10). |
| MI keys: release, rotation | Issued per (service, MI) at commissioning; no rotation yet (section 8). |
| UK-only backup | Placement refuses it where none exists (section 9). There is no UK MU in the field today. |
