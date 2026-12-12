# ooDialog Database Lab Native v0.2 — no HTML/CSS front end

Architecture: Tom Dyer. Code: ChatGPT (GPT-6), 12 December 2026.
This package extends the accepted Alchemy Database Lab v0.1.3 with an
ooDialog-native front end, following the Designer's native OodStudio plan.
It does not duplicate the model or replace the existing browser page yet.

## Ownership

- src/OodDatabaseLabNativeModel.cls: toolkit-free catalogue projection,
  deterministic table layout/hit testing, pending-column authoring, and FK
  intents. It calls OodDatabaseLab for CREATE TABLE, replace-empty and FK
  creation. It never edits YAML or synthesizes SQL.
- src/OodDatabaseLabNative.cls: UserDialog plus OodSurfaceHost, and an
  OodSurfaceControl for table/column drawing. The controls are ooDialog
  ListBoxes, Edits, CheckBoxes and PushButtons: no CSS, DOM, SVG or JS.
- bin/native-database-lab.rex: explicit disposable-root launcher.

Create/open a test database, assemble and edit table columns (type,
nullability, primary and unique flags), create or replace a genuinely EMPTY
table, select tables from the graph, preview rows, choose ON DELETE, and drag
or click from a primary/unique column onto a child column to create a real
foreign key. Successful mutations redraw from the NoSQLServer catalogue.
Two-parent link tables display as compact junctions.

## Safety

Populated-table replacement and unsafe FK rebuilding are refused by the
backend. FK addition is permitted only for empty, unreferenced child tables
through the published Database Lab model. The tool is a disposable test
bench, not a production migration system. No direct catalogue writes,
JS-owned SQL, or multi-user transactional promises.

## Run on an ooDialog-capable host

Put the following src directories on REXX_PATH before starting ooRexx:
this package, oorexx_oodialog_database_lab_v0.1.3,
oorexx_oodialog_designer_v0.46 (OodSurface kit),
nosqlserver_v0.92-dev1, alchemy_objects_v0.8, oorexx_crypto_v0.1.

The host must provide ooDialog.cls (Windows, ooDialog/WASM or Qt6). Run:

    rexx bin/native-database-lab.rex /tmp/my-disposable-dblab

Choose a new disposable root: never point it at production data.

## Qualification

Managed Autobuilder runs tests/native_graph_smoke.rex under a temporary
root, with the real OodDatabaseLab v0.1.3 FileDatabaseEngine. Tests cover
catalogue projection, key/nonkey selection, both persisted foreign keys for
customers/sales, graph layout/hit testing, reopen and protected schema edit.

Native rendering and pointer interaction still require separate end-to-end
qualification on ooDialog/WASM and Qt6. A passing model gate is not proof
of visual execution. The Autobuilder test never loads the optional native
UserDialog class on a headless host.

Integration with Claude's native OodStudio should be a Tools menu launcher
that starts this dialog with a disposable root. Do not load NoSQLServer
classes into OodDesign's ordinary editing/reflection session.

## Native control geometry (v0.2)

All 24 interactive controls use `OodDbNativeLayout` for their dialog-unit
rectangles. This controller is shared by the native host and a headless
layout-overlap regression. The 640x460 native form separates the type list,
nullable/primary/unique checks, relationship actions, graph and preview.
The graph surface's model setter is now available during initialization.
