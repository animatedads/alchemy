# Direct Linux dev42: estate reconciliation (2026-12-07)

## Exact baseline

- Source ancestor: dev41 complete synchronization b6c08fffd2ed55be434c6524b50e579f63f9c7eb; November working branch wire-direct-event-context-dev42 at 4330c083322560ad819d18119d9a03e4428c4feb.
- Estate source inspected: Git main 9c4aa10363ca456f693aed3a429e752e33155444.
- Rasen Falcon Wire UI runtime sphere v0.4, archive SHA-256 332502fe2fdb0ee543097ddfd88af901ba2a346000ee3827cd3223d55c66ecf9.
- Executed against accepted Git packages: Wire UI server v0.17, conformance v0.4, Alchemy Objects v0.8, crypto v0.8.5, IMAP dev13 (packages/oorexx_imap). The sphere documents a v0.17.1 archive; that source version was not present on the inspected Git main and is not claimed as tested.
- C renderer ABI remains 4; no independent GTK binding, no changes to WIRE-UI/0.1.

## Entry points

The authenticated session supplies UI_DEFINITION_MANIFEST, UI_DEFINITION,
UI_VIEW_SNAPSHOT and UI_VIEW_PATCH to WireCommittedView. It owns a single
committed view and is the definition gate passed to WireApplicationController.
WireRendererEventPort is constructed with that same view and captures at
event time. Native code uses wire_capture_rexx_event from
wire_rexx_event_bridge.hpp synchronously on the ooRexx owner thread. Pass the
collection's declared resident count into the boundary; the existing ABI-4
RangeRequested(start) becomes semantic demand carrying start AND count. Do not
queue a borrowed native pointer. Native Click maps to the server-authored
semantic action, never an invented action. WireEstateActionPort produces the
existing UI_ACTION envelope. The authenticated transport owns message IDs,
application/session/access-point admission, retries and actual Queue Fabric
delivery. Standalone trusted local Builder applications can still use their
ungated local event port; it is not the estate-facing port.

The committed view supports exact definition manifest admission, snapshots,
SET_SLOT and ordered CREATE_INSTANCE patches; missing *authorised* immutable
definitions hold back ordered patches (bounded queue). Genuine gaps and
deauthorisation close the committed view and request resync. Other structural
operations fail closed rather than guessing semantics. Authoritative application
and workspace validation remain on the server. The native GTK demo is still
the standalone local XML/.wire host; the C++ adapter can be integrated into
a GTK session host but this package does not claim such a running host.

WireResourcePublicationPort accepts only exact resourceId/version/contentAddress
(and locale when supplied), through an injected verifier/resolver; it rejects
unpublished, unverified or mismatched results, and refuses definition-supplied
paths/URLs/copy. It does not implement a new Resource Editor or claim production
bytes have been rendered. Canonical fixture digests are placeholders; a fixture
resolver supplies the authorized publication evidence. The production Resource
Resolver and a verified native representation projection remain integration gates.

WireObservationSubscription consumes the real OBSERVATION_PLAN point list,
allowed fields, purpose and evidence strength; unregistered points never build
payloads. The real server accepts the emitted INTERACTION_OBSERVATION. This is
distinct from the legacy ObservationQueueService consumer port, which remains.

The old vendored IMAP dev8 copies have been removed. Current accepted IMAP dev13
returns a detached UID set from a search result; the deterministic test double
now constructs the set before assigning it. The Wire source adapter works without
a change to the existing IMAP protocol API, using a 100-row window over 200000
UIDs and a single body fetch by stable identity.

## Qualification

Run scripts/build.sh, then scripts/qualify-estate.sh with the declared integration
environment, ooRexx 5.3 and development headers. The native callback test builds
the actual C TestRenderer and shared C++ bridge; it consumes the unmodified
estate canonical fixture and the existing comparator. The server test loads
actual accepted Wire UI server classes and exercises view snapshot, patch,
cold barrier, workspace validation, observation and resync.

Full live GTK4, production resource resolver/byte rendering, Queue Fabric
transport and remaining structural patches are **not** qualified by this cut.
A canonical transcript match from the headless adapter is not full native
GTK renderer conformance. Historical native QuickJS/Prolog pins were not
requalified. No other project's source is republished or modified.


## Dev43 native gate (2026-12-07)

Independent dev42 evidence (REQ-00008379): native strict build, isolated XML
and .wire view operations and actual estate headless suite passed. Two
native failures: second concurrent app sharing a D-Bus session segfaulted;
100 resident rows forced a minimum display height of 2319 px. Dev43 uses
G_APPLICATION_NON_UNIQUE, an explicit activate callback, orderly window
teardown, GTK_POLICY_EXTERNAL and a clipped private viewport. At the end of
the backing collection, the wheel traverses the last resident rows using
the private pixel adjustment; no native index is transmitted.

The native regression loads the real declarative MailReader host, checks
minimum/allocated height on a normal display, tests 105 and 199900 backing
starts, asserts 100 resident rows, drives the scroll signal to expose the
last resident row, then drives native selection and confirms the semantic
detail projection of message:199999. Two live processes must coexist on
one bus. Manual resize, native keyboard/mouse interaction and actual demo
launches remain part of independent qualification.

The optional explicit GTK backend compiles the same ABI-4 bridge against
GTK4. Tests emit actual GtkAdjustment value-changed, GtkListBox row-activated
and GtkButton clicked signals and then exercise the same ooRexx committed view
and accepted estate server. Both backends now capture workspace commands
through native Click. The test asserts which backend actually loaded and
requires native GTK development files for gtk4 mode. It is a native signal
fixture, not a persistent production client or a test of Queue Fabric.

Core and headless estate checks were executed locally. Native GTK, live
production transport/resource projection and current QuickJS/Prolog runtime
requalification remain open gates; no independent GTK binding invented.
