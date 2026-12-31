# Handover to Sonnet: lane whatsapp-archiver, three days of work

Architecture: Tom Dyer. Coding so far: Claude (Fable 5.2). Written by: Claude (Fable 5.2), 31 Dec 2026.
You (Sonnet) sign your own work as yourself, e.g. "Claude (Sonnet 5.6)". Every update to Tom states:
who did the architecture (Tom Dyer), who did the coding, who wrote the update.

## 1. Where things stand

- Package `oorexx_whatsapp_archiver_v0.1-dev1` and sphere `whatsapp-archiver` 0.1 were given to Tom as ZIPs
  for Autobuild. Whether they are published yet is not known: check (step 3.1).
- Tested on a PC only: engine 49/49, whole app on the Android stand-in 31/31, web renderer by hand.
- **Not tested on a phone.** On the phone the app is blocked: oorexx_android 0.1-dev30 has no storage
  permission. Request REQ-00017653 asks lane oorexx-android for one manifest line. Not approved yet.
- Read first: sphere `whatsapp-archiver` (if published), else `README.md` in the package. Then sphere
  `oorexx-android`, articles `native-renderer`, `test-apps`, `rxa`.

## 2. Rules that have cost runs before. Keep every one.

1. Do not edit oorexx_android, ooDialog.cls or oodWeb.cls. A fault in them is a mailbox request to their lane.
2. Do not change the archive layout (`ROOT/YYYYMMDD_HHMMSS/KIND/file`) or the format of `WAA_INDEX.txt`.
   Old archives must stay readable. You may add a new column at the END of an index line only.
3. Never overwrite a file. Never leave two copies. The original is removed only after the copy's size is checked.
4. ooRexx: `expose` is the first statement and lists every variable the method assigns. No `+0`. No `private`
   methods. No CATCH/FINALLY. `&` does not short-circuit: nest the `if`s. All arguments of one call on one line.
   A `signal on syntax` handler says `rc`, `sigl`, `condition("C")`, `condition("D")`.
5. Any method that adds or compares byte counts starts with `numeric digits 20` (after `expose`/`use arg`).
6. Every class answers `module_version` and `module_lastChanged`. Change both when you change the class.
7. Select combo and tab entries with `selectIndex`, never `select(text)` (native renderer gap).
8. Do not trust a "loading" flag for control events: compare control values (`rangeKey`, `kindsKey`).
9. A new version for every change set: dev2, dev3 ... Never resubmit a version number. Do not wait for
   Autobuild between versions; keep working.
10. Say where each result comes from: a phone, the Android stand-in, the web renderer, or the Linux build.
    Never write "works on Android" from a PC result.
11. No orders to Codex with `git fetch`. You cannot push; packages go to Tom as ZIPs.
12. Stop and ask Tom only for: a failed check you cannot explain, or a step that deletes real user files.
    Otherwise go on.

## 3. Kit check (do this before any work, each session)

3.1 Mailbox: `project.requests.list` with componentId `whatsapp-archiver`. Read any reply to REQ-00017653.
    `sphere.list` query `whatsapp`: is the sphere published? `project.lanes.search` query `whatsapp`.
3.2 Workspace. These may be gone (the workspace is not kept for ever). Test each:

    ls /home/claude/build/inst/bin/rexx /home/claude/build/hosttest /home/claude/build/home/rexx.img
    ls /home/claude/work/oorexx_whatsapp_archiver_v0.1-dev1/src

