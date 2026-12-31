# notnotes_oodialog 0.1-dev2

notNotes with an ooDialog front end, packed as `notNotes.rxa`: a test application for
ooRexx on Android, run on the WASM (web view) display.

Architecture: Tom Dyer. Coding: Claude (Fable 5.2); notNotes core (alchemy_notnotes): ChatGPT.
0.1-dev2 coding and writing: Claude (Sonnet 5.6). Lane: notnotes-oodialog. Licence: CPL v1.0.

Asked for by Tom Dyer, 31 Dec 2026: "In order to test the oorexx on android I would like
notNotes with an ooDialog front end ... an ooDialog app which will run with the wasm
oodialog side."

## New in 0.1-dev2

- **Documents are kept outside the installed app.** The data folder is, in order: the program
  argument; `NOTNOTES_DATA`; on Android, `notNotes-data` in the app's files folder
  (`.Android~value("filesDir")`); else the current folder. Installing the `.rxa` again
  replaces only the app's own folder (`rexx/apps/notNotes`). Documents made with 0.1-dev1 are
  in that folder and are lost when 0.1-dev2 is installed over it.
- **Find**: a box above the list; only rows with a cell that holds the text are shown, case
  ignored. The status line says "1 of 3 on PHONE".
- **Logging**: console lines go through `oorexx_logging` v0.7 with the stream target of
  `oorexx_logging_stream_target` v0.1, both unchanged, packed in their own folders.

## What it is

An ordinary ooDialog program: `UserDialog`s made in the program, no resource file, nothing
of Android in it. It runs wherever ooDialog runs (the page, Qt6, Java, the app's web view).
notNotes itself (`alchemy_notnotes_v0.1-dev25`, `AlchemyNotNotes.cls`) is used as it is; not
one line of it is changed.

Two notNotes nodes, PHONE and OFFICE, run in the one program. The application on them is the
Service Sales Tracker of notNotes' own demo (customers, sales orders, service visits).

- **Main window**: choose a node and one of its views; the view's columns and rows are a
  list-view. New, Open, Replicate, Close.
- **A document**: one row for every field of its form. A reference field (a sales order's
  customer) is a drop-down of the documents it may point at. Save makes a new notNotes
  revision; Save with nothing changed makes none.
- **Replicate**: the node shown, with every other node, both ways. The status line says what
  happened (created, updated, unchanged, stale). A document changed on both nodes is a
  conflict: a box names it, and neither copy is overwritten (notNotes' own rule).
- **Kept between runs**: each node's documents are written to `NODE.notnotes.json` in the
  data directory (notNotes' own `rtoExportState`, as JSON) after every save and replication,
  and read at the start. The first start, with no files, makes two customers on PHONE and one
  on OFFICE, so the first Replicate has something to carry each way.
- The console gets a line for every action (`notNotes: ...`).

## On the phone

Open `notNotes.rxa` in the ooRexx app (0.1-dev30). Sized for a phone held upright:
220 dialog units wide, buttons 20 high. Turned, the page makes the whole dialog smaller to fit.

A walk that touches everything: Replicate (Northern Pumps arrives). New, fill in, Save. View
"Sales Orders by Customer", New, choose a customer, Save. Node OFFICE (no order there),
Replicate (it arrives). Open Acme on OFFICE, change Status, Save; node PHONE, open Acme,
change Phone, Save; Replicate: the conflict box.

## Files

    src/notNotes.rex             the program
    src/NotNotesFrontEnd.cls     the workspace: no screen in it (nodes, files, views, forms, edits, replication)
    src/NotNotesDialogs.cls      the three dialogs, in ooDialog
    src/NotNotesLog.cls          console lines through oorexx_logging
    src/ServiceSalesTracker.cls  the application: definitions, forms, first documents
    notNotes.rxa                 the files above, AlchemyNotNotes.cls and the two logging packages, with the manifest
    tools/build_rxa.rex          packs it, with oorexx_android's tools/rxa.rex
    tests/                       t01_model (36 checks), t02_ui (the screen), run_tests.rex
    evidence/                    three pictures of the screen test's page (not a phone)

Another notNotes application is a subclass of `NotNotesApplication` (its definition, its
forms, what New makes in each view, its first documents); nothing in the workspace or the
dialogs names the Service Sales Tracker.

## Tested (31 Dec 2026, 0.1-dev2)

- `t01_model.rex`: 36 passed on native Linux ooRexx 5.4.0 and on ooRexx/WASM 5.3.0, classes
  taken from the shipped `notNotes.rxa`. New: the data folder order (with a stand-in for
  `.Android`) and Find.
- `t02_ui.steps` on ooDialog/WASM in headless Chromium, 412 by 800: passed, with Find.
- With the real `android.cls` of `oorexx_android` 0.1-dev30 on Linux (no device behind it)
  the data folder comes out as `.`.
- Pitfall lint (Boston Crab 0.96): clean. `rxa.rex check`: good.

Not tested: **a phone**. Whether `filesDir` is answered in the app, the Find box with the
phone's keyboard, and native views have not been run.

## Known limits

- **A reference, once made, cannot be changed.** notNotes can add a named link to a document
  and has nothing to take one away or replace it; a second `setReferenceField` leaves two
  links of one name and `relatedDocument` answers either. So a made reference is shown
  read-only. Reported to lane notnotes-core.
- A conflict is shown, not resolved: notNotes has no merge yet.
- Approvals, referrals and the tray, script handlers, external documents and intentions have
  no screen yet.
- Removing the ooRexx app itself still removes the documents. In the WASM (web view)
  interpreter there is no files folder: the data folder is the current one.
- Trap met again (it is in the oorexx-android sphere): ooDialog sets a dialog's data after
  `initDialog`, which empties controls filled there. The dialogs call `noAutoDetection`.

## Build and test

    rexx tools/build_rxa.rex ../alchemy_notnotes_v0.1-dev25/src ../oorexx_android_v0.1-dev24/tools/rxa.rex notNotes.rxa
    rexx tests/run_tests.rex                              the model test, classes from src
    rexx tests/run_tests.rex rxa                          the same, classes from notNotes.rxa
    rexx tests/run_tests.rex rxa OODIALOG_WASM_DIR        and the screen test
