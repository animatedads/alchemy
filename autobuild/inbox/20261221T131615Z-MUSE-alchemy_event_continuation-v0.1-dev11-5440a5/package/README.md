# Alchemy Event Continuation v0.1-dev11

Architecture and fixed-nudge contract by Tom Dyer. Implementation dev1–dev9 by
ChatGPT; dev10–dev11 by Muse (Meta Muse), taking over the thread at Tom's
direction after dev9 failed autobuild.

Native ooRexx watches a predicate, journals an event and publishes through an
explicit result sink. A browser may lease the fixed nudge after a publication
receipt. Completion requires a separate mailbox-read acknowledgement.

## What dev11 changes

Tom's ruling on dev10: the SHA should use the crypto class, as it has the
Foreign Runtime accelerator — and crypto.cls provides a native fallback
already. Dev11 therefore deletes dev10's pure-ooRexx SHA-256.
`ContinuationDigest~sha256Hex` delegates to `.SHA256` from
oorexx_crypto_v0.8.7 `crypto.cls`, full stop: when the host has installed
the Foreign Runtime provider, digests run on the accelerator; when it has
not, crypto.cls's own native implementation computes them. There is no
package-local substitute and no silent fallback of ours — the core now
requires crypto.cls, and if it cannot be loaded the core cannot be loaded
(Error 43.901, verified). `ContinuationDigest~providerReport` and
`store~journalIntegrity` report the engine, whether the Foreign Runtime
accelerator is installed, and the stream provider id (populated only for
promoted incremental streams; journal records take the one-shot path).
Installing the accelerator remains the host's authority, via
`CryptoForeignRuntimeInstaller`; integration.json puts crypto, runtime
reference and foreign runtime on the autobuild REXX_PATH so that choice is
available there. Digest values are unchanged: SHA-256 is SHA-256, so dev10
journals verify under dev11 and vice versa.

Dev11 also completes dev10's assert fix honestly. Dev10 made asserts raise
in its two new suites, but the five inherited suites still ended asserts
with `exit 2`, and the static check passed on the raise marker appearing in
header comments. All seven suites now raise, and the static check inspects
the assert routine body with comments stripped. No hidden failures were
exposed: all suites pass with genuinely fatal asserts.

## What dev10 fixes

Dev9 failed autobuild with Error 97.1: Object "RESULT" does not understand
message "[]=" in `src/ContinuationEvidence.cls` line 19. ooRexx uppercases
names, so a variable called `result` IS `RESULT`, and a message-send statement
such as `result['schema']='...'` assigns its absent return value to RESULT,
dropping the variable; the next line then sent `[]=` to the string "RESULT".
Dev10 renames the variable to `envelope`. No source file may use `result` as a
variable again; the static suite enforces this.

Two further defects were hidden by the test harness. Every suite's assert
routine ended with `exit 2`, but EXIT inside a `::routine` returns from the
routine in ooRexx and does not terminate the program, so asserts were
non-fatal and failures printed FAIL above a PASS line. Dev10 asserts raise,
with a syntax handler printing the line and condition. Making asserts fatal
exposed a real contract disagreement in test_core: an exact mailbox-read
acknowledgement by the receipt owner after completion was refused, because
completion ends the lease. Dev10 makes that retry idempotent, matching the
sphere's exact-reference idempotence invariant; a foreign owner is still
refused.

## Journal integrity chain

Every journal record appended since dev10 carries a trailing `|#<sha256>` digest
over the previous digest and the record bytes, starting from a genesis digest
of 64 zeros. Replay verifies each digested record before applying it and fails
closed — raising syntax 93.900 with the line number — on a digest mismatch
(tampering) or on an undigested record after the chain has started (including
a torn final write truncated inside its digest). Legacy records without
digests are accepted only before the chain starts, so a dev9 journal upgrades
in place: its prefix replays as legacy and the first dev10 append starts the
chain. `store~journalIntegrity` reports chain state, head digest,
verified/legacy record counts and the digest provider (see dev11 above).

