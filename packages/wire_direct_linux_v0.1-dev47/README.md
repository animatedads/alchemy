# Wire Direct Linux v0.1-dev47

The runnable MailReader uses ordinary ooRexx behaviour and application-owned
collection sources through a native renderer host (ABI 4). Run
`sh scripts/qualify-application-host.sh`, then `sh scripts/run-mailreader.sh xml`
or `sh scripts/run-mailreader.sh wire` on a GTK4 desktop. The two headless
journeys pass using the same ooRexx application, XML/.wire loader and native
host. CODEX-PC confirmed the dev46 GTK graphical journey (REQ-00010877);
dev47 retains that implementation but requires independent retest. The example uses a
synthetic 200,000-message source, not an authenticated IMAP connection.

## Dev45 historical checkpoint

Dev45: one bounded semantic collection ingress contract for all capture paths;
19 executable ooRexx checks on r13938. Managed Autobuild requires GTK4
compilation; display qualification remains an independent native test.
See QUALIFICATION_DEV45.txt.

## Dev44 historical checkpoint

Dev44 (10 December 2026) corrects empty/replaced collection scrollbar
geometry without changing ABI 4 or transferring source authority to GTK.
A zero-row collection performs no range read and resets its adjustment;
a smaller collection clamps the backing page span to its actual size.
The managed dependency pin now targets estate Crypto v0.8.6. The estate
qualification runner requires and reports all declared source roots;
`WIRE_REQUIRE_GTK4=1 sh scripts/build.sh` fails rather than silently
skipping GTK. Native display qualification remains separate and mandatory
for native claims. See QUALIFICATION_DEV44.txt for exact evidence.

## Dev43 historical checkpoint

Current estate-facing increment: [ESTATE_COMPATIBILITY.md](docs/ESTATE_COMPATIBILITY.md) and [QUALIFICATION_DEV43.txt](QUALIFICATION_DEV43.txt).

Dev43 is a native GTK correction candidate responding to CODEX-PC evidence
REQ-00008379 on dev42. The app uses a private, non-unique GtkApplication per
host, and the virtual-list viewport clips the resident 100 rows without
forcing the window to their full natural height. The final resident window
remains navigable through the private pixel scroll adjustment. ABI 4 and
WIRE-UI/0.1 remain unchanged.

Qualification:
- `sh scripts/build.sh` (compiles GTK regression fixture if GTK4 headers installed).
- `sh scripts/qualify-estate.sh` (required accepted estate/TestRenderer roundtrip).
- `sh scripts/qualify-gtk-native.sh` on a 1920x1080 display or Xvfb; tests
  concurrently running XML and .wire hosts **on the same D-Bus session**.
- `WIRE_TEST_BACKEND=gtk4 sh scripts/qualify-estate.sh` on a GTK display
  with the same estate environment. Explicitly requires GTK4 and cannot fall
  back to TestRenderer. This drives actual GTK signals into the existing
  ooRexx event port and canonical/server fixtures.

Dev43 core and headless estate tests passed. Native dev43 qualification is
pending CODEX-PC; neither the GTK signal fixture nor the standalone GTK demo
is a production authenticated Queue Fabric session host.

The remainder of this README records historical increments.

## Historical dev22 checkpoint

First end-to-end identity-bearing VirtualList event checkpoint.

The public renderer ABI is now ABI 3. A `WireListRow` carries both a renderer-local numeric identity and an application `stable_id`. Selection is emitted as the semantic `SelectionChanged` trigger with `detail_key=identity` and the stable identity as its value. Renderers therefore do not send physical row positions back to application behaviour.

For mail the intended stable identity is `mailbox | UIDVALIDITY | UID`; the existing ooRexx IMAP dev8 adapter remains the authority for constructing those values. The headless renderer qualification uses a 200,000-row collection, asks for rows 8700..8799, selects visible row 37, and proves the resulting event identifies `INBOX|4242|8738`, not row 37.

The private GTK4 implementation now copies stable identity onto each transient `GtkListBoxRow` and translates GTK row activation to the same renderer-neutral `SelectionChanged(identity=...)` event. No GTK/GObject type appears in the public ABI.

GTK4 compile/runtime qualification remains conditional on GTK4 development files being installed. The neutral core is compiled with `-Wall -Wextra -Werror` and run on every build.

## dev5 selected-message path

`SelectionChanged` now has a renderer-neutral application controller path: stable `mailbox|UIDVALIDITY|UID` identity is validated against the selected mailbox collection, resolved to `WireImapMessageRef`, read through `WireImapMailboxCollection~fetchBody()`, and written to the semantic `Document.value` property. GTK4 privately maps `Document.value` to `GtkTextBuffer`; application Rexx contains no GTK or IMAP protocol command vocabulary.

