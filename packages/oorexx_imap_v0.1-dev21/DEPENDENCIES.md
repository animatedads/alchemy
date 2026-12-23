# Dependencies

Core/session code has no required third-party ooRexx package dependency.

Optional integrations:

* API Client v0.4.x + Foreign Runtime v0.22.x: current OpenSSL-backed TCP/TLS compatibility seam used by `ImapApiTlsTransport.cls`.
* Storage Fabric v0.1-dev11 or compatible API: optional direct response-literal sink for large bodies/attachments.
* Secret Broker v0.2 or compatible API: intended production credential acquisition seam; not yet wired into the dev2 probe.

The TLS adapter is intentionally replaceable by a future general network-stream module.


- **ooRexx Logging v0.7 / module level 7 (optional)** — structured IMAP
  diagnostics via `ImapLoggingAdapter.cls`.  The IMAP core remains usable
  without the logging package.


The dev5 semantic profile layer has no new runtime dependency and performs no vendor
auto-detection.


## Dev7 optional search/index integration

* **NoSQLServer v0.79** — preferred backing store for the derived IMAP metadata and
  inverted-term index.  `ImapNoSQLIndex.cls` loads only when that integration is used;
  the wire/session core has no database dependency.
* The supplied NoSQLServer v0.79 build itself adopts Alchemy Objects v0.8 and therefore
  needs the Alchemy Objects/Crypto class path required by that package.  Those are
  NoSQLServer runtime dependencies, not duplicated or vendored by IMAP.
* **Storage Fabric dev15** — qualification target for the richer message/EAs/ranged
  byte-source projection.  The older direct literal sink remains compatible with the
  earlier Storage Fabric seam.

No NoSQLServer entry is invented in `OOREXX_PACKAGE.json` until NoSQLServer publishes a
Preferred-Packager package identity/lineage contract. The integration remains explicit
and externally supplied rather than encoding a guessed dependency identity.

## Dev8 transfer layer

`ImapTransfer.cls` has no new package dependency. Same-server MOVE/COPY/delete logic is
pure IMAP. Cross-provider streaming is intentionally left to the existing Storage
Fabric integration rather than adding another transport/storage dependency.

## Dev10 reviewed integration baselines

The 27 September portfolio checkpoint pins exact contemporary candidates for
cross-project review. They are review inputs, not automatic upgrades merely
because their filenames are newer:

* LDAP Identity dev11 — optional IMAP server authentication/identity attribution;
* Storage Fabric dev23 — current preferred storage-side integration target;
* SMTP Secure Stack dev5 — owns inbound signed/unsigned classification and local
  delivery semantics; IMAP does not duplicate that authority;
* Access Permissions v0.3 — intended future mailbox-authorization adapter seam;
  dev10 does not yet ship that adapter;
* Logging v0.8-dev1 exists in the portfolio, while IMAP's existing adapter remains
  qualified against the earlier v0.7 contract until a deliberate compatibility
  qualification is run.

`ImapLdapAdapter.cls` is optional and dependency-neutral at load time; it consumes
an injected Bind-capable object. The package manifest records LDAP Identity as an
optional dependency rather than making the IMAP client core depend on LDAP.

## Storage Fabric compatibility note — dev10

The dev10 core projection is qualified with Storage Fabric dev23. It no longer requires the removed legacy `StorageSemantic.cls`. The old semantic-provider adapter is isolated in `ImapStorageFabricLegacySemantic.cls`; loading that optional file requires an installation that still supplies `StorageSemantic.cls`.
\n\n## Dev11 current Library integration notes — 7 October 2026\n\nThe current Library contains LDAP/Identity v0.1-dev14, SMTP Secure Stack v0.1-dev7, Socket Provider v0.1-dev14, and a newer-by-date Storage Fabric v0.1-dev21 branch. Dev11 keeps LDAP and Storage as optional integrations, adds an optional Socket Provider server binding, and does not copy SMTP/LDAP/Storage semantics into IMAP. LDAP remains identity attribution only; mailbox authorization remains IMAP/mailbox-authority owned.\n\nStorage Fabric v0.1-dev21's current adapter/projection surface was requalified with dev11 and both existing IMAP Storage tests pass. Because an earlier dev10 qualification used Storage Fabric dev23, the lower dev21 module number is treated as a separately published newer-by-date baseline rather than silently asserted as a monotonic supersession of dev23.\n

## Dev12 Instrumentation Mesh integration

* **Instrumentation Mesh v0.1-dev3 / `instrumentation.mesh/0.1` (optional)** —
  `ImapInstrumentationAdapter.cls` translates server endpoint facts into the
  common estate telemetry contract. The IMAP core/server files do not require
  Instrumentation Mesh, and IMAP creates no private telemetry history, transport
  or management protocol.

