# ooRexx SMTP Secure Stack v0.1-dev9.2

- **Architecture:** Tom Dyer.
- **Coding:** ChatGPT to dev7.9; Claude (Opus 5.6) dev8 to dev9.2 (duality, delivery time, sending), 23 December 2026. Tom gave Claude the mail components on that day.

## dev9.2: large mail

The text after DATA is read in blocks and not line by line. In an MI without KVM dev9.1 took in less than 80 KB/s, and an 8 MB mail did not arrive within 100 s (24 Dec 2026). On a build host 8 MB over TLS now take 0.4 s; dev9.1 took 2.2 s. What ends a mail and what is refused is the same; `tests/test_read_text.rex` checks it with pieces of every size from 1 to 12 bytes.

## dev9.1: stored means on the disk

- **On a full disk mail could be lost.** ooRexx's `lineout` reports no error for a line that a full disk drops. All versions before said 250 to such a mail, and it was in no mailbox and not in the spool. Now the size decides, a half line is taken out again, and the sender gets 451 and keeps the mail. Found by the Cornerman chat in its own files; measured here on this store.
- Mail, metadata and journals are written through to the disk (`fsync`) before the 250.
- When the gateway starts it takes out a line that a power cut left unfinished. "INBOX" can be the beginning of "INBOX-UNSIGNED".

Use dev9.1, not dev9.

## dev9: sending mail

The service program now also sends, when `RF_SMTP_SUBMIT_PORT` is set. The head of `bin/rasenfalcon_smtp_inbound_service.rex` lists the settings. It is one process with the gateway, because the store has one writer. Port 25 stays receive-only.

A mail leaves only when all of this is true. The worker checks 2 and 3 again before each attempt.

1. The person logged in over TLS on port 587: with a certificate of the estate CA (`AUTH EXTERNAL`), or with the password of the mailbox (`AUTH PLAIN`, `AUTH LOGIN`).
2. The mail has a valid S/MIME signature of that person, and From and MAIL FROM are that person's address. The server signs for nobody.
3. The person is in the operator's senders file: a line `ADDRESS GLOBAL`. GLOBAL is the operator's statement that what this person sends may go to any country.
4. The mail passes the protected method SUBMITDRAFT (dispatcher, roles, access policy, zones) and is stored. Then the client is told 250.
5. The receiver's mail server offers TLS with a valid public certificate for its own name. The copy that leaves has a DKIM signature.

- **Our own people** get the mail in `INBOX` at once. It never leaves the server.
- **Certificates:** one certificate can sign and log in if its extended key usage is `emailProtection,clientAuth`. With `emailProtection` alone it signs but cannot log in.
- **Sent once:** a client that did not hear the 250 and sends the same mail again gets the same answer, and the mail goes out once.
- **Not delivered:** the sender gets a notice, once for each receiver. It is not signed, so it is in `INBOX-UNSIGNED`.
- **Not known:** if the connection breaks after the whole mail was handed over, nobody can say whether it arrived. It is not sent again, and the notice says so.
- **Taking a person out of the senders file** stops everything that waits for that person. The program then starts again (exit 75), after the hand-overs that are going on.
- Four workers; new mails go before retries. DNS by the system resolver (`src/SmtpResolver.cls`), no helper library. A mail server at an address that is not public is not called.

### Faults in dev8.4 and before, mended in dev9

- **A second mail could be smuggled in.** The end of DATA was compared with `=`, so a line " ." or ". " ended the mail, and what followed was read as commands. A sender could hide a second mail, with another sender, in the text of the first. Duality test C23.
- **A bad signature broke the TLS connection.** The next mail on the same connection was lost to a dropped line (the sending server tries again). Tests C25, C26.
- An invalid or foreign signature on an outgoing mail was reported as "no signature".

### Limits of dev9