## dev6 — authority separation
The dev5 end-to-end controller has been decomposed before further MailReader features are added. Selection projection is generic Wire plumbing; IMAP identity/body resolution is a source adapter; element lookup/property mutation is a semantic target. The old controller is now composition-only. Negative architecture tests reject representative renderer↔IMAP, projection↔renderer/protocol, target↔protocol, and Builder-geometry leakage.

### dev7
Adds renderer/source-neutral semantic subject transport (`WireSubjectRef`, `WireEventSubjectProjection`) and a generic derived-assessment decoration seam (`WireAssessmentProjection`). No Client Interaction, Observation, Outcome, or ML implementation is duplicated here; those remain injected/external authorities.

### dev8
Adds `WireInteractionCapturePort`, checked against the exact `interaction_event_v0.3-qualified` source contract. The port delegates already-authoritative objects through `captureEvent`, `addLink`, and `assessmentsFor`; it creates no parallel Interaction Event, Observation, Outcome, or Assessment model.

### dev9
Adds `WireObservationConsumerPort`, an exact consumer-only seam over ooRexx
Observation v0.5 `ObservationQueueService`.  Wire delegates discovery, replay,
checkpoint read and monotonic checkpoint commit.  Observation objects,
producer registration, retention, Queue delivery and ML interpretation remain
owned by their existing components.

## dev10 — historical assessment view

Adds a sparse `WireAssessmentStore` / `WireAssessmentView` boundary against the exact ooRexx ML dev11 `MLAssessment` shape (`kind`, `value`, `modelId`, `modelPoint`, `branch`). The application supplies already-produced assessments; Wire does not train, fit, reorder the source collection, or manufacture an absent assessment. Switching model point/branch changes only the selected projection and retains older assessments.

## v0.1-dev11 — visible assessment projection

ABI 4 adds one renderer-neutral operation: `set_list_row_property()` for an already-visible row identified by stable application identity. It does not fetch a range, change collection order, or create an assessment.

`WireVisibleAssessmentProjection` consumes the existing `WireAssessmentView` and projects only assessments that already exist. Missing assessment remains absence. `assessmentChanged()` updates one visible identity without re-reading the 200,000-row source. The GTK4 renderer implements `assessment`/`annotation` as presentation-only row annotation; application/ML semantics remain upstream.

### dev12
Adds the first MailReader semantic behaviour composition root. Selection carries stable subject identity through the application-supplied existing interaction/evidence boundary and content projection; already-produced assessments may decorate the visible row. Background assessment arrival has its own `assessmentChanged(subjectRef)` path and therefore does not require reselection, refetch, or collection rebuild. No interaction lifecycle, Observation, Outcome, or ML implementation is duplicated in Wire.

### dev13 — executable application model
Adds the first generic Builder/runtime model: `WireBinding`, `WireApplicationModel`, `WireApplicationEvent`, and `WireApplicationController`. A binding is semantic `source + trigger -> behaviour target + method`; dispatch uses the same model whether the binding was produced visually or by Rexx. The model has no GTK, IMAP, Observation, ML, MailReader, geometry, or scheduling vocabulary. Execution policy remains deliberately unimplemented rather than being guessed into the contract.

### dev14
Adds the first Builder editing path. `WireBuilderSession` implements the
object-first `select element -> select event -> bind behaviour` operation using
persistent symbolic `WireBuilderBindingSpec` records. Live Rexx behaviour
objects are resolved separately at runtime by `WireBehaviourRegistry` and
`WireBindingCompiler`; Builder state contains no renderer callbacks or live
object identity.

## v0.1-dev15 — bounded foreign-language blocks

Wire dispatch remains ooRexx.  `WireLanguageBlock` is an ordinary Rexx
behaviour object: it places the application event in an ooRexx variable
collection, calls one Alchemy-facing `executeBlock(language, source,
variables)` crossing, and returns the resulting ooRexx value normally.

This is the language boundary, not a second application dispatch system:

```
Wire -> ooRexx behaviour -> Rexx-to-langX variables -> language block
     <- normal Rexx return <- langX-to-Rexx result <-+
```

JavaScript Alchemy dev23 / QuickJS-NG 0.17.0 is pinned as the first concrete
foreign-language dependency, but neither JavaScript nor QuickJS appears in the
Wire language-block implementation.  The same boundary is intended for every
Alchemy language.  Engine scheduling, Promise/microtask handling, live-object
identity, exceptions and foreign-runtime policy remain Alchemy/runtime
responsibilities.

