# Architecture: Tom Dyer. Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).
# 0.1 written by Claude (Fable 5.2); 0.2 by Claude (Sonnet 5.6).
# The articles of the whatsapp-archiver sphere. Run: python3 articles.py PACKAGE_DIR OUTDIR
import json, sys, pathlib, hashlib
V = "0.2"
PKG = "oorexx_whatsapp_archiver_v0.1-dev4"
ROOT = pathlib.Path(sys.argv[1])
def sha(member): return hashlib.sha256((ROOT / member).read_bytes()).hexdigest()
def art(id, title, summary, invariants, procedure, prov):
    return {"kind": "article", "id": id, "version": V, "sphere": "whatsapp-archiver", "title": title,
            "summary": summary, "authority": "project-artifact", "invariants": invariants,
            "procedure": procedure,
            "provenance": [{"artifact": PKG, "sha256": sha(m), "member": m, "claim": c} for m, c in prov]}
A = []
A.append(art("whatsapp-archiver.start", "Start here: WhatsApp media to the SD card and back by date and time, as one .rxa",
 "oorexx_whatsapp_archiver is Tom Dyer's two Termux bash scripts (archive_whatsapp.sh: every file of six WhatsApp media folders moved to /storage/CARD/WhatsApp_Archive/YYYYMMDD_HHMMSS/KIND/; retrieve_whatsapp.sh: files of a date range moved back) made an ooRexx application with an ooDialog front end, packed as WhatsAppArchiver.rxa. He asked for it on 31 Dec 2026: an ooRexx Android app, a nice UI, date and time ranges for both operations, as a working example ooDialog Android app. Lane: whatsapp-archiver (Claude). For the way the dialogs are built, read whatsapp-archiver.pattern. Two layers. WhatsAppArchive.cls has no screen in it: WaaSettings (mediaRoot, archiveRoot, the kinds of media as WaaFolder objects; load and save of a text file of media=, archive= and folder=PHONE PATH|ARCHIVE NAME|TITLE lines; findCard takes the first folder of /storage that is not emulated or self), WaaRange (two DateTime ends, both in the range; moment(date, 'hh:mm', seconds); presets All dates, Today, Last 7 days, Last 30 days, Older than 7 days, Older than 30 days), WaaItem (one file found), WaaObserver (progress and stopRequested, subclassed by whoever watches), WaaOutcome (moved, bytes, skipped, failed, stopped, problem, summary) and WhatsAppArchive (phoneState and archiveState say in words what stands in the way; scanPhone and scanArchive give the items of the wanted kinds in a range; archive and retrieve move them; freeBytes reads df -k; prune removes a run folder that holds no file). The archive keeps the scripts' layout, so their runs and this application's are one archive. New against the scripts: each run folder has WAA_INDEX.txt (kind, name, size, the file's time on the phone, tab-separated, a line a file) and retrieve goes by that time, because a card may not keep a file's time; a run without an index is read by file time at any depth. A move is copy, size check, time set, then removal of the original; if the original cannot be removed the copy is taken away again. A name already at the target is skipped and counted. Names that begin with a dot stay. WhatsAppArchiverDialogs.cls shows it with two UserDialogs made in the program, 220 dialog units wide: WaaMainDialog (a tab strip Archive and Retrieve, each with its own range; two date pickers each with an hh:mm entry field; the Range drop-down; a list-view of the kinds with check boxes and, after Preview, files and size per kind; a status line; a progress bar; Preview, the action button, Setup, Close; a line of free room) and WaaSetupDialog (the two folders, Find SD card, Allow file access, Save). Preview moves nothing; the action button then carries the count and a second press starts the move on its own thread (self~start), during which the button is Stop. What the Android app must allow: oorexx_android 0.1-dev30 declares INTERNET only, and an app that targets Android 11 or later needs MANAGE_EXTERNAL_STORAGE (All files access) to read Android/media/com.whatsapp and write the card's root; one uses-permission line in the app's manifest and the person's switch, no Java. Setup's Allow file access opens that screen with .Intent('android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION', 'package:com.rasenfalcon.oorexx'); intent.cls is loaded by name inside a SYNTAX trap, so the same program runs where there is no Android.",
 ["The engine never writes over a file and never leaves two copies: the original goes only after the copy's size is checked.",
  "The time that counts for a file in the archive is the index's; the file's own time is the fallback for runs without an index.",
  "The archive's layout is the bash scripts' (ROOT/YYYYMMDD_HHMMSS/KIND/file). Do not change it: old archives must stay readable.",
  "Byte counts pass nine digits: a method that adds or compares them sets numeric digits 20.",
  "The front end is plain ooDialog. The one Android call (.Intent for the settings screen) is asked for by name and its absence is said.",
  "Select a combo box or tab entry by its place (selectIndex): ooDialog's native renderer for Android does not make ComboBox~select(text) as of oorexx_android 0.1-dev30.",
  "A renderer may report a value the program set itself, later, through its event queue (the web renderer does). The dialog compares what the controls show with what it last set (rangeKey, kindsKey); a flag around the set is not enough.",
  "The dialogs call noAutoDetection: ooDialog sets a dialog's data after initDialog and would empty the controls filled there."],
 ["Build: rexx tools/build_rxa.rex RXA_TOOL WhatsAppArchiver.rxa (RXA_TOOL is oorexx_android's tools/rxa.rex).",
  "On a phone: menu, Open script or app, choose WhatsAppArchiver.rxa; Setup, Allow file access, once the app's manifest has the permission.",
  "On a desktop with an ooDialog: rexx src/WhatsAppArchiver.rex [SETTINGS_FILE].",
  "Another kind of media: a folder= line in whatsapp_archiver.cfg (in the home folder; on Android the app's files folder).",
  "Received media too: list all nine folder= lines of the README; any folder= line replaces the six defaults.",
  "Another watcher of a move: subclass WaaObserver and give it to archive or retrieve."],
 [("README.md", "What it is, what was tested, the limits."), ("src/WhatsAppArchive.cls", "The engine."),
  ("src/WhatsAppArchiverDialogs.cls", "The dialogs."), ("src/WhatsAppArchiver.rex", "The program."),
  ("tools/build_rxa.rex", "The pack tool."), ("WhatsAppArchiver.rxa", "The archive.")]))
