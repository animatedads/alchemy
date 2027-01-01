# notnotes_oodialog 0.1-dev14: notNotes

A notes application: people make their own forms, views and rules, fill in documents, approve
them, and replicate them between two nodes. One ooRexx program with ooDialog screens, laid out
for a phone and for a desktop, packed as `notNotes.rxa`.

Architecture: Tom Dyer. Coding: Claude (Opus 5.6) for 0.1-dev5 to dev14; Claude (Sonnet 5.6) for
dev2 to dev4; Claude (Fable 5.2) for dev1. Written by Claude (Opus 5.6).
Lane: notnotes-oodialog. Licence: CPL v1.0.

Asked for by Tom Dyer, 31 Dec 2026: "make this a competent application, rather than a thin demo.
It needs to allow the creation of document definitions, rules use, and show our estate features".

## What it does

- **Applications.** Three come with it: Service Sales Tracker, Purchase Requests, Site Visits.
  Anybody who designs can make another.
- **Design.** Forms with nine kinds of field (a file, text, long text, number, date, yes or no, choice,
  another document, worked out by a rule), views, and rules. A changed design is checked whole,
  then put to work under the documents already there.
- **Rules**, in the estate engine's FEEL profile. A rule checks a document before it is saved,
  works out a field, or asks for an approval. It is checked while it is written, with what may
  come next offered, and can be tried on a real document. "What the rules say" shows every rule
  on a document, its answer and the values it read.
- **Ask.** Type "requests over 1000", "refer build server to manager", "set quantity of desk
  lamps to 8" or "what is waiting for approval". The Intention Service asks for what is missing
  and wants a yes before a document is changed. "Replicate" and "print" are done at once.
- **Approvals** name the person and the revision. A document changed after its approval waits
  again. A person can be asked to decide, and finds it in "Referred to me".
- **People.** Five things a person may do: read, write, approve, design, look after people.
- **Journal.** Who did what and what it changed, each line hashed with the one before it.
- **Out.** A document as PDF; a view as xlsx, ods or csv (in the folder `out`).
- **Replication** between two nodes, both ways, with conflicts shown and nothing overwritten.

## Whose work it stands on (all used unchanged; coding: ChatGPT unless said)

| For | Package |
|---|---|
| Documents, views, replication, referrals | `alchemy_notnotes` |
| People, sessions, roles, the guard | `oorexx_ldap_identity_v0.1-dev9`, `oorexx_rasenfalcon_auth_roles_v0.1-dev2`, `alchemy_objects_v0.8` |
| Rules | `oorexx_business_rules_v0.1-dev13` |
| Ask | `oorexx_intention_service` |
| PDF, spreadsheets | `notnotes_mini_approval_app_v0.1-dev24` (its vendor/pdf and vendor/spreadsheet) |
| Hashes | `oorexx_crypto_v0.8.6` |
| Flow chart | `oorexx_oodialog_designer_v0.98`, its OodFlow files (Claude) |
| Log | `oorexx_logging_v0.7`, `oorexx_logging_stream_target_v0.1` (Claude) |

The spreadsheet writer calls the shell's `mkdir` and `zip`. A web page has neither and a phone
is not known to have them, so `NotNotesWorkbook.cls` is a subclass that writes the archive in
plain ooRexx.

## Run it

- **Phone:** open `notNotes.rxa` in the ooRexx app.
- **Desktop, new in dev7:** the folder made by `tools/build_desktop.rex`; in it, `./notNotes`. It holds
  ooRexx, BSF4ooRexx, ooDialog's Java/Swing renderer and notNotes; the person needs Java 21 (Linux,
  64-bit Intel or AMD). Documents are kept in `notNotes-data` in the person's own folder. The folder
  itself is not in this package: 27 MB, most of it other people's binaries.
- With another ooDialog: unpack the archive, keeping its folders, and run
  `rexx notNotes.rex [DATA_DIRECTORY]`. The desktop layout is used when the screen is 1000 or more wide.
- The first start asks who looks after notNotes. Tick "Also add people for a demonstration" to
  get FIELD, MANAGER and AUDITOR with the same password.
- `NOTNOTES_DATA` names the data folder, `NOTNOTES_APP=PurchaseRequests` opens one application,
  `NOTNOTES_LAYOUT=PHONE` or `WIDE` chooses the layout.

A folder made by 0.1-dev5 opens: its documents, passwords and approvals are kept (tried by hand
on native Linux).

**To show it to people: [WALK.md](WALK.md), ten minutes.**

New in dev14, most of it from Tom Dyer's first run on his phone (1 Jan 2027, dev13, native views): a date is chosen in
a date box; what a rule works out is shown as soon as a number is filled in; a refusal puts the cursor in the field it
names, and two refusals stand on two lines; a window uses a phone's whole height, so most forms have one page; columns
are as wide as what is in them. On the desktop the renderer is 0.1-dev31, and messages wrap. Repaired: Design opened
after the session was over (found by the Linux ooDialog chat, REQ-00018535).