- Not tried against real mail servers. The tests use mail servers and a DNS server of our own.
- A receiver whose server has no valid certificate gets nothing: retried for about four days, then a notice.
- IPv4 only. A 25 MB mail needs about 500 MB of memory. No "still trying" notice. The journals are not shortened.
- No copy is kept for the sender ("Sent"): that needs folders in the IMAP service.

## dev8: the mail duality, decided at the gateway

A mail is **SIGNED** or it is **UNTRUSTED**. There is nothing between, and no way from one to the other.

| | SIGNED | UNTRUSTED |
|---|---|---|
| Mailbox | `INBOX` | `INBOX-UNSIGNED` |
| Condition | one From address, and a valid S/MIME signature by a certificate of the estate CA that names that address | everything else |

- **Decided once, at the gateway,** before the sending server gets its 250. It is not a filter that runs on delivered mail.
- **Never evidence of trust:** DKIM, SPF, TLS, the sending host, our own domain in From, any header.
- **If the gateway cannot check** (the signature provider fails), it answers 451 and the sender keeps the mail. It does not guess.
- **The store holds the rule too.** `addMembership` refuses a mailbox that contradicts the recorded classification, and refuses a mail that has none.
- **Quarantine** (a policy inspector's decision) stays apart from both.

What dev7.9 did differently, all measured on 23 December:

- It filed a mail signed by alice with `From: tom` in `INBOX`. It asked only whether *some* estate certificate had signed. Also with two From lines, or two addresses in From.
- It refused genuine opaque S/MIME mail (`application/pkcs7-mime`) as invalid with OpenSSL 3.0.13: a memory buffer said "try again" at its end.
- It delivered to any address of the domain, and made another mailbox for the same address in capitals.
- One silent client stopped all mail; a TLS client that reset its connection stopped the server.

New in the inbound program:

- `RF_SMTP_MAILBOXES` is **required**: the addresses there are, and aliases as `ALIAS=ADDRESS`. `postmaster` of each domain must be among them. Other addresses get 550 at RCPT.
- Up to 32 clients at once; 60 s idle and 600 s session limits; 100 recipients; 20 errors.
- A lone CR or LF in a mail is refused (550).
- Delivery time no longer grows with the mailbox: the catalogue file grows by one record, and is not written whole each time.
- One log line for each mail: the trust, the reason, the size. No address, no subject.

dev8.1 must not be used on a 9p share: after its first mail it answers 451 (nothing lost, nothing delivered). dev8.2 mends that.

dev8.3 and dev8.4, for the IMAP service: a reader in another process sees new mail (`refreshCatalogue`); `messageSize`, `messageContent` and `messageReceived` read a mail from its file alone; and `poll` on a TLS session. The gateway itself is as in dev8.2.

### Limits

- An S/MIME signature covers the text and not the outer headers. Subject, To and Date of a signed mail can be changed on the way, and a signed mail can be sent again. The From address is safe: it must match the certificate.
- Certificate revocation is not checked.
- **An MI needs `libffi`.** Without it Foreign Runtime takes at most three arguments, every signature check fails, and signed mail goes to `INBOX-UNSIGNED`. The program now tests this at start and stops with exit 78.

---


SMTP server and reusable secure-socket/TLS layer for Open Object Rexx 5.3.0 (current P21 and Autobuild legacy ooSockets runtime; see validation), integrated with the existing identity, access-control, cryptographic-signature, Storage Fabric, QueueRexx/Queue Fabric, policy, ML/LLM and audit boundaries.

## Non-negotiable mail rules

Outbound relay is permitted only when all of these are true:

1. the message itself carries a verified user-bound signature;
2. the verified signer identity matches the authenticated SMTP principal;
3. the platform access authority grants `EMAIL_SEND`;
4. egress deterministic policy inspection permits release;
5. configured ML/LLM advisory inspection permits release when that lane is required.

Authentication alone never grants relay. SMTP never adds a user signature merely to make an unsigned message relayable.

Inbound routing remains deliberately simple:

- verified signed inbound -> `INBOX`
- unsigned or invalid-signature inbound -> `INBOX-UNSIGNED`

Either path can still be rejected or quarantined by ingress policy.

## dev7.8: authorization zones and durable queue ownership

- Current Secured Dispatch dev6 / Access Roles dev3: explicit domain, role and
  binding country sets, immutable draft identity and current route evidence.
- Public Internet egress admits explicitly GLOBAL data only. The trusted
  deployment's shared StorageZoneBook and route authority gate draft reads,
  spool admission, DNS, MX pinning and SMTP transmission. Restricted or
  unclassified data does not leave through the public profile.
- Queue Fabric dev6 claim/ACK/release with an opaque spool ID, independent
  live release authorization and Linux kernel spool-directory fencing.
  A failed wakeup after a committed spool is accepted, not falsely rejected;
  the owning worker recovers missed wakeups from the durable ledger.
- Native Crypto/Foreign Runtime SHA256, OpenSSL CMS/EVP/DKIM and TLS remain
  required. New draft digest and native IP validation/fencing do not spawn
  subprocesses. See VALIDATION_DEV7_8.txt and PUBLIC_INTERNET_DELIVERY.md.

## dev4

Dev4 adds durable mail delivery and outbound-spool composition.

`StorageFabricSmtpStore` stores message bytes once as a Storage Fabric object and records verified durable location evidence after byte-for-byte readback. Mailbox, quarantine and outbound-spool state are projections over that object rather than duplicate message bodies.

`StorageFabricSmtpDeliveryProvider` classifies local/relay recipients, projects local delivery into `INBOX` or `INBOX-UNSIGNED`, records quarantine membership, and turns permitted relay into a durable outbound spool item.

`SmtpQueueRexxPublisher` is an optional thin QueueRexx/Queue Fabric adapter. It publishes only opaque durable spool references using persistent queue messages bound to security domain `SMTP.RELAY/1`. QueueRexx retains queue, ACL, channel, transport and peer authority.

Audit/event projection now includes signature, deterministic-policy, model-advisory, mailbox, Storage Fabric object and spool evidence.

## Secure socket

`secure.socket/0.1` is provider neutral. The OpenSSL implementation uses RxSock for TCP and Foreign Runtime v0.22.6 for OpenSSL calls through memory BIOs. TLS policy is kept below SMTP protocol semantics.

Dev4 upgraded the secure-socket implementation qualification from compile-only native evidence to a live STARTTLS handshake on the supplied runtime/Foreign Runtime stack. Dev7 additionally binds outbound TCP acquisition to the estate Socket Provider v0.1-dev13 contract while retaining SMTP-owned STARTTLS sequencing.

## Anti-abuse / ML / LLM

Ingress and egress are separately inspected. Signature status is projected before inspection so spam/phishing/abuse classifiers can use verified/unsigned/invalid evidence. Models remain advisory inputs; deterministic policy remains the enforcement authority. A configured required model lane fails closed when unavailable.

## APIs

- `smtp.server/0.1`
- `smtp.policy/0.1`
- `smtp.event/0.1`
- `smtp.durable.delivery/0.1`
- `secure.socket/0.1`
- Queue request schema: `smtp.relay.request/1`

See `VALIDATION.txt`, `ARCHITECTURE.md`, `INTEGRATION.md`, `SECURITY.md`, and `SOURCE_PROVENANCE.md`.

### dev5

Adds executable outbound release/dispatch and retry semantics. The dispatcher revalidates the
message signature, `EMAIL_SEND`, and egress inspection immediately before network transmission;
uses recipient-level durable state to avoid duplicate delivery on partial retry; persists 4xx
deferral and 5xx bounce evidence; and includes a live-qualified RxSock + Foreign Runtime +
OpenSSL STARTTLS client path with certificate/hostname verification.

## v0.1-dev6 — reviewed SMTP protocol hardening

Dev6 validates and repairs the three SMTP findings from the 2026-09-27 portfolio review rather than accepting them on inspection alone. Failed durable journal writes are now observable and authoritative transition results are checked; a post-DATA QUIT failure cannot turn an accepted `250` into a retry; reply framing is bounded and EOF/guard ordering fails safely. See `REVIEW_FIXES_DEV6.md`.


## v0.1-dev7 — current Socket Provider + MAS/MAIL integration

Dev7 rebases the integration edge against the current Library state on 2026-10-07.

- `SmtpPlatformSocketConnector` acquires outbound TCP endpoints through Socket Provider v0.1-dev13 `SocketProvider~senderAt()` / `SocketAddresses~tcp()`. SMTP no longer needs to own native TCP acquisition when the platform provider is supplied.
- STARTTLS remains an SMTP protocol transition: after the remote `220`, the existing secure.socket/OpenSSL provider upgrades the provider-acquired raw stream in place. A live SocketProvider -> STARTTLS -> DATA qualification is included.
- The signed-user-message relay rule is now a stack invariant. `SmtpPolicyConfig~requireVerifiedUserSignatureForRelay` is a read-only compatibility getter that always returns true; there is no setter/override path.
- `SmtpMasMailProvider` is the MAS/MAIL host binding. `submit(draft)` deliberately fails with `MAS_PRINCIPAL_REQUIRED`; the secure path is `submitFor(hostPrincipal, sessionId, draft)`, which reconstructs the message and re-enters the normal signature, `EMAIL_SEND`, deterministic-policy and model inspection gates. Guest-provided `VERIFIED`, `AUTHORIZED` and `EGRESS` booleans are not authority.
- `MAILSIGN` is represented as an optional host `SmtpMasMessageSigner`. Signing never grants send authority, and `MAILSEND` always re-verifies the resulting message.
- LDAP/Identity v0.1-dev14 is the current identity-directory line; SMTP continues to consume its SASL attribution contract rather than copying LDAP identity semantics.

See `MVS_PRE17_INTEGRATION.md` and `VALIDATION.txt`.


## v0.1-dev7.1 — post-DATA cleanup hotfix

Once a next-hop server has returned a definitive final DATA reply, QUIT and close are cleanup only. They now run behind a local syntax-exception boundary so cleanup failures cannot replace a known 2xx/4xx/5xx recipient result with a generic retryable transport failure. `tests/review_cleanup_exception.rex` covers both QUIT and close exceptions after final `250`.

LDAP integration contract is aligned to PR #71: active attributed IdentityDirectory principal plus explicit `MAIL_READ` / `EMAIL_SEND`; Bind or signing alone never implies `EMAIL_SEND`.


## v0.1-dev7.2 — restart-safe mail storage

The local-delivery storage path is hardened for service restart and IMAP handoff:

- RFC822 message bytes remain write/readback verified before commit.
- SMTP envelope/session metadata is now written to a temporary file, read back, and atomically moved into place. A metadata failure makes the delivery fail rather than returning a false durable success.
- Storage Catalogue persistence is checkpointed through a temporary file and committed only after a non-empty checkpoint exists.
- Mailbox membership writes are idempotent, preventing replay/retry from duplicating a message in a mailbox projection.
- `mailboxObjectIds()`, `mailboxCount()` and `loadMailboxMessage()` expose a bounded storage-facing mailbox projection for IMAP/mail-service consumers without duplicating message bodies.
- `tests/test_mail_store_restart.rex` reconstructs a new Storage Catalogue and SMTP store from disk and verifies mailbox enumeration plus byte-identical message reload after restart.

This is a source-level readiness increment. Autobuilder is not currently running, so no fresh live-host qualification is claimed by this commit.


## v0.1-dev7.3 — fail-closed recovery validation

Restart recovery now rejects orphaned or inconsistent storage state. `loadMessage()` requires a recovered Storage Catalogue object, checks the RFC822 file size against catalogue evidence, rejects short reads, and requires complete envelope metadata. The restart regression covers orphan-body and missing-metadata failure paths.


## v0.1-dev7.4 — inbound MX service and shared IMAP mailbox projection

This increment makes the current restart-safe store consumable as an actual inbound mail service. `bin/rasenfalcon_smtp_inbound_service.rex` and `rasenfalcon-smtp-inbound.service` compose the owned SMTP wire server, OpenSSL secure-socket provider and Storage Fabric local-delivery store for configured local domains. The inbound profile deliberately does not provide authenticated relay.

Mixed local+relay transactions are rejected before any local storage side effect, preventing a later relay denial from turning an already-written local message into a retry ambiguity. `ImapSmtpDeliveredMailboxProvider` exposes `INBOX` and `INBOX-UNSIGNED` as a read-side projection over the same membership/object store; it reads the exact stored RFC822 object rather than creating a second mailbox body.

Internet MX ingress does not require LDAP authentication. Authenticated submission and IMAP user access remain separate services and must use an active attributed IdentityDirectory principal plus explicit `MAIL_READ` / `EMAIL_SEND` authority; Bind or signing alone grants neither.

## v0.1-dev7.5 — public Internet relay and method-scoped authentication

See [PUBLIC_INTERNET_DELIVERY.md](PUBLIC_INTERNET_DELIVERY.md) for the exact
estate integration, MX/STARTTLS/DKIM path, retry and uncertainty contract,
Security Manager submission surface and production preflight. Source/runtime
qualification evidence is recorded in VALIDATION_DEV7_5.txt. External delivery
and operational install remain unqualified pending an authorized host probe.


## v0.1-dev7.6 — in-process CMS and accelerated Crypto profile

Supersedes the unsubmitted dev7.5 candidate. The SMTP production S/MIME
verifier now uses OpenSSL CMS/X.509 through Foreign Runtime in memory;
it starts with an explicit estate S/MIME CA. No per-message CLI, temporary
files, or interpreted cryptographic fallback. `SmtpCryptoProfile` proves and
installs the estate Crypto provider at service startup; the secured service
factory refuses construction without native SHA-256 and SipHash-128.
`SmtpCryptoDkimProvider` provides the accelerated Crypto-hash/EVP-signature
variant with strict provider evidence and no interpreted fallback. Direct
EVP remains a native alternative. Native CMS, DKIM, TLS and real Security
Manager/METHOD attribution are tested in the current runtime. See
VALIDATION_DEV7_6.txt for measured qualification.


## v0.1-dev7.7 — estate runtime compatibility and central authorization

The dev7.6 Autobuild receipt failed before network tests because the installed
ooRexx interpreter's own native-library path was omitted and the interpreter
predates the P21 Network API. Native TCP now selects the installed ooSockets
TCP class explicitly; MX DNS defaults to P21 when available and otherwise
uses the in-process Foreign Runtime/libresolv compatibility provider. No DNS
subprocess or interpreted cryptographic fallback was added.

The host composes the protected SMTP surface via the estate's
`ApplicationAuthorization` API (Secured Dispatch dev4, Access Roles dev3).
The gateway receives only a sealed, credential-bound ingress. Query is
advisory; actual invocation repeats the protected METHOD check, and the
outbound owning-worker tick rechecks the live directory role and release
authority. The default Internet relay uses the proven estate Crypto/EVP DKIM
provider. See VALIDATION_DEV7_7.txt and PUBLIC_INTERNET_DELIVERY.md.

## dev7.9 placement preparation

Trusted DNS and port injection, mixed HELD/deferred scheduling repair and the permanent MI placement contract in MI_PLACEMENT.md. Qualification manifest selects Queue Fabric dev7, Crypto 0.8.6 and Storage Fabric dev23-precision2. Existing local fence remains single-host only. No remote submission or fleet fencing claimed.
