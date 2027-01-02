# oorexx_android: handover and three days of work

Written 31 December 2026 by Claude (Fable 5.2) for the model that takes over (Sonnet).
Architecture: Tom Dyer. Coding so far: Claude (Fable 5.2).

Read this whole file before you touch anything. Then read `README.md` (one section per
version) and the sphere `oorexx-android` on Rasen Falcon (`sphere.list`, `sphere.context`,
`sphere.open`).

## 1. What this is

ooRexx 5.4.0 running as a real Android app. Three displays, shown as tabs:

- **Console**: always there. Tom's rule: the console is always given as well.
- **WASM**: ooDialog's web page in a WebView.
- **Native**: ooDialog drawn with Android views. This is the one being worked on.

The native path has two layers:

- `assets/rexx/android.cls`: class `.Android`. Fixed view primitives in Java, reached
  through one native routine, with batching. Tom's rule: **Java holds no policy.**
- `assets/rexx/oodnative.cls`: the ooDialog renderer, written in ooRexx on `.Android`.
  Tom's rule: **"On mobile it's mobile."** Do not copy the desktop look.

Intents are class `.Intent` in `assets/rexx/intent.cls` (Tom's design: one requireable
class, `register`, and `send(msg)` into ooRexx).

## Latest: dev69 (2 January 2027)

The crash at the end of a program with native crypto (README). A native library that leaves thread keys
behind has to be linked with nodelete. After an emulator run read `adb logcat -d -b crash` every time: dev67
and dev68 went out with this fault because nobody looked after the program had ended. In the emulator
the texts of ALL open dialogs are listed, the top one last: never print only the first few. Sphere v0.49
covers dev69.

## dev68 (2 January 2027)

cryptostart.rex, called from MainActivity.startAlone when the unpacked program holds crypto.cls. Whether
crypto.cls itself should look for the native library is a question put to Tom Dyer: do not change that
package before his word. Sphere v0.48 covers dev68.

## dev67 (1 January 2027)

crypto/: the native library and CryptoNative.cls. OpenSSL is built once for each processor with
crypto/native/build-openssl.sh (two minutes each), then tools/build-crypto.sh. Emulator: avd phone is the
better one; do not use `adb root` unless files have to be read: Android's services went away after it
each time. Waiting for notNotes to take the line in. Sphere v0.47 covers dev67.

## dev66 (1 January 2027)

The emulator needs `-memory 3584`: with 2 GB Android ended its own system process again and again
(system_server_lowmem in /data/system/dropbox). Wait for a load under 3 before a run. notNotes computes
for minutes there. Waiting for: notNotes with NOTNOTES.ANDROID set also when ALCHEMY.ANDROID is there
already; then its app again. Sphere v0.46 covers dev66.

## dev65 (1 January 2027)

scan.cls, CodeScanner.java (camera, on android.hardware.Camera) and CodeReader.java (no Android in it:
measure every change with tools/codetest before and after; two ideas that sounded right made it worse).
The emulator's camera can show a picture: -camera-back imagefile:/tmp/cam.jpg; the file is read again
at each scan, and its middle is 264 dots left of the picture's. `screencap` hangs while the camera runs.
js.cls has no locks any more: keep it so. Repeat a new check 25 times before a release if it uses a thread.
Shut the emulator down with `adb shell reboot -p`: after `adb emu kill` several times its Android no longer
started well; a second avd folder with the same config.ini is a fresh phone (let it settle for ten minutes).
Next: what Tom's phone says. Sphere v0.45 covers dev65.

## dev64 (1 January 2027)

HandedFiles.java is the content provider (operation file.hand); its authority is the package name and
".handed", in AndroidManifest.xml and in tools/makeapp.rex. oodialog/ is layer 0.44.0 from main of
animatedads/oorexx. Next: a scanner (the camera permission through access.cls, and a decoder whose
licence has to be looked at first). Sphere v0.44 covers dev64.

