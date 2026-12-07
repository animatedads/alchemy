# Dev3 — estate integration boundary and continuation

Architecture: Tom Dyer. Implementation and research: ChatGPT.
Snapshot: 2026-12-07, Alchemy main 5cfc7f7095c334373ec2c3100fa0e1c6e1deae65.
Read-only sphere checks: cornerman (dev7), memory-fabric (0.7), storage-fabric (0.3). No lane requests or programme missives at reading. No external publication in this increment.

## Exact shared zoning dependency

`vendor/storage-zoning/StorageZoning.cls` is the byte-exact copy from
`packages/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning/StorageZoning.cls` at the above head.
SHA-256: 2f16a6ce055505b1b55e59746a2119cdd54d5b2c54ea78b97b3b516ca7f94b87
(confirmed against Git and the memory-fabric zoning sphere). That candidate pins Storage source at 700a8567cf5371031eaf95a3ba543bfa6ebd3559.

The standalone package includes this exact dependency to run qualification without the whole estate. The production application must resolve the single canonical class and inject the current Security Manager-owned StorageZoneBook, not initialise an independent book, duplicate role grants or derive countries from a model answer. Use the authority's current immutable policy and actual endpoint/route IDs. The old dev1 coarse-zone routing projection is a discovery/filtering convenience; the exact country/digest gate is additional and may be more restrictive. It never broadens that earlier gate. The canonical supported country set separates GB, EU, CH, NO and other territories.

Sphere evidence:
- `arch.memory-fabric.zoning`: one shared StorageZoneBook, digest-bound refs and derived policy intersection, unknown/expired endpoints denied, provider and workspace footprints, exact selected socket and role scope.
- `arch.storage-fabric.integration-boundaries`: Job-to-Node owns placement, Queue Fabric owns delivery, Storage owns durable data semantics, Access Control and Security Manager own authority.
- `arch.storage-fabric.provider-capability-security`: signed URLs and provider session IDs are secret-bearing or private; keep out of generic checkpoint and logs.
- `cornerman.secured`: existing CORNERMAN.MCP and CORNERMAN.WEB; fixed protected methods, deny-all package manager, short-lived one-use sensitive-action ticket, account role and epoch re-check.
- `cornerman.opinion`: only ESCALATE/BUDGET, SHA-256-bound worked-over packet, 15-minute quote, independent underlying family, human-confirmed billed send, testimony not fact.
- `cornerman.files`: opaque file ID + tenant/purpose; no caller path or URL, no file bytes in Wire/MCP response; sealed state-root private file store pending Storage Fabric production custody qualification.
- `cornerman.vault`: by-key scope is currently tenant/provider; account-instance binding and provider-private continuation capability store need migration/qualification.

## Executable classes

| Class | Contract | Status |
|---|---|---|
| CmProviderDataRef | stable trusted data ID + strict sha256 digest | implemented |
| CmProviderBinding | opaque artifact, text/audio materialisation, private approved URL/bucket/upload/location/job-id binding with source digest binding where appropriate | implemented |
| CmAdapterCatalogue | load exact service+task recipe; reject unknown catalogue verbs, duplicates and malformed rows | implemented |
| CmProviderIntentCompiler | project operation to method/path template, case-sensitive native field map, credential scheme, encoding, typed data bindings | implemented; offline |
| CmProviderContinuationCompiler | typed poll intents for four asynchronous protocols. No raw URLs or accidental deletion-as-cancellation | implemented; offline |
| CmProviderStatusMapper | exact-case response status translation to PENDING/READY/FAILED/AMBIGUOUS | implemented; no arbitrary text or job ID passthrough |
| CmProviderZoneGate | checkIntent, check, checkResult against current authority book, exact footprints and digest/lineage | implemented; real shared zoning class with synthetic authority |
| CmProviderJobState | guarded phase transitions, attempt matched completion, ambiguous billing hold, staged/verified result gates | in-memory reference only; not durable or connected to a transport |

Submit recipe records are in adapters.psv; 14 service-specific projections, including eight non-opinion specialist surfaces and four opinion variants (plus TTS and translation). The recipes have exact-case field names, not blindly OpenAI-style chat requests. Only an approved deployment mapping can translate canonical user language tags into provider model-specific parameters (e.g. en-GB -> en for an ISO-639-1 endpoint). Treat mapping as a capability, not a licence to downgrade dialect requirements. Some provider optional models/features are deliberately excluded until a distinct contract is qualified, including custom Azure Speech models, AWS custom language models, diarization and advanced speech formats. A default behavior is not proof of a pinned model revision; the operator must qualify that exact service/version/default tier. Unqualified identifier formats (e.g. slash-containing resource IDs) are refused rather than interpolated. Current recipes are a strict representative subset of the 77 external documented services, not complete live adapters.

