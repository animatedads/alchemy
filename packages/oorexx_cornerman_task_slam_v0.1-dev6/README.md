# Cornerman Task SLAM v0.1-dev6

Architecture Tom Dyer. Implementation CHATGPT. dev2 fixes: Claude (Opus 5.5), Cornerman chat (REQ-00012503). This additive candidate implements the plan and step transition engine from the v0.3 specification. It leaves Cornerman core dev22 unchanged.

## Implemented

TaskSlam.cls provides propose, seal, claim, renew, expire, submit, verify and reconcile operations. It validates dependency graphs, seals the plan and test template hashes, binds rendered AlchemyTest forms to attempt and build identity, checks evidence bindings, rejects stale fences and revisions, and replays an authenticated journal. A human must seal a plan and reconcile an uncertain external effect. Budgets are conservatively charged on claim and retained across revisions. Revisions invalidate previous passes. Running, awaiting-verification and uncertain work must be resolved before a revision can seal.

The service has no shell calls, network calls or independent durable store. It requires host adapters. The included test adapters are in-memory fixtures and provide no production security or durability. This release is a domain engine, with 48 passing fixture checks on ooRexx 5.3.0 r13938. Grid, Record, Security Manager, live AlchemyTest, provider metering and Wire integration remain to be qualified.

## Host contract

Construct TaskSlam with task ID, journal, authority, evidence reader, clock and ID source. The host must bind all adapters to the authenticated tenant and task. All methods below are proposed adapter contracts.

- journal~readVerified(task) returns ordered records after checking their signatures, sequence and scope. journal~append(task, expectedSequence, event, context) atomically checks the sequence, authenticates and signs the record and appends it. Return false on a concurrent update. Persist the exact event and its result together. Map this to Cornerman Record after confirming its published interface.
- authority~allowed(context, operation, requestHash) checks method-level roles and scope. authority~human(context) checks a human principal. authority~actor(context) returns the authenticated stable actor ID. authority~independent(context, otherActor) checks the required planner and worker independence, including model identity. Context comes from the authenticated Cornerman host and must never be constructed from model-supplied fields.
- evidence~artifactExists(sha256) verifies the submitted immutable artefact is available in the authorised tenant store. evidence~readVerified(reference) authenticates the AlchemyTest source, obtains the original result bytes, verifies their SHA-256 and parses the schema. Return nil on missing or invalid evidence. Return a directory with SCHEMA, TASK, STEP, REVISION, ATTEMPT, BUILD_SHA256, FORM_SHA256, RESULT_SHA256 and VERDICT. Enforce the sealed stage criteria in the reader. Do not accept worker-supplied verdicts as verified evidence.
- clock~seconds returns trusted, nonnegative whole seconds in decimal. The host must handle clock rollback safely.
- ids~make(taskQualifiedRequestId, purpose, ordinal) returns a stable ID of at most 80 permitted characters. Adapt ShRequestIds with a provisioned key and distinct purposes. IDs and fencing values do not confer authority.

Install and verify the Foreign Runtime OpenSSL crypto provider at the production host boundary. TskData uses Crypto v0.8.6 SHA256. The host must validate UTF-8 and reject malformed, duplicate-key or oversized input before constructing directories. The canonical encoder accepts directories with ASCII alphanumeric or underscore keys, dense arrays, strings and null. Scalar values are encoded as strings. This is a restricted canonical JSON profile, not a general RFC 8785 implementation.

## Requests

All requests contain OP, REQUEST_ID and EXPECTED, the journal sequence. The authenticated context is supplied separately to execute. A repeated request with the same ID, actor and content returns its recorded answer. Conflicting reuse is refused. get(context) returns an authorised copy of the projection and history.

