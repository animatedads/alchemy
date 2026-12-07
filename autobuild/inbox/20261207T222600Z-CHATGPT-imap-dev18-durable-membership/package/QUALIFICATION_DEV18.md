# IMAP 0.1-dev18 — durable SMTP mailbox mutations
Architecture: Tom Dyer; coding and qualification: CHATGPT.
Starting estate 67ec6ccb2b53b3f9ba0b6e236d8eba7c2187801c, 7 December 2026.
Baseline: Autobuilder-published IMAP 0.1-dev17, receipt
20261207T214700Z-CHATGPT-imap-dev17-native-imaps-smtp.
Pinned RF Auth Roles dev2, Secured Dispatch dev6, Access Roles dev3,
SMTP Secure Stack dev7.7, Crypto 0.8.5 / Foreign Runtime 0.22.6.
Upgrade the shared StorageZoning.cls to Memory Fabric XTP candidate11
(SHA256 c38e0f0d8c708074ae52328f1dc3f41746e6ecc7d53f56a8de93f0e394481ff7).
Library archive metadata and live Git/sphere contracts were reconciled;
published Git remains the authoritative accepted source.

## Semantics and host contract
- The existing dev17 read-only ImapSmtpMailboxFactory is unchanged.
  The opt-in ImapSmtpWritableFactory binds an exact trusted principal-to-
  recipient Table, authoritative StorageFabricSmtpStore, persisted
  UIDVALIDITY, PRIVATE metadata directory and native POSIX bridge path.
  Host explicitly provisions each recipient's INBOX and INBOX-UNSIGNED once;
  never in response to a login or a missing/corrupt checkpoint. All IMAP
  readers of that recipient must use the same writable projection when enabled.
- The SMTP journal is the permanent delivery receipt and the SMTP store
  still exclusively owns every immutable RFC822 object. State rows contain
  only original membership ID, flag set and expunged tombstone. UID is the
  original deduplicated append-only SMTP membership ordinal; UIDNEXT includes
  tombstones. No bytes, message replicas or alternative delivery authority.
  SMTP delivery count describes original deliveries; IMAP visible count
  excludes tombstones. Other consumers should use this projection for live
  mailbox state.
- State holds an explicit prefix of SMTP object IDs and refuses changed
  ordering or truncated history. New arrivals are assigned next UID in a
  committed checkpoint. A lost state requires operator recovery, not
  automatic reprovisioning. Any restored/rebuilt/reordered generation must
  get a new persisted UIDVALIDITY and closed existing sessions.
- Native Foreign Runtime POSIX flock uses nonblocking exclusive locking
  across IMAP authority instances. State revision compare-and-swap rejects
  stale selected state rather than acting on changed sequences/flags.
  Checkpoint temp is mode 0600, exact-byte readback, fsync file, same-
  directory atomic rename, fsync parent directory. Native SHA256 detects
  accidental corruption; it is NOT a signature or protection against
  privileged filesystem tampering. Recovery ignores leftover temporary
  checkpoints. If a crash/IO failure occurs after rename but before directory
  fsync, outcome can be uncertain; refresh the authority, do not blindly retry.
- Trusted host owns a private access-controlled, zone-approved directory
  in the same permitted location as the mailbox data. Actual per-request
  zone evidence must include the checkpoint and SMTP source IDs/digests
  where accessed; fixture policy evidence is synthetic, not production proof.
  No client chooses filesystem path, recipient, UID generation or zone.
- SELECT read-write, EXAMINE read-only; STATUS, UID/sequence FETCH, bounded
  flag SEARCH, system flags (Answered Flagged Deleted Seen Draft), STORE/
  UID STORE, EXPUNGE/UID EXPUNGE and CLOSE persist. NOOP feeds committed
  changes to a second selected session. Non-PEEK body FETCH on writable
  selection requires IMAP_STORE to set Seen; invalid FETCH items fail before
  mutation; PEEK and EXAMINE do not change flags.
- Ordinary folder operations and APPEND/COPY/MOVE remain intentionally
  unsupported by this provider. Neither APPEND nor COPY/MOVE can create or
  promote a delivery-managed inbox entry. EXPUNGE never deletes the RFC822
  object or original SMTP receipt; future GC must be an independent
  storage-authorized process. No UIDPLUS/CONDSTORE/IMAP4rev1 claim.
- Cross-process metadata locking was tested by independent file descriptions,
  not sustained multi-process SMTP/IMAP stress. The SMTP catalogue writer
  must remain current in the store object supplied to the provider; live
  distributed catalogue coherence and full production deployment not shown.
  Checkpoint and membership scans remain O(n); large-mailbox indexing and
  streaming remain work. TLS IDLE remains disabled pending decrypted readiness.

## Qualification
Local supplied ooRexx 5.3.0 / native library environment, eight mandatory
suites passed: core, RF native auth, native failure, estate adapters,
read-only SMTP restart, read-only native IMAPS, writable SMTP metadata,
writable native IMAPS. Logs QUALIFICATION_*_DEV18.txt.
- Writable TLS: signed and unsigned SMTP object reads, UID and SEARCH,
  actual AUTH denied STORE / implicit Seen before writer group and method
  binding; actual live group/binding grant then body FETCH sets Seen, STORE
  Deleted, UID EXPUNGE after authorized gate, EXAMINE denies write.
  Actual native 441 completed operations: 303 SHA256, 138 SipHash128,
  0 failures/fallback, plus 10 native startup proofs (HMAC, RSA, Ed25519,
  SHA256, SHA512, SipHash).
- Writable metadata: two sessions, stale write rejection, flags feed,
  UID gaps across expunge and restart, incoming UID increment, range and
  star, read-only protections, recipient isolation, forbidden inbox
  promotion, independent file lock contention, abandoned temp, CLOSE,
  corrupt/missing state denial, original SMTP object retained.
- Core regression explicitly checks descending sequence numbers for
  multi-message EXPUNGE. Native crypto outage continues to deny authorization
  and new credentials. No live service or account was changed.