Native body fields are a case-sensitive ooRexx Table. A worker must serialize concrete primitive/array/table fields according to the approved version, and resolve CmProviderBinding objects only by the approved provider-private materialisation seam; they are not on-wire JSON objects. The compiler does not read, encode or transmit material. Endpoint ID is a typed registry identity, never a URL. Azure Location and AssemblyAI job ID only resolve behind the private broker; a raw URL is not accepted as a binding. AWS polls its originally fixed job name using SigV4. No adapter follows a redirect or user-supplied location. Cancellation is unimplemented on all four batch recipes; deleting a record is not a cancellation guarantee.

## Trusted integration and security boundary

1. Protected server validates real authenticated principal/tenant, purpose, policy and data classification, intersects every source's current digest-bound policy via Storage authority; uses Job-to-Node placement and actual provider/workspace/route chain, including control/backup/support/subprocessor footprints. Do not infer these from URL, country label or IP.
2. Store immutable operation spec, deployment/account/revision, confirmed quote, artifact digests, signed authoritative tariff and grade evidence, expected footprint and model ID. Construct requests privately from the projected contract. Exact scheme/body/URL serialization must be pinned to the approved contract. Require the actual compiled ENDPOINT_ID in the route footprint (`checkIntent`).
3. Existing Cornerman user channel confirms only through its secured dispatcher, scoped capability, role and one-use sensitive-action ticket. No MCP user-confirmation verb. For second opinion use existing protected OPINIONPREPARE, OPINIONSEND and OPINIONSTATUS with OPINIONCONFIRM on WEB. Any new specialist surface names require formal addition to the existing role catalogue, gateway action maps and tests, not a claim these methods already exist.
4. A production authority implements `zoneBook` and `admitPhase(jobId, phase, selectedRoute)` from the authorised account, quote, deployment, permission revision, node incarnation, policy/evidence expiry, selected socket, and reservation. The local tests use a fixture authority; no method grants or Security Manager binding implemented here. Prior to any network byte, reserve maximum outstanding cost and consume one authorisation transactionally with journal commit; the reference state class is not a durable transaction. Retain exact job/operation/attempt IDs in the provider-private scope. Do not reuse booleans supplied by clients.
5. Real transport should use the estate HTTPS/TLS, JSON streaming/multipart, Foreign Runtime crypto/acceleration and Secret Broker or Cornerman vault. Never implement AWS/OCI signatures ad hoc or expose their keys. Scoped secret leases short-lived; private locations are provider-private capability records bound to tenant/account/deployment/job and exact digest where applicable. Validate actual destination host/port/path and DNS/TLS network policy, query values/region, scope redirects and callbacks. Ensure complete footprint of all exposures; check actual path and reverse control path for each phase. The fixture gate verifies a supplied authoritative footprint, but cannot discover hidden provider hops itself.
6. Call the guarded phase transition before submit/poll/collect/cancel; repeat custody and role admission before collecting/accepting actual result. For sync, provider response is READY, for async poll status only READY when the known provider status indicates completion. READY is never VERIFIED. Stage result as a new immutable digest-bound reference, derive output policy through StorageZonePolicy~derive and register it in the current book under the correct authority; verify result source lineage, schema and quality. The result check refuses a missing or widened policy, even when the selected endpoint is compliant. Publish only after verifier and secured write commit. Do not treat a verified transcript or second opinion as fact without adjudication.
7. Ambiguous submit/cancel means UNKNOWN_BILLING; never blindly resend. Reconcile usage and request ID with provider-private ledger; cancellation/validation failure does not imply no charge. Persist state transitions durably; crash during SUBMITTING is UNKNOWN_BILLING after recovery. Worker outcome signals require internal trust, not raw provider text. An unresolved phase may need operator intervention rather than replay. Retire secret leases, purge under normal tenant retention, and record only bounded non-secret status in generic logs.

## Remaining production gates

The executable code is entirely offline and does not perform live authenticated calls. Still required: production secured method binding and account-instance vault migration, durable atomic quote/reservation/attempt journal with crash and concurrent recovery tests, provider-specific transport serialization and bounded response extraction/streaming/asset collection, private secret capability lifecycle, live selected-socket and authority attestation wiring, integration with current Cornerman dev7+ baseline tests and qualified synthetic provider accounts. No actual billable operations, account credentials, real provider benchmarks, tariff claims or deployment qualification. Provider recipe status is PROJECTED_NOT_LIVE; 79 entries remain the discovery count.

Qualification in this release: 45 original routing checks + 10 API-reference checks + 64 new dispatch checks = 119 assertions. Expected suites and dependency hash checked; JSON/Markdown parity regenerated. ooRexx 5.3.0 r13196.
