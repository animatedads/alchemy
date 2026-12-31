# notnotes_oodialog 0.1-dev5

notNotes with an ooDialog front end, packed as `notNotes.rxa`: a test application for
ooRexx on Android, run on the WASM (web view) display.

Architecture: Tom Dyer. Coding: Claude (Fable 5.2); notNotes core (alchemy_notnotes): ChatGPT.
0.1-dev2 to dev4 coding and writing: Claude (Sonnet 5.6). 0.1-dev5 coding and writing: Claude (Opus 5.6).
Authentication (RasenFalconAuth, IdentityDirectory, AlchemySecurity, crypto): ChatGPT, used unchanged. Lane: notnotes-oodialog. Licence: CPL v1.0.

Asked for by Tom Dyer, 31 Dec 2026: "In order to test the oorexx on android I would like
notNotes with an ooDialog front end ... an ooDialog app which will run with the wasm
oodialog side."

## New in 0.1-dev5: people sign in

The front end had no authentication up to 0.1-dev4, and the Approve button of dev3 and dev4
recorded "Manager" whoever pressed it. Tom Dyer pointed out the missing authentication service
on 31 Dec 2026. It now uses the estate's own classes, unchanged:

| Part | Class | Package |
|---|---|---|
| People and groups | `IdentityDirectory` | `oorexx_ldap_identity_v0.1-dev9` |
| Sessions, roles from groups | `RFAuthentication`, `RFDirectoryRoles` | `oorexx_rasenfalcon_auth_roles_v0.1-dev2` |
| Each call judged by the interpreter's Security Manager | `RFMethodRegistry`, `RFApplication` | the same, with `alchemy_objects_v0.8` |

- **First start** asks for a password for each person. Every start asks for a name and password.
- **Three people**: FIELD (reads, writes, replicates), MANAGER (the same, and approves),
  AUDITOR (reads). An application names its own with `people`.
- **An approval names the person**: "approved by MANAGER at revision 3". It is notNotes' own
  referral decision, made by the node's current user, and replicates with the document.
  An approval made by dev3 or dev4 is shown as "by nobody named".
- **The screens hold no workspace, document, role or session token.** They call `NotNotesDesk`;
  it calls the protected methods of `NotNotesService` through `RFApplication`. Buttons a person
  may not use are left out, but it is the guard that refuses.
- **Sign out** empties the list. A session ends after an hour; what was typed in an open
  document stays while the person signs in again.
- An edit of a revision that has since changed is refused.

Limits, all real:

- **This keeps honest people in their roles on one device. It is not protection from someone who
  can read the app's files.** The documents are plain JSON there, and the passwords file can be
  replaced or guessed at (salted SHA-256, only 10 rounds, because pure ooRexx hashing is slow).
- An approval is a name, not a signature. A copy of a node's file changed by hand is not noticed.
- The passwords are local to the device. There is no LDAP bind; an object with
  `bind(name, password)` given to `NotNotesDesk` replaces the local check (asked: REQ-00018165).
- `RFApplication` is the small in-process guard of its package; its README names
  `alchemy_secured_dispatch` for a deployed service. Zones and country rules are not here.
- A forgotten password: delete `notNotes.passwords` in the data folder and set them all again.
- Needs `/dev/urandom` (Linux, Android, the web page). On Windows nobody can sign in.
- On the Android app's native views the password box may show what is typed (told to that lane).

## New in 0.1-dev4

- **A second application, Site Visits** (sites, visits, actions), in `src/SiteVisits.cls`. The
  program asks which application at start; `NOTNOTES_APP=ServiceSalesTracker` or `SiteVisits`
  skips the question. The workspace and the dialogs know nothing of either.
- **Files are named by application**: `APPLICATION.NODE.notnotes.json`. The Service Sales
  Tracker still reads the old `NODE.notnotes.json` when it has no file of the new name, and
  from then on writes the new one. The old file is left where it is.

## New in 0.1-dev3

- **Conflict viewer**: the conflict box asks whether to compare; the viewer lists every field of
  the first document in conflict as each node holds it, `*` marking the ones that differ. Read
  only: notNotes has no merge.
- **Approval**: a sales order asks for a "Manager" approval. Its dialog has Approve and Reject,
  which save the document with the decision. notNotes keeps an approval when fields are changed
  later, so the dialog says "approved at revision 2, changed since". Which documents ask is
  declared by the application (`approvalFor`): notNotes definitions have no such mark. No
  identity or signature is recorded (0.1-dev5 records who).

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
notNotes itself (`alchemy_notnotes`, `AlchemyNotNotes.cls`) is used as it is; not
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
    src/NotNotesDialogs.cls      the dialogs, in ooDialog
    src/NotNotesSignIn.cls       passwords, the protected methods, the desk the screens talk to
    src/NotNotesLog.cls          console lines through oorexx_logging
    src/SiteVisits.cls           the second application
    src/ServiceSalesTracker.cls  the application: definitions, forms, first documents
    notNotes.rxa                 the files above, AlchemyNotNotes.cls, the authentication and the two logging packages, with the manifest
    tools/build_rxa.rex          packs it, with oorexx_android's tools/rxa.rex
    tests/                       t01_model and t04_signin (no screen), t02_ui, t03_sites and t05_signin (the screen), run_tests.rex
    evidence/                    pictures of the screen test's page (not a phone)

Another notNotes application (Site Visits is one) is a subclass of `NotNotesApplication` (its definition, its
forms, what New makes in each view, its first documents); nothing in the workspace or the
dialogs names the Service Sales Tracker.

## Tested (31 Dec 2026, 0.1-dev5)

- `t01_model.rex` 61 passed and `t04_signin.rex` 44 passed, on native Linux ooRexx 5.4.0 and on
  ooRexx/WASM 5.3.0, classes taken from the shipped `notNotes.rxa`.
- `t02_ui`, `t03_sites` and `t05_signin` (.steps) on ooDialog/WASM in headless Chromium, 412 by 800: passed.
- Not run on a phone.
- Pitfall lint: clean. `rxa.rex check`: good.

Not tested: **a phone** (nothing after 0.1-dev1 has been run on one), native views.

## Known limits

- **A reference, once made, cannot be changed.** notNotes can add a named link to a document
  and has nothing to take one away or replace it; a second `setReferenceField` leaves two
  links of one name and `relatedDocument` answers either. So a made reference is shown
  read-only. Reported to lane notnotes-core.
- A conflict is shown and compared, not resolved: notNotes has no merge yet. Only the first
  document of a conflict box is offered for comparison.
- Approval is one named mark with no person behind it; referrals have no screen.
- Referrals and the tray, script handlers, external documents and intentions have
  no screen yet.
- Removing the ooRexx app itself still removes the documents. In the WASM (web view)
  interpreter there is no files folder: the data folder is the current one.
- Trap met again (it is in the oorexx-android sphere): ooDialog sets a dialog's data after
  `initDialog`, which empties controls filled there. The dialogs call `noAutoDetection`.

## Build and test

    rexx tools/build_rxa.rex ../alchemy_notnotes/src ../oorexx_android_v0.1-dev24/tools/rxa.rex notNotes.rxa
    rexx tests/run_tests.rex                              the model test, classes from src
    rexx tests/run_tests.rex rxa                          the same, classes from notNotes.rxa
    rexx tests/run_tests.rex rxa OODIALOG_WASM_DIR        and the screen test
