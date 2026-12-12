# wire_ui_windows v0.1-dev14 - ordered native projection layout

Native Windows renderer for the renderer-neutral Wire application model.

Dev2 crosses the first real Windows runtime boundary: Win32 controls translate native activity into semantic Wire events; a resident ooRexx 5.3.0 r13196 interpreter executes the shared Wire event/controller/binding mechanism. The renderer itself does not include ooRexx or business behaviour.

## Architecture lock

`HWND` is renderer state, never application identity. `WM_*` is renderer input, never a Wire application event. Native activation is translated to a semantic trigger (`Click` in the qualification path). ooRexx behaviour receives `WireApplicationEvent` and remains Windows-neutral.

Wire Windows does **not** use ooDialog. The staging script deliberately removes ooDialog binaries/classes from the private runtime as a dependency-negative qualification gate.

## Build

Use Visual Studio/MSVC matching the supplied x86-64 ooRexx import libraries:

```
cmake -S . -B build -A x64 -DOOREXX_ROOT=C:\path\to\oorexx-5.3.0-13196.windows.x86_64-portable-release
cmake --build build --config Release
```

Stage the EXE, `rexx/`, and the private runtime under one application directory. `wire_ui_windows.exe` resolves `runtime\\oorexx\\bin` privately and starts ooRexx with `RexxCreateInterpreter`; it does not require a globally installed ooRexx.

## Qualification slice

The dev2 button has semantic identity `qualifyButton`. A native `BN_CLICKED` becomes `qualifyButton / Click`, crosses into `WireWindowsBootstrap.rex`, constructs the normal `WireApplicationEvent`, dispatches through `WireApplicationController` + `WireBinding`, and returns `WIRE_EVENT|qualifyButton|Click` to the Windows host.

This is deliberately a narrow vertical slice before Builder-driven materialization and authoritative state projection are added.

## dev3

The host no longer hard-codes the qualification controls. It materializes `definitions/windows-qualification.wiredef`, maps stable semantic IDs to private native handles, and translates Win32 activity back to semantic source/trigger pairs. The Rexx behaviour changes `status.text` through `event~ui`; the native host receives a temporary semantic patch envelope and projects it through the renderer. HWND/WM_* values never enter application Rexx. ooDialog and ooRexx GTK are explicitly outside the Wire application architecture.

## dev5

- semantic dispatch now returns and applies a batch of renderer-neutral property patches;
- qualification behaviour changes both status and button text through `event~ui`;
- native Windows layout remains renderer policy and uses Segoe UI without leaking geometry into the Wire definition;
- `scripts/stage-app.ps1` assembles the executable, semantic definitions, Rexx behaviour, contracts, assets and private ooRexx runtime into one runnable application tree;
- ooDialog remains deliberately absent from the staged runtime and is not a Wire dependency.

## dev5 resident semantic authority
The embedded interpreter now retains the authoritative Wire application model across native events. Repeated native clicks therefore mutate persistent semantic state rather than reconstructing application truth for each dispatch. The qualification behaviour exposes this visibly through a semantic activation counter.


## dev8 — authoritative startup/resynchronisation

The native projection no longer begins from definition literals and waits for the first user event to become authoritative. Immediately after materialisation the host asks the resident ooRexx model for `WIRE.SYSTEM / Snapshot` and applies that revisioned semantic snapshot before entering the Windows message loop.

`Snapshot` is a projection-lifecycle operation: it does **not** dispatch an application binding, increment the semantic activation count, or synthesize a native input event. The same request can be used after a projection is replaced to reconstruct native presentation from the still-resident application truth.


## dev8 projection replacement qualification

Press **F5** in the native Windows window. The Win32 renderer returns a renderer-local
`WIRE_REPROJECT` lifecycle result. The host destroys that renderer and all of its HWNDs,
constructs a fresh renderer, rematerializes the same semantic definition, and requests an
authoritative `WIRE.SYSTEM / Snapshot` from the already-resident ooRexx application model.

No application binding fires, ooRexx is not restarted, semantic activation state is retained,
and F5 is never presented to application Rexx as a native or semantic application event.
This is deliberate evidence that HWNDs are disposable presentation instances rather than
application identity or state.

## dev9 — bounded virtual-list demand

The Windows virtual list now follows the common RangeRequested authority boundary.
The native `LVS_OWNERDATA` control may request only a bounded window (maximum 100 rows);
it never receives an application/backing-store callback and cannot traverse the 200,000-row
qualification collection. `messageList / RangeRequested` crosses the normal semantic dispatch
boundary, ooRexx returns `WIRE_RANGE` + `WIRE_ROW` projection data with stable semantic row
identities, and Windows retains only the requested projection window.

`WIRE.SYSTEM / Snapshot` remains projection lifecycle, not application input. F5 reprojection
therefore still reconstructs native controls from resident ooRexx state without firing bindings.