## dev63 (1 January 2027)

tools/makeapp.rex makes an app of its own from one .rxa; in MainActivity all of it hangs on `alone`.
tools/signing.md is for Tom Dyer's own key. The program's unpacked folder is replaced at each
update, so a program keeps its data outside it (notNotes does). tools/emulator/ownapp.py and
ownapp2.py are the runs in the emulator. After `adb root` Android's services can go away for a
minute: wait for them again before installing. Next: a file handed to another app (a content
provider), then a scanner, and the sounds below. Sphere v0.43 covers dev63.

## dev62 (1 January 2027)

Wanted:
soundLoad, soundPlay(name, volume, pan, loop), soundStop, soundCount in js.cls over sound.*, so that
ooDialog's own Play sounds (REQ-00018651, REQ-00018591).

Locks: in oodnative.cls only OodNativeControl and OodNativeBag lock. Keep it so: a new method of
the renderer, a dialog or a layer is unguarded, and what several threads fill is an OodNativeBag.
tests/ooddrawcheck.rex says at its top how to slow the finger's side; repeat it 25 times after any
change there. The game surface and sounds are lane game-mobile's Java. Next: one .rxa as an app of
its own (REQ-00018563). The signing key: Tom Dyer makes it and keeps it on his machine (his word,
1 January 2027, 13:15); the test key until then. Sphere v0.42 covers dev62.

## dev61 (1 January 2027)

access.cls: all files, contacts and location, each optional, by Claude (Opus 5.6). Java's side is
DeviceAccess.java: facts only. tools/emulator/acc.py is the run in the emulator. Next: the game
surface of lane game-mobile (REQ-00018477, REQ-00018487, packages/oorexx_game_mobile), Tom's
phonetest report. Sphere v0.41 covers dev61.

## dev60 (1 January 2027)

The app runs in Google's emulator here: tools/emulator.md. **Run every version there before it
goes out**: the stand-in let three faults through, one of them for eight versions (dev52 to
dev59). notNotes 0.1-dev12 and the Designer's studio v0.101 taken in, by Claude (Opus 5.6). How OodStudio.rxa is made: the Designer's src/ at the root, with icons, layouts,
data, examples and plugins beside it, RXA-INF/MANIFEST, then tools/rxa.rex pack. Letters to
this lane can be filed under other lanes: list the mailbox without a componentId as well.
Next, by Tom's word of 1 January 2027, 09:49: the permissions for
all files, contacts and location are declared, each optional; a program that asks for what is not
granted gets "feature not currently accessible", why, and how to mend it. Then the game surface
of lane game-mobile (REQ-00018477, REQ-00018487). Next: Tom's phonetest report. Sphere v0.40 covers dev60.

## dev59 (1 January 2027)

The WASM-mode suite run again (tests/run-oodsuite.sh; give it clean samples: git archive of
oodialog-wasm), by Claude (Opus 5.6). Run it whenever js.cls, oodbridge.js or the host
changes. Next: Tom's phonetest report. Sphere v0.39 covers dev59.

## dev58 (1 January 2027)

samples/phonetest.rex, a guided test for Tom's phone, by Claude (Opus 5.6). Next: his report;
each No in it comes first. Sphere v0.38 covers dev58.

## dev57 (1 January 2027)

Rows dragged, hit tests, Windows names, by Claude (Opus 5.6). Suite 41 of 62. Upstream's
samples name no missing operation any more. Next: a phone. What the stand-in cannot show is
listed in README from 0.1-dev27 on; the plan for testing it on a phone is worth writing out.
Sphere v0.37 covers dev57.

## dev56 (1 January 2027)

The reader's race mended (dev55 has it: do not use it for resource files), pictures and
colours, by Claude (Opus 5.6). Suite 41 of 62. js.cls gives the reader through an entry
REXXINFO of .local that is a method: if oodWeb.cls no longer looks at .rexxInfo after it makes
.oodn, oodrescheck fails; REQ-00018385 asks the WASM lane for a proper place. Next: the mouse
on a list-view and an edit box; the samples of the user guide run from their own folders.
Sphere v0.36 covers dev56.