A.append(art("whatsapp-archiver.testing", "How it is tested, the results of 0.1-dev4, and what only a phone can show",
 "Four tests. t01_engine.rex is the engine without a screen against a phone and a card made of folders, 71 checks: settings saved and read, the card found, the presets, a time that is not one, all dates, a date range, a time range inside one day, kinds, archive (moved, gone from the phone, the dot file left, the time kept, index and log written), a file whose time the card lost still found by the index, a run a script made (no index, a folder inside a kind, an unknown kind left alone), retrieve with the time it had, a name already on the phone not written over, an emptied run removed, stop after two files, nothing to archive, no card, sizes over nine digits, module_version on every class; the verify check, the removal of index lines on retrieve, the date taken from a WhatsApp file name when the index and the file time cannot give it, a second run in the same second, the log cap, and nine folder= lines that add received media. t03_rxa.rex unpacks WhatsAppArchiver.rxa, sets its three files against src byte for byte, reads the manifest, and runs t01 with the archive's class. t02_drive.rex works the whole application by events in ooDialog's native renderer for Android on the stand-in (oorexx_android's tests/hosttest with ANDROIDFAKE=1 and OOD_RENDERER=native): touches are put into the queue with .Android~inject so the program's own thread delivers them, and the texts of the controls and the files on disk are checked; 37 checks: the window, Preview of all dates moving nothing, the count on the button, a preset, the button making a preview when there is none, archive of 3, today from 00:10, a bad time refused, the Retrieve tab with its own range, retrieve of 3 with the time they had, the Archive tab's range kept, a kind's box turned off, Setup with its two folders, Allow file access, Save, the settings file, Stop during a move, and the All, None and Verify buttons. t04_web.rex with t04_web.steps drives the dialogs on ooDialog/WASM with oodtest.py of animatedads/oorexx. Results, 31 Dec 2026, all on a PC: t01 71 passed, t03 0 failed and t02 37 passed on the Android stand-in, from a fresh extraction of dev4, on the Linux reference build (ooRexx 5.4.0); t04 1 passed on ooDialog/WASM. The web renderer was tried by hand on dev3 and earlier; pictures in evidence. Pitfall lint (Boston Crab 0.97) clean on the eight ooRexx files. Not run here on ooRexx 5.3.0, which Autobuild uses. Not tested: a phone. Nothing has run on Android itself, and with oorexx_android 0.1-dev30 the application cannot reach WhatsApp's folder there (no storage permission in the app's manifest). What only a phone can show: that all-files access reaches Android/media/com.whatsapp and the card on Android 13; whether df answers inside the app (free room shows ? if not, and the move is not refused); whether the card takes a file's time; how long a large video takes and whether the status line moves while it is copied; the look of the list's boxes and the tab strip in native views. The package declares manifest, t01 and t03 for Autobuild; t02 needs oorexx_android's test host and is run by hand.",
 ["Say which a result comes from: a phone, the Android stand-in on a PC, the web renderer on a PC, or the Linux reference build.",
  "t02 waits for a text before it checks one (waitText): a move runs on its own thread.",
  "A test of dates makes its files relative to today (t02) or gives the engine its own now (t01's presets): never the day the test was written."],
 ["rexx tests/t01_engine.rex [WORK_DIRECTORY]",
  "python3 oodtest.py --tree . tests/t04_web.rex   (from the package folder)",
  "rexx tests/t03_rxa.rex   (from the package's folder; needs unzip)",
  "OOD_RENDERER=native ANDROIDFAKE=1 hosttest FILES tests/t02_drive.rex --dir src --arg WORK   (FILES holds rexx.img, ooRexx's class files, the ooDialog files and oorexx_android's assets/rexx; hosttest is oorexx_android's native/orxhost.cpp and tests/hosttest.cpp built against the interpreter)"],
 [("tests/t01_engine.rex", "The 71 checks."), ("tests/t02_drive.rex", "The 37 checks on the stand-in."), ("tests/t03_rxa.rex", "The archive is what src is."),
  ("evidence/t02_drive-native-standin-dev2-20261231.txt", "The stand-in run's lines, from dev2."),
  ("evidence/web-1-archive-preview.png", "The Archive tab after Preview, web renderer."),
  ("evidence/web-2-archived-verify.png", "After an archive and Verify, web renderer."), ("README.md", "Tested and not tested.")]))
