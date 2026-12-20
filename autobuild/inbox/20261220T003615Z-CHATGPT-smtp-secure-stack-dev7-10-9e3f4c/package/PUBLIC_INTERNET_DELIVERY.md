# SMTP Secure Stack 0.1-dev7.7 — public Internet egress candidate

Architecture: Tom Dyer. Implementation: CHATGPT. Date: 2026-12-07.
This corrects the failed dev7.6 Autobuild submission and increments the current accepted Git dev7.4 source line; it is not a renaming of historical dev11/development archives.

## Authority and trust boundaries

```
Wire/MCP trusted gateway -> RFAuthentication (LDAP / Secret Broker)
  -> ApplicationAuthorization / SessionDispatcher (Access Control, Access Roles, Security Effect,
     PermissionAuthority and actual protected METHOD checkpoint)
  -> SmtpSecuredMailSurface.SUBMITDRAFT(draft-id, exact-revision)
  -> server-owned draft provider verifies principal ownership and revision
  -> verified S/MIME signature bound to attributed directory principal
  -> live MAIL_SEND role, approved From + envelope sender, EMAIL_SEND decision
  -> egress policy -> immutable Storage Fabric spool
  -> owning worker repeats signature, binding, current role, EMAIL_SEND and policy
  -> MX DNS plan -> DKIM on a disposable wire copy -> SMTP TLS -> final receipt
```

`SmtpSecuredServiceFactory` composes the trusted role, signature, durable
delivery and mandatory egress policy providers. Egress policy defer or
unknown verdicts do not release mail.
`SmtpSecuredSurfaceFactory` provides the sealed per-principal registry
with only SUBMITDRAFT exposed. Trusted administration supplies a sealed
`AuthorizationConfiguration` (Secured Dispatch dev4); use
`SmtpApplicationAuthorization~start` to compose that configuration with the
real authenticator, surface, signed Access Control authority, per-principal
Security Effect resolver, PermissionAuthority and actual gateway packages.
The host obtains the sealed ingress using `service~session(verifiedCredential,
frontDoor)`. Gateway code uses only `query`, `available` and `invoke` with the
configured semantic SEND action and scalar draftId/revision fields. An
advisory query is not an authorization ticket; invocation evaluates the
current binding and actual METHOD checkpoint independently. No principal,
role, message object, grant, method name, or domain is taken from the client.
No browser/client code can access the raw SMTP service, dispatcher, signer,
storage or credentials. See INTEGRATION.md for configuration.
For direct SMTP submission port 587, implement a separate adapter into this
same protected method boundary; do NOT expose the legacy raw relay service.
MAS/MAIL is a trusted host binding, not an independently authorized front door;
its deployment must similarly enter the secured dispatch boundary.

Identity binding is explicit: the LDAP principal ID need not be an email.
The trusted identity provider implements certificateIdentityFor(principal)
and allowsSender(principal, headerFrom, reversePath). These must be resolved
from current owner-authorized estate identity/alias policy, not message metadata
or a guessed address. SmtpAttributedSignatureVerifier verifies the actual
certificate email, retains it as evidence, and maps a successful signature to
the attributed principal. SmtpRoleReleaseAuthority checks current active
IdentityDirectory principal and MAIL_SEND group through RFDirectoryRoles,
current authorized From and envelope address, and delegates EMAIL_SEND
to the existing AccessPermissionsSmtpAuthorityV1. Map the method role and
current directory MAIL_SEND group to the same authoritative provisioning.
An authenticated Bind, DKIM, a method grant, a stored queue record, or a
signed message alone does NOT grant send authority.

The public inbound MX listener is explicitly receive-only: no AUTH advertisement
or authenticated relay on port 25; incomplete DATA is not committed.
Verified user-signature mail -> INBOX; unsigned/invalid -> INBOX-UNSIGNED.
DKIM is never substituted for the user's verified signature.
Private estate CA (identity/S/MIME/internal service channels) remains distinct
from the public CA bundle used only for outbound external MX TLS.

## Native cryptographic profile