## dev55 (1 January 2027)

Windows resource files, by Claude (Opus 5.6). Suite 41 of 62. Next: what README 0.1-dev55
lists as still not made, a button's image list first. Sphere v0.35 covers dev55.

## dev54 (1 January 2027)

Bars, by Claude (Opus 5.6). Suite 40 of 62. Next: t33 (the controls a program puts in a file
dialog), t37 (labels edited, drag), then a pass over upstream's samples by hand on the
stand-in. Sphere v0.34 covers dev54.

## dev53 (1 January 2027)

First focus, keys, arrows held down, by Claude (Opus 5.6). Suite 39 of 62. Next: what
README 0.1-dev53 lists as not made yet, the rebar (t25) first. Sphere v0.33 covers dev53.

## dev52 (1 January 2027)

Enter, the last styles and getGridInfo, by Claude (Opus 5.6). Suite 39 of 62. Next: the
tests that still differ, one by one, for what is a fault here and what is only the page
(start with t38, t39 and t52). Sphere v0.32 covers dev52.

## dev51 (1 January 2027)

The keyboard keeps a dialog's size, by Claude (Opus 5.6). Suite 38 of 62. Next: the rest of
the styles that are taken and ignored (README, 0.1-dev46), then the month calendar's grid
(mc.grid, t34). Sphere v0.31 covers dev51.

## dev50 (1 January 2027)

Texts written smaller to fit, by Claude (Opus 5.6). Suite 38 of 62. Next: the keyboard (an
edit box it covers must come into view), and tab pages in the placement tool (only the
first page is measured). Sphere v0.30 covers dev50.

## dev49 (1 January 2027)

Dialogs fit the screen or scroll; the placement tool (tools/oodplacesrun.rex), by Claude
(Opus 5.6). Suite 38 of 62. Next: texts wider than their control (let Android make the text
smaller to fit), then ooRexxTry upright (its Run and Exit buttons stand outside). Sphere
v0.29 covers dev49.

## dev48 (31 December 2026)

Rows brought into view, dialog activation, F1, fonts of lists, by Claude (Opus 5.6). Suite
38 of 62. Next: check where things stand on the screen in the upstream samples (overlaps,
controls outside their dialog), which the suite does not see. Sphere v0.28 covers dev48.

## dev47 (31 December 2026)

Dialogs inside a dialog (tab and property sheet pages) are inside it, by Claude (Opus 5.6);
they were windows of their own. Suite 38 of 62. Next: bringing a row into view (LVM and
TVM_ENSUREVISIBLE, LB_SETTOPINDEX are answered and not done), then dialog activation events
and F1 help (t39). Sphere v0.27 covers dev47.

## dev46 (31 December 2026)

Styles that were ignored, by Claude (Opus 5.6): SORT, the combo box that takes any text,
3STATE, VERTICAL, edit alignment. Suite 37 of 62. Next: dialog activation events and F1
help (t39). Sphere v0.26 covers dev46.

## dev45 (31 December 2026)

Edit boxes, by Claude (Opus 5.6): passwords are hidden (they were not), and the box's other
styles and messages. Suite 37 of 62. Next: dialog activation events and F1 help (t39).
Sphere v0.25 covers dev45.

## dev44 (31 December 2026)

Date and time pickers, by Claude (Opus 5.6). Suite 37 of 62. Next: dialog activation events
(t39), edit undo, scroll and margins (t50). Sphere v0.24 covers dev44.

## dev43 (31 December 2026)

List-view views, windowFromPoint, button margins, by Claude (Opus 5.6). Suite 37 of 62.
Next, from the differing tests: date picker events and custom formats (t38), dialog
activation events (t39), edit undo, scroll and margins (t50). Sphere v0.23 covers dev43.

