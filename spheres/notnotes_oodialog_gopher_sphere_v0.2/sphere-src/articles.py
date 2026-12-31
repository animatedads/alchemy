# Architecture: Tom Dyer. Coding: Claude (Fable 5.2). Written by: Claude (Fable 5.2).
# The articles of the notnotes-oodialog sphere. Run: python3 articles.py PACKAGE_DIR OUTDIR
import json, sys, pathlib, hashlib
V = "0.2"
PKG = "notnotes_oodialog_v0.1-dev1"
ROOT = pathlib.Path(sys.argv[1])
def sha(member): return hashlib.sha256((ROOT / member).read_bytes()).hexdigest()
def art(id, title, summary, invariants, procedure, prov):
    return {"kind": "article", "id": id, "version": V, "sphere": "notnotes-oodialog", "title": title,
            "summary": summary, "authority": "project-artifact", "invariants": invariants,
            "procedure": procedure,
            "provenance": [{"artifact": PKG, "sha256": sha(m), "member": m, "claim": c} for m, c in prov]}
A = []
A.append(art("notnotes-oodialog.start", "Start here: notNotes with an ooDialog front end, as one .rxa",
 "notnotes_oodialog is notNotes (alchemy_notnotes_v0.1-dev15, used unchanged) with a front end written as an ordinary ooDialog program, packed as notNotes.rxa. Tom Dyer asked for it on 31 Dec 2026 as a test application for ooRexx on Android, to run on the WASM (web view) display. Lane: notnotes-oodialog (Claude). Status 31 Dec 2026: 0.1-dev1 is on main with Autobuild PASS; Tom Dyer ran notNotes.rxa on his phone in native views (views listed, a document saved) and called it a decent mobile app. The work that follows is in the article notnotes-oodialog.next-work. notNotes core stays with lane notnotes-core (ChatGPT). Two layers. NotNotesFrontEnd.cls has no screen in it: NotNotesWorkspace makes the nodes an application names (PHONE and OFFICE), installs the application on each, keeps each node's documents in DATA_DIRECTORY/NODE.notnotes.json (notNotes' own rtoExportState written with json.cls, read back with rtoImportState), and gives a screen what it shows: viewIds, viewColumns, viewRows (texts), formFor (the fields of a definition in the order shown: notNotes keeps fields in a Directory, which has no order, so the order is a NotNotesForm, as a Notes form), beginEdit and commitEdit (a NotNotesEdit holds a document's fields as entries of kind TEXT, REFERENCE or FIXED; nothing reaches notNotes until commitEdit, which makes one revision and writes the node's file, or none when nothing changed), replicate and replicateAll (both ways, a NotNotesReplicationReport with the counts by status and the ids in conflict). NotNotesDialogs.cls shows that with three UserDialogs made in the program: NotNotesMainDialog (node, view, a list-view, New, Open, Replicate, Close), NotNotesDocumentDialog (a row per form field; a reference is a drop-down list), NotNotesChooseDialog. ServiceSalesTracker.cls is the application: the definitions of notNotes' own demo, forms, what New makes in each view, and the first documents. An application is a subclass of NotNotesApplication; nothing in the workspace or the dialogs names one application.",
 ["AlchemyNotNotes.cls is not edited here; what the front end needs of it is a request to lane notnotes-core.",
  "The front end is plain ooDialog: nothing of Android, the page or Qt in it, so one program tests every renderer.",
  "A screen never changes a stored document directly: it fills a NotNotesEdit and commitEdit applies it. node~document answers the stored object itself, so editing it and then cancelling would have changed it.",
  "A reference field already made is shown and not changed: notNotes can add a named link and cannot remove or replace one.",
  "The dialogs call noAutoDetection: ooDialog sets a dialog's data after initDialog and would empty the controls filled there."],
 ["Build: rexx tools/build_rxa.rex NOTNOTES_SRC RXA_TOOL notNotes.rxa (RXA_TOOL is oorexx_android's tools/rxa.rex).",
  "On a phone: open notNotes.rxa in the ooRexx app, mode WASM.",
  "On a desktop: put the five files of the archive in one folder and run rexx notNotes.rex [DATA_DIRECTORY] with an ooDialog.",
  "A new application: subclass NotNotesApplication (definition, forms, composeFor, seed, nodeIds) and give it to NotNotesWorkspace~new."],
 [("README.md", "What it is, what was tested, the limits."), ("src/NotNotesFrontEnd.cls", "The workspace."),
  ("src/NotNotesDialogs.cls", "The dialogs."), ("src/ServiceSalesTracker.cls", "The application."),
  ("src/notNotes.rex", "The program."), ("tools/build_rxa.rex", "The pack tool."), ("notNotes.rxa", "The archive.")]))