3.3 If the build is gone, rebuild it (about 5 minutes):
    - clone `https://github.com/ooRexx/ooRexx` (depth 1) to `/home/claude/build/oorexx-src`
    - `cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_DOCS=OFF -DCMAKE_INSTALL_PREFIX=/home/claude/build/inst ../oorexx-src`
      in `/home/claude/build/lin`, then `ninja`, then `ninja install`
    - sparse-clone `animatedads/alchemy`, folder `packages/oorexx_android_v0.1-devNN` (take the newest), call it P
    - `g++ -std=c++17 -O2 -fPIC -I$S/api -I$S/api/platform/unix -I$P/native $P/native/orxhost.cpp $P/tests/hosttest.cpp -L$B/inst/lib -lrexx -lrexxapi -lpthread -Wl,-rpath,$B/inst/lib -o $B/hosttest`
    - home folder: copy `inst/lib/rexx.img`, `inst/bin/*.cls`, `inst/bin/parser`, `$P/oodialog/*`, `$P/assets/rexx/*` into `$B/home`
3.4 If the package source is gone, take it from git (`packages/oorexx_whatsapp_archiver_v0.1-dev1`) once
    published, or ask Tom for the ZIP from this chat.
3.5 Prove the kit: all three must pass before you change anything.

    rexx tests/t01_engine.rex
    rexx tests/t03_rxa.rex
    OOD_RENDERER=native ANDROIDFAKE=1 /home/claude/build/hosttest /home/claude/build/home $PWD/tests/t02_drive.rex --dir $PWD/src --arg /home/claude/work/tmp

    Expected last lines: `T01_ENGINE 49 passed, 0 failed`, `T03_RXA failed 0`, `T02_DRIVE 31 passed, 0 failed`.
    Paths given to hosttest must be absolute.

## 4. Day 1: dev2, hardening that needs no phone

Each item: write the test first, see it fail, then the code. One item at a time.

D1.1 Stop from the screen. t02 does not test the Stop button. Add to t02: make 40 small files, start an
     archive, inject a click on the action button while it runs, wait for a status that contains "stopped".
     Check: files moved + files left = 40, none lost, none doubled. If the move is too fast to catch, give
     `WaaDialogWatcher` nothing new; instead make the test files larger or use an observer in t01. Do not add
     sleeps to the engine.
D1.2 Verify. New engine method `verify` and a small "Verify" entry: for every run, each index line must have
     its file with the indexed size; each file must have an index line (runs without an index are skipped and
     counted). Result in words on the status line. No file is changed by verify. Tests in t01.
D1.3 Time from the file name. When a file in a run has no index line AND its own time is later than the run
     folder's name says, take the date from WhatsApp's name (`IMG-YYYYMMDD-WAnnnn`, also VID, AUD, PTT, DOC,
     STK) at 12:00. Only then. Tests in t01 for each prefix and for a name that does not fit.
D1.4 Run in the same second. A second archive in the same second must get its own folder: add `_2`, `_3`.
     Readers must accept such names. Test in t01.
D1.5 Log file. Add a second log line format? No. Only: cap `archiver.log` at 2,000 lines by keeping the last
     1,500 when it passes 2,000. Test in t01.
D1.6 Kinds without a tick-box touch twice. In native views a box turns only on the second touch of a chosen
     row. Add two buttons under the list, "All" and "None" (49 wide, 16 high; make the list 16 units shorter).
     Test in t02. Take new web-renderer screenshots (headless Chrome, `tests/webbridge.py` of oorexx_android;
     launch it with `executable_path='/usr/bin/google-chrome'` and `--no-sandbox`; viewport 412x800).
D1.7 Lint and pack: Boston Crab `tests/rexx_pitfalls.rex` on every changed file; `tools/build_rxa.rex`;
     new `MANIFEST.sha256`; update README (what changed, what was tested, where); ZIP; run the three declared
     tests from a fresh extraction with Python `zipfile` (it drops execute bits, as Autobuild does).
     Give Tom `oorexx_whatsapp_archiver_v0.1-dev2.zip` and `WhatsAppArchiver.rxa`.

## 5. Day 2: the phone, if the permission is there; else the web test

First read the mailbox (3.1).