## dev42 (31 December 2026)

Long press is made. Suite 35 of 62. BEGINDRAG/BEGINSCROLL left out on purpose (ask Tom if a
program needs them). Next: the other differing tests in the suite, one by one. Sphere v0.22
to publish for dev42.

## dev41 (31 December 2026)

Hardware key presses are made. Suite 35 of 62. Next: list-view drag, scroll and info tips
(t37). Sphere v0.21 covers dev40 and dev41.

## dev40 (31 December 2026)

Label editing is made. Next: key press events (t08; also the tree's KEYDOWN in t37). Then
list-view drag, scroll and info tips (t37). Sphere v0.21 to publish for dev40.

## dev39 (31 December 2026)

Multiple selection is made. Suite 34 of 62. Next: in-place label editing (t37), then key
press events (t08). Sphere v0.20 to publish.

## dev38 (31 December 2026)

Suite 33 of 62. Next, in order: several chosen lines in a list (LBS_MULTIPLESEL /
EXTENDEDSEL, then the file box with MULTI, t53_multifile); in-place label editing (t37);
key press events (t08).

## dev37 (31 December 2026)

Suite 31 of 62. Still not made: mc.grid; t52's customize dialog (opened by a double click on
a tool bar); property sheet and status bar notices are in place.

## dev36 (31 December 2026)

dev36 adds focus notices and column titles; still missing of the events: track bar codes,
status bar click, property sheet page notices. Eleven checks pass.

## dev35 (31 December 2026)

dev34 is on main. dev35 is the runner: mouse, select, message box and pattern steps.
Suite: 27 of 62 (23 of 56 plus 4 of the 6 ooPaint tests, run with OODSUITE_SECONDS=120 and
samples folder demos/oopaint).

Hung tests: t14_owned, t45_dropfiles, t56_lastmove, t57_sbarend (page-only steps);
t43_oopaint_tools and t53_oopaint_view (`press` of keys other than Enter and Escape).

Events still missing: track bar codes; status bar click; property sheet page notices. Operations: lv.order, mc.grid,
tab.itemRect, the dialog's childAt.

For Tom to try on the phone (nothing since dev26 has been seen on one):
1. A second touch on a list line opens it, and Back closes the top dialog (dev27).
2. An intent from another app reaches the .Intent object (dev28, dev29).
3. A month calendar: touch it, choose a day (dev32).
4. A list-view and a tree with row pictures; a dialog with a rebar (dev33).
5. Tap between two edit boxes and a button in a program that reports focus; tap a column
   title (dev34, dev36).
6. The space bar: say whether it came back, and after which step.

## 2. State on 31 December 2026, 12:30

- **Published on main:** `oorexx_android_v0.1-dev30`. Sphere `oorexx-android` v0.14
  (it does not cover dev30 yet).
- **In the sandbox, not built, not published:** dev31 work in
  `/home/claude/android/pkg/oorexx_android`. Version strings already say dev31 / code 31.
- **dev31 contains:**
  - answers to messages of track bar, entry field, list, list-view, tree-view, date picker;
  - operations `lv.uid`, `lv.uids`, `lv.find`, `lv.rect`, `lv.icon`, `tv.state`,
    `selectText`, `optUid`, `optAt`, `ra.page`, and TVM_SORTCHILDREN;
  - entry field cut, copy and paste on the selection the program set (EM_SETSEL);
  - clipboard `set` and `empty` answer 0;
  - a tool bar or status bar made with no rectangle no longer fails;
  - Java: a raw `key` event now carries the space character (`made >= 32`);
  - `tests/oodsteps.rex`: Escape, Enter, up-down arrows; Escape after a menu entry;
  - `tools/oodnativesuite.rex`: a fresh folder for each test, `/home/rexx` substitution.
- **Suite measure:** dev30 was 12 of 56 SAME. The last dev31 run was cut off by a sandbox
  restart at 57 lines with 14 SAME. Known from it: `t04_menu` differed (the fix is in,
  not re-run) and `t12_tips` differed (was SAME in dev30: **a regression, cause not found**).