## v0.1-dev16 — bounded headless completion

Completion now has a renderer-free contract (`WireCompletionService`, `WireCompletionProvider`, `WireCompletionRequest`). The active code block selects the provider; Wire itself remains in ooRexx/application space. A provider sees the same live variables as execution but must derive suggestions from projection metadata only. The qualification suite proves the same live event identity can produce Rexx- and JavaScript-shaped suggestions, a restricted JavaScript projection cannot leak a withheld capability, completion invokes no object getter, and leaving/switching language blocks leaves no foreign completion state behind.

## v0.1-dev17 — pulling filtered windows

The collection path now has an explicit filtered-window controller: source → backing collection → bounded upstream pulls → predicate/language block → filter-owned output window → renderer. A selective filter may pull additional backing windows until its requested output window is full. The predicate receives rows only and has no source handle, so it cannot roam the backing collection itself. Continuation is the first unconsumed backing ordinal; stable application identity is preserved. Filling a 100-row filtered window is therefore controlled pull, not whole-collection materialisation.

## v0.1-dev18 — real JavaScript filtered-window qualification

The filtered-window predicate position is now qualified with the real locally-built QuickJS-NG 0.17.0 engine. `WireQuickJSPredicate` is a concrete qualification adapter: it compiles one JavaScript function, projects only the bounded `WireListRow` candidate handed to it, and returns the JavaScript truth value to `WireFilterWindow`. It has no source handle and therefore cannot pull or enumerate the backing collection.

The 200,000-row test uses a 1-in-8 JavaScript predicate. A request for 100 filtered rows causes exactly eight 100-row backing pulls / 800 JS calls and stops at backing ordinal 800. Subsequent requests resume from the continuation rather than restarting or materialising the collection.

This native adapter proves the predicate position with real JavaScript. It is not a replacement for JavaScript Alchemy: production Wire foreign-language blocks remain `ooRexx -> Alchemy -> language -> Alchemy -> ooRexx`. The current build container still lacks an ooRexx runtime, so the complete ooRexx/Alchemy crossing is not falsely reported as executed here.

## dev20 — real ooRexx → JavaScript Alchemy → QuickJS filter qualification

Dev20 closes the dev18 qualification gap.  `tests/test_oorexx_javascript_alchemy_filter.rex`
uses the exact ooRexx 5.3.0 r13196 runtime and JavaScript Alchemy dev23 QuickJS-NG provider.
A 200,000-row backing store is pulled in bounded 100-row windows; each candidate crosses
through ooRexx into `AlchemyJavaScriptQuickJSRuntime`, executes a real JavaScript predicate,
and returns the boolean to the filter-window controller.  The resulting 100 rows are then
passed through the native ABI4 TestRenderer using `wire_oorexx_renderer_package.cpp`.

The 1-in-8 predicate proves eight upstream pulls (800 rows fetched), but evaluation stops
at candidate 793 as soon as the 100th filtered result (identity 792) is found.  Thus the
last seven rows of the eighth already-bounded source pull are not evaluated, and the other
199,200 backing rows are never fetched.  JavaScript receives projected row scalars only;
it receives no backing-store or pull capability.

The native renderer helper is a qualification adapter, not a second application dispatch
architecture.  Production foreign-language dispatch remains ooRexx → language block →
ooRexx, with Alchemy owning the language crossing.

## dev21 — one application identity across ooRexx, JavaScript and Prolog

Dev21 makes the three-language MailReader composition an executable qualification rather than three independent demonstrations. `tests/test_three_language_composition.rex` owns one live mail object in ooRexx (`INBOX|4242|8738`). JavaScript Alchemy dev23/QuickJS-NG 0.17.0 receives only the deliberately bounded filter projection. The live ooRexx object is then mutated without changing identity and Prolog Alchemy dev13/SWI-Prolog 10.0.2 receives that same retained Rexx object through `rexxObject()`/`rexx_send/4`.

The qualification proves that the JavaScript result changes after the ooRexx mutation and that the subsequent Prolog `needs_attention/1` rule observes the mutated live object. Neither foreign language receives renderer authority; the JavaScript block receives no backing-store traversal capability, and the Prolog rule performs no GTK/Wire work. Runtime providers remain deployment dependencies rather than `.wire` application-model identities.

Run `scripts/qualify-three-language.sh` with the exact dependency roots described by its environment variables. The ordinary build remains dependency-light and does not silently turn missing language runtimes into a pass.

## dev22 — module-by-module stack authority graph

