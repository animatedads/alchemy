# Rasen Falcon IMAP server — estate admission v0.1-dev16

Architecture: Tom Dyer. Implementation and local qualification: ChatGPT, 7 December 2026.

## Recovered source and exact dependencies

The Git branch `chatgpt/imap-selected-revocation-dev14-20261105` (01a62d17)
was reconciled with the Library dev14 archive: the source, tests and package
metadata match; Git adds two provenance documents. Main had dev13. Starting
estate commit 9c4aa10363ca; rechecked 3a674f6aaa4d with no changes to the pinned
auth/dispatch/crypto or IMAP source trees. Local interpreter is the supplied
ooRexx 5.3.0 r13196 debug Linux build. Dev16 reconciled origin/main 79209dc557ad172039f7e3370e36f2ba11daac56, then 22eb6b39a17b9120bd2315f841438312e993978a; Secured Dispatch dev5 and Access Roles dev3 are pinned. The actual Security Manager and native
Crypto v0.8.5 / Foreign Runtime v0.22.6 provider were exercised.

## Required host assembly

Do not deploy `ImapTestAuthenticationProvider`, `ImapTestAllowAllMailboxAuthority`
or `ImapMemoryMailboxProvider` as production authority.

0. **Before constructing any authorities, keyrings or crypto objects**, call
   `.ImapNativeCryptoSwitch~install` in a dedicated RF IMAP worker. Its startup
   vectors prove native SHA-256/SHA-512, HMAC-SHA512, SipHash-128, Ed25519
   keypair/sign/verify (including tamper rejection) and RSA arithmetic
   sign/verify. It uses the shared CryptoForeignRuntimeInstaller and runtime
   broker, requires native completion evidence, and refuses fallback.
   Do not replace its process-global switch or broker or mix other workers in
   this interpreter. Retire/restart an unhealthy worker; never downgrade.
1. Obtain the estate IdentityDirectory and Secret Broker-backed bind. Configure
   `RFDirectoryRoles` in fixed application `MAIL.IMAP` with live active
   `MAIL_READ` and (where approved) `MAIL_MUTATE` LDAP groups. EMAIL_SEND grants
   neither. Create shared `RFAuthentication` with bounded TTL, wrap it with
   `ImapRFIdentityAuthority~new(rfAuth)` and use the latter as the application
   authenticator. It verifies live read membership and active identity.
2. Wrap the trusted, durable role binding store with
   `ImapRFDirectoryBindingStore~new(store,directoryRoles)`. This intersects
   centrally approved mutation grants with current mutation group membership;
   its observed local epoch revalidates cached role compilation. The base
   store remains responsible for durable bindings and revocations. Configure
   only reviewed MAIL_READ and MAIL_MUTATE grants for IMAP actions; never grant
   a mutation via a different role or wildcard.
3. Construct `ImapRFConfiguration~new(family,version,author,approver,
   effectiveFrom,effectiveUntil,store,zoneAuthority,countries)`. This
   specializes dev5 AuthorizationConfiguration, requires the shared
   deployment-owned StorageZoneBook, defines MAIL.IMAP and adds the 26 exact
   route/ceiling pairs. It never enables legacy unzoned mode. No country
   default or IP inference is supplied. Define approved role grants using
   readActions and mutationActions, explicit country sets, scope ceilings
   and an active entry policy; seal the config. Bind roles by approved
   principal, exact tenant and explicit country set. Create the trusted
   `ImapRFService~new(config,auth,surfaceFactory,resolverFactory,ring,
   accessAuthority,permissionAuthority,gatewayPackages)` (not a raw
   dispatcher or externally supplied ApplicationAuthorization).
   The host factory must admit `ImapMailboxAccessSurface` as kind MAILBOX
   for the verified principal, and provide actual Security Effect and
   signing authorities plus the actual ImapRFConnection gateway package.
   Its exact protected methods enforce resource ownership, including both
   legs of COPY/MOVE/RENAME. Canonicalize principal IDs consistently.
   Zone authority follows Secured Dispatch dev5 ZONAL_AUTHORIZATION.md:
   actual verified connection, exact object/method and digest-bound data,
   fresh forward AND reverse route footprints, workgroup/profile and
   shared current zone policy. Only IMAP_ENTER is data-free; even entry
   requires route evidence. All mailbox actions require data evidence.
   The fixture uses a disposable local simulated book and data/route
   evidence; it is not production data lineage. Live host must supply all
   actual data/provider/route evidence and enforce underlying fabric policy.