- **Open report from Tom (11:37 to 11:39):** the space bar stopped working across the whole
  phone (Samsung SM-G715FN), not only in the app. Cause not known. The app has only the
  INTERNET permission and no keyboard or accessibility service. Tom was asked which step
  brought space back and what was on screen. No answer yet. See day 1, task 2.
- **Not yet seen on the phone:** dev27 second touch and Back, dev28/29 intents, dev30
  controls, long press as right button, table sideways drag, `sketch.rex`.

## 3. Rules. Break none of them

1. Every update to Tom ends with:
   `Architecture: Tom Dyer. Coding: <model>. Written by: <model>.` and a self-score out
   of 10. Score only your own errors, not what the sandbox cannot test.
2. Sign as yourself (for example "Claude (Sonnet 5.6)"). Never as Tom. Keep the existing
   credit lines of Claude (Fable 5.2) in files it wrote; add your own line for your work.
3. "continue" from Tom means yes to what you proposed. "no, no, no" means stop and rethink.
4. Publish through Autobuild only (section 5). Never `git pull`. Never rewrite git history.
5. Do not wait for Autobuild. Keep working on the next version.
6. Document the work in the sphere so other chats can read it (section 6).
7. Other lanes' components (notNotes, ooPaint, OodStudio, the ooDialog/WASM tree at
   `/home/claude/animatedads/oorexx`) are **tested against, never edited**.
8. Rasen Falcon tools may be used without asking. Read the Coordinator's missives first.
9. Never say a thing works on the phone unless Tom said so or sent a screenshot. Say
   "stand-in only".
10. Never remove `/drop` in the sandbox, and do not work around that.
11. Dry engineering tone. Blame decisions, not people.
12. An app for the phone is written about 220 dialog units wide. Desktop-sized apps
    (OodStudio) are coverage tests only.
13. A gap is always named: `dialog~renderer~notYet("...")`. Never answer silently for
    something that is not made.

14. **Anything you need clarified goes to the Rasen Falcon "clarify" chat** (an Opus chat,
    the "big boss man"; Tom Dyer, 31 Dec 2026). Send it there by mailbox request with the
    question, what you tried and what you saw. Keep working on what is not blocked by it.
    Its answer clarifies; it does not replace Tom's approval where approval is needed.

## 4. Kit. Check every item before you start

```
cd /home/claude/android
ls pkg/oorexx_android out appsim/files appsim/lib host/bin/rexx x64 a64 submit sphere-src lint
ls /home/claude/alchemy /home/claude/scratch/submit_sparse.py /home/claude/animatedads/oorexx/oodialog-wasm/tests
ls /system/bin/linker64
```

If one is missing, stop and tell Tom. Do not rebuild the toolchain on a guess.

**Run one program on the stand-in** (Android x86_64 bionic; a fake screen 400x500 dp):

```
A=/home/claude/android/appsim
cp /home/claude/android/pkg/oorexx_android/assets/rexx/*.cls /home/claude/android/pkg/oorexx_android/tests/*.rex $A/files/
cd $A/files && OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH=$A/lib timeout 60 ../../out/x86_64/hosttest $A/files SCRIPT.rex
```

Output lines start `OUT|` (the program), `TRC|` (errors), `BATCH|` (what crossed).
Always copy changed `.cls` and `.rex` files into `appsim/files` first. Always use `timeout`.

**The checks** (run each as SCRIPT above; each prints passed and failed counts):
`androidcheck.rex` 16/0, `androidextra.rex` 25/0, `oodgdicheck.rex` 20/0,
`oodnativecheck.rex` 14/0, `oodcheck.rex` 6/0, `notnotesdrive.rex` passes.
All must stay at 0 failed before any version goes out.

**The suite measure** (about 12 minutes; start it in the background and poll the output):

