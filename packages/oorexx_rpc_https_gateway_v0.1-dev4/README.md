# ooRexx RPC HTTPS Gateway v0.1-dev4

**RPC service ingress with mandatory trusted authentication**, above the estate's own HTTPS Server. This package is ordinary ooRexx, and neither replaces nor embeds HTTP/TLS, LDAP, JSON-RPC, RPC Service Core, Serialization Selector or Connect Selector.

## Confirmed correction

The dev1 gateway's constructor referenced `.JsonRpcCodec` and `.JsonRpcDispatcher` from a different ooRexx package without having a `::requires` declaration in the gateway's own module. `::requires` in a caller script does not make classes automatically available to independently loaded package scope under ooRexx 5.3.0 r13938. The constructor failed at `JsonRpcCodec~new` until these declarations were added in `src/RpcHttpsJsonGateway.cls`.

## Wiring into the platform

```rexx
/* Exact source roots are supplied by the platform's deterministic package loader.
 * Never let tests/fixtures appear in production REXX_PATH. */
::requires 'https_server.cls'
::requires 'RpcHttpsJsonGateway.cls'

core=.RpcServiceRegistry~new
core~registerMethod('catalog','lookup',catalogObject,'fetch')
core~freeze
engine=.RpcServiceDispatcher~new(core)
/* platformAuthority MUST verify real LDAP/peer identity and HTTPS session. */
gateway=.RpcHttpsJsonGateway~new(core,engine,platformAuthority)
gateway~registry~registerOperation('catalog.lookup','catalog','lookup')
gateway~registry~freeze
server~route('POST','/rpc',gateway,'handle')
```

`platformAuthority~authenticate(request, exchange)` must return a `.RpcHttpsIdentityAttestation` derived from the authenticated peer/session, or `.nil`; `authorizeOperation(identity,service,operation,exchange)` must return **exactly** `.true`. Only operations explicitly registered in the frozen RPC Service Core and gateway publication are accessible; callback entries are rejected from synchronous JSON-RPC ingress. Notifications do not prove delivery or execution; client retries remain a separate authorized decision.

## Runtime checks, r13938

With the ooRexx 5.3.0 r13938 runtime installed and exact package roots resolved:

```sh
export OOREXX_RPC_CORE_SRC=/installed/versioned/rpc-core/src
export OOREXX_JSON_RPC_SRC=/installed/versioned/json-rpc/src
sh tests/run.sh
```

`tests/run.sh` automatically uses the accepted portfolio roots under `${REPO_ROOT}` when the two versioned source roots are not explicitly exported. It rejects absent dependencies and pre-r13938 interpreters. The `tests/fixtures/https_server.cls` file supplies **only** HTTP object test doubles for an isolated invocation test; it must never be deployed, placed on production `REXX_PATH`, or interpreted as an HTTPS/TLS qualification.

For the production HTTPS server, the package also requires the correct Foreign Runtime and private-CA/trust configuration, satisfied by the platform's own HTTPS deployment. No live TLS, LDAP or RTO2/MI placement is qualified by this source-only cut.

See `docs/ESTATE_EMULATOR.md` and `docs/SECURITY.md`. Checksums: `MANIFEST.sha256`.

## Compatibility qualification and estate runtime
Autobuilder currently has r13762. This maintenance cut accepts its r13762 interpreter for compatibility testing while **r13938 is the required estate target verified locally from the supplied .deb**. A successful r13762 test does not mean the remote host was upgraded, and a failed test does not authorize bypassing native runtime acceptance. Set `OOREXX_TEST_MIN_REVISION=13938` when executing on the actual emulator MI or supported deployment host.

## Test evidence label correction (dev2r2)
The native gateway test suite prints the actual interpreter from `rexx -v` and now uses a revision-neutral PASS label. The previous dev2r1 tests passed on Autobuild r13762 but its final line incorrectly included `r13938` as fixed text. This was a reporting defect, not an execution failure; local r13938 remains separately verified.

## Dev3 batch admission ceiling

`RpcHttpsJsonGateway~new(serviceRegistry, dispatcher, authority, maximumBytes=262144, maximumBatchEntries=64)` rejects an authenticated JSON-RPC batch whose top-level array has more than the configured entries (HTTP 413, no operation invoked). Permitted range: 1..4096. The default 64 operations is independent of the encoded request-byte limit. Valid batches at the limit use the unmodified JSON-RPC dispatcher, so each operation receives independent authorization; a batch is **not** one atomic transaction. Malformed JSON, empty arrays and ordinary single requests retain the existing JSON-RPC behaviour.

This check deliberately runs **after** transport/session authentication: untrusted clients cannot cause full parsing of unauthenticated large batches. The JSON document is decoded once for cardinality admission and again by the upstream protocol dispatcher. This trades bounded parsing work for a simple compatibility seam without modifying the upstream codec. Production network request-size cap remains required.

## Session binding validation

The gateway rejects blank authenticated identities and missing or blank request IDs and peer addresses. Matching empty fields cannot establish session binding. TLS generation must be present and match the request. Authority verification remains mandatory.