4. The trusted provider factory implements `forPrincipal(principalId,domain)`
   and selects an isolated mailbox provider after admission. The connection
   bootstrap is `ImapRFConnection~new(auth,service,providerFactory)`, followed
   by `~newSession(tlsActive)`. Host code alone creates a sealed
   credential-bound ingress after verified login; mailbox actions invoke only
   that ingress with server-owned principal and mailbox fields. No role or
   direct dispatcher call comes from the wire handler. TLS must be attested
   by the actual TLS provider after negotiation, never inferred from port.
5. Pass the session to ImapServerEndpoint. Expired credentials, read group
   removal, principal suspension and loss of native token hashing close the
   session at its next check. Method binding revocation and mutation group
   removal deny the next affected protected request. TLS-only LOGIN and SASL
   PLAIN use identical entry admission. Endpoint teardown clears local identity
   and attempts token revocation; worker retirement is required if crypto
   outage prevents hashing/revocation. No OAuth, SCRAM, proxy authentication
   or IMAP4rev1 claim is made.
6. APPEND validates authentication, destination classification, exact role/
   resource authority and the configurable size bound (default 16 MiB) before
   issuing a synchronized literal continuation; repeats authorization before
   committing. Denied non-synchronizing literals close the connection rather
   than parsing queued bytes. UNSELECT does not expunge.

## Important authority boundary

This upgrade uses real METHOD checkpoints for exact mailbox **admission**
methods. The existing audited IMAP core then makes the corresponding trusted
provider call; it does not expose provider objects to clients. This is not
a claim that all existing storage provider methods themselves have been
converted to protected AlchemyObject business surfaces or that admission and
storage mutation are one distributed transaction. That deeper conversion,
including atomic mailbox revision/authority fencing, is still required for
production. Host factories, policy, keyrings, directory and provider must be
trusted and sealed/deployment-controlled; no request-provided role or factory.

Authentication is ready for this local integration qualification, not a claim
that LDAPS or IMAPS is running on the estate. LDAP here uses actual estate
IdentityDirectory and SecretBroker bind classes with disposable fixture data;
no live credential, private certificate, signer key or service activation is
included.

## Subsequent gates

Actual private-CA TLS listener with verified TLS transport binding; persistent
per-principal SMTP/IMAP shared mailbox provider and restart-safe UID state;
live LDAP/role revocation propagation across nodes; role administration and
approved mutation mapping; external Thunderbird/other IMAP client probes;
complete FETCH/SEARCH, CONDSTORE/QRESYNC and RFC IMAP4rev1 interoperability;
production quotas/timeouts/rate limiting and service installation readiness.

The trusted SMTP delivery principal alone creates INBOX/INBOX-UNSIGNED
classification memberships. IMAP authentication and mailbox roles never
override that contract. No inbound mail path is changed in this increment.

## Dev17 update
Secured Dispatch dev6 + candidate8 replace the earlier dev5/candidate7 pins.
Host zoning authority must provide INGRESS_FOOTPRINT, EXECUTION_FOOTPRINT
and SOURCE_FOOTPRINT for each data source as defined by dev6. Provider and
workspace endpoints are mandatory for physical nodes; each endpoint needs
an unexpired evidence tick. A suspended book fails even data-free entry.
Use the real authority in a deployed host, never the synthetic test fixture.
The native IMAPS trusted bootstrap is documented in QUALIFICATION_DEV17.md.

## Dev18
Pin candidate11 shared StorageZoning.cls; actual dev6 Security Manager
checkpoints continue to validate expiry and suspended book. IMAP_STORE is
required for write operations including implicit Seen on BODY[] for the
writable provider. IMAP_EXPUNGE / IMAP_UID_EXPUNGE / IMAP_CLOSE_EXPUNGE
remain separate actions. Trusted provisioning is NOT a gateway method.
The metadata workspace and mail source must be included in the trusted
request's actual zonal data/route evidence. See QUALIFICATION_DEV18.md.