In dev13: files in documents. Repaired: on the desktop a row clicked in the first half second could stay unread.

In dev12: the desktop window can be made larger; a view can add up one of its columns (Design, a view, Add up);
numbers are numbers in an xlsx or ods.

## Files in documents

A field of the kind "a file" holds a picture or any other file: Quote in Purchase Requests, Photo in Site Visits,
or a field of your own (Design, a form, Add a field). An application that is already in use keeps its design; add the
field there. Press **File...** beside the field. On a phone it asks Android's own picker.

- **Look at it** shows png, jpg and gif pictures, and text (its first 30,000 characters), in notNotes' own window.
- **Save a copy** writes it to the folder `out`. **Open it**, on a desktop, hands pictures, PDFs, texts and office files
  to the system's program. Other kinds are not opened from here: a program that somebody attached is never started.
- **Take it out** removes it. When no document on this device has it, its bytes are deleted.
- A rule can ask for one: `Quote.given = 1`. The journal says who attached, read and took out a file.
- It goes along to other nodes and devices, encrypted. One file may have 4 MB (50 KB in a web page), one copy 40 MB.

The bytes are kept beside the documents, in `APPLICATION.files`, one file for each. They are not encrypted there.

## A rule as a flow chart

- **For a document:** More, What the rules say, a rule, Show it as a chart. Each question of the rule stands
  in a diamond, with what the document has under it; the way the document took is drawn thick, and where it
  ended is coloured. A question that found an empty field is red: there the rule could not go on.
- **For a rule being written:** Chart, in the rule's window.
- The wheel zooms and the background can be dragged; on a phone, only as far as its display passes these on.

The chart control is OodFlowChart of the ooDialog Designer 0.98 (Tom Dyer; coding: Claude), unchanged. The rules
engine parses the rule and says which parts it looked at; `NotNotesRuleChart.cls` puts them in reading order.

## Two devices

**Over a network** (a desktop or the Android app; a web page has no sockets):

1. On the first device: More, Other devices. Somebody with ADMIN sees the sharing code there. Press
   **Wait for a device**; it shows its address.
2. On the second, at the start: `(join another device)`, that address, the code, and a name. It gets the design
   and the documents, and a node name of its own such as `LAPTOP-7F3A`, so no two devices number alike.
3. After that: one waits, the other types its address and presses **Exchange**. Each takes the other's copy.

**By a file:** Give a file makes one in the data folder's `out`, its name ending in `.notnotes-copy`; type the
file's name where the address goes. On a phone, Send the file on hands it to another app as text.

The newer design goes along. A document changed on both sides is not overwritten: compare the two and keep one.
What is kept is a new revision that descends from both, so the other device takes it. An approval is asked for again.

What protects it: a copy is encrypted (ChaCha20; attached files with HMAC-SHA256 in counter mode, because ChaCha20
written in ooRexx takes 8 seconds for 1 MB and this 1) and sealed (HMAC-SHA256), with keys made from the sharing code
(100 random bits). A device that calls must prove that it has the code, and so must the one that answers; the code
itself is never sent. A copy is refused when it was changed, when it comes from an application made apart from this
one, or when it has a script in it. Five callers without the code end the waiting. **Whoever has the code can read
everything and can make copies that say anything. Somebody on the network can see that two devices talk, and how
much. This protocol is notNotes' own and nobody else has reviewed it.** The port is 47114 (`NOTNOTES_PORT`), open
only while the window waits; a firewall may have to let it in. People and passwords do not go along: the same name
on two devices need not be the same person. Copies of dev9 and dev10 are refused: make them again.

## Tested, 1 Jan 2027, on the shipped notNotes.rxa

- Without a screen, on native Linux ooRexx 5.4.0 and on ooRexx/WASM 5.3.0: `t01_model` 61,
  `t04_signin` 57, `t06_design` 51, `t07_desk` 26, `t10_ask` 29, `t12_share` 37, `t15_chart` 15 checks, all passed.
- On the screen, on ooDialog/WASM in headless Chromium: `t02_ui`, `t03_sites`, `t05_signin` and
  `t08_studio` at a phone's size (412 by 800), `t13_devices`, `t14_join` too; `t09_wide` at a desktop's (1280 by 860), all passed.
- `t21_date` and `t22_fridge` on the screen at a phone's size; the second is what Tom Dyer did on his phone.
- `t19_files`, 42 checks, native only: files attached, refused, kept, copied to another device, settled and taken out;
  the key stream against Python. `t20_file` on the screen at a phone's size.
- `t16_wire`, 19 checks, native only: two devices over a socket in one program, a wrong code, a stranger; and
  PBKDF2 and ChaCha20 against Python, RFC 8439 and `crypto.cls`.
- The xlsx and ods archives were opened with Python's zipfile, and the xlsx with openpyxl.
- Pitfall lint clean. `rxa.rex check`: good.

- `t11_javakeys`, 11 checks, on the desktop folder: PBKDF2 and SHA-256 by Java give the values that
  Python's hashlib gives.