- PLAN.PROPOSE takes PLAN with REVISION, PARENT_HASH, SCOPE, BUDGET and STEPS. Each step contains ID, DEPENDS, BUDGET, MAX_ATTEMPTS, LEASE_SECONDS, MAX_SECONDS, EFFECT, TEST_TEMPLATE and TEMPLATE_HASH. EFFECT is INTERNAL or EXTERNAL. The template contains {TASK}, {STEP}, {REVISION}, {ATTEMPT} and {BUILD_SHA256}. Its hash covers the exact template bytes. A new revision names the active plan hash as its parent.
- PLAN.SEAL takes PLAN_HASH from the proposal response. Human authority is required. The host may apply a stricter approval policy.
- STEP.CLAIM takes PLAN_HASH, STEP and RESERVE. The response includes ATTEMPT, FENCE and EXPIRES. RESERVE and BUDGET are integer units defined by the host. Charge the reservation before dispatch.
- STEP.RENEW, STEP.EXPIRE, STEP.SUBMIT, STEP.VERIFY and STEP.RECONCILE take PLAN_HASH, STEP, ATTEMPT and FENCE. Submit additionally takes BUILD. Verify takes EVIDENCE_REF. Expire records a failed internal attempt or an uncertain external attempt. Reconcile requires human authority, SAFE_TO_RETRY=YES and an EVIDENCE_REF recording the decision.
- Verification checks the exact rendered form, result identity, build digest and verdict. An external step with a failed test becomes UNCERTAIN until a human reconciles it. A lease cannot be renewed beyond MAX_SECONDS from its start.

## Qualification and limits

Run `rexx tests/acceptance.rex` with this package and Crypto v0.8.6 src on REXX_PATH. The acceptance test uses synthetic evidence and trusted fixtures. It exercises replay, dependency cycles, role denial, budget refusal, fencing, binding mismatch, failure and retry, external uncertainty, amendment history and bounded renewal.

The production host must enforce provider spend at dispatch, reconcile actual usage, protect secrets, apply data-zone policy and perform secure artefact retrieval. This candidate does not yet implement the resident grid wrapper, web views, automatic budget settlement, Moveprovider export, a signed Record adapter or live AlchemyTest dispatch. These are integration work. No production deployment is claimed.

## dev2 (18 Dec 2026, Claude (Opus 5.5), Cornerman chat)

Every comparison of an identity, hash, status, operation or verdict is now exact (== and \==). ooRexx = is a loose comparison: it strips blanks and compares numerically when both sides are numbers, so in dev1 actor 01001 could submit on the lease of actor 1001, and request ID 07 was refused as a reuse of request ID 7. Numeric comparisons (budgets, times, counts) are unchanged. tests/identity.rex holds the six checks. Nothing else changed; review points R1-R4 of REQ-00012503 remain open.

## dev3 (18 Dec 2026)

Based on published dev2 and the review in REQ-00012503. Strict identity comparisons and their six regression checks are retained.

- Bootstrap with `.TskCrypto~install` before creating a TaskSlam. SHA-256 requires a COMPLETED crypto.sha256.digest/1 receipt from foreign.openssl.crypto. A missing provider or fallback fails closed. The host must provision the Foreign Runtime and OpenSSL bridge.
- Canonical record hashes are `c1:` followed by SHA-256 of the bytes `c1:` plus the canonical record. Raw artefact, template, form and result SHA-256 values remain untagged to match AlchemyTest. Verified dev2 journal requests can replay their original untagged hashes. Existing sealed plan references remain valid.
- STEP.RECONCILE accepts OUTCOME=DONE with BUILD and EVIDENCE_REF. The result must be an authenticated PASS bound to the same attempt, artefact, revision and rendered test. OUTCOME=NOT_DONE requires an evidence reference and human authority. The dev2 SAFE_TO_RETRY=YES form remains supported as NOT_DONE. A human decision is recorded in the signed journal.
- Attempt limits and charged budgets are cumulative across revisions for each stable step ID. Raising MAX_ATTEMPTS requires a newly approved revision. Changing the step ID creates a new step and requires review of the plan change.

