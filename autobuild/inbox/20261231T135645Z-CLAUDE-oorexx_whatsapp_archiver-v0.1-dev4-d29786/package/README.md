# oorexx_whatsapp_archiver 0.1-dev4

WhatsApp's media moved from the phone to the SD card and back, by date and time. An ooRexx
engine and an ooDialog front end made for a phone, packed as `WhatsAppArchiver.rxa`: a working
example of an ooDialog app for ooRexx on Android.

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), Claude (Sonnet 5.6). Written by: Claude (Sonnet 5.6).
Lane: whatsapp-archiver. Licence: CPL v1.0.

## New in 0.1-dev4

How to archive received media too (below), with tests for those lines. No change to the program
or its six default kinds.

## Received media

The six default kinds are the ones the bash scripts moved: sent and private media. Received
media stays on the phone unless you add it. Add it in `whatsapp_archiver.cfg`. Once the file has
any `folder=` line, **only** the listed folders are used, so list all nine:

    folder=WhatsApp Images/Sent|Images_Sent|Images sent
    folder=WhatsApp Video/Sent|Video_Sent|Video sent
    folder=WhatsApp Video/Private|Video_Private|Video private
    folder=WhatsApp Audio/Sent|Audio_Sent|Audio sent
    folder=WhatsApp Audio/Private|Audio_Private|Audio private
    folder=WhatsApp Documents/Sent|Documents_Sent|Documents sent
    folder=WhatsApp Images|Images_Received|Images received
    folder=WhatsApp Video|Video_Received|Video received
    folder=WhatsApp Documents|Documents_Received|Documents received

A received kind takes only the files directly in that folder, so no sent file is counted twice.
On a phone the settings file is in the app's own files folder; the app has no screen to edit
these lines.

## New in 0.1-dev3

- `tests/t04_web.rex` and `.steps`: preview, archive, retrieve, a bad time, Setup and Close on
  ooDialog/WASM in a page 412 by 800 (oodialog-wasm `tools/oodtest.py`, run with the system's
  Chrome): 1 passed, 0 failed. Two pictures: `evidence/wasm-*.png`.
      python3 OODIALOG_WASM/tools/oodtest.py --tree . tests/t04_web.rex
- Where there is no `df`, free room shows "?" without trace lines on the console.
- The SD card's own ID in the examples and test data is replaced by a made-up one.
- oorexx_android 0.1-dev31 handles `ComboBox~select(text)` in native views (seen in its
  source, not run here). It still asks for INTERNET only.

## New in 0.1-dev2

- **Verify**: checks every run on the card against its index (missing, wrong size, not in the
  index; runs without an index are skipped and counted). It changes no file.
- **All** and **None** buttons for the kinds of media.
- A file with no index line, whose own time is later than its run folder, goes by the date in
  WhatsApp's name (`IMG-`, `VID-`, `AUD-`, `PTT-`, `DOC-`, `STK-YYYYMMDD-WAnnnn`), at 12:00.
- A second run in the same second gets its own folder (`_2`, `_3`).
- A retrieve takes the retrieved files' lines out of the run's index, so Verify does not call
  them missing. The new index is written beside the old one before it replaces it.
- `archiver.log` is kept to size: past 2,000 lines the last 1,500 stay.
- A test of Stop from the screen.

`HANDOVER.md` is the three-day plan this work follows.

## Where it comes from

Tom Dyer's two bash scripts for Termux, `archive_whatsapp.sh` (every file of six WhatsApp
folders moved to `/storage/1A2B-3C4D/WhatsApp_Archive/YYYYMMDD_HHMMSS/`) and
`retrieve_whatsapp.sh` (files of a date range moved back). His request, 31 Dec 2026: an ooRexx
Android app, a nice UI, date and time ranges for both operations, as a working example
ooDialog Android app.

## What is here

- `src/WhatsAppArchive.cls`: the engine, no screen in it. Settings (the two folders, the kinds
  of media, kept in a text file), a range of date and time with presets, scans of the phone
  and of the archive, archive, retrieve, free room.
- `src/WhatsAppArchiverDialogs.cls`: two plain UserDialogs, 220 dialog units wide, what a
  finger touches 20 high. Nothing of Android in it but one call, asked for by name (below).
- `src/WhatsAppArchiver.rex`: the program.
- `WhatsAppArchiver.rxa`: the three files and a manifest, packed with `tools/build_rxa.rex`
  and oorexx_android's `tools/rxa.rex`.
- `tests/`: t01 (engine), t02 (the whole app worked by events on the Android stand-in),
  t03 (the archive is what src is).

## The screen

Two tabs, Archive (phone to card) and Retrieve (card to phone), each with its own range:
a From date and time, a To date and time, and a Range box of presets (All dates, Today, Last
7 days, Last 30 days, Older than 7 days, Older than 30 days; a change by hand makes it Custom
range). A list of the six kinds of media with a box each. **Preview** counts what the range
holds, per kind, and moves nothing. The action button then says how many (`Archive 142`) and
a second press moves them, on a thread of its own, with a progress bar and a line per file on
the console; while it runs the button is **Stop**. **Setup** holds the two folders, finds the
SD card under `/storage`, and opens Android's "All files access" screen for the app.