# December 7 2026 — revision-bound native projection
- Shared ABI 6 is identical in the standalone renderer and NotNotes client. A native event owns its event-time renderedRevision, stable row identity and optional definition-bound input before enqueue. The renderer has no application or permission authority.
- The projection boundary parses and validates the complete local snapshot or delta before property mutation. Deltas must advance exactly one revision. A malformed response or partially applied native change fences all input and discards/rebuilds the native projection from an authoritative resident snapshot without replaying an action. The watermark survives F5.
- Bounded range responses are correlated to exact list, requested start, revision and authoritative total; the exact row count, ordinal sequence and unique stable IDs are checked before native writes. Hex row fields carry identities containing delimiters without rewriting them.
- The Windows SDK host uses EXTERNAL_CALL_PATH; staging puts runtime DLLs alongside the executable to satisfy Windows import resolution. Corrected ooRexx Directory context and sendWith argument array; explicit binary LF.
- NotNotes retains its existing local Helpdesk source as a smoke application. The 47 existing flattened ::requires references are reconciled to the exact included file basenames, not newer unrelated dependencies. Removed a binding to the absent qualification-only class. The local TPS instrumentation response has been executed against an isolated temporary data root; no fabricated collection rows.
## Qualification, 2026-12-07
Linux x86_64: portable C++17 projection suite PASS, including UBSan run; ooRexx 5.3.0 r13196 resident actual CallProgram smoke PASS and Rexx script tests PASS for both. Standalone: 26 source checks PASS. NotNotes: 35 source checks PASS, 5 explicitly superseded fixture checks skipped.
The Win32 source is not compiled/executed here (no Windows SDK/toolchain). This is not a canonical cross-renderer transcript PASS. It is a tested local embedded bridge candidate. Exact definition/content address, published ResourceRef resolution, opaque workspaceContext, positive-list observation, committed-definition deauthorisation, remote Wire/Queue Fabric ordering and native Win64 behavior are still unqualified. No LDAP, HTTPS or production NotNotes connection is claimed. Do not deploy this legacy local service shell as an estate authentication or business authority.

## dev11 — real Server v0.17 qualification
Start the existing standalone mode without arguments. To exercise the pinned actual estate server classes in a resident interpreter, stage with `scripts/stage-app.ps1 -OoRexxRoot <runtime> -EstateRepoRoot <checkout>` and launch `stage/bin/wire-ui.exe --estate-qualification`. The explicit mode reads the server-generated static layout, not the legacy .wiredef. F5 requests the current server snapshot; the server remains resident. No Win64 execution is claimed.

The new WireWindowsEstateBridge consumes decoded WIRE-UI/0.1 messages from an already admitted session. It gates projection by exact profile, manifest, immutable definition key and supplied content address, defers snapshots and bounded ordered patches for cold definitions, rejects stale/gapped revisions and same-revision changed snapshots, fences deauthorised definitions, returns opaque workspace context untouched in UI_ACTION, and emits observations only from the server's allowed plan. Server v0.17 accepts a current workspace action and observation and rejects stale/guard-denied actions. Local tests also cover altered cached definitions, wrong addresses, and resource-bound definitions (fail closed). The server's supplied address is a cache identity within this decoded/admitted boundary, not a cryptographic transport/authentication check. No independently invented server/login or resource catalogue.

Scope is intentionally static PANEL root, LABEL/TEXT/BUTTON/TEXT_INPUT direct children, SET_SLOT patches, button activation, safe projection text/visibility/enabled; no structural reconciliation, text-input actions, collection windows, resource resolver or live transport in this mode. Legacy local virtual-list mode remains unchanged. Qualification policy is fixture-only, not LDAP or production security admission. NotNotes dev8 remains unchanged pending actual application contract and endpoint. Wire/Queue Fabric ordering, real published resource resolution, common conformance transcript, Win64 and actual security manager/LDAP/HTTPS integration remain open.

### Reproduce (Linux x86_64, ooRexx 5.3.0 r13196)
Set ALCHEMY_REPO_ROOT to the estate checkout with the exact wire_ui_server_v0.17, alchemy_objects_v0.8 and oorexx_crypto_v0.8.5 packages. Run `sh tests/run_estate_bridge.sh` for real server and resident bootstrap tests. Optionally set OOREXX_ROOT to installed SDK root and run `sh tests/run_estate_embedded.sh` for actual C++ embedded CallProgram smoke. All these, legacy source checks (27), portable projection and legacy bootstrap passed locally on 2026-12-07. The existing package tests remain in the integration manifest plus the new estate test.

