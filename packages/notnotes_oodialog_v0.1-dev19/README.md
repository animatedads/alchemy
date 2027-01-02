# notnotes_oodialog 0.1-dev19: notNotes

A notes application: people make their own forms, views and rules, fill in documents, approve
them, and replicate them between two nodes. One ooRexx program with ooDialog screens, laid out
for a phone and for a desktop, packed as `notNotes.rxa`.

Architecture: Tom Dyer. Coding: Claude (Opus 5.6) for 0.1-dev5 to dev19; Claude (Sonnet 5.6) for
dev2 to dev4; Claude (Fable 5.2) for dev1. Written by Claude (Opus 5.6).
Lane: notnotes-oodialog. Licence: CPL v1.0.

Asked for by Tom Dyer, 31 Dec 2026: "make this a competent application, rather than a thin demo.
It needs to allow the creation of document definitions, rules use, and show our estate features".

## What it does

- **Applications.** Four come with it: Service Sales Tracker, Purchase Requests, Site Visits, Site Testing.
  Anybody who designs can make another.
- **Design.** Forms with fourteen kinds of field (text, long text, number, a reading, date, yes or no, choice, another
  document, worked out by a rule, a file, a time with Now, a code with Scan, who is signed in, who is to do it), views, and rules. A changed design is checked whole,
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

New in dev19: **readings as testers write them.** A new kind of field, *a reading*, takes 0.35, `>200`, `<0.01`, N/A and LIM.

- `200+`, `over 200` and `na` are put into the one form that is kept. Anything else is refused, with examples.
- **What is not proven within its limit counts as out of it.** Zs `>0.5` against 1.0925 is out, because it may be anything above
  0.5; `<0.5` is within. Insulation `>200` is within; `<1` is out.
- A rule asks a reading for its `.least` and its `.most`: `LiveEarth.least >= 1`, `MeasuredZs.most <= ZsMax`. N/A and LIM have
  neither, so the rule does not apply to them. The bare name is there only for an exact number, so that `<5` is never reckoned with as 5.
- The report prints what was written. Each circuit says ok, OUT or not tested. New lines: "Circuits tested 5 of 12", and
  what was marked LIM, with a remark when the job names no agreed limitation. Nothing but N/A and LIM is never satisfactory.
- **Mended:** a bracket in a PDF was printed with a backslash before it (reported to lane font-pdf, REQ-00019255).
- **An application made before dev19 keeps its own design**, where these fields are numbers and take numbers only. To change one:
  Design, the field, kind "reading", and `.least` or `.most` in the rules that compare it. All devices of a company
  need dev19 before its design has a reading. dev18 refuses such a design whole and changes nothing (tried).
- Picture: evidence/29-readings-in-the-report.png.

In dev18:

- **Save, next** on every new document: it is saved and the next of its kind is there, with its name counted on (DB1/04, then
  DB1/05) and in the same place. A test named like its circuit goes on to the next circuit of that board. Ratings, types and readings
  are never carried over: one left standing would give a wrong limit that looks right.
- **Everything answers faster.** Each question had its session checked with SHA-256 in plain ooRexx. Now the native one of ooRexx 5.4
  does it, or the C library of the Android app 0.1-dev67 and later, through the place crypto.cls has for that; crypto.cls is unchanged.
  Ten exchanges took 25 seconds of computing and take 2.
- Passwords use the Android app's PBKDF2 in C when it gives the same answers as notNotes' own; otherwise notNotes' own.
- `notNotes-server FOLDER backup TARGET` copies every company while it serves.
- "print J-1001" in the Ask line offers the file to another app too. The app says at the set-up that Android's backup leaves it out.

In dev17: **Scan a barcode**, under More. A known code opens the outlet or the appliance that has it; a new one starts
a new document with the code in it. The phone's camera reads it, with the scanner of the ooRexx app 0.1-dev65 or later,
or of an app of its own; elsewhere it is typed, which is also what a hand scanner does. **Mended:** since dev13 notNotes
did not notice that it ran on Android when the native display had been loaded first. Android's file picker, handing a
report on and the scanner were never asked. After joining, it no longer says that the office's own documents are not sent.