Dates are picked with the date picker. Times are typed as hh:mm in a field beside each date,
because the native renderer's date picker does not edit a time yet.

## What it does that the scripts did not

- Both ways take a range of date **and time**, and the kinds wanted.
- Each run folder gets `WAA_INDEX.txt`: kind, name, size and the file's time on the phone.
  Retrieve goes by that time. A card may not keep a file's time (FAT keeps two seconds; some
  Android versions refuse to set it), and then the scripts' retrieve by file time would miss.
  A run without an index (one a script made) is read by file time, at any depth, as before.
- A file is copied, its size checked, its time set, and only then is the original removed.
  If the original cannot be removed the copy is taken away again: never two copies.
- A file of the same name already at the target is not written over; it is counted.
- Room is checked first (`df -k`); when it can't be told the move goes ahead.
- A run folder that holds no file any more is removed with its index.
- A line per operation is added to `WhatsApp_Archive/archiver.log`.

The layout on the card is the scripts' own, so their archives and this app's are one archive.
Names that begin with a dot (`.nomedia`) stay on the phone, as with `mv dir/*`.

## What the phone needs: one line in the app's manifest

oorexx_android 0.1-dev30 asks Android for INTERNET only. An app that targets Android 11 or
later can neither read `Android/media/com.whatsapp` nor write the card's root without
`MANAGE_EXTERNAL_STORAGE` ("All files access"). So on a phone with 0.1-dev30 this app starts,
shows its screen, and says that WhatsApp's media folder can't be read. It needs:

    <uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE" />

and the person turning the switch on once (Setup, Allow file access opens that screen with
`.Intent`). No Java is needed. Asked of lane oorexx-android (the request is in the mailbox).

## Tested (31 Dec 2026), and where

- **Linux reference build** (ooRexx 5.4.0, GitHub mirror f9dfcc33): `tests/t01_engine.rex`,
  67 passed, 0 failed; `tests/t03_rxa.rex`, 0 failed. The new checks fail against the dev1
  engine.
- **Android stand-in** (oorexx_android 0.1-dev30's `tests/hosttest`, ANDROIDFAKE=1, built for
  Linux; native views): `tests/t02_drive.rex`, 37 passed, 0 failed, five runs in a row, from
  src. It now covers None, All, Verify and Stop during a move of 1,500 files and more. The
  lines: `evidence/t02_drive-native-standin-dev2-20261231.txt`.
- **Web renderer** (headless Chrome 159, a page 412 by 800): preview, archive of 7 files and
  Verify by scripted clicks; the two pictures in `evidence/`.
- Pitfall lint (Boston Crab 0.97 `rexx_pitfalls.rex`): clean on the seven ooRexx files.

**Not tested: a phone.** Nothing here has run on Android itself. What only a phone can show:
whether all-files access reaches `Android/media/com.whatsapp` and the card on Android 13;
whether `df` answers inside the app (if not, free room shows "?" and the move is not
refused); whether the card takes a file's time (the index covers it if not); the time a
large video takes and whether the progress line moves while it copies; the look of the
list's boxes and the tab strip in native views.

## Found on the way

- ooDialog's native renderer does not make `ComboBox~select(text)` ("operation selectText of
  a COMBO", then error 41.1 in oodWeb.cls line 8777). The app selects by place
  (`selectIndex`), which every renderer has. Reported to lane oorexx-android.
- A renderer may tell a program of a value the program set itself, and later, through its
  queue (the web renderer does for a date picker and an entry field; native views do not).
  A flag around the set is then not enough. The dialog compares what the controls show with
  what it last set (`rangeKey`, `kindsKey`).
- Byte counts pass nine digits: every method that adds or compares them sets
  `numeric digits 20`.

## Running it

On a phone: menu, Open script or app, choose `WhatsAppArchiver.rxa`. Either display.
On a desktop with an ooDialog: `rexx src/WhatsAppArchiver.rex [SETTINGS_FILE]`.

    rexx tests/t01_engine.rex
    rexx tests/t03_rxa.rex
    OOD_RENDERER=native ANDROIDFAKE=1 hosttest FILES tests/t02_drive.rex --dir src --arg WORK
    rexx tools/build_rxa.rex RXA_TOOL WhatsAppArchiver.rxa

## Limits

- The settings file is `whatsapp_archiver.cfg` in the home folder (on Android the app's own
  files folder). Its `folder=` lines add or change the kinds; there is no screen for that.
- No logging through oorexx_logging: the .rxa carries only its own three files. It writes
  the console and `archiver.log`.
- WhatsApp is not told that files went or came; its gallery view follows Android's own scan.
- Verify runs on the screen's own thread: on a very large archive the screen waits for it.