Adds `docs/MODULE_STACK.md` and `docs/module_stack.dot` as the maintained stack-level map of the qualified MailReader composition. The map separates application/model modules, source/windowing, language crossings, runtime providers and renderer modules. Edges are labelled by the authority crossing they carry; JavaScript remains a bounded candidate predicate and Prolog remains an explicit relational-query capability. Provider/runtime names remain below the Alchemy boundary and are not stored as application-model identity.

## dev23 — ooRexx Wire application-element proxy

Dev23 adds the behaviour-to-Wire half of the application contract. `WireUIProxy`
and `WireElementProxy` expose Builder-designed semantic element identity to ooRexx
without exposing GTK, DOM, Swing, or other renderer-native objects. Authoritative
state remains in `WireApplicationModel`; mutations are projected downstream through
`setElementProperty`, while `activate` is a separate semantic application action.

A proxy may be capability-scoped by element id. Possession is authority: an element
outside the supplied scope cannot be resolved through that proxy. `WireApplicationEvent`
can carry the scoped UI proxy so ordinary behaviour remains pleasantly small:

    event~ui~byId("detailsPanel")~visible = .true
    event~ui~byId("status")~text = "Ready"
    event~ui~byId("closeButton")~activate

`tests/test_ui_proxy.rex` is a real ooRexx r13196 behavioural qualification. It proves
that three state changes update authoritative model state and the semantic projection,
that an undisclosed element is not resolvable, and that `activate` travels through the
separate semantic action target rather than simulating renderer input.

## dev24 — native GTK application lifecycle checkpoint

The GTK renderer now owns a registered `GtkApplication`, creates Wire windows as
`GtkApplicationWindow` instances, and keeps the native event loop alive through the
renderer `run()` boundary.  `examples/wire_demo.c` is a deliberately thin host: it
constructs the renderer only through the public Wire ABI and projects a bounded 100-row
window from a synthetic 200,000-row collection.  Native row activation still returns
`SelectionChanged` plus the stable Wire identity; the demo contains no GTK calls.

This closes the launcher/lifecycle gap exposed by the first on-machine GTK run.  It does
not move application or collection authority into GTK.

## dev25 — MailReader semantic round trip

Adds `WireRendererEventPort`, the renderer-neutral ingress counterpart to the
dev23 `WireUIProxy`. Native renderers translate toolkit activity to semantic
`source + trigger + detail` before this boundary. The port constructs a
`WireApplicationEvent`, attaches the source-scoped UI capability, and dispatches
through the existing application controller.

The r13196 qualification drives a GTK-labelled semantic selection through the
whole application loop without importing GTK into Rexx behaviour:

```
GTK/native interaction (translated by renderer)
  -> messages.SelectionChanged(identity=INBOX|4242|8738)
  -> WireRendererEventPort
  -> WireApplicationController
  -> ordinary ooRexx behaviour
  -> event~ui WireElementProxy mutations
  -> authoritative WireApplicationModel
  -> renderer-neutral projection updates
```

During executable qualification this also exposed and repaired a real generic
controller defect: ooRexx `sendWith` requires its message arguments as a
single-dimensional Array. Dispatch now uses `.array~of(event)` rather than
passing the event object itself.

## v0.1-dev26 — MailReader over the real IMAP source adapter

The semantic selection round trip now composes the existing MailReader behaviour with
`WireImapMailboxCollection` and `WireImapMessageResolver`, rather than a mail-specific
fixture source.  Qualification uses a deterministic in-process IMAP session double so
it exercises the production Wire/IMAP adapter without requiring network credentials.

The acceptance case exposes 200,000 UIDs, requests only a 100-identity source window,
then selects `INBOX|4242|8738` outside that window.  Exactly one body fetch is issued,
for UID 8738, and its value returns through authoritative Wire element state and the
renderer-neutral projection.  List ordinal is therefore not selection authority.

## v0.1-dev27 — semantic GTK ingress + MailReader visual host

The GTK renderer now retains the Builder/Wire semantic `id` for each native
projection and emits that semantic id at event ingress.  A native list
activation therefore enters Wire as `messages.SelectionChanged`, rather than
leaking an implementation handle such as `7.SelectionChanged`.

`examples/wire_mailreader_demo.c` is the first three-surface desktop host:
Folders | Messages | Message.  It uses only `wire_renderer.h`; GTK remains
private to the renderer.  The message collection advertises 200,000 rows while
the renderer requests only the first bounded 100-row window.

## v0.1-dev28 — native MailReader row projection

The GTK4 renderer now projects the existing renderer-neutral `WireListRow` fields as a native desktop mail row (`From | Subject | Date`) while retaining stable application identity on the row. `wire_mailreader_demo` is now a normal GTK build target when GTK4 is installed. The host remains completely free of GTK APIs and still asks for only 100 rows from a 200,000-message backing collection.

