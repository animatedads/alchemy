# NotNotes dev20 — detached signing and native crypto qualification

This candidate adds `NotNotesDetachedSignature.cls`; it does **not** turn the existing workflow `SIGN` Boolean into a cryptographic signature or enable a user-facing approval mutation. The legacy fixed reviewer remains a release blocker.

**API:** `NotNotesDetachedSignature~new("NATIVE_REQUIRED")` (default) and `REFERENCE_TEST` (portable ooRexx vectors only). Reuses Crypto v0.8.5 / Runtime Reference v0.4 / Foreign Runtime v0.22.6, without duplicating any algorithm. Service mode refuses if the native reference switch is absent. The mandatory estate test uses `with_crypto_provider.rex`, which records actual `foreign.openssl.crypto` completion per operation and rejects any fallback.

**Ed25519 proof:** domain separated `NOTNOTES/APPROVAL-EVIDENCE/1`, byte-length-encoded store ID, document identity, document revision, SHA-256 digest over authoritative document bytes, actor ID, decision (APPROVE/REJECT), issuance time and signing key ID. Proof contains no private key. Verification requires independent expected values and trusted public key; a valid signature never grants a role. Key revocation, store zoning, ACL, persistent audit and atomic proof-to-document binding remain the host's responsibility.

**Tests:** 32 native Ed25519 sign/verify pairs, RFC 8032 keypair, store/revision/actor/digest/key/signature/decision tampering, SHA256, SipHash and HMAC. A separate missing-provider test fails closed. Optional `NOTNOTES_TEST_PORTABLE_SIGNING=1` runs a slower portable differential vector. Existing core, secured-read and native SQL gates are unchanged. Treat observed time as workload evidence, not a benchmark for unrelated hardware.

**Crypto matrix:** Native/portable variants already exist in shared Crypto for SHA256/SHA512, SipHash128, HMAC-SHA512, Ed25519, RSA and ChaCha20. This package uses Ed25519 for actual detached digital signatures; HMAC/SipHash are MACs, not public-key signatures. Do not use legacy MD5, experimental Ed448 keypair or inherited textbook RSA as approval signatures. The production record-signing workflow remains unqualified until signed actor attribution and atomic persistence are integrated through NotNotes and SecurityManager.

## dev21 strict native evidence gate

The per-operation Runtime Reference attempt must have handled=true and evidence.providerId=foreign.openssl.crypto with outcomeCode=COMPLETED for SHA-256 digest, Ed25519 signing and Ed25519 verification. An installed switch with an empty broker, failed provider, or lower-priority remote provider is refused; portable ooRexx remains only explicit REFERENCE_TEST. New regression tests no-switch and empty-broker refusal. This supersedes dev20 switch-present-only policy.

## dev22 signing-key locality (mandatory)

The strict native service no longer submits signing requests to the general Runtime Reference broker, because broker fallback could send a private signing seed to a remote provider before a post-hoc evidence check. It probes the broker with a fixed, nonsecret SHA-256 test vector to establish trusted native availability, then creates a resident instance of the **existing** `CryptoForeignRuntimeTarget` and calls that in-process provider directly for SHA-256, Ed25519 signing and verification. Each completed native result is documented with `RuntimeImplementationEvidence` in the broker; no local reimplementation or transport fallback. The native target can be closed by the host at shutdown. A provider failure aborts signing before any remote attempt. SecurityManager remains the sole source of authorisation.

## dev23: load the actual resident provider

The dev22 failure was a missing `::requires "CryptoForeignRuntimeProvider.cls"` despite constructing `CryptoForeignRuntimeTarget`. dev23 loads the owner module explicitly and updates the native test environment to the estate-accepted Crypto v0.8.6. Its direct resident provider receives the signing seed in-process; it never allows the general broker to route a seed to a remote fallback. This does **not** yet make approval workflow durable or authorized to mutate a document. The previous dev21 native signing test remains the accepted baseline until dev23 passes.

## dev24: explicit provider result object

Native dev23 ran the OpenSSL provider but a bare `broker~recordEvidence(evidence)` send set ooRexx's special `RESULT` variable, replacing the provider's result before `return result~value`. The local is now `nativeReply`, which cannot be overwritten by implicit RESULT updates. No crypto algorithm or signature format changed.