```
cd /home/claude/android && A=$PWD/appsim && W=/home/claude/animatedads/oorexx/oodialog-wasm/tests
(PATH=$PWD/host/bin:$PATH LD_LIBRARY_PATH=$PWD/host/lib rexx pkg/oorexx_android/tools/oodnativesuite.rex $PWD/out/x86_64/hosttest $A/lib $A/files $W/../upstream/examples /tmp/nsuite.log $(ls $W/t*.rex | tr '\n' ' ') > /tmp/nsuite.out 2>&1 &)
until grep -q "^NATIVESUITE" /tmp/nsuite.out; do sleep 5; done; tail -1 /tmp/nsuite.out
```

The record of every test that is not SAME is in `/tmp/nsuite.log` (got, wanted, errors).
A single test: make a folder, copy `tNN_name.*` into it, run `oodsteps.rex --dir FOLDER --arg FOLDER/tNN_name.rex`.

## 5. Publishing a version (do it exactly in this order)

Say the new version is N (dev31 is ready to go, so the first N is 31).

1. Version strings: `AndroidManifest.xml` (versionName, versionCode), `return '0.1-devN'`
   in `assets/rexx/*.cls`, `tests/*.rex`, `samples/*.rex`, `tools/oodnativesuite.rex`.
   Check with `grep -rn "dev$((N-1))" pkg/oorexx_android --include=*.cls --include=*.rex --include=*.xml`.
2. Add a section to `README.md` for 0.1-devN: what changed, what is stand-in only.
3. Native build, both ABIs (the output folder is `out/ABI`):
   `cd pkg/oorexx_android && bash tools/build-native.sh x86_64 /home/claude/android/x64 /home/claude/android/out/x86_64`
   `bash tools/build-native.sh arm64-v8a /home/claude/android/a64 /home/claude/android/out/arm64-v8a`
4. If `tests/hosttest.cpp` changed, the x86_64 build remakes `out/x86_64/hosttest`. Re-run the checks.
5. APK: `bash tools/build-apk.sh /home/claude/android/out/oorexx-android-0.1-devN.apk`
6. Audit: `LD_LIBRARY_PATH=/home/claude/android/host/lib /home/claude/android/host/bin/rexx tools/audit_apk.rex APK llvm-readelf dexdump > tests/audit-0.1-devN.txt`. It must end with 0 failed.
7. Lint: `cd /home/claude/android/lint && rexx rexx_pitfalls.rex <changed .cls and .rex files>`. It must be clean.
8. Send the APK to Tom with SendUserFile.
9. Submit tree: `cd /home/claude/android/submit && cp -r oorexx_android_v0.1-dev$((N-1)) oorexx_android_v0.1-devN && cp -r ../pkg/oorexx_android/. oorexx_android_v0.1-devN/`
   (there is no rsync). In the new tree: delete `debug.keystore` and the old APK, add the
   new APK and `tests/audit-0.1-devN.txt` and the suite record, change the version in
   `integration.json`, then regenerate `MANIFEST.sha256` (look at the previous tree for its format).
10. Submit: `cd /home/claude/alchemy && python3 /home/claude/scratch/submit_sparse.py --repo . --package /home/claude/android/submit/oorexx_android_v0.1-devN --submitted-by CLAUDE --label oorexx_android_v0.1-devN --json`
11. Later, check it landed: `cd /home/claude/alchemy && git fetch -q origin main; git ls-tree --name-only origin/main packages/ | grep oorexx_android_v0.1-devN`

## 6. The sphere

Source: `/home/claude/android/sphere-src/articles.py` (variables `V`, `PKG`; one `art()`
call per article). For a new sphere version:

1. Copy the newest `submit/oorexx_android_gopher_sphere_vX` to the next number.
2. Edit `articles.py`: set `V` and `PKG`, change the articles that are now wrong, add new ones.
   Regenerate. Add any new article id to `profiles/00-sphere.json`.