A.append(art("whatsapp-archiver.pattern", "How to write a phone-sized ooDialog app",
 "The WhatsApp Archiver as a worked example. Keep two layers. The engine has no screen and can be tested alone. The dialogs only show the engine and call it. Make the dialogs 220 dialog units wide, with entry fields and pickers that are easy to touch, and buttons about 16 high. Look before you move: Preview counts and moves nothing, and the action button then shows the count. No message box is needed to ask. A long move runs on its own thread, so the screen still answers, and the button becomes Stop. The engine asks its observer whether to stop, between files. Settings are a small text file in the home folder. The program is packed as one .rxa with a manifest that names the main file.",
 ["Call noAutoDetection, then fill the controls in initDialog. Without it ooDialog sets the dialog's data after initDialog and empties them.",
  "Choose a list entry or a tab by its place (selectIndex), not by its text.",
  "To learn whether the person changed something, compare what the controls show with what the program last set (rangeKey, kindsKey). A flag set around the program's own change is not enough, because the event can come later.",
  "Start long work with self~start, and let the other methods it needs be unguarded.",
  "Load an Android-only class by name inside a SYNTAX trap, so the program also runs where there is no Android."],
 ["1. Write the engine first, with a test that makes its own folders.",
  "2. Give the engine an observer class for progress and Stop. The dialog subclasses it.",
  "3. Make the dialog in code with create, 220 units wide.",
  "4. Test on the Android stand-in: put touches in the queue with .Android~inject, so the program's own thread delivers them.",
  "5. After a touch, wait for the text you expect (waitText) before you check it. A tab is touched with touchText.",
  "6. Pack with tools/build_rxa.rex. It stages the source files, writes RXA-INF/MANIFEST and checks the archive."],
 [("src/WhatsAppArchive.cls", "The engine, with no screen."),
  ("src/WhatsAppArchiverDialogs.cls", "noAutoDetection, create, selectIndex, rangeKey and kindsKey, start, the intent loaded by name."),
  ("src/WhatsAppArchiver.rex", "The home folder and the settings file."),
  ("tests/t02_drive.rex", "inject, touchText and waitText."),
  ("tools/build_rxa.rex", "The manifest and the pack.")]))
out = pathlib.Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
for a in A:
    (out / (a["id"] + ".json")).write_text(json.dumps(a, indent=1, ensure_ascii=False) + "\n")
print(len(A), "articles")
