# NotNotes UI consumer contract — estate service dev14

Architecture: Tom Dyer. Integration and qualification plan: ChatGPT, 12 December 2026.

## Existing UI assets — reuse, do not rebuild

* **ooDialog Designer v0.46 is accepted on Alchemy main.** The native OodStudio visual editor, properties grid, form canvas, code tree, OodRichEdit, run/trace/breakpoints, flowchart and class explorer support authoring one plain ooRexx / upstream ooDialog program. JSON/XML/Markdown editor integrations and the Object Editor exist. Generated code retains the `::RESOURCE oodDesign` source for round-tripping. It runs under Windows upstream ooDialog; browser ooDialog/WASM and Linux ooDialog-Qt6 are tested with shared scenarios. The production Windows target still requires native Windows acceptance.
* **Wire UI remains an alternate client renderer** for browser, Swing, Android, GTK/Direct Linux and Windows and has a separately owned semantic contract. Never embed another business engine in a renderer or turn the Designer into a Wire authoring fork.
* **CLI UI** consumes the same semantic records for terminal/headless use.

## First UI: designer-authored document browser, read-only

Use OodStudio to build the plain ooDialog form and retain its `::RESOURCE oodDesign`.
It has a bounded list-view with title, status, form and stable identity, a selected-document details pane, a refresh command and a read-only access-status line. Controls never hold a live NotNotes Document, app, service registry, arbitrary SecurityManager target or native signing seed.

The runtime model receives a **narrow authenticated client interface** only:
1. `list(start,count)` maps to the SecuredIngress `NOTNOTES.MI/mi/list` and the protected `NotNotesReadSurface~readPage`; start >=0, 1<=count<=100. The server's `MININOTES.SEMANTIC_COLLECTION/1` projection supplies `TOTAL`, `ROWS`, `KEY`, `IDENTITY`, `REVISION`, `TITLE`, `STATUS`, `FORM`.
2. `read(key)` maps to `NOTNOTES.MI/mi/read` and `NotNotesReadSurface~readDocument`. The current read surface returns only KEY, IDENTITY, FORM, TITLE and STATUS. Do **not** depict document fields, approval history or full-document editing until a separately authorized projection actually supplies them.
3. Selection preserves server `IDENTITY` and `KEY`; ordinal positions are presentation only. No stale-selection remap by row number, no local lookup that bypasses a read.
4. On DENIED, AUTHORITY_ERROR, unavailable zone, lost session or disconnected MI, clear protected document details. Do not render cached UK-only data outside its legal footprint. The server alone determines access and active-session/role revocation.
5. A generated UI's handler may send `list`/`read` through a **host-owned authenticated named-service adapter**. It cannot choose principal, role, credential, country, route, arbitrary object message, approval or mutation. Browser/WASM must not hold a signing seed or trusted service session.

## Cross-renderer qualification

Generate the UI once with the accepted Designer. Run *the same* view-model transcript and ooDialog interaction steps under the WASM browser and Qt6 renderer; execute the unchanged .rex on real Windows before claiming its qualification. Cases: bounded list (0,1,100, invalid 101), stable identity after reordering, selected detail, explicit denial, session suspension/re-authentication, role revocation at next call, missing zone evidence, spoofed request fields and network disconnection. Screenshots alone are not acceptance.

The model witness in `tests/process/` is a Grid/Queue Fabric emulator test, **not** a native XTP production endpoint. Do not expose read approval or signature mutations until actor and transaction provenance, durable zoned storage, lawful replication, session attestation and SecurityManager grants pass the estate.

## Implementation path

1. Qualify the resident `NOTNOTES.READ` MI service over the existing process harness (dev14).
2. Add a narrow read-only UI client adapter and an OodStudio-generated .rex form, reusing the above exact names and bounds.
3. Qualify on the accepted Designer's browser + Qt6 runners; route Windows qualification to its existing lane.
4. Only later introduce authenticated actor-bound form edits, optimistic revision checks, signing and guarded transactional persistence.

Do not modify the designer/renderer packages from this service lane; coordinate their integration through the relevant owners.