Digests are computed by the estate crypto class and tested against NIST
known-answer vectors through that class in test_integrity. The chain
detects change; it authenticates no
writer and confers no authority. It does not cover the legacy prefix of an
upgraded journal, and it is not a substitute for fsync/transactional storage
qualification: a crash can still lose the last append entirely, which replay
then simply does not see.

## Unread-result escalation

P records now carry the publication time in ContinuationClock/1 seconds. A
published result that remains without a mailbox-read acknowledgement for at
least the escalation threshold (coordinator-configured, default 3600 seconds)
is escalated exactly once: an X record is journalled, `escalatedAt` is set,
and the event is returned by `escalateUnread` / listed by `escalatedEvents`.
`tick` escalates using the coordinator threshold. Read, completed, dead and
unpublished results never escalate; results published before dev10 have
unknown publication time (0) and never escalate on age alone. The core sends
nothing: acting on an escalation — re-nudge, reroute, operator alert — remains
the caller's authority, as does any Rasen Falcon message.

## Evidence and recovery

E3 records preserve the observation time in ContinuationClock/1 seconds.
Historical E/E2 records have time 0 (unknown). The
ContinuationEvidencePublisher uses oorexx_crypto_v0.8.7 to hash canonical
EVC1 bytes and passes an envelope to an injected transport. The envelope
contains the watch ID, event ID, target, configured message, time, canonical
hex and SHA-256. `ContinuationEvidencePublisher~verify` recomputes the digest
from the canonical bytes and fails closed on missing fields, malformed hex or
mismatch. The message is configured text; the file predicate currently
records its boolean firing, with no independent external evidence capture.
The hash provides integrity checking and confers no authority.

A new lease clears the previous nudge receipt, including when the same owner
reacquires an expired lease. The transport must authenticate target routing and
deduplicate event IDs across a crash between external publication and P.
Mailbox-read authority must be independently verified in a production adapter.
The demo sink and HTTP read route are local mocks only.

## Tests

Set REXX to the native ooRexx executable and CRYPTO_REXX_DIR to the exact
oorexx_crypto_v0.8.7/src directory, then run `sh run_tests.sh`. Crypto is
required for every suite since dev11; missing crypto fails closed before
any test runs. Autobuilder supplies ALCHEMY_REPO_ROOT for the pinned Crypto
path, and integration.json declares the crypto, runtime-reference and
foreign-runtime REXX_PATH entries with require_entries.
The suite covers native watch policy, publication, read gating, SHA-256
vectors, journal integrity (tamper, torn write, undigested append, legacy
upgrade), unread escalation boundaries, envelope verification, replay and
lease receipt reset. Asserts are fatal. Static checks alone do not qualify
native execution. Dev8 PASS is recorded in
`autobuild/receipts/20261212T100437Z-CHATGPT-event-continuation-dev8-780efd41.json`.
Dev9 FAIL is recorded in its autobuild receipt of 20 December 2026.
Dev10 was submitted to Autobuilder on 21 December 2026. Dev11 requires its
own receipt.

## Browser demonstration

Set REXX, ALCHEMY_HTTPS_REXX_DIR, ALCHEMY_EVENT_RUNTIME_REXX_DIR,
ALCHEMY_HTTPS_BRIDGE_DIR, ALCHEMY_TLS_CERT and ALCHEMY_TLS_KEY. Place the
matching upstream ooRexx/WASM assets listed in assets/README.md in assets/.
Run `sh run.sh` and open https://127.0.0.1:8765/. Register the watch, create
the flag, and observe the dummy conversation. The demo uses loopback TLS and
a local mock mailbox. Browser/WASM qualification remains separate.

## Delivery and remaining work

Submit via the canonical Git Autobuilder script when a Git checkout is
available. The GitHub Git Data fallback stages package contents before
ready.json on an autobuild-submit branch. Acceptance requires a PASS receipt.
The sphere (v0.6) is published through integration.json and requires Gopher
indexing. Authenticated Rasen publication and read status, principal/platform
routing, escalation transport, durable transactional storage (fsync/torn-write
qualification at the provider), real browser control and Grid MI failover
remain unqualified. No live action authority is implied.