- In real desktop windows: the same seven screen tests and `t17_exchange` (a second program is the other device) and `t18_larger` and `t20_file`, from the same step files, played by
  `tests/DesktopPlayer.cls` with the system's own mouse and keys on the folder of
  `tools/build_desktop.rex` (renderer 0.1-dev31, BSF4ooRexx 850, ooRexx 5.4.0, Java 21, a virtual
  display with the openbox window manager), all passed. Without a window manager a click just after a
  window opened was sometimes lost; the cause was not looked for.

- **On a phone**, by Tom Dyer, dev13 on native Android views: setting up, signing in, new documents, three refusals by
  rules, the added-up column, Replicate, People. His ooRexx app showed passwords as he typed: it was older than its
  0.1-dev45, which hides them. Update the app.

- On the Linux Qt6 renderer 0.44.0, by its own chat, dev12: seven of these screen tests.

**Not tested: dev14 itself on a phone, files and the exchange on a phone, Windows, or a desktop somebody sits at.**

## Known limits

- It keeps honest people in their roles on one device. Whoever can read the app's files can read
  the documents, replace the passwords, or make the journal again. An approval is a name, not a
  signature.
- The exchange was tried between two programs on one machine, not between two machines, and not on a phone.
  Send the file on, and the address shown on a phone, were written from the Android app's documents and not run.
- Two designs changed on both sides at once are not merged: one is changed once more and goes along.
- A reference to another document, once made, cannot be changed: the core can add a link and not
  replace one (REQ-00017539).
- Rules compare numbers, dates, choices and yes or no. They cannot compare texts, because the
  engine's profile binds numbers only.
- **Passwords** are kept by PBKDF2-HMAC-SHA256: on the desktop 600,000 rounds by Java's library, in the Android app
  20,000 by ooRexx 5.4's own SHA-256 (0.4 seconds on the machine it was written on; not timed on a phone). A web
  page has neither: ten rounds of salted SHA-256, and the first screen says so. Each line of `notNotes.passwords`
  names its method and rounds, and a weaker one is made again at the next right password.
- After five wrong passwords in a row a name waits 30 seconds, and each further wrong one doubles the
  wait, up to an hour. It is kept over a restart (`notNotes.passwords.tries`). A new password ends it.
- **A forgotten password:** somebody with ADMIN sets a new one under More, People. If nobody can, delete
  `notNotes.passwords` and `notNotes.people` and set notNotes up again. So whoever can delete those files
  becomes the one who looks after it. Documents that were approved before still show who approved them.
- On Windows nobody can sign in: `RFAuthentication` reads `/dev/urandom`.
- Files: Android's picker was written from the Android app's documents and not run. On a phone a saved copy stays in
  the app's own folder, because the app cannot hand a file to another app. A photo that a camera turned by a mark
  in the file is shown unturned. Every exchange sends all files again.
- Only the main window can be made larger.
- In a spreadsheet a date is a text. An added-up column is not added up there: its numbers are numbers, so the
  spreadsheet can do it.
- On native views of the Android app before its 0.1-dev45 a password shows as it is typed.

## Files

    src/notNotes.rex            the program
    src/NotNotesDialogs.cls     main window, document, journal, sign-in
    src/NotNotesStudio.cls      design of forms, views and rules; people; a new application
    src/NotNotesScreen.cls      what the screens share
    src/NotNotesAsk.cls         plain words, through the Intention Service
    src/NotNotesSignIn.cls      people, passwords, the protected methods, the desk the screens use
    src/NotNotesFrontEnd.cls    the workspace: nodes, files, edits, approvals, export; no screen
    src/NotNotesDesign.cls      an application as data
    src/NotNotesRules.cls       joins documents to the rules engine
    src/NotNotesJournal.cls     the journal
    src/NotNotesTemplates.cls   the three applications, and the shelf
    src/NotNotesWorkbook.cls    spreadsheets without a shell
    src/NotNotesPicture.cls     which files can be shown, and how large a picture is
    src/NotNotesCopy.cls        what one device gives another; a device that joins
    src/NotNotesRuleChart.cls   a rule and the way of a document, as nodes and edges
    src/NotNotesChart.cls       the chart's window, loaded when first asked for
    src/NotNotesWire.cls        the exchange over a network, loaded when first asked for
    src/NotNotesKeys.cls        hashing and ChaCha20, by what the device has
    src/NotNotesJavaKeys.cls    Java's own, for the desktop
    src/NotNotesLog.cls         console lines
    src/notNotesDesktop.rex     dresses the desktop windows, then calls notNotes.rex
    desktop/                    the starter and the README of the desktop folder
    tools/build_rxa.rex         packs the archive
    tools/build_desktop.rex     makes the desktop folder
    tests/run_tests.rex         the tests, on the archive itself
    tests/DesktopPlayer.cls     plays the screen steps in desktop windows
    evidence/                   pictures of the screen tests' page
