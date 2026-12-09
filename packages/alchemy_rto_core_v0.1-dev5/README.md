# alchemy_rto_core v0.1-dev5: RTO2's core, tested on the Foreign Runtime

Architecture: Tom Dyer. Coding: the dev3 core came from `rexxos_rto2_grid_v0.1-dev15`
(`rto2/`, ChatGPT); the dev4 receiver checks and the dev5 tests are by Claude (Opus 5.5).
Crypto: `oorexx_crypto_v0.8.6` through its Foreign Runtime provider
`foreign.openssl.crypto` (OpenSSL), on Foreign Runtime v0.22.6 and Runtime Reference v0.4.

## dev5 (9 Dec 2026): standing rule 2

Tom Dyer's standing rule of 9 Dec 2026: every deployment, test and use goes through the
Foreign Runtime for all crypto that Crypto supports there; the pure-ooRexx code is the
fallback only.

**The source is byte-identical to dev4** (`src/`, all three files; the `VERSION` constant
still reads `0.1-dev4` because the code it names has not changed). RTO core calls only the
public Crypto classes (`.CryptoHash~hashString(..., 'SHA512')`, `.HMACSHA512`, `.Ed25519`),
so the provider that the host process installs answers them. **The duty is the host's:**
whatever runs a LIVE or a SPARE calls `.CryptoForeignRuntimeInstaller~install` before its
first capture or reconstruct.

What dev5 changes is the qualification. dev4's tests ran on Crypto 0.8.3 in plain ooRexx
and could not tell which path answered. dev5's tests:
- install the provider in each process, and stop (exit 3) if it cannot be installed;
- record every Runtime Reference evidence record an RTO call makes (`tests/RtoFastCrypto.cls`:
  the Runtime Reference broker with `recordEvidence` extended to keep them all; the broker's
  own `lastEvidence` keeps only the last, and a sealed capture makes two operations);
- require each record COMPLETED by `foreign.openssl.crypto`, and the expected operations:
  `crypto.sha512.digest/1` for every capture and reconstruct, plus
  `crypto.hmac.sha512.digest/1`, `crypto.ed25519.sign/1` or `crypto.ed25519.verify/1`
  for seals; refusals that ran crypto are checked the same way;
- prove the gate (`tests/negative.rex`): the same capture with the provider switched off
  must be refused by it.

dev4 measured plain ooRexx at about 1 s per Ed25519 sign or verify; the whole dev5 run of
three processes, 25 checks, takes about a second.

## Why

RTO2's core sends **state, never code**: the receiver supplies an object of its own
installed class, reconstruction is inert, and bind and activate are separate steps.
That is the right design (the older `oorexx_rto` ships method source and runs it on the
receiver; see the note at the end).

A two-process probe of dev3 showed `AlchemyRTO~reconstruct` checked nothing before it
called `rtoImportState`:

| attack | dev3 | dev4 |
|---|---|---|
| envelope for C1:MI-A applied to OTHER:MI-Z | accepted | `RTO_WRONG_TARGET` |
| schema `not.rto/9` | accepted | `RTO_SCHEMA` |
| state changed after capture | accepted | `RTO_DIGEST` |
| an older capture over newer committed state | accepted | `RTO_STALE` |
| state changed and digest recomputed | (no digest) | `RTO_SEAL` when a verifier is given |
| lifecycle after reconstruct | not recorded | `RECONSTRUCTED`, then `BOUND`, `ACTIVE` |

## What changed

- `capture(obj, sequence, committedSequence [, sealer])` adds a SHA-512 digest over a
  canonical form of the envelope (sorted keys, length-prefixed strings) and, with a
  sealer, a seal over that digest.
- `reconstruct(result, target [, verifier])` runs `admit` first: schema, sequences,
  root = `target~rtoIdentity`, not older than the target's `committedSequence`, digest,
  and (with a verifier) the seal.  Each failure raises SYNTAX 93.900 whose text starts
  with its code.  Nothing reaches the target unless every check passes.
- Wire form: `envelope~toWire` (JSON) and `.AlchemyRTOEnvelope~fromWire(text)`;
  `.AlchemyRTOCaptureResult~of(envelope)`.
- Sealers and verifiers:
  - `AlchemyRTOHmacSealer(keyId, keyHex)`: a shared key in one trust domain; it both
    seals and verifies.
  - `AlchemyRTOEd25519Sealer(keyId, privateHex)` on the sender and
    `AlchemyRTOEd25519Verifier~new~trustKey(keyId, publicHex)` on the receiver: the
    receiver can check a seal and never make one.
- `AlchemyClusteredApp~rtoLifecycle` records its state; `rtoLifecycleState` reads it.

A digest without a verifier detects damage, not an attacker (one who recomputes it gets
through; the tests say so).  Between nodes, pass a verifier.

Cost (dev4, measured in plain Rexx, now the fallback only): SHA-512 about 0.3 ms per byte for large states,
HMAC about 0.15 s, Ed25519 about 1 s per sign or verify.  The seal covers the 128-character
digest, so its cost does not grow with the state.

## Tests

```
bash tests/run_tests.sh
```
`send.rex` captures in one process (3 Foreign Runtime checks); `recv.rex` reconstructs in
another and tries every attack above (20 checks, each also checking the provider);
`negative.rex` proves the gate refuses the pure-ooRexx path (2 checks). Inputs: `REPO_ROOT`
(the estate repository), or `CRYPTO_DIR`, `RUNTIME_REFERENCE_SRC`, `FOREIGN_RUNTIME_SRC` and
`FOREIGN_RUNTIME_LIB` one by one; a missing one is a failure. Passed on ooRexx 5.3.0.

## Not changed

`RTO2CountJob.cls` (the qualification job) is copied unchanged.  The grid's RPC, XTP and
queue paths are not touched or tested here.

## The older oorexx_rto

`packages/oorexx_rto` (RTOSerializer, RTOSecurityManager, wire label `oorexx.rto.v2`)
rebuilds classes from method source sent by the sender.  Probed on 24 Nov: shipped
`init`, leaf and superclass methods all ran `address system` on the receiver with
RTOSecurityManager supplied; no digest is checked.  Do not point it at an MU.  NotNotes
uses RTOSecurityManager and needs its own check.
