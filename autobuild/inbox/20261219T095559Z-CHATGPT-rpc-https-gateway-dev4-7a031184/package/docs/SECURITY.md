# RPC HTTPS ingress security contract

- The HTTPS server **must** attach trusted `HttpExchangeContext` from the actual accepted TCP/TLS session, not a client header. `RpcHttpsJsonGateway` rejects missing context, non-TLS requests and session-bound mismatches (request ID, peer address, TLS generation).
- `RpcHttpsIdentityAttestation` is a local evidence object returned **only** by a trusted authority that has already verified principal identity with the estate's LDAP and private-CA trust sources. Public constructor availability is not evidence of actual authentication.
- The authority's `authorizeOperation` decision must be `.true` for each published method invocation, including each batch element. An exception or non-true decision rejects execution with a JSON-RPC fault; authenticate failure returns HTTP 401.
- The body is bounded; content encoding other than identity is rejected; unknown published methods and callback operations are not exposed via JSON-RPC HTTP.
- No X-Forwarded-For or claimed user/role header is authentication. A TLS-established connection alone is not proof of LDAP identity.
- A service error must not leak implementation backtraces, passwords, or runtime paths. Secret-bearing diagnostics remain off by default.
- Negative tests cover forged identity headers, stale request/peer/generation evidence, authorization faults, malformed JSON and mixed batches. **They are isolated object tests**, not proof of live CA, TLS, LDAP or emulator deployment.


## Batch cardinality and work amplification (dev3)
The request-byte ceiling alone was insufficient to bound the number of service calls triggered by one POST. The new `maximumBatchEntries` ceiling uses the existing JSON-RPC decoder to count only the **top-level** request array. An oversized batch is rejected with HTTP 413 before any target invocation or per-operation access checks, so there are no partial effects from that rejected batch. A normal (within-budget) JSON-RPC batch can have independent partial successes/failures and must not be treated as a transaction. For unauthenticated clients, the authentication gate remains earlier. Host-side connection and worker admission, application quotas, replay control, response size limits, and timeouts remain separate responsibilities.

## Session binding completeness (dev4)

Blank identities, request IDs and peer addresses are rejected even when the corresponding fields match. A TLS generation must be present. These checks supplement the trusted authority and do not establish LDAP authentication independently.