**If oorexx_android has the storage permission (0.1-dev31 or later):** give Tom this list to do on his phone,
exactly, and ask for a screenshot of each numbered result. Then fix what he reports, each as a test first.

    P1 Install the new ooRexx app. Open WhatsAppArchiver.rxa (menu, Open script or app).
    P2 Setup, Allow file access, turn the switch on, back. Setup, Find SD card, Save.
    P3 Archive tab, Range: Older than 30 days, Preview. Screenshot.
    P4 Untick everything but Audio sent. Preview. Press Archive N. Screenshot when it ends.
    P5 In a file manager: is the new folder under WhatsApp_Archive on the card? Is WAA_INDEX.txt in it?
    P6 Retrieve tab, Range: All dates, Preview, Retrieve N. Screenshot.
    P7 Open WhatsApp, the chat the audio came from: does it play?
    P8 Console tab: copy the last 30 lines.

Questions the phone answers (write each answer into the sphere): does all-files access reach
`Android/media/com.whatsapp` and the card; does the free-room line show numbers or "?"; did the file keep
its time on the card; does the status line move during a large video; do the boxes and the tab strip look right.

**If the permission is not there:** do not rebuild the APK yourself (a different signing key forces Tom to
uninstall). Instead write `tests/t04_web.steps` in ooDialog/WASM's step format and run it with that lane's
`tools/oodtest.py` (folder `oodialog-wasm` of `animatedads/oorexx`), as notNotes' `t02_ui.steps` does: preview,
archive, retrieve, a bad time, Setup. Then send one short, polite follow-up on REQ-00017653 (reply to it,
do not open a new request).

Either way, end the day with dev3 packed and tested as in D1.7.

## 6. Day 3: the example as a lesson, and the sphere

Tom asked for this "as a working example ooDialog android app". Make it one that teaches.

D3.1 New sphere article `whatsapp-archiver.pattern`: "How to write a phone-sized ooDialog app": the two layers
     (engine with no screen, dialogs), 220 dialog units wide and 20 high, `noAutoDetection`, Preview-then-act in
     place of a message box, the move on its own thread with Stop, selecting by index, comparing control values,
     settings in the home folder, the `.rxa` manifest, the stand-in driver (`.Android~inject`, `touchText`,
     `waitText`). Every claim points at a file in the package (provenance). Short sentences, plain words.
D3.2 Sphere 0.2: update `start` and `testing` to the newest package version and results; add `pattern`; if the
     phone was used on day 2 add `whatsapp-archiver.phone` with what it showed. Generate with
     `sphere-src/articles.py PACKAGE_DIR OUTDIR`; new MANIFEST; `bash check.sh` must print SPHERE PASS from a
     fresh extraction. Path in integration.json: `spheres/oorexx_whatsapp_archiver_gopher_sphere_v0.2`.
D3.3 A second folder set. Add to the README how to archive the received media too (lines for
     `WhatsApp Images`, `WhatsApp Video`, `WhatsApp Documents` top folders in `whatsapp_archiver.cfg`), and a
     t01 check that such lines load and scan. Do NOT add them to the defaults: Tom's scripts left received
     media on the phone on purpose, and that is his decision.
D3.4 Final report to Tom: credits line, what changed per version, test results with where each ran, what is
     still not tested, your own score out of 10 counting only your own errors.

## 7. If you finish early, in this order

- A time picker: ask lane oorexx-android (mailbox) whether the native date picker will edit a time; do not
  build one here.
- `SysFileCopy` of a 2 GB file on the stand-in: measure the time and whether `moved` is called at all during
  it. If the status line cannot move during one file, say so in the README; do not invent a chunked copy
  without asking Tom.

## 8. Things not to do

- No Python or JSON in the app. No new dependency in the `.rxa`.
- No change to which six folders are the default.
- No delete of anything on a real phone or card from a test. Tests make their own folders under a work directory.
- No claim that Autobuild passed unless the mailbox or git shows it.

## 9. Questions (Tom, 31 Dec 2026)

Issues you need clarified go by Rasen Falcon to "clarify", an Opus chat ("big boss man"), which clarifies them.
Find its lane or address with project.lanes.search query `clarify` before the first message; do not guess it.