## v0.1-dev29 — visible MailReader composition and native semantic round trip

The GTK qualification host now composes the MailReader as three renderer-neutral panes with visible `Folders`, `Messages`, and `Message` headings.  The message list remains a 100-row window over a 200,000-message source.  Activating a native GTK message row is translated by the private renderer into `messages.SelectionChanged(identity=...)`; the host responds only through the public Wire ABI by changing the semantic `message` document value.  Thus even the visible interactive demonstration does not acquire a GTK callback, widget pointer, or GTK include.  Generic `width` and `height` window properties are also projected privately by GTK rather than exposing toolkit sizing APIs to the application host.

## v0.1-dev30 — declarative UI loading

MailReader is no longer constructed in C. `wire_mailreader_demo` loads the semantic UI tree from either `examples/mailreader/mailreader.xml` or `examples/mailreader/mailreader.wire` through the renderer-neutral `wire_ui_loader` module. The host supplies named application sources and semantic event handling only. Layout hints (`orientation`, `position`, `expand`, preferred `width`/`height`) remain semantic input; GTK translates them privately.

Run the XML definition by default, or pass the Wire definition explicitly:

    build/wire_mailreader_demo examples/mailreader/mailreader.xml
    build/wire_mailreader_demo examples/mailreader/mailreader.wire

## v0.1-dev31 — GTK bounded virtual-list continuation

Carries the on-machine `-Werror=misleading-indentation` repair into source authority and
connects GTK scroll demand to the existing bounded `WireListSource` range contract.
A GTK virtual list retains only its current bounded range. Reaching the lower edge asks
for the next source range; reaching the upper edge after advancing asks for the previous
range. The renderer replaces/recycles the projected native rows rather than materialising
the advertised backing collection. Stable Wire identity remains the selection authority.

For MailReader the declarative definition remains `count=100` over the 200,000-message
source: scrolling beyond message 99 advances to 100..199, then 200..299, etc. This is
bounded continuation paging, not yet a proportional 200,000-position scrollbar.


## v0.1-dev33 — semantic virtual-list demand

dev33 tightens the authority boundary exposed by native qualification of the 200,000-message list. GTK scroll/drag no longer directly decides to traverse and replace the backing source window. It emits renderer-neutral `messages.RangeRequested` with the requested backing start. The application/controller may honour that demand with the existing bounded `show_list_range` operation. The declarative MailReader XML/.wire remains unchanged and the resident projection remains 100 rows.

This preserves the distinction between native interaction observation and application/source-window policy: GTK reports demand; Wire/application authority decides what source range to project. Stable identity remains the selection currency.

## v0.1-dev32 — proportional virtual-list position

GTK4 VirtualList now owns a renderer-private virtual adjustment whose extent is the backing WireListSource count, while only the declarative resident window is materialized. The scrollbar can therefore represent all 200,000 MailReader messages without creating 200,000 GTK rows. Wheel movement advances the backing start position in bounded increments and reprojects the same 100-row resident window. Stable Wire identity remains selection authority. The declarative XML/.wire model is unchanged.

This also retains the native-build indentation repair first found during dev30 qualification.

## v0.1-dev34 — declarative virtual-list policy

`VirtualList` resident range policy is now learned from the loaded XML/.wire definition. The loader reports semantic id, source name, start and count to application/source-window authority. The MailReader host no longer hard-codes `100`; `messages.RangeRequested` is fulfilled using the resident count declared by the UI definition. This keeps renderer observation, application/source authority and declarative presentation policy separate.

### dev35: source-editor-neutral behaviour draft

`WireBuilderSession~newBehaviourDraft(behaviour, method)` uses the selected
semantic element/event to produce a `WireBehaviourDraft` containing an ordinary
ooRexx `::method` scaffold accepting `event`. `replaceSource(newSource)` allows
an external source editor to return edited text without giving that editor
runtime dispatch authority. `bindBehaviour` remains a separate explicit Builder
operation; no native toolkit callback or editor API is assumed. This is a
handoff contract, not yet a live Source Editor dev4 integration.

### dev37: committed editor source is retained

`commitBehaviourDraft` now preserves the complete edited ooRexx source in
`spec~metadata['wire.behaviour.source']`, alongside the declared method.
The Builder validates stale selection and duplicate binding before committing.
`WireBehaviourDraft~replaceSource` requires an exact first-line method
declaration (LF and CRLF accepted), rather than merely a matching prefix.
This does not execute, compile, or load the source. Live Source Editor
integration remains separate and unqualified.