In dev16: **the server**, which people's devices call, with a key for each person: [SERVER.md](SERVER.md). An engineer's
device gets the engineer's own jobs. An exchange is several times faster. On Android (the ooRexx app
0.1-dev64 or later, or as an app of its own) a PDF or a table is handed to the app you choose. A save that is broken off, by an empty battery
say, no longer costs the documents: they are written beside the old file, which is then replaced.

In dev15, asked for by Tom Dyer on 1 Jan 2027: **Site Testing**, an electrician's job from the office to the report;
and a device that **sends to the office by itself**, and waits when there is no coverage.

## Site Testing

An application like the others, made of forms, views and rules: its design can be read and changed in Design.

1. **The office** writes a Site and a Job, with its engineer. Somebody who may approve signs the job off.
2. **The engineer** starts a Visit: the name is there, and Now puts in the time of arrival.
3. **The board**, its circuits and a photo. From the type and the rating of a breaker the most earth fault loop
   impedance is worked out (0.95 x 230 V over 5, 10 or 20 times the rating, for B, C and D) and 80 % of it.
4. **Circuit tests, outlets, appliances.** What the numbers give is shown while they are filled in: Ze + (R1+R2), what
   is left to the limit, the most earth resistance and the least insulation of an appliance. Scan, beside a barcode,
   uses the camera; a code can also be typed. The sticker is a photo.
5. **Observations** with C1, C2, C3 or FI.
6. **The certificate** has two names: the engineer who inspected and tested, and an authorised signatory who approves
   it. Change it afterwards and it has to be authorised again. That holds for a condition report, for minor works and for an appliance report.
7. **The report** is the PDF of the certificate (More, Print the document), in a layout of its own after the order of the BS 7671 model forms. It says
   SATISFACTORY only when something was tested, no reading is out of its limits without an observation, and there is no C1, C2 or FI.

**Every report is marked DEMONSTRATION. It is not a certificate, no scheme has seen it, and it has no scheme's name, mark
or number. A competent person has to check the limits and the texts against the standard in force before anybody relies on
one.** The ten breakers in it are those of a real board; the site, Example Works, is made up.

## Sending by itself

When a device has joined an office by its address, or somebody said yes to "by itself from now on" after an Exchange,
the line under the list says how it stands: "3 documents are not sent yet", "The office has everything (13:12)".

- It tries when something is not sent, first after 15 seconds and then less and less often, to every 5 minutes.
- It sends only what the office has not got, in parts of at most 20 documents or about 1 MB. A part that arrived is kept:
  after a break it goes on with the next. A photo is sent once.
- Without coverage nothing is lost and nothing has to be pressed. All of it stands in the device's own file.
- It stops at Sign out. On the office's side: Wait for a device, with "Stay open for the next" ticked.

In dev14, most of it from Tom Dyer's first run on his phone (1 Jan 2027, dev13, native views): a date is chosen in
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
   **Wait for a device**; it shows its address. Tick "Stay open for the next" when several will call.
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
on two devices need not be the same person. Copies of dev9 and dev10 are refused: make them again. Two devices must both
have dev16 to exchange by network: an older one is refused.

## Tested, 1 and 2 Jan 2027, on the shipped notNotes.rxa

- Without a screen, on native Linux ooRexx 5.4.0 and on ooRexx/WASM 5.3.0: `t01_model` 61,
  `t04_signin` 57, `t06_design` 53, `t07_desk` 26, `t10_ask` 29, `t12_share` 37, `t15_chart` 15 checks, all passed.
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
- In real desktop windows: the same seven screen tests and `t17_exchange` (a second program is the other device; it is called, changes something and calls back) and `t18_larger`, `t20_file` and `t25_site`, from the same step files, played by
  `tests/DesktopPlayer.cls` with the system's own mouse and keys on the folder of
  `tools/build_desktop.rex` (renderer 0.1-dev31, BSF4ooRexx 850, ooRexx 5.4.0, Java 21, a virtual
  display with the openbox window manager), all passed. Without a window manager a click just after a
  window opened was sometimes lost; the cause was not looked for.