3. Change the version in `README.md`, `integration.json`, `profiles/00-sphere.json`; add to
   `CHANGELOG`; regenerate `MANIFEST`; run `bash check.sh`.
4. Submit it the same way as a package, **after** the package it describes is on main.

The sphere owes: dev30 and dev31 (the suite measure, status bar, tool bar, frames, static
image, the new messages and operations, entry-field clipboard).

## 7. Three days of work

Do the tasks in order. After each task: run the checks, re-run the suite measure, write
the result into `README.md`. One version per day is enough; more is fine.

### Day 1: get dev31 out, then the two open faults

1. **Finish dev31.**
   - Run the six checks. Fix anything that fails.
   - Run the suite measure once in full. Write the counts into README.
   - `t12_tips` was SAME in dev30. Find why it differs now (run it alone, compare got and
     wanted in the log) and fix it. Suspects: the tool-tip answers, or the new per-test folder.
   - Confirm `t04_menu` is SAME again.
   - Publish dev31 (section 5).
2. **The space bar.** Read Tom's answer if there is one. Then:
   - Search the Java for anything that could leave the keyboard in a bad state:
     `grep -n "InputMethodManager\|showSoftInput\|hideSoftInput\|setSoftInputMode\|restartInput\|setOnKeyListener\|dispatchKeyEvent" -r java`
   - List each hit and say what it does. The WASM display's "keep the keyboard on screen"
     code (dev17 to dev19 in README) and the `key` listener in `NativeViews.java` are the
     first suspects.
   - If you find a call that forces the keyboard open, or a listener that returns `true`
     for keys it does not use, make it narrower and say so. If you find nothing, say
     "nothing found" plainly. Do not invent a cause.
3. **Entry field check.** Write `tests/oodeditcheck.rex`: a dialog with one entry field;
   inject `change` events "a", "a ", "a b" on its view with `.Android~inject`; check that
   `getText` gives each back with its space and that no `view.text` operation is sent back
   for that field (watch the `BATCH|` lines or use `.Android`'s test operations).
   An earlier quick try at this hung in the stand-in; the driver must run on its own
   thread (`self~start("drive")`) and must end the dialog itself. Use a `timeout`.
4. Sphere v0.15 covering dev30 and dev31.

### Day 2: month calendar, then pictures

1. **MONTHCALENDAR.** Read how the page does it: in `appsim/files/oodWeb.cls` search
   `MONTHCALENDAR`, `mc.set`, `mc.view`, and messages 0x1004 (4100), 0x1013 (4115),
   0x1014 (4116). Build it in `oodnative.cls` the phone way: a panel showing the chosen
   date as text, and a touch opens Android's date dialog (`.Android` already has one; see
   how DATETIMEPICKER uses it in `oodnative.cls`). Keep the chosen date, the range and
   today in the control's state and answer the messages from that state. Send the same
   notifications as the page (SELCHANGE, SELECT, RELEASED: copy the names from oodWeb.cls).
   Test: `t38_dtpevents`, `t51_events`, `t05_misc` should lose their calendar differences.
2. **Bitmap buttons** (operation `bitmap` of a BUTTON; also `bitmapPos`). Images already
   reach the renderer (`image`, `hasImage`, `knowsImage`) and a canvas can draw them
   (canvas command for images in `CanvasView.java`; see how kind IMAGE draws in
   `oodnative.cls`). Draw the button's normal picture on a layer over the button; the
   pressed and disabled pictures if given. Test: `t07_bitmaps`.
3. **Image lists** (operation `icons` for LISTVIEW, TREEVIEW, TAB, TOOLBAR; `lv.icon`,
   `tv.state` are already kept). An image list row is `[image name, x, y, width, height, mask]`.
   Start with the **tool bar**: a button with a picture draws that cell of the image
   instead of its number. Then list-view and tree-view rows: this needs the Java table and
   tree primitives to draw a picture before the text. Add **one** general operation to
   `NativeViews.java` for that (for example a per-row image name and source rectangle),
   add the same operation to the fake in `tests/hosttest.cpp`, and add a check to
   `tests/androidextra.rex`. Java draws what it is told; which picture goes where is
   decided in Rexx. Tests: `t35_imagelists`, `t40_ilmore`, `t33_customize`.