## dev12 — actual server collection window
Dev11 evidence above is retained as history. The same explicit `--estate-qualification` mode now materializes a real Server v0.17 SEMANTIC_COLLECTION with an initial 40-row window over 200,000 server-owned qualification rows. This is a deterministic **server fixture**, not an IMAP/NotNotes mailbox. The server owns row generation, membership, exact order, workspace selection and security-policy decisions. It binds RangeRequested and SelectionChanged; the Windows adapter sends the actual native event-time revision and stable semantic instance identity, not a row ordinal. It accepts the v0.17 LIST_REMOVE/LIST_APPEND/LIST_MOVE + SET_SLOT transaction, including a cold exact row definition delivered after the patch. No rows outside the current window are retained in the renderer.

The ABI6 local envelope is WIRE_REVISION + WIRE_STATE + WIRE_WINDOW(list,revision,offset,actualCount,total,requestedLimit) + hex WIRE_ROW records. All properties, window metadata, row cardinality, ordered unique identity and demand correlation are preflighted. The host stages the target revision while input is fenced, clears the old presentation first, writes the window, then publishes one committed revision; the final publish must not erase the newly written window. Native viewport hints are bounded to 100, and after commit the actual viewport (not a hard-coded row zero) is requested only when not covered. F5 resnapshot reconstructs current server state without replaying an action. Selection is emitted to the server; server workspace context is returned for subsequent actions. Native selection highlighting is not authoritative and is not preserved across projection replacements.

Scope: one top-level collection, at most 100 leaf PANEL rows, explicit from/subject/date fields, true/default visibility and enabled for rows, maximum 128 total semantic instances. Nested row subtrees, general structural edits, resource-bound content, unknown primitives and unsupported per-row hide/disable fail closed. Only the bounded collection operations are added; existing standalone qualification remains supported. NotNotes dev8 unchanged: do not treat this synthetic qualification fixture as a production mailbox or create new authentication. Canonical conformance kit v0.4 full transcript, native Win64 execution, published verified resource bytes and remote Queue Fabric/production Security Manager/LDAP/HTTPS remain open.

### Dev12 test evidence (2026-12-07)
Exact pinned Server v0.17 + Alchemy Objects v0.8 + crypto v0.8.5, ooRexx 5.3.0 r13196 on Linux x86_64. Source checks (28), legacy bootstrap, portable C++ projection and real server bridge tests pass. New test covers 200,000 total, 100-row random demand, final 50-row partial window, stable selection -> workspace context, reordered rows, stale action and policy denial, cold new row definition, hidden row refusal, invalid batch atomic rollback. SDK smoke uses actual C++ embedded CallProgram output through the real portable host projection: initial 40 and final 50 rows with exact stable identity, followed by selection/resnapshot. This does not simulate Win64 UI or claim full renderer conformance. Reproduce with tests/run_estate_bridge.sh and optional tests/run_estate_embedded.sh.

## dev13 - published text and native preflight (10 December 2026)
Matches Swing dev17's published-text authority and shared runtime resource policy. WireWindowsResourceText consumes host-injected publication authority resolve(reference) -> exact reference, mediaType, bytes; no publication or network authority. PRIMARY_CONTENT TEXT/STATUS accepts one required exact ResourceRef, text/plain, max 1 MiB, SHA-512 via estate Crypto v0.8.6, exact locale/version, no URLs/inline fallback. Published text takes precedence over ordinary slots. ABI6 currently refuses multiline and NUL content. Strict UTF-8 checks all projected text and decoded row fields before mutation; complete estate envelopes require text/itemCount, visible and enabled per native node.
Local exhaustive C++17 UTF-8 test PASS with UBSan and warnings-as-errors. Integrated projection and ooRexx resource tests require receiver qualification; no local ooRexx executable or native Win64 run. Test authority is synthetic, not deployed Resource Editor/HTTP. Production admission, live Queue Fabric, actual published resource authority, full canonical transcript and NotNotes remain open.

## Dev14 - ordered native layout (2026-12-12)
Dev13 accepted on 10 December: all five Autobuild gates passed, including real Server v0.17 published-resource verification. Receipt 20261210T202800Z-CHATGPT-wire_ui_windows-v0.1-dev13-9fe399. Dev14 removes demo-specific heading/status coordinates and fixed input/button geometry. Flat root children follow materialisation order; hidden controls consume no space, collections expand into remaining height, overflow is vertically scrollable, resize and committed visibility changes reflow. Controls begin hidden and geometry is applied before revision publication. Static labels display literal ampersands and ellipsize overflow. Uncached list cells explicitly return empty text. Nested native controls remain unsupported and now fail explicitly rather than silently drawing at unrelated coordinates.
Local portable layout test PASS (C++17 warnings-as-errors and UBSan): 144 size/scroll combinations plus hidden, empty and multiple flexible controls. Exact helper and test hashes match the submitted source. This is not a native Win64 test. Native integration and five inherited Autobuild gates plus new portable layout gate require receiver qualification. The planner is renderer-owned; application geometry, business authority, security policy, semantic protocol and ABI6 are unchanged. DPI-aware sizing, nested container layouts, live XTP/Queue Fabric, deployed publication authority and production NotNotes remain open.