- **On a phone**, by Tom Dyer, dev13 on native Android views: setting up, signing in, new documents, three refusals by
  rules, the added-up column, Replicate, People. His ooRexx app showed passwords as he typed: it was older than its
  0.1-dev45, which hides them. Update the app.

- On the Linux Qt6 renderer 0.44.0, by its own chat, dev12: seven of these screen tests.

- `t23_sync`, 13 checks, native only: 45 readings and a photo kept without a connection and sent by itself after it; a line
  cut after the first part goes on with the second; a photo not sent twice; sending ends at Sign out.
- `t24_site`, 51 checks, native only: limits, readings with > and <, N/A and LIM, sign-offs, and the report in its good and its bad cases. `t25_site` on the
  screen at a phone's size: visit, test and appliance as an engineer writes them.
- **On a real Android 11**, Google's emulator, the ooRexx app 0.1-dev60 with native views, by a script: set up, Site
  Testing chosen, and joined to an office outside the emulator by its address. A visit saved there was in the office 36
  seconds later. Then wifi and mobile data were switched off and a visit was saved; 83 seconds after they were switched
  on again the office had it. Nobody pressed anything for either. That emulator is many times slower than a phone.
  This was a dev15 from before its last changes: the office's address was put in its file by hand, where joining
  now does it, and the engineer's name was typed.

- `t26_server`, 38 checks, native only: see SERVER.md.

- `t27_android`, 2 checks, native only: notNotes knows that it runs on Android, whoever loaded android.cls.
- `t28_native`, 16 checks, native only: crypto.cls gives the same with and without the native SHA-256; the C PBKDF2, with a stand-in.
- **dev17 on a real Android 11**, Google's emulator, the ooRexx app 0.1-dev65, native views, by a script: joined the server
  with a key of scope OWN; Android asked for the camera; the camera was shown a photograph of a real label (Code 128), which
  was read as it is printed; a new appliance was saved with that code, and the server had it a minute later without
  a button. A PDF was offered to Android's Print and Bluetooth. Pictures: evidence/27-android-scan-and-share.png.

**Not tested: dev18 and dev19 on Android at all, dev17 on a phone in somebody's hand, a real camera with its focus and light, a network with real bad coverage,
Android's file picker, a mail program taking the PDF, Windows, or a desktop somebody sits at.**

## Known limits

- It keeps honest people in their roles on one device. Whoever can read the app's files can read
  the documents, replace the passwords, or make the journal again. An approval is a name, not a
  signature.
- The exchange was tried between two programs on one machine, and between an Android emulator and its host.
- **A notNotes window can be the office too, without a server.** It serves only while it waits, and stops when that
  person's session ends, after an hour at most.
- Between two devices everybody gets all documents; only a server gives one engineer's own. Two devices that joined a
  server with keys of their own exchange through it and not with each other.
- A copy made by dev16 on a desktop or a phone cannot be read by dev15 and earlier; dev16 reads theirs.
- Scan by the camera needs the ooRexx app 0.1-dev65, or an app of its own with CAMERA. An older app asks
  `com.google.zxing.client.android.SCAN` of another app; that way was never run.
  The address shown on a phone was written from the Android app's documents and not run.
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
  in the file is shown unturned.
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
    src/NotNotesTemplates.cls   three applications, and the shelf
    src/NotNotesSiteTesting.cls Site Testing, loaded when first asked for
    src/NotNotesSiteReport.cls  its report
    src/NotNotesServer.cls      the server: companies, keys, own work
    src/notNotesServer.rex      its commands; desktop/notNotes-server starts it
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