At host startup use `SmtpCryptoProfile~install` before constructing the
Security Manager/session dispatcher and mail release service. It installs
the estate Crypto Foreign Runtime provider and proves native SHA-256 and
SipHash-128 with known-answer tests and provider evidence; the secured
service factory independently requires acceleration.
`OpenSslSmimeMessageSignatureVerifier` holds an in-process Foreign Runtime
libcrypto bridge and explicit private/estate X509 trust store, verifies
detached and opaque CMS, extracts the verified signer certificate identity
and SHA256 fingerprint, and rejects ambiguous multi-signer attribution.
The host closes/recreates the trust store when the configured CA changes.
No SMTP message is written to a temp file or handed to a child process
for verification. The SMTP service does not sign on the user's behalf or
take custody of their private key.
For outbound DKIM the default `SmtpInternetRelay` profile is the estate
`SmtpCryptoDkimProvider`: admitted Crypto SHA256 and native EVP RSA.
An explicitly injected `SmtpDkimCrypto~new(bridgePath)` is the direct
libcrypto/EVP native variant.
The default requires the admitted estate Crypto provider for SHA256; it
never falls back to interpreted hashing. Standard RSA PKCS#1 v1.5/SHA256
signing uses EVP in both profiles (not Crypto's raw RSA integer operation).
See the native/command reference benchmark and exact signature parity in
VALIDATION_DEV7_6.txt.

## Public SMTP transport

- Native ooSockets P21 `Network~lookup(domain,"MX",15)` or the legacy native Foreign Runtime/libresolv provider, priority sorting,
  equal-priority distribution, no implicit MX if query fails, RFC 7505
  null-MX permanent failure and native NXDOMAIN distinction.
- Endpoint adapter uses fresh native `TCPSocket` (P21) or legacy ooSockets `Socket` with bounded connect/read/write,
  native IPv4/IPv6 address selection, existing Foreign Runtime/OpenSSL
  memory-BIO STARTTLS, SNI, hostname verification and TLS >=1.2.
  An explicitly configured source-address bind requires P21; legacy cannot silently ignore it.
  A separate CA bundle is explicit, not an implicit expansion of internal
  certificate trust. Socket Provider remains an injectable connector.
- FQDN EHLO, post-TLS EHLO, canonical SMTP paths, SIZE, SMTPUTF8 and
  BODY=8BITMIME when needed; no silent rewrite of signed MIME, malformed
  line ends, binary NUL, overlong DATA or capability downgrade.
- RSA-SHA256 DKIM (relaxed header / simple body) via Foreign Runtime
  OpenSSL 3 EVP; >=2048-bit RSA key; selector and exact domain From
  binding; From/Date/Message-ID required; header folding. Provision the
  key through trusted Secret Broker/service secret-file mount; never store
  in Git, spool metadata, logs, request or response. The input RFC5322
  message is unchanged; wire copy gets DKIM only after release.
- DNS, pre-transaction connection and TLS errors defer; try alternate MX
  only for recognized safe pre-transaction failures. No plaintext fallback.
- Receiver replies are recipient-specific: confirmed 2xx delivered, 4xx
  deferred, 5xx failed. If the DATA terminator may have reached the remote
  but no definitive final reply was captured, hold UNCERTAIN. No alternate
  MX or automatic retry of that recipient; do not pretend exactly once.
- Journal recipient DISPATCHING before network; an interrupted worker
  recovers it as UNCERTAIN unless outcome is recorded. Local write failure
  after accepted DATA cannot erase possible acceptance. One dispatcher holds a native nonblocking flock on the actual spool
  directory inode, including all recipient/journal transitions. Process death
  releases the lock; no stale lockfile or timeout-based ownership theft.
  This is a local Linux single-storage-owner contract, not a distributed fence.
- New deferred entries have absolute UTC retry times; default schedule:
  30 min, 1 h, 2 h, then every 4 h, 27 attempts (~4 days). Dispatch respects
  due time by default; HELD and UNCERTAIN require operator action. The
  trusted worker can use SmtpInternetRelay.tick to recover missed wakeups.
  Keep scheduled queue messages and lease control in Queue Fabric; there
  is deliberately no replacement scheduler. Journal close is not a proof
  of power-loss fsync. Dev7.8 tests actual Queue Fabric claims and a
  competing process plus SIGKILL recovery; fleet fencing and power-loss
  qualification are still required.
- Native POSIX atomic rename replaces catalogue checkpoint. SysFileMove
  refuses existing destination; dev7.4 could durably spool only the first
  message. Replacement is through Foreign Runtime, without delete gap.

## Required operator configuration and acceptance

Do not publish a listener, send an actual external email, change PTR, MX,
DNS, firewall, DKIM key or routing from a source candidate alone.
1. Supply actual external source IP and EHLO host, with matching PTR and A
   or AAAA. Verify port 25 reachability from the owning SMTP node.
2. Publish SPF authorizing actual egress address(es), DKIM exact selector
   public key (RSA 2048 or stronger), aligned From domain and DMARC policy.
   Run bin/smtp_egress_preflight.rex IP EHLO DOMAIN SELECTOR on P21. This performs
   read-only DNS structure checks, not complete SPF or DMARC verification.
3. Install and prove SmtpCryptoProfile; configure the explicit native CMS verifier. Compose SmtpInternetRelay with the actual durable store, secured
   release service, explicit public CA bundle and Secret Broker-provisioned
   DKIM key path, configured FQDN and selector. Configure a single owning
   Queue Fabric worker per partition: dispatch spool ID only, never trust
   queue principal/message claims; backoff using persisted due times.
4. Verify local signature + certificate-to-principal and sender alias
   bindings; real denied/authorized/revoked user paths, audited method
   checkpoint; actual mailbox provider and exact revision ownership.
5. Qualify with owner-provided test recipients at Gmail, Outlook, Yahoo;
   capture remote SMTP receipt and enhanced status codes, plus received
   Authentication-Results showing SPF, DKIM and DMARC pass. Confirm bounce
   and transient retry with recipient evidence. A remote 250 is SMTP
   acceptance, not inbox placement guarantee. Monitor abuse/reputation,
   complaint handling, and use one-click unsubscribe if bulk marketing.
6. Only then apply the Deployment owner-approved activation with non-root
   unit, backup/rollback, private key mount, fenced network egress, and
   independent operational acceptance evidence.

Current candidate is qualified on Linux x86-64 with ooRexx 5.3.0 Git
3b5febd72dc3d26b90051de411a1d1b30fbbb3cd (P21) and
17d0d8c3a3ea2ce6e4c63fa31a62d837b11d3820 (Autobuild's older ooSockets).
On legacy builds compile `native/build_resolver.sh /trusted/native/lib`
using the host toolchain, and include that trusted directory in the native
loader path. Include the actual interpreter installation's lib directory
regardless of profile. The system resolver uses /etc/resolv.conf; the isolated
fixture port is a trusted test constructor argument only. P21 remains
preferred and required by the DNS preflight utility. Production readiness remains NOT_INSTALLED / NOT_QUALIFIED for
real peers. This source does not claim an installed raw SMTP submission listener,
complete internationalized address parsing, DNSSEC/DANE/MTA-STS policy
discovery, full DSN generation, fleet-wide queue lease or power-loss durability.


## Zonal public egress contract (dev7.8)

A public MX service cannot offer sovereign data residency. Only explicitly
GLOBAL source data is admitted in this profile; a country-restricted or
unclassified draft cannot be sent publicly even if a local role allows it.
Private attested SMTP routes require a separate deployment composition.

The trusted deployment supplies the *same* authority to Secured Dispatch
dev6 and SmtpPublicZoneGate. Its zoneBook is the current authoritative
StorageZoneBook. No SMTP-side country inference or new policy store.
Domain/role/binding country sets describe execution authority, not recipient
permission. The gate requires actual NODE:, PROVIDER: and WORKSPACE:
footprint identities and validates them against current registration.

The owned-draft provider exposes zoneReferenceFor(principal,draftId,revision)
without reading the content; this returns an immutable logical objectId
and native SHA-256 digest over SMTP-DRAFT/1 length-prefixed envelope reverse
path, count and ordered recipient paths, and exact RFC822 octets.
SmtpZoneDraftIdentity~digest provides the shared algorithm. The draft source
classification must remain registered for the lifetime of the spool copy;
a derived, byte-identical spool object carries that logical classification
reference. The spool is not itself a new zoned Storage Fabric provider.
Local metadata admission precedes outbound body reload; digest is rechecked
after load. Revocation holds pending recipients.

DNS and MX evidence are entirely deployment-owned:
- publicDnsEvidence(ref,recipient) returns a current Directory bound to
  RECIPIENT and containing both forward/reverse resolver footprint paths.
- publicMxEvidence(ref,host,port,recipients) returns a current Directory
  bound to HOST, PORT, exact ordered RECIPIENTS and one numeric ADDRESS.
- Both contain VERIFIED=.true, OBJECT_ID, DIGEST, nonempty REVISION,
  FORWARD and REVERSE arrays of registered typed endpoint IDs. Both paths
  include the local physical footprint, ROUTE: and DNS: or RECIPIENT:.
- publicEvidenceCurrent(evidence) revalidates the actual trusted route
  revision and bindings; it must reject stale/mismatched evidence.
  The host must attest the actual resolver, remote address, and path, not
  fabricate a country from DNS or IP. Missing route evidence fails closed.

The native connector dials only the pinned numeric address (inet_pton),
while TLS verifies the original MX hostname. Route evidence is rechecked
before socket connection, MAIL FROM, each RCPT TO, DATA and body.
Trustworthy deployment attestation of actual network routing is still a
prerequisite; SMTP does not observe every Internet transit hop. Live estate
zone adapters, public DNS evidence, deployment and remote inbox validation
are outstanding. Local tests use fixture evidence and loopback only.

The durable spool ledger, not Queue Fabric notification, is authoritative.
If wakeup enqueue fails after spool commit, return SPOOLED_DURABLE_WAKEUP_PENDING;
recover with relay.tick rather than invite a caller to resubmit. The worker
accepts an opaque scalar spool_id only, validates the durable security-domain
queue, claims with its ACL-bound identity, and ACKs or RELEASEs exact tokens.
Separate duplicates cannot retransmit a terminal recipient; the owning
worker recovers an interrupted recipient as UNCERTAIN. Host schedules
backoff, due retry and polling. All processes sharing a spool must respect
the same local inode fence; network filesystems/shared multi-node stores
are explicitly excluded from this guarantee.