A.append(art("notnotes-oodialog.testing", "How it is tested, the results of 0.1-dev1, and what only a phone can show",
 "Two tests, run by tests/run_tests.rex. t01_model.rex is the workspace without a screen, 27 checks: the views and their columns, the first documents on each node, a form's order, replication both ways with its counts, a sales order on OFFICE that points at a customer made on PHONE and resolves there after replication, a made reference being FIXED, an unchanged edit making no revision, the same customer changed on both nodes giving one conflict with both copies kept, and a second workspace reading the two files the first wrote (texts, the reference, the revision, and a new id that reuses none). 31 Dec 2026: 27 passed on native Linux ooRexx 5.4.0 built from GitHub mirror 934f38cb (the revision the Android app is built from) and 27 passed on ooRexx/WASM 5.3.0. t02_ui.steps drives notNotes.rex on ooDialog/WASM v0.43.2 in headless Chromium, in a page 412 by 800, with that lane's tools/oodtest.py: 67 steps (replicate, a new customer through the form, the orders view, a new order with its customer chosen from the drop-down, the order opened with its reference read-only, node OFFICE, replicate, the same customer changed on both nodes, the conflict box); passed. Both were also run with every class taken out of the shipped notNotes.rxa. The oodWeb.cls of that rig is the same file, byte for byte, as the one in oorexx_android_v0.1-dev24. In a page 800 by 380 the page scales the dialog to 0.62 and shows it whole. Not tested: a phone; the app's own path (native ooRexx behind the web view, oorexx_android's tests/hosttest with webbridge.py), which was not rebuilt for this; the keyboard over the document dialog. Autobuild runs the manifest and the model test with the classes from the archive; the screen test needs the ooDialog/WASM site, python3 with Playwright and a Chromium, and is run by hand.",
 ["Say which a result comes from: a phone, the WASM interpreter behind the page, or the native Linux build.",
  "The screen test's first console line names the interpreter, so t02 has no .expect file: its steps are the test.",
  "A test that fills a control and reads it back must wait until initDialog has run (wait for a text the dialog sets)."],
 ["rexx tests/run_tests.rex : the model test, classes from src and ../alchemy_notnotes_v0.1-dev15/src.",
  "rexx tests/run_tests.rex rxa : the same with every class from notNotes.rxa (what Autobuild runs).",
  "rexx tests/run_tests.rex rxa OODIALOG_WASM_DIR : and the screen test; OODIALOG_WASM_DIR is oodialog-wasm of animatedads/oorexx."],
 [("tests/t01_model.rex", "The 27 checks."), ("tests/t02_ui.steps", "The 67 steps."), ("tests/run_tests.rex", "The runner."),
  ("evidence/wasm-1-main.png", "The main window in the test's page."), ("evidence/wasm-2-new-order.png", "A new order with its customer."),
  ("evidence/wasm-3-conflict.png", "The conflict box."), ("README.md", "Tested and not tested.")]))
A.append(art("notnotes-oodialog.next-work", "Handover of 31 Dec 2026: the next three days of work on this lane",
 "Claude (Fable 5.2) handed this lane to the next model (Sonnet) on 31 Dec 2026. The whole handover is the file HANDOVER.md in this sphere's folder (spheres/notnotes_oodialog_gopher_sphere_v0.2/HANDOVER.md on main): where things stand, ten rules, the kit check, the work, the exact steps to make and submit a version, the traps already met, and how to rebuild the workspace. The plan is Claude's proposal; Tom Dyer decides the order, and his phone reports come before it. Day 1, version 0.1-dev2: the data folder is chosen (argument, NOTNOTES_DATA, a folder Android keeps, then the current one) so documents live through a reinstall; a find box on the main window, filtered in the workspace; the console lines through oorexx_logging if it is pure ooRexx. Day 2, 0.1-dev3: a read-only conflict viewer (both nodes' copies field by field); Approve and Reject on a document if notNotes core alone supports it; a changeable reference only if lane notnotes-core answers REQ-00017539 with a core that can replace a link. Day 3, 0.1-dev4: a second application (Site Visits) with a chooser at start and files named by application; a user guide article.",
 ["AlchemyNotNotes.cls, oorexx_android and ooDialog are not edited from this lane; needs go as requests.",
  "A published version folder is never changed; a new version is a new folder.",
  "Each day ends with a version submitted through tools/alchemy_submit.py and notNotes.rxa sent to Tom.",
  "Every update names architecture, coding and writer, and where each result was seen (phone, WASM page, native Linux)."],
 ["Read HANDOVER.md whole before any work.",
  "Run its kit check (section 3); do not start if the baseline tests do not pass.",
  "Do the day's items in order; when an item says to stop and report, do that and take the next item.",
  "Make, test and submit the version by section 5, in that order."],
 [("README.md", "State of 0.1-dev1 and its known limits, which the plan starts from."), ("tests/run_tests.rex", "The baseline the kit check runs.")]))
out = pathlib.Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
for a in A:
    (out / (a["id"] + ".json")).write_text(json.dumps(a, indent=1, ensure_ascii=False) + "\n")
print(len(A), "articles")
