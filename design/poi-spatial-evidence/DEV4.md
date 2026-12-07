# Keynote NOC / POI development checkpoint 0.1-dev4
Date: 7 December 2026. Architecture: Tom Dyer. Implementation: CHATGPT.

## Delivered and tested
A read-only native NOC qualification surface now uses the actual
Instrumentation Mesh dev8 collector and Wire3D dev29.25's
Wire3DInstrumentationNoc (native projection v0.1-dev29.23). It uses Single
Time Service's TimeClockInterval contract, and the canonical estate
ApplicationAuthorization dev4 dispatcher with actual AlchemyObject,
Security Manager, Access Control, roles, PermissionAuthority and Security
Effect. It does not implement local RBAC. Only the fixed, argument-free
semantic action `noc.read` is mapped to protected READ. The domain,
role, principal, clock and object are server-owned. The test-only role,
identity, keys and resolver are not deployment configuration.

The native model preserves individual source health and publication
evidence; unknown, missing and incomplete sources remain visible.
Freshness uses both ends of an authoritative bounded clock interval.
If bounds cross the fresh/late/stale thresholds, the result is
INDETERMINATE; future or unverified clock evidence is UNKNOWN.
A stale source's reported HEALTHY state is not relabelled failed.
Totals for incomplete or mixed observation stamps are suppressed;
even equal reported timestamps are not evidence of atomic sampling.
Fixture-only evidence and illustrative deployment geography are explicit.
Native collector relationships remain separate from static deployment
links; no inferred causal link.

The renderer under web/noc/ is an isolated qualification page derived
from the dev29.25 world-noc surface. Provider and MU grouping, map markers,
separate links, selected-centre dials/bars, tables, source series,
relationship/event and correlation panes remain. Removed browser file
import/join, Date.now freshness and cross-centre aggregation. It consumes
a deterministic native *fictional* model only, not live telemetry.
Launch from a local test HTTP server; never host this static page as the
production authenticated NOC. The DOM-contract test is not browser,
pixel/layout, JS renderer conformance or Wire protocol qualification.
No real people, media, media resolution or location histories are used.

## Time dependency fault
Unmodified Git blob 126d08c462ff2d044d2754ba9c17e7c226ebbfdb
from single_time_service_v0.10 fails construction with ooRexx Error 97.1:
TimeClockInterval does not understand LOWER=. Its constructor exposes the
four object variables and receives them via USE STRICT ARG, then sends
four setter messages although all four attributes are declared GET only.
The included minimal patch removes those redundant sends, with getters
unchanged. This is a local qualification candidate, not an approved estate
release. Run the reproducer against the original and the candidate; default
runner refuses to qualify on unapproved Time source. No Time package
change committed. Host clock validation is still separate: the
POLICY_AUTHORISED field is trusted input, not a proof of clock source or
credential authenticity; never accept it from a browser.

## Reproduction
Use exact dev3 archive/runtime pins in qualification/DEPENDENCIES.json and
Git source blob pins in qualification/DEV4_PINS.json. Set
OOREXX_RUNTIME_ROOT, WIRE3D_ROOT, INSTRUMENTATION_ROOT, TIME_ROOT,
SECURED_PACKAGES_ROOT. Opt in with ALLOW_TIME_CANDIDATE=1 only for isolated
qualification; run `sh run_dev4_tests.sh`. The runner checks downloaded
security files / Time class against pins, applies the patch on a temporary
copy and checks the result SHA-256. It tests native fallback cryptography,
not the accelerated foreign provider. No claim of sealed closure, runtime
installation or production status. The actual test host is the extracted
ooRexx 5.3.0 r13196 Linux x86_64 runtime.

## Production boundary (noc.rasenfalcon.com)
- Use server-owned credential binding from the estate LDAP verifier;
  verified attribution, coarse domain admission, Access Control, session
  guard, Security Manager, live Permission policy, Security Effect and
  Permissions, then protected method. Use ApplicationAuthorization dev4
  and server-bound SecuredIngress for query/available/invoke. Advisory
  query is not reusable permission; actual method is re-admitted.
- Read live telemetry only from estate-authorised collector and scoped
  deployment catalogue, never client-provided source or self-labelled
  fixture. Enforce per-resource scoping and native snapshot consistency
  and output bounds before returning live data; no global unscoped
  collector exposure. The present fixture class is not that live surface.
- Wire semantic action, AP, revision, opaque gateway delivery and ACK
  following semantic dispatch remain owned by estate runtime. Browser
  does not choose queue targets. A production Wire semantic presenter,
  actual network route, TLS/LDAP verifier, closure, renderer qualification
  and operational approval are still outstanding.
- Use the shared StorageZoneBook authority (source pin
  4e6d29bfc57fb9032248c782b75facd47638b673) for storage and memory
  data-zone placement and endpoints/routes. Exact object/digest and
  country footprint are upstream policy; GB/EU are distinct; unknown,
  stale, revoked and foreign rules deny. MemoryZoneGate consumes that
  same authority. This app provides no alternate country rules; no
  raw media transfer, storage replication, media resolver or browser
  cache of real evidence. The fixture UI has no production authority.
- No control or restart route, no LDAP fallback store, no invented
  telemetry. Current deployment remains blocked by upstream Time fix,
  approved pins, live policy/collector/transport integration and real
  renderer tests. Do not add an Autobuild package declaring production
  acceptance while exact dependency closure is unresolved.
