# Alchemy Event Continuation v0.1-dev9

Architecture and fixed-nudge contract by Tom Dyer. Implementation by ChatGPT.

Native ooRexx watches a predicate, journals an event and publishes through an
explicit result sink. A browser may lease the fixed nudge after a publication
receipt. Completion requires a separate mailbox-read acknowledgement.

## Evidence and recovery

E3 records preserve the observation time in ContinuationClock/1 seconds.
Historical E/E2 records have time 0 (unknown). The optional
ContinuationEvidencePublisher uses oorexx_crypto_v0.8.7 to hash canonical
EVC1 bytes and passes an envelope to an injected transport. The envelope
contains the watch ID, event ID, target, configured message, time, canonical
hex and SHA-256. The message is configured text; the file predicate currently
records its boolean firing, with no independent external evidence capture.
The hash provides integrity checking and confers no authority.

A new lease clears the previous nudge receipt, including when the same owner
reacquires an expired lease. The transport must authenticate target routing and
deduplicate event IDs across a crash between external publication and P.
Mailbox-read authority must be independently verified in a production adapter.
The demo sink and HTTP read route are local mocks only.

## Tests

Set REXX to the native ooRexx executable and CRYPTO_REXX_DIR to the exact
oorexx_crypto_v0.8.7/src directory, then run `sh run_tests.sh`.
Autobuilder supplies ALCHEMY_REPO_ROOT for the pinned Crypto path.
The suite covers native watch policy, publication, read gating, SHA-256
vectors, replay and lease receipt reset. Static checks alone do not qualify
native execution. Dev8 PASS is recorded in
`autobuild/receipts/20261212T100437Z-CHATGPT-event-continuation-dev8-780efd41.json`.
Dev9 requires its own receipt.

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
The sphere is published through integration.json and requires Gopher indexing.
Authenticated Rasen publication and read status, durable transactional storage,
real browser control and Grid MI failover remain unqualified. No live action
authority is implied.
