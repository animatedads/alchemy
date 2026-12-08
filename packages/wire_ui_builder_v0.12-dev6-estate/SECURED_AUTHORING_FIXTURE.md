# Dev6 — secured authoring milestone, 2026-12-08

This is an opt-in trusted host integration surface and a private executable
fixture. It does not alter the production stack, the existing loopback
launcher, compiled Studio package, WIRE-UI/0.1 or WIRE-UI-DESIGN/0.7.

## Tested boundary

The host constructs one concrete Builder application for a disposable project
and wraps it in WireUIBuilderSecuredSurface (AlchemyObject SECURE_READY). It
registers only two protected methods in SecuredSurfaceRegistry, pins the exact
project scope and configures the central AuthorizationConfiguration. The
sealed ingress receives finite scalar argument mappings:

| Semantic action | Protected method | Ordered fields |
|---|---|---|
| DESIGN.COMPONENT.DRAFT | DRAFTCOMPONENT | renderedRevision, artifactId, publishVersion, primitive |
| DESIGN.PUBLISH | PUBLISHRELEASE | renderedRevision, releaseId, releaseVersion |

Both routes require data evidence (dataRequired=true), explicit zonal
authority, and independent grants. One cannot borrow the other role.
The adapter reconstructs the UI_ACTION using trusted application, session,
access point, view and instance. It retains the original renderedRevision,
calls application~receive rather than bypassing Server checks, and projects
only a detached table with ok and code. A successful central checkpoint may
return a denied inner business result; callers must check both. Unconfigured
routes or methods fail closed. Do not expose raw application/surface or role
configuration objects to the transport.

The exact central test identity, resolver and StorageZoneBook evidence
provider patterns from test_zonal_authorization.rex are reused solely in the
private test. The fixture has synthetic identity/endpoint/data references
and a disposable in-memory project. It does not attest production data
placement, authentication, project digest resolution, or live transport.
Actual authorization and protected method checkpoint are estate code;
actual authoring, revision enforcement and publication are Builder/Server code.

## Exact source closure

Git main observed at 06faac695e159e1d4560da9b034db00e869a5e2a; local source
blobs matched Git. ooRexx 5.3.0 r13196 Linux archive SHA-256
8add57fd2463403c9e91f3f49856e3f61b34753938abab3a617fc8063d2df4ae.

| Package | Git tree identity |
|---|---|
| alchemy_secured_dispatch_v0.1-dev6 | 34cb0ef20dd146814e9466e3d2196f8a8f5dc764 |
| oorexx_access_roles_v0.1-dev3 | 534ff0f3eb697f4266038f96a2347695a249c11a |
| oorexx_access_permissions_v0.2 | 0150fead4866524705e46d8f92e0aa38e91f7662 |
| alchemy_objects_v0.8 | 11a892636bed2aeaa568e78f8a65a705dc3c8c7b |
| oorexx_crypto_v0.8.5 | fa6762f0dc984766a8c20b8811b1b30afdabb4fa |
| runtime_reference_v0.4 | 8d00502d6017745909a493d41bd3763ce71da1c4 |
| oorexx_foreign_runtime_v0.22.6 | 8fd821ee55e4c67f9bca07defccab8e7465feeb8 |
| institutional_policy_v0.8 | 414301770cd99911cd7c979138820f325e3d64de |
| security_effect_v0.14 | cbb10c05d7e2689a85a60388bb6d2899fc24d4ab |
| wire_ui_server_v0.17 | 1f12ca308adc52c42d1b426744dd9646fdf3b03c |
| oorexx_queue_fabric_v0.9-dev6 | c76e14dfe6b5e099a5150b8f874e5bdc827008c4 |
| oorexx_memory_fabric_xtp_candidate8 | 1e3ab85f5508a1911c2017f2a823674ff1845183 |

Foreign Runtime native libforeign_runtime.so recovered from the exact
Library archive and verified against Git blob 9b0f6706e893a87128da1a19ebdfc90b7a5cf62a;
foreign.cls matched 274655ad683c94e8a517aaa68d2b318590c0e0fc.
Crypto native compatibility library matched Git blob
391a78f31cc7dfc5acc7a28a1a4faea58bb5225a.
Server 0.17 is intentionally the current Git package for this protected action
fixture, distinct from the two 0.17.1 editions used for dev5 browser checks.
Memory candidate8 is the EXACT zoning dependency pinned by central dev6;
candidate11 must not be silently substituted.

## Reproduction and qualification

Provision the pinned Git packages and interpreter, then run
`ALCHEMY_REPO_ROOT=/path/to/alchemy OOREXX_HOME=/path/to/ooRexx bash run_secured_authoring_tests.sh`.
Native provider verification uses Secured Dispatch's own with_crypto_provider.rex;
it fails if the native provider falls back. The separate process tests pure
ooRexx. Native result: 74 completed, 0 failed (42 SHA256, 1 SHA512, 31 SipHash128).
Both actual component draft and compiled publication pass, along with
anonymous/wrong-project, forged fields, revoked role, suspended account,
foreign execution route, stale UI revision, unknown route and package-level
direct gateway denial. See the two VALIDATION_DEV6_SECURED_* transcripts.

The core/offline Web gate remains independent of this fixture.
The prior dev5 receipt is PASS and published tree b88b7b3d570509a20363dca93c95096d7206a3fa.
This candidate's own Autobuild receipt must be checked separately.

## Remaining acceptance

Before a deployed authenticated Builder, the trusted host must authenticate
and zone-admit the session before any bootstrap or view/definition/source
disclosure; resolve actual data generations/digests and verified ingress,
execution, provider/workspace, forward and reverse routes; translate the
existing Wire message to the finite ingress arguments without replacing its
original revision; and protect the remaining semantic actions and all reads.
Do not route unsupported actions to the legacy anonymous application.
Initial snapshots, resync, release data and SOURCE are not admitted by this
two-operation fixture. No live gateway/HTTPS/WSS or actual browser security
qualification has run. Keep WEB-READINESS and authenticated field gate open.

### Autobuild transport / fixture-path correction

The first immutable dev6 submission (20261208T131435Z-CHATGPT-wire-ui-builder-v012-dev6-160d30,
ready 8bfdb79c05cd4bb719b15c390f1c6f4be41ea415) ran core PASS but failed
secured fixture startup: Routine~newFile reported a relative script path,
causing the fixture to resolve the Studio JSON incorrectly. Native provider
startup and package Security Manager probe passed; no authoring test ran.
The correction resolves the fixture directory via File absolutePath. From
the package working directory, the exact relative-path native launcher then
produced a byte-identical PASS transcript (74 operations, zero fallback).
The previous pure ooRexx transcript was from the absolute/qualified path
invocation; the path normalization does not change any protected methods or
test assertions. Re-run both through the corrected immutable submission.