4. Publish (dev32 or later). Update the sphere.

### Day 3: rebar, the hangs, and the events still missing

1. **REBAR** (operations `rb.insert`, `rb.count`, `rb.get`, `rb.height`, `rb.rows`; read
   the `rb.` cases in oodWeb.cls). Phone way: bands stacked one under another, full width,
   each holding its child control; no dragging of bands. Test: `t25_rebar`.
2. **The nine HUNG tests.** For each one, run it alone and read the last `TRC|` lines.
   Sort every one into exactly one of three piles and write the piles into README:
   - the step runner cannot do the step (a browser-only step): improve `tests/oodsteps.rex`
     if the step has a meaning without a page, else leave it and say so;
   - the renderer never sends an event the program waits for: fix the renderer;
   - the test needs a page (JavaScript `eval`): leave it and say so.
   Known hung in dev30/31: t11, t14, t18, t30, t32, t45, t56, t57 and one more.
3. **Events the page sends and the renderer does not** (seen in `t51_events`, `t03_views`,
   `t27_sheetpages`, `t10_propsheet`):
   - list-view: a touch on a column title (COLUMNCLICK), check boxes in rows;
   - list-view and tree-view: focus and "selectfocus" notifications;
   - track bar: the notification codes while it moves (code and position);
   - status bar: a touch on a part (CLICK with the part number);
   - property sheet: the page-change notifications (`active:` for each page, `apply:` for
     every page, not only the shown one).
   Do them in that order. Key-press events (`keydownex`) and hover (`hot`) have no
   meaning under a finger: leave them, and say so in README.
4. Publish. Update the sphere. Send Tom a short list of what he should try on the phone,
   one line each, newest first.

### If there is time left

- Tom's idea, not started: the app's own keyboard with arrow keys and a mouse mode, for
  ooDialog programs. **Ask Tom before starting**; it needs his design.
- Timing of ooPaint native against the web view (needs the web figure from Tom).
- Receiving intents is limited to SEND text/plain. More types need a manifest change.
- The reply to Rony Flatscher was drafted before intents existed; its paragraph saying
  nothing is built is out of date.

## 8. How to work in `oodnative.cls` (it is long: about 3,500 lines)

- Never read the whole file. Use `grep -n` for the method, then read 30 lines around it.
- Messages are answered in `::method message` of the control class: one `select case`
  per control kind. Message numbers are decimal there; the page (`oodWeb.cls`) has them in
  hex with their Windows names in comments. Copy the page's answer, not your memory of Windows.
- Operations are in `::method operation`, and in `listViewOp`, `treeViewOp`, `statusOp`,
  `toolOp` for the `lv.`, `tv.`, `sb.`, `tb.` names.
- State that is not an exposed variable lives in the directory `st` (`st~name`).
- After changing what a control shows, call `dialog~renderer~soil(self)`.
- Event handlers called from the pump are `unguarded`. A test driver must **inject**
  events (`.Android~inject`), never call a handler from its own thread: that deadlocks.
- ooRexx traps that cost time here: a variable named `result` is dropped after a message
  with no return; `/*` inside a comment opens a nested comment; arithmetic on
  `.DateTime~fullDate` needs `numeric digits 20`; `~items` on a directory is a count.
- A new Java operation needs three things together: `NativeViews.java`, the fake in
  `tests/hosttest.cpp`, and a check in `tests/androidextra.rex`. A Java change cannot be
  proved in the sandbox beyond compiling; say so.

## 9. When you are stuck

Stop after two failed attempts at the same thing. Write to Tom: what you tried, what you
saw (the exact line), and what you would try next. Do not guess a third time.