## Dev13 observation/readiness integrations

* **Socket Provider v0.1-dev14 (optional)** — server listener/connection authority
  and the readiness primitive consumed by `ImapSocketStreamTransport` for IDLE.
* **Instrumentation Mesh v0.1-dev3 (optional)** — semantic IMAP server/session and
  IDLE telemetry.
* **Socket Isolation Telemetry v0.1-dev1 / `socket.telemetry/0.1` (optional)** —
  decorator around Socket Provider for generic socket-boundary observations.  Its
  current package uses `PACKAGE.json`, not the Preferred-Packager
  `oorexx.package/0.1` identity contract, so dev13 does not invent an
  `optionalRequires` identity for it.

None of these observation components grants IMAP mailbox/session mutation authority.


## Dev15 Rasen Falcon authentication integration

The complete dependency path is pinned in integration.json: RF auth roles
dev2, Secured Dispatch dev3, Access Roles dev2, Access Permissions v0.2,
Alchemy Objects v0.8, Crypto v0.8.5, Foreign Runtime v0.22.6, Runtime Reference
v0.4, Institutional Policy v0.8, Security Effect v0.14, Wire UI Server v0.17,
LDAP Identity dev9 (the exact RF auth package contract), Secret Broker v0.2.
The IMAP core is still usable independently; production RF IMAP must use
ImapRFAuthority.cls and the documented host assembly. Autobuilder qualifies
the additional estate dependency path. NoSQL adapter tested with v0.92-dev1.

## Dev16 required RF worker profile

Secured Dispatch **dev5** supersedes dev4 and Access Roles **dev3** supersedes dev2; `ApplicationAuthorization.cls` is the
normative application API. The exact accepted Memory Fabric XTP candidate7 vendor/storage-zoning StorageZoning.cls is an additional pinned dependency (SHA-256 9a8aeae2be69ad8ec617edecc2b023dc838ce71ff296692f8d735d2a129e1e16). All other RF pins are unchanged. The dedicated worker
requires Crypto 0.8.5 / Foreign Runtime 0.22.6 / Runtime Reference 0.4 and both
provider bridge definitions and their corresponding native libraries. The
worker must pass known-answer tests before authority construction. The
standalone IMAP protocol core remains dependency-independent. The package
integrates the already-published crypto variants; it does not claim acceleration
for algorithms outside the IMAP path (e.g. legacy MD5 or unfinished Ed448 signing).

## Dev17 current server dependency overlay (supersedes dev16 server pins)

- Secured Dispatch dev6, Memory Fabric XTP candidate8 exact vendor/storage-zoning
  (SHA256 2f16a6ce055505b1b55e59746a2119cdd54d5b2c54ea78b97b3b516ca7f94b87).
- SMTP Secure Stack dev7.7: SecureSocketOpenSslServer.cls, native TLS bridge
  manifests, SmtpDurableDelivery.cls and StorageFabricSmtpStore.
- Socket Provider RxSockTcpBinding, ooRexx socket.cls. Crypto 0.8.5 and
  Foreign Runtime 0.22.6 pins remain mandatory for the RF server worker.
- Python 3 and OpenSSL CLI are test-only for loopback client and ephemeral
  certificate generation. The server uses native Foreign Runtime with OpenSSL,
  not Python, shell crypto, or an interpreter reference implementation.
- Exact required server suite paths are in integration.json. Core alone still
  has no external dependency; the expanded IMAPS and RF suites do.

## Dev18 current server overlay
- Memory Fabric XTP candidate11 exact shared vendor/storage-zoning
  StorageZoning.cls, SHA256 c38e0f0d8c708074ae52328f1dc3f41746e6ecc7d53f56a8de93f0e394481ff7,
  replaces candidate8; Secured Dispatch dev6 qualification passes.
- Mandatory native Foreign Runtime/Crypto 0.22.6 / 0.8.5 unchanged.
- Writable projection uses Linux libc open/flock/fsync/close/rename through
  package bridge/posix_imap_metadata.bridge.json. No shell or separate
  cryptography implementation in the server. Host provides exact bridge path.


## Dev19 accepted native crypto pin

The RF server worker now resolves Crypto 0.8.7 through Foreign Runtime 0.22.6 and Runtime Reference 0.4. The package integration keeps both native bridge libraries on `LD_LIBRARY_PATH` and the crypto/runtime classes on `REXX_PATH`. Native startup proofs and provider evidence remain required; failure or fallback denies the RF worker. This update is a dependency qualification, not a claim that every protocol hash/signature is accelerated.
