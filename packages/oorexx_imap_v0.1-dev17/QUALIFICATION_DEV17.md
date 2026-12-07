# IMAP dev17 — 7 December 2026
Architecture: Tom Dyer; coding and qualification: ChatGPT.

## Estate pins
Starting estate commit a6632f83328dcf806699bb8463aae1a64eab9755.
Secured Dispatch dev6, Access Roles dev3, RF Auth Roles dev2,
Memory Fabric XTP candidate8 vendor/storage-zoning/StorageZoning.cls
(SHA256 2f16a6ce055505b1b55e59746a2119cdd54d5b2c54ea78b97b3b516ca7f94b87),
SMTP Secure Stack dev7.7, Crypto 0.8.5, Foreign Runtime 0.22.6.
Qualified on the supplied ooRexx 5.3.0 Linux x86-64 debug runtime.
Previous dev16 published at packages/oorexx_imap_v0.1-dev16 after a
versioned destination correction (Autobuilder PASS).

## New server
- ImapRFImapsListener uses the exact SMTP estate SecureSocketServerContext
  and SocketProvider. It performs native TLS handshake and rejects anything
  other than TLS 1.2/1.3 before creating an authenticated-service session.
- No protocol plaintext or LOGIN before TLS, no raw socket accessible from
  the decrypted framing adapter, no plaintext fallback. Connection cleanup
  occurs after handshake failure, EOF or logout; session lifetime revokes RF
  identity. TCP EOF and explicit resource closure are separate.
- Public TLS listener is a host-owned serveOne loop primitive, not a daemon
  deployment. Host controls cert/key, listener lifetime, timeouts, concurrency,
  authentic service authority, exact per-principal provider mapping and zoning.
- Latest zone gate requires physical provider/workspace footprints, endpoint
  expiry, and active book state. Tests include missing footprint, expired
  endpoint, suspended book, foreign route and incorrect data digest denial.
- TLS stream does not advertise IDLE because ciphertext socket readiness is
  not evidence of pending decrypted bytes. Non-TLS fixture IDLE remains tested.

## Shared delivery store
ImapSmtpMailboxFactory takes the authoritative StorageFabricSmtpStore,
an exact trusted principal-to-recipient Table and persisted UIDVALIDITY.
ImapSmtpMailboxProvider projects INBOX and INBOX-UNSIGNED from the SMTP
append-only membership journal; loads bytes only via authoritative store
loadMessage for a membership owned by that recipient. No copy of RFC822 is
persisted. No public arbitrary-object lookup. SELECT/EXAMINE are read-only;
UID/sequence FETCH, limited SEARCH, STATUS, NAMESPACE, LIST and NOOP append
feed supported. UID is deduplicated membership ordinal within a mailbox,
stable because SMTP's current contract only appends. The host must close
sessions and rotate UIDVALIDITY if the journal is rewritten/reordered.
Live selected-prefix ordering is checked before FETCH and change-feed refresh;
a stale prefix causes failure rather than UID reassignment. Full indexing,
durable flags, folders, subscriptions, deletion and expunge are not provided.
The existing SMTP prototype projection is not extended with a second journal.
The store and catalogue must be the authoritative current shared objects.
No live mail account or deployment was modified. The TLS test zone authority
uses disposable synthetic route and data evidence, not a production policy.

## Qualification
Six mandatory local suites pass (core, RF/auth, native failure, estate
adapters, SMTP restart and native IMAPS wire). See QUALIFICATION_*_DEV17.txt.
Native IMAPS test: independently generated disposable server cert, trusted
and hostname verified by Python ssl client; TLS 1.2 and 1.3 separately;
plaintext rejected before greeting, bad credential denied, exact principal
provider selected only after successful LOGIN, role mutation denied, signed
and unsigned SMTP objects returned byte-for-byte, UID FETCH / SEARCH / NOOP,
other mailbox denied, and no literal body for RFC822.SIZE-only request.
239 completed native crypto operations during wire test, zero failures.
Ordinary RF test: 346 completions, zero failures; startup 10 known answer
operations. Expected outage test: 3 failures, no fallback. Benchmark:
30 protected STATUS requests after 3 warmups, 60.289 ms/request, on the
debug runtime during other local qualifications; 676 completed native
operations and no failures over the full benchmark fixture. Not a formal
throughput or concurrent stress result.