Run all three tests in integration.json. They install the real Foreign Runtime provider. Reconciliation uses synthetic evidence fixtures. Live Record, AlchemyTest, Security Manager, grid and Wire integration remain to be qualified.

## dev4 qualification repair

Tests resolve TaskSlam.cls through the declared package REXX_PATH. The runtime library path contains only the pinned foreign runtime and crypto package directories. Architecture: Tom Dyer. Coding and update: ChatGPT.


## dev5 evidence boundary

AlchemyTestEvidence.cls provides TskAlchemyEvidence, a host-facing reader for
TaskSlam. It hashes the original result bytes through the native crypto
provider, checks the authenticated source and schema, validates identity and
digest fields, and requires a host stage-policy decision for PASS or FAIL.
TaskSlam independently checks task, step, revision, attempt, build and rendered
form bindings before changing state.

Provision the following trusted adapters per tenant and task.

- transport~fetchAuthenticated(reference) returns nil or a directory with
  SOURCE, BYTES and SHA256 from an authenticated AlchemyTest receipt. A string
  claiming SOURCE=ALCHEMYTEST is not authentication. The transport must verify
  origin, authorization and receipt integrity before returning it.
- decoder~decodeStrict(bytes) parses those exact UTF-8 JSON bytes into
  case-sensitive directories and arrays. Reject malformed input, duplicate
  keys and excessive sizes, returning nil on failure.
- policy~checkStages(document) checks the sealed request's required stages,
  outcomes and pinned estate identities, returning PASS or FAIL only when
  consistent with the reported verdict. Return any other value to reject.
- artifacts~containsVerified(sha256) checks immutable tenant-scoped storage.

The reader does not dispatch tests, authenticate transport itself, supply a
production JSON decoder or establish stage policy. The host must retain the
original receipt and bind the policy to the sealed form. The tests use
controlled adapters and exercise byte tampering, source, schema, identity,
stage rejection and incomplete results. Live AlchemyTest and resident-grid
qualification remain outstanding.

Run the four Rexx tests and checksum check through integration.json. The
previous dev4 loader repair is retained. Architecture Tom Dyer, code CHATGPT,
dev2 fixes and dev4 diagnosis Claude (Opus 5.5); dev4 code ChatGPT.


## dev6 mailbox evidence

Claude's live checks in REQ-00013189 established that the deployed AlchemyTest
does not yet emit the specified identity and evidence format. Dev5 passed
Autobuilder, but live qualification remains blocked pending that deployment.

TskAlchemyMailbox parses a tenant-scoped authenticated Rasen Falcon reply.
The host mailbox adapter must return SENDER_ID, PARENT_REQUEST_ID and BODY
from the authenticated service, preserving the original bytes. The reader
requires the ALCHEMYTEST sender, a matching order ID, a unique EVIDENCE
trailer and an inline result of the declared byte length and SHA-256. It
rejects missing inline bytes and never opens the remote kept path. Results
above 32000 bytes need a separately authenticated storage transport.

TskAlchemyEvidence now takes the schema from the authenticated trailer. A
schema in the JSON, if present, must agree. The strict decoder and stage
policy remain required host adapters. The mailbox object can be passed as
the evidence reader's transport. The host must authorize the requested
order and bind its result to the task before accepting evidence.

readDisposition returns workflow guidance from an authenticated report.
REQUIRES CLARIFICATION routes to the planner, DUPLICATE requires an explicit
lookup of the original order, and INTERRUPTED and other incomplete outcomes
remain inconclusive. PASS and FAIL still require verified result bytes.
No disposition authorizes a rerun. A new attempt requires a new ID.

Mailbox tests use synthetic reports and do not qualify the deployed service.
Architecture Tom Dyer. Code ChatGPT. Dev2 fixes and dev4 diagnosis Claude
(Opus 5.5). Dev4 code ChatGPT.
