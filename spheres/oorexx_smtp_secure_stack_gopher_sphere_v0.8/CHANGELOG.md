## 0.8 (24 Dec 2026, Claude (Opus 5.6))

- dev9.2: large mail in blocks.

## 0.5 (23 Dec 2026, Claude (Opus 5.6); architecture Tom Dyer)

## 0.7 (23 Dec 2026, Claude (Opus 5.6))

- dev9.1: stored means on the disk.

## 0.6 (23 Dec 2026, Claude (Opus 5.6))

- New article smtp-secure-stack.sending: dev9. The duality article warns against dev8.4 and before.

New article smtp-secure-stack.mail-duality; inbound article and qualification brought to dev8.2.

# Changelog

## 0.4 — 2026-12-09

- Current stack dev7.9 accepted; demo dev6 independently accepted with native fixtures and byte-exact receiving peer evidence.
- Record failed dev5 timeout and explicit shutdown limitation; distinct real queue and emulated inter-MI routing evidence.
- Document required estate Socket Provider migration, authenticated remote submission, permanent service ownership, strict GB placement and distributed spool gates.

## 0.3 — 2026-12-07

- Record independently accepted dev7.8, all four suites PASS.
- Secured Dispatch dev6, shared StorageZoneBook, explicit GLOBAL-only public egress, digest and route pinning.
- Queue Fabric dev6 durable claims and native single-host spool fencing; process-death recovery and duplicate notification tests.
- No production route attestation, live remote acceptance or multi-node fencing claims.

## 0.2 — 2026-12-07

- Record independently accepted dev7.7, exact receipt and versioned source tree.
- Document native MX provider compatibility, Crypto/EVP DKIM, native CMS and central ApplicationAuthorization, release-time revocation and remaining live deployment gates.
- Preserve historical dev11/dev12 and optional RPC/Instrumentation qualification distinctions.

## 0.1

Initial SMTP Secure Stack sphere.

Grounded in the qualified `oorexx_smtp_secure_stack_v0.1-dev11.zip` delivery and the repository package publication. Captures signed-relay authority invariants, Storage Fabric/Queue Fabric durability boundaries, recipient-safe outbound dispatch semantics, RPC-over-SMTP composition, Instrumentation Mesh privacy/correlation rules, and exact qualification provenance.

## 2026-10-29 — dev7.1 protocol hotfix

- Fixed the remaining post-final-DATA cleanup hole on the current Git dev7 line.
- QUIT/close syntax exceptions after a definitive final reply can no longer manufacture a retryable transport failure.
- Added `tests/review_cleanup_exception.rex` covering both QUIT and close exceptions after remote `250`.
- Recorded LDAP PR #71 consumer contract: active attributed IdentityDirectory principal plus explicit MAIL_READ/EMAIL_SEND; Bind/signature alone confer no send authority.
- Autobuilder is not running; dev11 remains the last complete r13196 qualification baseline.


## 2026-11-04 — dev7.2 restart-safe mail storage

- Made SMTP metadata commit authoritative and atomic; a metadata failure can no longer return durable delivery success.
- Added atomic Storage Catalogue checkpointing through a temporary file.
- Made mailbox membership idempotent across retry/replay.
- Added mailbox object enumeration/count/reload APIs for IMAP and mail-service consumers.
- Added restart regression proving catalogue reconstruction, mailbox enumeration, envelope restoration and byte-identical RFC822 reload.
- Autobuilder remains stopped; this is committed source/readiness evidence, not a new full-runtime qualification.


## 2026-11-04 — dev7.3 fail-closed recovery validation

- `loadMessage()` now requires recovered Storage Catalogue evidence and matching body size.
- Short reads, missing metadata and incomplete envelope metadata fail closed.
- Restart regression covers orphan-body and missing-metadata rejection.


## 2026-11-04 — dev7.4 inbound MX and shared IMAP projection

- Added owned `rasenfalcon-smtp-inbound.service` composition for local-domain receive.
- Added mixed local/relay transaction rejection before any local storage side effect.
- Added read-only IMAP projection over the exact SMTP mailbox membership/object store.
- Preserved dev7.2/dev7.3 restart-safe and fail-closed storage work already on main.
- Recorded the comprehensive dev12 r13196 receive/store qualification artifact SHA-256 `a2df7226656ea3311f2757050b63255f193225ebe0ee28642dc41a03bd031ffd`.
- Autobuilder remains stopped; live host/MX activation is not claimed.
