# Wire UI Swing sphere

## What this sphere preserves

This sphere is the project knowledge boundary for turning compiled Wire UI journeys into defensive Java Swing while preserving Wire UI authority separation.

The core architectural statement is:

```text
Wire UI Builder
    -> renderer-neutral semantic facts
    -> Wire UI Server / WIRE-UI/0.1
    -> exact renderer profile + definitions + materials + view state
    -> WireSwingRuntime semantic mirror
    -> preflight render plan
    -> EDT-confined JComponents
```

Swing is deliberately **not** a second application model. It owns component instances, local focus/selection/edit state before an action, renderer caches, presentation and local failure containment. It does not own journey transitions, business state, action permission, authentication, experiments or release selection.

## Important current compatibility facts

The 2026-08-28 19:19 roll-up contains the current Server/Builder line used for continuation:

- Wire UI Server v0.17
- Wire UI Builder v0.11
- Alchemy Wire UI JS v0.4-dev4
- Wire UI Swing v0.2-dev3

The historical roll-up copy is not the newest qualified Swing implementation. `wire_ui_swing_v0.2-dev10` was a historical source-qualified implementation baseline in this repository. It preserves the Server v0.17 authority/cache/workspace contracts, adds authoritative bounded virtual collection demand through `RangeRequested`, and adds the modern renderer-owned desktop material plus the NotNotes Java presentation fixture. Historical dev3/dev6 trees remain recovery evidence; historical integration evidence remains useful.

Server v0.17 adds result-freshness evidence to the existing workspace command context seam. A Swing successor must preserve `UI_ACTION.detail.workspaceContext` as opaque server-projected event-time evidence, including `resultRevision`, `resultQueryRevision`, `resultScopeRevision`, `resultOrderRevision` and `resultCurrent`. It must not derive those facts—or `selectedIds`—from local Swing table/list state.

## Retrieval strategy

Start with:

- `ref.wire-ui-swing.architecture`
- `ref.wire-ui-swing.continuation`
- `ref.wire-ui-swing.workspace-context`
- `ref.wire-ui-swing.definition-manifest`
- `ops.wire-ui-swing.edt-action-boundary`

Searchable corpus aliases include `workspaceContext`, `resultRevision`, `GRID12`, `LIST_MOVE`, `BSF4ooRexx`, `sealed dev5`, `definition cache` and `UI_MATERIAL_SET`.

## Related sphere

The separate `java` sphere owns general Java/Swing language doctrine such as EDT discipline and transactional Swing rendering. This sphere intentionally specializes those principles for Wire UI protocol, Builder, Server, ooRexx/BSF and qualification continuity.


## Historical presentation head — dev12

`packages/wire_ui_swing_v0.2-dev12` is a historical presentation baseline. Dev12 is a renderer-presentation successor over dev10's complete semantic/runtime qualification and dev11's semantic document/status-chip cut. It adds projected secondary document metadata, clearer renderer-local navigation selection and repairs the interactive NotNotes launcher.

The authority boundary remains unchanged: extra display metadata never widens action detail, navigation highlighting does not itself navigate, projected status never decides lifecycle feasibility, and bounded `RangeRequested` plus opaque `workspaceContext` remain server/application-owned contracts.

For presentation work, the web client remains the visual-quality benchmark. Swing owns pixels and local presentation mechanics only.

## Latest continuation

Dev16 is accepted; dev17 is submitted but qualification pending.
