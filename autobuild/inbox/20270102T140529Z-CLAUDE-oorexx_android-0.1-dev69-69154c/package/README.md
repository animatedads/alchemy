# oorexx_android 0.1-dev30

ooRexx as a proper Android app: no Termux, built off the phone with the NDK.

Architecture: Tom Dyer. Coding: Claude (Fable 5.2). Written by: Claude (Fable 5.2).
Lane: oorexx-android. Licence: CPL v1.0.

## 0.1-dev69: the app no longer falls over when a program with native crypto ends

Coding of this version: Claude (Opus 5.6).

- **A fault of dev67 and dev68, mended.**  When a program that had used the native crypto library ended,
  the app was stopped by Android with a segmentation fault.  OpenSSL leaves every thread a clean-up
  routine; ooRexx unloaded the library at the end of the program, then the thread ended and jumped to
  where the routine had been.  The library is now marked to stay loaded (`-Wl,-z,nodelete`).
- The stand-in did not show it, because a program ran there on the main thread, and the process ended with
  it.  tests/hosttest.cpp now runs each program on a thread of its own that ends, as the app does: the
  unmended library falls there at once; the mended one passed 25 runs, each with two programs.
- Sample notNotes is 0.1-dev19, which loads CryptoNative.cls itself as well; loading it twice does no harm.

Forty-five checks, every one on a thread that ends.  The renderer is that of dev65.  Not seen on a phone.

## 0.1-dev68: an app of its own has native crypto by itself

Coding of this version: Claude (Opus 5.6).

- An app made with makeapp whose .rxa holds crypto.cls is started through `cryptostart.rex`, which puts
  the native library under that crypto.cls first.  The program needs no line for it.  If the
  library cannot be had, it runs in plain ooRexx as before.  **In the ooRexx app itself nothing
  changes**: there a program still asks with `::requires "CryptoNative.cls"`.
- Sample notNotes is 0.1-dev17, which hands its PDF to other apps and scans with scan.cls.

Measured with notNotes 0.1-dev17, unchanged, from its start to a PDF on the Linux stand-in: 20.9 s, and 9.5 s
through the starter.  In the emulator (Android 11), as an app of its own: 7 s from choosing
Purchase Requests to the sign-in box, 31 s to sign in, and the PDF came to Android's share sheet by
its name.  Forty-five checks.  The renderer is that of dev65.  Not seen on a phone.

## 0.1-dev67: native crypto

Design, Tom Dyer, 1 January 2027: crypto.cls in plain ooRexx is there so that there is crypto at
all, "until we provide a native class. So punch through a native library".  Coding of this version:
Claude (Opus 5.6), on the C code and the operations of oorexx_crypto_wasm by Claude (Opus 5.5) and
OpenSSL 4.1.1 (Apache License 2.0).  crypto/README.md says what came from where.

      ::requires "crypto.cls"
      ::requires "CryptoNative.cls"

- **With that second line crypto.cls works at the speed of the processor**: SHA-256, SHA-512, HMAC, SipHash,
  ChaCha20, Ed25519, Ed448, X25519 and RSA, the same twenty operations as on the desktop and on the
  web page.  crypto.cls is not changed, a program may carry its own, and the plain one takes over
  if an operation is not available.  **Without that line nothing changes.**
- Beyond crypto.cls: `.CryptoNative~hmacSha256`, `~pbkdf2`, `~random`.
- crypto.cls 0.8.7 is in the app now, found after a program's own.
- The app is 9 MB larger, 22.5 MB; so is every app made with makeapp.

Measured here in plain ooRexx and with the library: a SHA-256 of a few bytes 13 to 18 ms and 0.05 ms.  notNotes 0.1-dev16,
with the line added in a trial copy, from its start to a PDF: 26 s and 11 s.  The same two in the
emulator (Android 11): from choosing an application to the sign-in box 55 s and 8 s, from there to the
documents 60 s and 45 s; most of the rest is a loop for the password in notNotes itself, which `pbkdf2` can do.

The five test programs of oorexx_crypto_wasm pass on it (crypto/tests).  The arm64 build, which phones
use, was run on an emulated arm64 processor without Android: ten operations answered as x86_64 does.
Forty-five checks.  The renderer is that of dev65, so its suites were not run again.
Nothing of this version has been seen on a phone.

## 0.1-dev66: music beside many sounds

Coding of this version: Claude (Opus 5.6).  Asked for by lane game-mobile (REQ-00018803).

- Operation `sound.music NAME 1` (or 0): the sounds of that name are the last to be cut off when more is asked for than can
  be played at once.  Thirty-two at once now, not sixteen.
- Operation `sound.unload NAME`: stopped and forgotten; a name that is not known is no fault.
- `view.remove` of a view that is gone already passes.  Older games ended on it.
- Sample notNotes is 0.1-dev16.

Tried in the emulator (Android 11): a loop marked as music, then forty sounds at once, unloaded; no
error.  **Whether the music really goes on was not heard.**  The second view.remove was not tried there.  notNotes 0.1-dev16 as an app of its own: set
up, Purchase Requests, a PDF written.  It does not hand that PDF to another app yet: a line of its
own keeps it from doing so in native views, and with that line moved in a trial copy the PDF came
to Android's share sheet.  Reported to its lane.  Forty-four checks.  Nothing of this version has been seen on a phone.

## 0.1-dev65: bar codes and QR codes by the camera

Coding of this version: Claude (Opus 5.6).  Asked for by lane notnotes-oodialog (REQ-00018563).
The decoder is ZXing core 3.5.3 by the ZXing authors, Apache License 2.0, unchanged (zxing/).

- **`::requires "scan.cls"`**, new:

      code = .Scanner~scan
      if code~ok then say code~kind code~text
      else say code~answer code~howToFix

  The camera's picture fills the screen until a code is read or the person goes back; there is a
  light button where the phone has a lamp.  `.Scanner~read(file)` reads a code in a picture and needs no
  permission.  QR, Data Matrix, Code 128, 39 and 93, EAN 13 and 8, UPC A; by name also
  UPC E, ITF, Codabar, Aztec and PDF 417.  No picture is kept and none leaves the phone.
- **The camera is one more optional permission** in access.cls: `.Access~of("CAMERA")`.  Without it the
  answer is "feature not currently accessible", and how to mend it.  makeapp.rex knows CAMERA.
  access.cls names the app itself in its advice now, not always ooRexx.
- **Labels held askew.**  ZXing alone missed many codes of lines that were small or not straight.
  CodeReader.java brings the rows to it in another way; its head says how.  On 750 made-up pictures
  tilted up to 20 degrees (Code 128, EAN 13, Code 39) ZXing alone read 506 right and 2 wrong, this all 750
  right.  tools/codetest measures it on any machine with Java.
- **"Deadlock detected on a guarded method", a second place, mended**: js.cls.  0.1-dev62 took the locks
  out of the renderer, but js.cls kept its own: a thread of the program that asked for the renderer
  (`.js~page["__ood"]`, as for a sound) could lock against the one that waits for events.  Since 0.1-dev64 oodsoundcheck
  does this; repeated, it came through 3 times of 12 before and 40 of 40 now.  Single runs had hidden it.
- WASM mode: a program can call objects that a script of its own has put into the page, as ood3d's
  (lane game-mobile, REQ-00018713).
- Sample scan.rex.

Tried in the emulator (Android 11), whose camera showed pictures: refused, then allowed; a Code 128,
an EAN 13, a Code 128 lying on its side and a QR code with accents were read, and going back was
told.  Play in WASM mode played, by the page's own count.  Forty-four checks.  The renderer and the layer are those of
dev64, so the suites were not run again.  **Not tried: a real camera**, with its focus, its light and
a real label; the light button; a screen turned while scanning.

## 0.1-dev64: a file for another app, and sound

Coding of this version: Claude (Opus 5.6).  The ooDialog layer is 0.44.0, by Claude (Opus 5.6) in
lane oodialog_wasm, unchanged.

- **A file of a program handed to another app**, asked for by lane notnotes-oodialog (REQ-00018563):

      ::requires "intent.cls"
      .Intent~shareFile("out/report.pdf", "Send the report", "Site visit 12")
      .Intent~openFile("out/report.pdf")

  or `attach(path [, type])` on an intent of your own, as many as you like.  It works in the ooRexx
  app and in an app of its own.  The other app gets a copy, made at that moment.  It may read that
  one copy and nothing else, and cannot change it.  Copies are kept for a day.
- **Play plays**, in native views and on the page: `play(file)`, `play(file, "YES")`, `"LOOP"`, and the older
  playSoundFile, playSoundFileInLoop and stopSoundFile.  WAV files.  It answers 1 for a file it
  cannot play; before, it answered 0 and was silent.
- The renderer's calls soundLoad, soundPlay(name, volume, pan, loop), soundStop and soundCount, as
  the page, Java and Linux have them (REQ-00018591, REQ-00018651).
- A sound of more than about 900 KB is played from its file: Android's pool for short ones cuts
  them off at 1 MB.  A name that is loaded again lets the old sound go; stop ends every sound of
  the name, not only the last.  (Changed in GameSounds.java, which came from lane game-mobile.)
- The reader of binary Windows resources is given to the layer the way it now offers; the detour by
  REXXINFO is gone.

Tried in the emulator (Android 11): a small app of its own handed a text file to the ooRexx app,
where a script registered for it read the line in it; a PDF was offered by name to Print and to
Bluetooth, the two that take one there; `openFile` of a PDF said that no app takes it, which is so on that Android.
A half second of sound and one of 200 seconds were loaded, started and stopped without an error:
nobody has heard them.  That no app can read a copy without the right rests on Android's rule (the
provider is not exported), it was not proved by a try.  Forty-three checks.  Native suite: 41 of 62,
unchanged, and the Designer's 5 of 5, both with the new layer.  Nothing of this version has been seen on a phone.

## 0.1-dev63: an application as an app of its own

Coding of this version: Claude (Opus 5.6).  Asked for by Tom Dyer, 1 January 2027, through lane
notnotes-oodialog (REQ-00018563): "From a user perspective, it's our oorexx auto starting their
app. So they never see the rexx engine."

- **`tools/makeapp.rex`**: one .rxa, a name, an icon and a package name make an Android app.

      rexx tools/makeapp.rex notNotes.rxa notNotes.apk com.rasenfalcon.notnotes 1 samples/notNotes-icon.png INTERNET

  It starts at once in native views.  No console, no tabs, no menu, no title "ooRexx".  Back closes
  the top dialog; when the program ends, the app ends.  Its data is its own.  It asks only for the
  permissions named when it is made.
- While there is no dialog (at the start, and while the program works between two) the icon, the
  name and a turning wheel are shown.
- What the program and the interpreter say goes to files/console.txt in the app's own folder (1 MB, and the
  one before it).  A program that ends with an error gives one plain sentence, and a button that
  copies the last of that file.
- A program sees in the environment variable OOREXX_APP the package name of its own app; in the
  ooRexx app it is empty.
- A PULL is answered with an empty line: there is no console to ask in.
- It is not in Google's own backup (allowBackup is off): a lost phone is lost data unless the
  program itself sends it somewhere.
- **`tools/sign.sh` and `tools/signing.md`**: the owner's own key, made and kept on his machine.
- Samples: notNotes 0.1-dev14, and an icon for it drawn by Claude: change it as you like.
- The game surface's painter tries again when Android gives it no canvas for a moment (lane
  game-mobile, REQ-00018651).

Tried in the emulator (Android 11): notNotes as an app of its own beside the ooRexx app; set up,
signed in, Site Visits opened, Back out, started again; updated over the version before, and its
people and password were kept.  A program with a fault in it gave the sentence.  Forty-one checks
pass.  The ooDialog renderer is that of dev62, so its suite was not run again.  The ooRexx parts
are 13 MB of every such app.  Not seen on a phone.  A Windows-Names .rxa is not turned into an app
of its own yet: its names are not added.

## 0.1-dev62: a program's own drawing thread, a game's fast surface, sound and buzz

Coding of this version: Claude (Opus 5.6).  The surface, the sounds and the report of the fault
are lane game-mobile's: Claude (Opus 5.6), oorexx_game_mobile 0.1-dev3 (GameScene.java,
GameSurfaceView.java, GameSounds.java; REQ-00018487, REQ-00018527, REQ-00018541).

- **"Deadlock detected on a guarded method" in native views, mended.**  It ended a program that
  drew from a thread of its own while a finger was on the screen (Tom Dyer's phone, the game
  Doubles).  The renderer, its dialogs, their layers and their controls each had a lock and called
  one another.  Now only a control and small queues that call nothing have one.
  `tests/ooddrawcheck.rex` draws thirty pictures a second, fills a list and moves a finger, each
  from its own thread.  With the finger's side made as slow as a phone: before, 0 of 6 runs
  finished; now 40 of 40.
- A picture drawn by a thread of the program's own is shown when that thread has finished it
  (freeDC), not half drawn when another thread happens to pass.  The check that looks for half
  pictures found none before or after, so the flicker itself was not reproduced here.
- `.Android~view("surface")`: a game's screen.  The sprites are kept on Android's side, Rexx sends
  what changed (`frame`), and the picture is drawn on a thread of its own.  Events touch (every
  finger), pause and resume.  An ooDialog program gets one over a control by
  `surfaceOver(target)` of the renderer; it follows the control when the screen turns.
  Changed from the reference: it is drawn again shortly after a change of size, or a game that
  stood still stayed black in part.
- Operations sound.start, sound.load, sound.play, sound.loop, sound.stop, sound.end and
  device.vibrate.  Permission VIBRATE: Android grants it without asking.
- Native: the keyboard goes away with the dialog that was typed in.
- Forty-one checks.  Native suite: 41 of 62, unchanged.

Tried in the emulator (Android 11): lane game-mobile's Starfall.rxa, unchanged, takes the fast
surface by itself, answers the finger, and fits the screen turned and turned back.  The sounds
and the buzz were asked for without an error; nobody has heard or felt them.  The emulator is too
slow to say how smooth a game is.  Nothing of this version has been seen on a phone.

## 0.1-dev61: all files, contacts and location, each optional

Coding of this version: Claude (Opus 5.6).  Design, Tom Dyer, 1 January 2027: "these should be
optional - so we can be signed requesting them but if they are not present we can return to the
app the "feature not currently accessible" response for it to suggest how to fix".

- **`::requires "access.cls"`**, new.  `.Access~of("FILES")`, `"CONTACTS"`, `"LOCATION"` (coarse)
  or `"LOCATION_FINE"`: `granted`, `state`, `answer` ("feature not currently accessible: ..."),
  `howToFix` (a sentence for the user), `request` (asks, and waits), `settings` (Android's page).
  Nothing of it raises an error for want of a permission, and nothing asks by itself.
- `.Contacts~find("ann")`: names, telephone numbers and e-mail addresses.  Read only: the app does
  not ask for the right to change contacts.
- `.Place~now` and `.Place~now("FINE")`: latitude, longitude, accuracy, age and source.  If no new
  place comes in time it is the last one known, and `fresh` is 0.
- `.Access~folders`: the shared folder of the phone and that of each card.
- The manifest asks for MANAGE_EXTERNAL_STORAGE (READ_ and WRITE_EXTERNAL_STORAGE up to Android
  10), READ_CONTACTS, ACCESS_COARSE_LOCATION and ACCESS_FINE_LOCATION.  Nothing is granted by
  installing it.
- **Once the person has switched on all files, every script that runs in the app can read,
  change and delete the shared files, not only the one that asked.**  The same holds for
  contacts and location.  Run scripts you trust.
- Google Play has its own rules for apps that ask for all files: read them before the app is
  offered there.
- `samples/access.rex`, in the app's Samples: shows each, asks for each, uses what is allowed.
- The console: Enter on a real keyboard sent the line twice (the second one empty).  Mended.
- `tests/accesscheck.rex`, 28 questions; forty checks now.  Native suite: 41 of 62, unchanged.
- Native: a list with check boxes has Android's own, one in each row, and one touch on the box
  turns it without choosing the row.  Until 0.1-dev60 "[x]" was written before the text, and the
  box was turned by a second touch of the chosen row; that second touch now opens the row, as in
  other lists.  (Tom Dyer: "we need to do something about that [x]".)  `.Android`: a table's
  `rowChecks`, event "check".

Tried in the emulator (Android 11): contacts refused, then allowed; location allowed, coarse and
fine; two contacts read; a place found by GPS; all files switched on by Android's own page.  The
WhatsApp archiver (lane whatsapp-archiver, 0.1-dev4, unchanged) then found three made-up files in
WhatsApp's folder in its Preview.  It was not tried to move any.  In notNotes a document of two
pages was written and saved.
Not tried: a refusal for good (Android stops asking), and only the coarse place allowed: both
need Android 12 or more refusals, and were tested on the stand-in only.  Nothing of this
version has been seen on a phone.

Known: the keyboard stays up when a form that was typed in closes.

## 0.1-dev60: seen on a real Android; 0.1-dev52 to dev59 could not show an entry field

Coding of this version: Claude (Opus 5.6).

**Do not use 0.1-dev52 to 0.1-dev59 with native views.**  In those versions every native dialog
with an entry field ended the program as it opened ("view.on: view 9 has no event called
enter").  The renderer asked Java for an event that Java refuses; the stand-in took it.

Tom Dyer said that one of his other chats had run the app in Google's emulator.  That was done here
(Android 11, x86_64, without hardware acceleration: tools/emulator.md).  What it showed, mended:

- An entry field in native views: see above.
- A picture in a list: the last picture of every image list had a stray quote mark in its mask,
  and Java ended the program.  The Designer's studio did so when a control was chosen to place.
- An `.rxa` opened from a file manager while the app was not running: the app crashed, because
  the program was started before the interpreter was loaded.  It now waits; so does a script.
- The console's text was dark on a dark ground where the phone's own theme has dark text.
- Native: a dialog's title stands in the middle of its bar; a label is dark, not pale grey; the
  chosen row of a list is light blue with dark text.
- The stand-in now refuses an event that Java does not have for that kind of view, and a row
  picture's numbers that Java cannot read.

Seen working there, by touch, in native views: notNotes from its first start to its documents
(a person set up, signed in, the on-screen keyboard with its space bar, password boxes), and the
Designer's studio (a button placed on the form, Props, Editor).

Also in this version:

- `samples/notNotes.rxa` is notNotes 0.1-dev12 (was 0.1-dev1; coding: Claude, lane
  notnotes-oodialog).  At its first start it asks for a person and a password.  Documents of
  0.1-dev1 were not tried with it.
- `samples/OodStudio.rxa` is the ooDialog Designer's studio v0.101 (was v0.92; coding: Claude,
  lane of the Designer).  On a screen narrower than 640 it shows one pane at a time, with the
  buttons Add, Design, Props, Editor, Output and More.
- Both were tested against, and neither was changed.
- Native: text in a dialog that is laid out for the phone.  A dialog designed wider than the
  screen has its text made smaller, down to six tenths, so that its places fit.  The studio
  puts every control at a place of its own for the screen, and still got the small text: 8.0.
  A program that does so now gets a desktop's size, 10.6, and is told its size again.  A
  program that leaves one control where it was designed keeps the small text.
- notNotes' own screen tests, unchanged, in native views at a phone's size:
  `tests/notnotesplay.rex`.  Seven step files: 422 steps taken, none failed, and no control cut
  or outside where the steps take a picture.  18 steps were not taken: questions to a web page
  that have no meaning here, and message boxes, which are answered before.
  One of the seven joins a second device by a socket (port 47114) and exchanges both ways.
  The step file for a wide screen passed too, at 1280 by 860.
- In the emulator, 21 checks were run inside the app.  9 passed in full.  In the
  others some questions are ones that only the stand-in answers, or the machine was too slow for
  their waits.  One showed a real fault: two threads that measured at once could wait for each
  other for ever.  Mended.
- Sharing a copy (`.Intent~share`, 15,040 characters) was answered on the stand-in.  Whether
  another app on a phone takes that much is not known.
- The studio's own five tests of the narrow layout (nw01 to nw05), unchanged, in native views:
  the answers are the expected ones in all five.  `tests/studiopanes.rex` opens each pane and
  measures it: 5 of 5, no fault.
- The Designer's wider tests were begun and not finished: of the first 13, for a desktop-sized
  window, 4 gave the expected answers.  They were not looked into.
- `tests/oodowncheck.rex`, new.  The checks are thirty-nine: the seven step files take the
  place of `notnotesdrive`.  `tools/oodchecks.rex` now needs notNotes' tests folder as well.
- Native suite: 41 of 62, unchanged.

## 0.1-dev59: the WASM mode looked at again

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- Native: a long press on a row of a list tells the program the place of that row.  Before, it
  told the corner of the list, and a program that asked which row was there got another.
- ooDialog/WASM's own suite was run in WASM mode for the first time since 0.1-dev6
  (tests/oodsuite-web-0.1-dev59.txt): 111 of 117 passed; 115 in 0.1-dev6.  The six:
  - t54 and t55 of ooPaint: known since 0.1-dev6 (they wait for "JavaScript kernels").
  - t37: two taps 200 ms apart.  Since the double tap was made (oodbridge.js) they are a
    double click, as in Windows; with 700 ms between them the test passes.
  - t09 and t53_multifile: files left by earlier runs in this sandbox's copy of the samples.
    With clean samples both pass.
  - fiscalReports: it allows no date after today, so from January to June its "next half"
    cannot be reached, in any browser.  The date picker held to the range it was given.
- The reader of Windows resource files works in WASM mode too: tests/webreader, which is
  ooDialog/WASM's t07 without a reader of its own.
- `tests/oodinnercheck.rex` has two checks more: a long press in a dialog inside a dialog.
- Thirty-two checks; native suite measure unchanged: 41 of 62.

## 0.1-dev58: a guided test for the phone

Coding of this version: Claude (Opus 5.6).

- `samples/phonetest.rex`, first in the app's Samples: fifteen native dialogs, each with one
  thing to try and Yes, No and Skip.  After a No it asks what was seen.  It covers what the
  stand-in cannot prove of 0.1-dev27 to dev57.  The report also holds what the program itself
  was told; it is shown, and is on the clipboard.  Of the password box only the number of
  letters is reported.  Back ends it early; `call 'phonetest.rex' 9` starts at the ninth.
  It needs "Mode: native views" switched on, and says so.
- `.Android~value("appVersion")`: the version of the app.
- `tests/phonetestcheck.rex` (17 checks) walks through all of it: 28 of 28 runs.  Thirty-two
  checks in all.
- The renderer is that of 0.1-dev57; the suite was not run again.

## 0.1-dev57: rows dragged, and the user guide

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- The Mouse class on a list-view, a tree-view or a list box: a finger that rests on a row for
  half a second takes hold of it (the phone gives a short buzz); from then on it is the mouse
  with the left button down, until it lifts.  Upstream's dragNdrop works this way.  A finger
  that moves at once scrolls, and a touch chooses a row, as before.  In such a list the long
  press is therefore no longer the right button.  The mouse wheel is accepted and never comes.
- dragDetect sees the finger move.  Before, it waited five seconds and said no.
- A list-view and a tree-view answer hitTestInfo: Android is asked which row is there.
- ::requires ooDialog.cls without quotes finds ooDialog (ooRexx asks for OODIALOG.CLS then):
  the app has each of its class files under its name in capitals too, made when it is built.
- winnames.cls: a plain name in the wrong case, a name without quotes, and a path that goes
  up and comes back through the program's own folder ("..\Exercise07\Support\Model.rex").
- tools/oodplacesrun.rex runs a program of the user guide from the folder of its exercise.
  The exercises' start programs open on the stand-in, but for the two that need a
  ProductView.dll, which is not among the compiled resources at hand.
- tests/oodrepeat.rex runs one check many times.  ooddragcheck: 40 of 40.
- `tests/ooddragcheck.rex` (6 checks) and `tests/winnamescheck.rex` (3) are new; thirty-one
  checks in all.
- Suite measure unchanged: 41 of 62.

## 0.1-dev56: the reader without a race, pictures and colours

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

**0.1-dev55 had a fault: a dialog from a Windows resource file failed to open about one time
in six** ("needs a reader of binary Windows resources").  Its reader was given to ooDialog by
a thread that waited for it, and that thread could come too late.  Now the program's own
thread gives it, at a fixed place in the start of oodWeb.cls: nothing depends on time.  The
dialog opened 220 times of 220 (tests/oodrepeat.rex), 200 of them with four running at once.

- A button's image list: its picture beside, over, under or in place of its words
  (setImageList with its alignment), another while it is disabled.
- A tab's image list: a picture before a title.
- Custom draw: the program's own colours, bold and italic for the rows, cells and nodes of a
  list-view or tree-view.  The first 300 rows are asked for at once: Android tells this
  renderer nothing of scrolling.
- backgroundBitmap and tiledBackgroundBitmap: a picture behind the controls of a dialog.
- setParent: a control placed in another, as upstream's samples edit a cell of a list-view.
  The place of a row is asked of Android, so the edit box stands on the row.
- A tree-view's find, and TCM_SETMINTABWIDTH is answered.
- `.Android` views have `rowColors` and `rowPlace`; `picture` knows "behind", "behindfit" and
  "behindtile".
- `tests/oodpictcheck.rex` (11 checks) is new; twenty-nine checks in all.
- Suite measure unchanged: 41 of 62.  Of 136 of upstream's samples, two name something not
  made: the mouse on a list-view and on an edit box.

## 0.1-dev55: dialogs from Windows resource files

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- ResDialog, BinaryMenuBar and ResourceImage read a Windows .dll, .exe or .res file, in the
  native and in the WASM mode.  The reader is WinResources.cls of oorexx_win_resources v0.3
  (Architecture: Tom Dyer; coding: Claude, Opus 5.5), unchanged; js.cls gives it to ooDialog
  and it is loaded only when a program asks for it.  Before, such a program ended with an
  error at once.  Upstream's toolBar, customizeToolBar and columnIcons now open on the
  stand-in with the compiled resources of that package.
- A tree-view's dropHighlight marks the node with a small triangle.
- A list box answers the height of its rows.
- tools/oodplacesrun.rex records errors and operations not made yet; OODRES names a folder of
  compiled resources that stand in for a sample's .dll.
- The stand-in told a check box's new words as a touch on it: a fault of the test tool, not
  of the app.  The test runner types labels and chooses entries of pop-up menus.
- `tests/oodrescheck.rex` (5 checks) is new; twenty-eight checks in all.
- Suite measure 41 of 62 (t33_customize is new).

Still named by upstream's samples as not made: a button's image list (icons, ilAlign), a
picture on a tab, a picture behind a dialog, setParent of a control, the search for a node by
its text, a custom-drawn list or tree, the mouse on a list-view or an edit box.  Dragging an
item of a list-view or tree-view is left out: a drag on a phone scrolls.

## 0.1-dev54: bars

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- A CCS_ADJUSTABLE tool bar: a long press beside its buttons opens ooDialog's own Customize
  Toolbar dialog, as the double click does on a desktop, with all its events.
- A rebar: a control goes and comes with its band, and is hidden when the band is deleted.
  Before, it stayed on the screen where it was.  HIDETITLE shows no title.
- A track bar: the arrows, Page Up and Down, Home and End of a real keyboard move it as in
  Windows, and the program is told each by its own code.
- A tool tip's size is answered (getBubbleSize, and the widest a tip may be).
- A touch on the tab already shown gives the tab the focus.
- `.Android` views have `ownKeys`.
- The test runner takes more of the page's steps: lines of a list box, rows of a list-view, a
  tool bar's double and right click, a status bar, a calendar.
- `tests/oodbarcheck.rex` (8 checks) is new; twenty-seven checks in all.
- Suite measure 40 of 62 (t28_scattered is new).

t25 stays different on purpose: the last band of a row reaches the end of the bar and a title
is part of the hit test, as in Windows; the page does neither.  What is left of t51 and t52 is
a mouse over a button and the drawn calendar of the page.

## 0.1-dev53: the first focus, keys, arrows held down

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- A dialog just shown has its focus on the first control that can have it, as in Windows,
  unless the program gave it to another.  The program is told; the phone's keyboard does not
  open until an edit box is touched.  Before, no control had the focus until a touch.
- tabToNext and tabToPrevious move the focus.  Before, they did nothing.
- An up-down's minus and plus held down go on, ten steps a second after half a second.
- Keys of a real keyboard: a list-view is told KEYDOWN and KEYDOWNEX, and arrow up and down
  go from row to row; a tree-view is told KEYDOWNEX; a tab is told KEYDOWN.
- A tree-view tells DELETE for each node that goes.
- A tool bar's CLICK has the place of the button; a long press on a button is RCLICK.
- Four checks that took a new dialog to have no focus were changed to the new rule
  (oodfocuscheck, oodkeycheck, oodrevealcheck, oodkeyboardcheck).
- `.Android` views have `repeats`.
- `tests/oodtabcheck.rex` (12 checks) is new; twenty-six checks in all.
- Suite measure unchanged: 39 of 62.

The tests that still differ were gone through.  Only the page can answer t13 (the size of
its window), t17 (the folder of the page's own machine), t55 to t57 and the scripted parts of
t26, t41 and t45.  In t05 and t38 the date is chosen in Android's own dialog, not in a drawn
calendar.  Not made yet: the Customize dialog of a tool bar (t52), the rebar's and the tool
tips' sizes (t25, t28), a track bar's key codes (t51).

## 0.1-dev52: Enter, the last styles, the parts of a calendar

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- Enter in an entry field of one line, or the Go key the phone's keyboard now shows there,
  presses the default button, as on a desktop and in the WASM mode.  Before, it did nothing
  in the native renderer.  With no default button it is OK, which ends most dialogs.
- NOWANTRETURN: the same for a text of several lines made with it.
- LTEXT of a check box or radio button: the mark is on the right of its text.
- BORDER of a text, BORDER and SUNKEN of a picture: a thin frame.
- CENTERIMAGE: a picture in the middle of its place, a text in the middle of its height.
  STRETCH of a static picture is made too.
- KEYINPUT of a list box: a key of a real keyboard is told with the chosen line.
- Month calendar: WEEKNUMBERS shows the week beside the date; the date is bold on a day the
  program made bold (DAYSTATE), and the program is asked for the days of a new month;
  NOTODAY has no line of today; getGridInfo is answered.  The phone shows the date alone, so
  a rectangle of getGridInfo is where that part would be in the month laid out there.
- NOBORDER of an edit box needs nothing: these boxes have no border here.
- `.Android` views have `outline`, `markSide` and the edit setting `enter`.
- `tests/oodentercheck.rex` (18 checks) is new; twenty-five checks in all.
- Suite measure 39 of 62 (t34_gridinfo is new), and no missing operation is named any more.

## 0.1-dev51: the keyboard

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- In the native renderer the phone's keyboard no longer changes the size of a dialog.
  Before, a dialog that had no room above it was made smaller as the keyboard came and
  larger as it went (0.1-dev49 and dev50 did it most).  Now it keeps its size, moves up no
  further than it must, and the rest is scrolled; the box that is typed in comes into sight.
- A dialog with sizing rules, or one whose program follows its size, still takes the room
  that is left, as before.
- A list, a table or a text of several lines that is at its end passes a drag on to the
  dialog it is in: the lower part of a list under the keyboard can be reached.
- The program is told the size of the screen without the keyboard.
- `.Android` views have `intoView`.
- tools/oodplacesrun.rex visits every page of a tab.
- `tests/oodkeyboardcheck.rex` (10 checks) is new; twenty-four checks in all.
- Suite measure unchanged: 38 of 62.

## 0.1-dev50: texts that fit

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- In the native renderer a label, a button, a check box or a radio button whose text is
  wider than its place writes it smaller: by a quarter at the most, and never under 7 sp.
  A text that fits keeps its size; a new text is measured again.  The renderer decides this;
  Java only measures.
- Over the upstream samples (tools/oodplacesrun.rex) the texts that may be cut went from 137
  to 47, 33 of them in one crowded sample (UserTabDemo).  The stand-in has no real
  font, so this is an estimate.  The record is tests/places-0.1-dev50.txt.
- Not changed: ooRexxTry upright.  The sample makes its dialog a quarter of the screen's
  width and puts two buttons of a fixed width in the right half of it; on a narrow screen
  they do not fit, on any system.  The X closes it.
- `tests/oodroomcheck.rex` has 15 checks; twenty-three checks in all.
- Suite measure unchanged: 38 of 62.

## 0.1-dev49: the room of the screen, and a tool that measures it

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- FAULT REPAIRED: in the native renderer a dialog of a fixed size that was higher than the
  screen was cut off, and what was under the edge could not be reached (a phone on its
  side).  It is now made smaller by a quarter at the most, and the rest is scrolled.
- A wide dialog is no wider than the screen.  It could be up to 15 per cent too wide.
- A radio button or check box no longer lies over the rows beside it: a touch low in one row
  could choose the next.
- The page of a tab has exactly the scale of its dialog: it could be wider than its tab.
- `.Android` views have `scale`.
- `tests/oodplaces.rex` and `tools/oodplacesrun.rex` are new: they open a program at phone
  size, upright and turned, and report controls outside their dialog, on each other, without
  a size, or with a text wider than they are.  Over the 136 upstream samples that are
  programs or parts of them, 93 open a dialog: controls outside their dialog went from 90 to
  8, on each other from 84 to 4.  The rest are mostly samples that place things themselves.
  The record is tests/places-0.1-dev49.txt.  Texts cut (137) are an estimate: the stand-in
  has no real font.
- `tests/oodroomcheck.rex` (11 checks) is new; twenty-three checks in all.
- Suite measure unchanged: 38 of 62.

## 0.1-dev48: rows brought into view

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- `ensureVisible`, `makeFirstVisible` and `firstVisible` of a list box, a list-view and a
  tree-view are done; before, they were answered and nothing moved.
- A list that is filled or drawn again stays where the user has it.  Before, each drawing
  asked Android to put the chosen row at the top, a touch of a row included.  A row the
  program chooses is brought into view only when it is not in it.
- connectActivate (one dialog is the active one: the last shown or touched), connectHelp
  and the Help command, from F1 of a real keyboard.
- `openDropDown` of a combo box opens its lines.  A control's own font reaches the rows of a
  list, and a fixed pitch font (Courier, Consolas, a name with Mono) is one on the phone.
- `.Android` lists and tables have `reveal`, `topRow` and `keepSelected`.
- `tests/oodrevealcheck.rex` (10 checks) is new; twenty-two checks in all.
- Suite measure unchanged: 38 of 62.

## 0.1-dev47: dialogs inside a dialog

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- FAULT REPAIRED: in the native renderer, up to 0.1-dev46, a dialog that belongs inside
  another (the pages of a tab, of a property sheet and of a category dialog, a control
  dialog) was a window of its own, with a title, over its owner.  It is now a panel in its
  owner, at the place ooDialog gives it, as large in proportion as its owner, and it stays
  there when the screen turns.  A page of a tab under the sizing rules takes the tab's room.
- Back closes the owner, not one of its pages.  Hiding a dialog hides its shade too, and
  isVisible then answers false.
- One control has the focus in a dialog and those inside it.
- The suite did not show this: it compares what programs say, not where things stand.
  `tests/oodinnercheck.rex` (11 checks) does; twenty-one checks in all.
- Suite measure: 38 of 62 the same (t48_catdlg is new).

## 0.1-dev46: styles that were taken and ignored

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

After the password box of 0.1-dev45, every style ooDialog's page runtime knows was held
against the native renderer.  Made now:

- SORT of a list box and a combo box: the lines were in the order they were added.
- A combo box without LIST takes any text: an edit box with an arrow that opens the lines
  as a menu.  Before, it could only be chosen from.  CHANGE, UPDATE, DROPDOWN and CLOSEUP
  are sent.
- 3STATE of a check box: off, on, neither (a grey tick).
- VERTICAL of a track bar and a progress bar.  Before, a vertical track bar was a level one
  squeezed into a narrow place.
- CENTER and RIGHT of an edit box, and HSCROLL of a text of several lines (no wrapping).
- `tests/oodstylecheck.rex` (11 checks) is new; twenty checks in all.
- Suite measure unchanged: 37 of 62.

Still taken and ignored: LTEXT, NOBORDER, BORDER and SUNKEN of a static, NOWANTRETURN,
KEYINPUT of a list box, CENTERIMAGE, and the calendar's NOTODAY, WEEKNUMBERS and DAYSTATE.

## 0.1-dev45: edit boxes, and passwords are hidden

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- FAULT REPAIRED: in the native renderer, up to 0.1-dev44, a password box
  (createPasswordEdit, PASSWORD) showed the password as plain text.  It is now hidden, the
  keyboard is told that it is a password, and it cannot be copied by the program's copyText
  or cutText.
- NUMBER, UPPER, LOWER, `setLimit`, `setMargins` and `passwordChar` are done; before, they
  were taken and ignored.
- A read-only box scrolls and its text can be selected.  Before, it was a disabled box, so a
  long read-only text could not be scrolled.
- The program sees what a finger selected (`selected`, `copyText`, `cutText`,
  `replaceSelText`, `pasteText` at the caret), and the caret's line.
- `undo`, `canUndo`, `lineScroll`, `scrollCommand`, `firstVisibleLine`,
  `ensureCaretVisibility` are done.
- The text a program sets no longer comes back as typing: a late one could take the place
  of a newer text.  Plain `.Android` views keep their change event.
- `.Android` edit and memo views have `edit`, `selectText`, `textSelection`, `scrollText`
  and `firstLine`.
- `tests/oodtextcheck.rex` (19 checks) is new; nineteen checks in all.
- Suite measure unchanged: 37 of 62.

## 0.1-dev44: date and time pickers

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- A TIME picker shows a time and opens Android's time dialog.  Before, it showed a date and
  opened the date dialog, so a time could not be set.  Android's dialog has no seconds: a
  chosen time has 0.
- LONG, and a program's own format (`setFormat`), are shown.  A format with a date and a time
  opens both dialogs, one after the other.
- SHOWNONE (no date) and CANPARSE (type the text: USERSTRING) are in a small menu that opens
  first when the picker has one of them, with up and down for the program's own fields (X,
  XX ...: FORMAT, FORMATQUERY, KEYDOWN).
- DROPDOWN, CLOSEUP, SETFOCUS and KILLFOCUS are sent.  `setRange` limits Android's dialog too.
- `.Android~pickTime(hh:mm)` is new; `.Android~pickDate` takes the first and last day.
- `tests/ooddatecheck.rex` (12 checks) is new; eighteen checks in all.
- Suite measure unchanged: 37 of 62.  t38_dtpevents drives the page's picker key by key.

## 0.1-dev43: the views of a list, and the window at a point

Not yet seen on a phone.  Coding of this version: Claude (Opus 5.6).

- `.DlgUtil~windowFromPoint` answers.  Before, it stopped the program's event method with an
  error in the native renderer.
- A list-view keeps the view it was made with or is given (`setView`).  The icon, small icon
  and list views are one list of the names with that view's pictures, without titles, on
  purpose: a phone has no room for a grid of icons.  NOHEADER takes a report's titles away.
- `setTextMargin` of a button is kept and used (Android takes the left margin for all sides).
- `tests/oodviewcheck.rex` (11 checks) is new; seventeen checks in all.
- Suite measure: 37 of 62 the same (t21_natives and t35_imagelists are new).

## 0.1-dev42: a long press is the right button

Not yet seen on a phone.

- In the native renderer a long press on a button, text, list box, list-view row, tree item
  or the dialog's background opens the program's context menu (connectContextMenu) and sends
  RCLICK. A row is chosen first. With no context menu a row or tree item shows its info tip
  (GETINFOTIP) as a short message. Edit boxes keep Android's own long press.
- `tests/oodlongcheck.rex` (5 checks) is new; sixteen checks in all.
- Suite measure unchanged: 35 of 62. t37_lvtvevents also wants drags and scroll events,
  which are not made: a drag on a touch screen is the list scrolling.

## 0.1-dev41: keys of a real keyboard

Not yet seen on a phone.

- The native renderer hears a hardware keyboard: connectKeyPress, connectFKeyPress, a
  tree-view's KEYDOWN, and F2 to edit a label. The key still does what it always does.
  Letters typed on the on-screen keyboard are not key events and are not told.
- `tests/oodkeycheck.rex` (8 checks) is new; fifteen checks in all.
- Suite measure: 35 of 62 the same (t08_keys now matches). The page's key presses are now
  driven by the test runner.

## 0.1-dev40: editing a label in a list or a tree

Not yet seen on a phone.

- In a list-view or tree-view made with EDIT, a second touch of the chosen label opens a box
  with the text, OK and Cancel. BEGINEDIT, ENDEDIT and DEFAULTEDIT reach the program, and it
  can also start the edit itself. A list whose program waits for that second touch as a
  double click keeps the double click.
- `.Android~askText(text, title)` is new: one line to change; .nil if cancelled.
- `tests/oodlabelcheck.rex` (7 checks) is new; fourteen checks in all.
- Suite measure unchanged: 34 of 62. t37_lvtvevents also needs drag, scroll, tips and keys.

## 0.1-dev39: several lines chosen in a list

Not yet seen on a phone.

- A list box made with MULTI shows a tick box on each line; a touch turns it. The program's
  get and set of the chosen lines work, and so does the file box that picks several files.
- `tests/oodmulticheck.rex` (7 checks) is new; thirteen checks in all.
- Suite measure: 34 of 62 the same (was 33). Record: tests/nativesuite-own-0.1-dev39.txt.

## 0.1-dev38: the file box and picture buttons checked

No change to what the app does; the test runner only.

- The runner enters a folder in the file box and touches a picture button. Both tests now
  give the expected output: the native file box opens, refuses a missing file and saves.
- Known not made in the native renderer: choosing several lines in a list (so a file box
  with MULTI answers 0), editing a list or tree label in place, key press events, mc.grid.
- Suite measure: 33 of 62 the same (was 31). Record: tests/nativesuite-own-0.1-dev38.txt.

## 0.1-dev37: sorted lists, tab rectangles, the child at a point, a track bar let go

Not yet seen on a phone.

- A sorted list-view now reorders its rows (lv.order).
- A tab answers getItemRect; the dialog answers childWindowFromPoint and which control has
  the focus; a program's own focus call is told like a touch.
- A track bar sends POSITION and ENDTRACK when the finger leaves it.
- Month calendar grid information (mc.grid) is still not made.
- Test runner: a .ood-tabbtn step looks at tabs only; a list row's check box.
- `tests/oodopscheck.rex` (6 checks) is new; twelve checks in all.
- Suite measure: 31 of 62 the same (was 27): 27 of the 56 and 4 ooPaint. Records:
  tests/nativesuite-own-0.1-dev37.txt.

## 0.1-dev36: focus for buttons and lists, column titles

Not yet seen on a phone.

- Buttons, check and radio buttons, lists, combos, list-views and trees now report gaining
  and losing the focus when touched. Android does not move its own focus for a button, so
  the dialog keeps which control has it.
- A touch on a list-view's column title sends COLUMNCLICK.
- `tests/oodfocuscheck.rex` (6 checks) is new; `tools/oodchecks.rex` runs eleven checks.
- Suite measure unchanged at 27 of 62. t03 now gets its column; it still waits on a check
  box tap the runner does not take. Records: tests/nativesuite-own-0.1-dev36.txt, -oopaint-.

## 0.1-dev35: the painting tests run

No change to what the app does; the test stand-in and runner only.

- The runner turns the page's mouse steps into finger touches, picks a combo line, answers
  a message box with the button the test names, and matches the page's /patterns/.
- A slow test can be given longer (OODSUITE_SECONDS).
- Suite measure: 27 of 62 the same (was 23). Four of the six ooPaint tests now match; t43
  and t53 wait on key presses the runner does not take. The other 56: 23 same, 27 differ,
  4 hang, 2 have no expected output. Records: tests/nativesuite-own-0.1-dev35.txt and
  -oopaint-.

## 0.1-dev34: edit-box focus, a text's click

Not yet seen on a phone.

- An edit box now tells the program when it gains and loses the focus (GOTFOCUS and
  LOSTFOCUS by either way of connecting). Buttons, lists and trees do not yet.
- A static text with NOTIFY now sends the connected CLICK.
- Test stand-in and runner: focus moves; a tap into the Nth edit box; a default button on
  any open dialog; a button by its place. The runner copies a sample program's own folder.
- Suite measure: 23 of 62 the same (was 18). Without ooPaint: 23 same, 27 differ, 4 hang, 2 have no expected output;
  the 6 ooPaint tests now run and all hang, waiting on mouse steps the runner does not
  make into touches. Records: tests/nativesuite-own-0.1-dev34.txt and -oopaint-.
- Correction: the self-test reported as "25 passed, 2 failed" for dev31 to dev33 was run
  wrongly (ooRexx not on PATH). It is 27 passed, 0 failed.

## 0.1-dev33: list and tree pictures, the rebar, a deadlock

Not yet seen on a phone.

- List-view and tree-view rows show their pictures from the image lists (a list-view from
  the small list, a tree from the normal one, with the selected picture). State pictures
  are not drawn.
- Rebar: bands side by side along the top, a new row at BREAK or when a band does not fit,
  each with its words and the control it holds. No dragging, grippers or band pictures.
- A deadlock: drawing a tab control from another activity waited on a guarded attribute
  of its dialog. The dialog's font sizes are now read unguarded.
- `tests/oodrebarcheck.rex` (12 checks) is new; `tests/oodbmpcheck.rex` now has 12;
  `tools/oodchecks.rex` runs ten checks.
- Suite measure unchanged at 18 of 62 the same (31 different, 11 hung). The rebar and row
  picture gaps are no longer named. t11 still hangs: its closing step is a CSS selector
  the native step runner does not take. Record: tests/nativesuite-own-0.1-dev33.txt.

## 0.1-dev32: the month calendar, button pictures, tool bar pictures

Not yet seen on a phone.

- Month calendar (native renderer): shown as the chosen date; a touch opens Android's own
  date dialog. The program's get and set, range, today, first day of the week, months
  shown and view are answered from kept state; a day picked sends SELCHANGE, SELECT and
  RELEASED. Bold days (day states) are not shown. One day can be chosen.
- Bitmap buttons: the picture replaces the text; STRETCH fits it; the disabled picture
  shows while the button is disabled. Focused and selected pictures are not used.
- Tool bar: the buttons show their pictures from the NORMAL image list, with the mask
  colour made transparent. List-view and tree-view pictures are still not drawn.
- One bitmap pixel is one dp.
- `tests/oodcalcheck.rex` (12 checks) and `tests/oodbmpcheck.rex` (9 checks) are new;
  `tools/oodchecks.rex` runs nine checks.
- Suite measure unchanged at 18 of 62 the same (31 different, 11 hung). The month calendar
  and button picture gaps are no longer named. Record: tests/nativesuite-own-0.1-dev32.txt.

## 0.1-dev31: messages and operations that had no answer; the clipboard of an entry field

Not yet seen on a phone.

- Native renderer: messages of track bars, entry fields, lists, list-views, tree-views and
  date pickers that had no answer (values are kept and given back; Android's widgets show
  no tics, selection bars or pictures for them).
- Operations: list-view uid, uids, find, rect, icon; tree-view state and sorting children;
  list and combo selectText, item numbers, item at a point; a tab page's sizing note.
- Entry field: WM_CUT, WM_COPY and WM_PASTE work on the selection the PROGRAM set with
  EM_SETSEL. What a finger selected is Android's own menu's business. Clipboard set and
  empty answer 0, as on the page.
- A tool bar or status bar made with no rectangle no longer fails.
- Java: a raw key event now carries the space character (it was dropped).
- `tests/oodeditcheck.rex` (new): typed text reaches the program whole, trailing spaces
  included, and nothing else is written back into the field.
- `tools/oodchecks.rex` (new): runs the seven checks in one go.
- Suite measure: each test now runs in a fresh folder with the samples' bmp, res and rc
  folders beside it. **18 of 62 the same** (31 different, 11 hung, 2 without .expect). The
  62 are dev30's 56 plus 6 ooPaint tests, so the totals are not like for like; every test
  that was the same in dev30 is still the same. Record: tests/nativesuite-own-0.1-dev31.txt.
- Tom Dyer reported the phone's space bar dead across all of Android during testing. The
  app was searched for anything that could reach other apps' keyboards: nothing found. It
  holds the INTERNET permission only and has no keyboard or accessibility service. Cause
  not established.

Coding for this version: Claude (Fable 5.2), finished and published by Claude (Sonnet 5.6).

## 0.1-dev30: back on the controls: four more kinds, and a measure against the suite

Not yet seen on a phone. Tom Dyer, 31 Dec 2026: "Get back onto the ui elements."

**A measure first.** ooDialog/WASM's suite (its own 56 tests: a program, the steps a user
takes on a page, the lines the program must print) now runs against the native renderer
on the stand-in:
- `tests/oodsteps.rex` runs one test in native views and takes the steps that have a
  meaning without a page (wait for a text, touch the control that shows a text, the default
  button, fill a field, a menu entry, sleep). Steps that ask the page itself (expect, eval,
  mouse, press, type) are counted, not taken.
- `tools/oodnativesuite.rex` (ooRexx) runs the tests one after another, prints a line for
  each as it ends, sets the program's lines against the .expect file and names every gap
  the renderer reported.
- **First result: 12 of 56 the same** (33 different, 9 hung at 40 s, 1 without an .expect).
  The record: tests/nativesuite-own-0.1-dev30.txt and .log. Many of the 33 are different
  because a step was a key press or a mouse move on the page, not because of the renderer;
  the gap list is the firmer guide: messages of track bars, entry fields, list-views and
  tree-views, the month calendar, the rebar, bitmap buttons, image lists.
- `touchText` on a native control (for tests): the part that shows a text is touched by an
  event put into the queue, so the program's own thread delivers it.

**Four more control kinds** (before: "not made yet", shown as their name):
- **Frames and rectangles** (createBlackRect, createGrayFrame ...): drawn on a canvas that
  lets a touch through.
- **Static image** (createStaticImage): its picture drawn on its layer.
- **Status bar**: docked along the bottom, in parts; setParts, the parts' texts and tips,
  the simple mode, a part's rectangle, a touch as SBCLICK. Suite test t22: the same.
- **Tool bar**: docked along the top (or the bottom), text buttons, separators, check and
  check-group buttons, the states; insert, delete, get, by command, set text and state. A
  button with a picture only shows its picture's number. Suite test t23: the same.
- Tool tips answer as a tip that is never up (a finger does not hover); an entry field's
  line operations; small ones (isDropList, rowHeight, idealSize ...).

Tested on the stand-in: the suite measure above; OODGDICHECK 20, OODNATIVECHECK 14,
OODCHECK 6, ANDROIDCHECK 16, ANDROIDEXTRA 25, notNotes driven: all passed. audit_apk.rex:
259 checks, 0 failed. Pitfall lint: clean.
A test thread that called a control's handlers itself deadlocked (98.905): found with the
first suite test, and the reason touches are put into the queue.

## 0.1-dev29: .Intent: one class for intents both ways (intent.cls)

Not yet seen on a phone. Design by Tom Dyer, 31 Dec 2026: "create a singular intent object
as a requireable class. Have it register and use send(msg) to ooRexx from androidland."

- **`::requires "intent.cls"` gives the class `.Intent`.** It replaces what 0.1-dev28 put
  on `.Android` (`~intent`, `~intentForResult`, `~open`, `~share`, `~dial` are gone from
  there; one version old, used by nothing but its own sample).
- **Out.** An intent is made, filled and started: `.Intent~new(action, data, type)`, extras
  by key (`intent["TEXT"] = ...`), `~chooser`, `~package`; `~start` comes back at once,
  `~startForResult` waits and answers an intent (`~ok`, `~code`, `~data`, its extras).
  `.Intent~open(uri)`, `.Intent~share(text, subject, title)`, `.Intent~dial(number)`.
- **In.** An intent is also a pattern: `.Intent~new("SEND", , "text/*")~register(target,
  "onShared")`. When an intent that fits reaches the app, Android's side hands it over and
  the target is sent the message with the arrived intent (`target~send(message, intent)`).
  `~unregister` takes it back. The message is sent while the program takes events
  (`.Android~pump`, an ooDialog program's loop, or `.Intent~wait(seconds)`).
- An intent that arrives when no program has registered is kept (the last one only), named
  in the console, and handed to the first program that registers.
- A stream that comes with an intent (a shared file) is copied into the app's cache and
  named by `intent~file`: a Rexx program cannot read a `content:` URI.
- **The app's manifest**: SEND of text/plain is new, so "ooRexx" is in Android's share
  sheet for text. The activity is now `singleTask` (it was `singleTop`): an intent from
  another app must reach the one running app and its Rexx program, not start a second
  screen in the other app's task.
- Java: two operations (`device.intent`, `device.intents`) and the hand-over; it holds no
  rule about which intents a program may send or take.

Sample `intents.rex` uses `.Intent` and shows a text shared to ooRexx.

Tested on the stand-in: ANDROIDEXTRA 25 passed, 0 failed (ten on intents: the fields of
open, share, dial; an array, a typed extra, a package; a result; the error caught; an
intent that came early handed to the first registration; the fitting pattern only, and the
stream's copy named; a pattern taken back; no intent in the time). intents.rex worked by
events, with a shared text arriving. ANDROIDCHECK 16, OODGDICHECK 20, OODNATIVECHECK 14,
OODCHECK 6. audit_apk.rex: 259 checks, 0 failed. Pitfall lint: clean.
Not tested here: everything on Android's side of it (the share sheet, the hand-over, the
copy of a stream, `singleTask`): Java, compiled only.

Found on the way: a comment that holds `text/` and a star opens a nested comment in Rexx
(Error 6): the pattern is written another way in intent.cls's own comment.

## 0.1-dev28: intents: a Rexx program starts other apps

Not yet seen on a phone. Asked for by Rony Flatscher (31 Dec 2026: "do you plan on gluing
ooRexx to Android intents"); Tom Dyer's go-ahead the same morning. This is the first of two
steps: sending. Receiving (an intent that arrives handed to a Rexx program) is not made.

- `.Android~intent(action, data, type, extras, chooser, package)` starts another app's
  activity and comes back at once. `.Android~intentForResult(...)` waits until the other
  app is left and answers a directory: `ok`, `code`, `data` (a URI) and `extras`.
- An action is a short name (VIEW, SEND, DIAL, SENDTO, PICK ...) or a full one; so is an
  extra's key (TEXT, SUBJECT, EMAIL ...). An extra's value is a text, or an array of
  texts; a key that begins `int:`, `long:`, `double:`, `boolean:` or `uri:` gives another
  kind.
- Three made of it: `.Android~open(uri)`, `.Android~share(text, subject, title)`,
  `.Android~dial(number)`.
- An intent no app takes is SYNTAX 98.900, which a program can catch.
- One new operation in Java, `device.intent`, on the route everything else takes; Java
  builds the intent from the fields and holds no rule about which intents are allowed.
- It works from a console program too: no native view is needed.
- Not made: handing a file of this app to another app (Android wants a content provider
  for that); receiving; broadcasts; notifications; a service.

What the app's manifest already had: it answers VIEW for Rexx files ("open with").

New sample `intents.rex` (in Samples): five buttons, one for each of open, share, dial,
pick a contact (a result), and an intent nobody takes.

Tested on the stand-in: ANDROIDEXTRA 21 passed, 0 failed (six new: the fields of open,
share and dial, an array and a typed extra with a package, a result coming back, the error
caught); intents.rex worked by events; ANDROIDCHECK 16, OODGDICHECK 20, OODNATIVECHECK 14,
OODCHECK 6. audit_apk.rex: 258 checks, 0 failed. Pitfall lint: clean. The stand-in checks
the fields that cross; that Android starts the right app is to be seen on the phone.

Found on the way: a variable named `result` is dropped by Rexx after a message that
answers nothing (`result~code = ""` and the next line fails). The pitfall lint has no rule
for it yet.

## 0.1-dev27: what a finger and a phone do, for an application at a phone's size

Not yet seen on a phone. notNotes was worked further on the stand-in (a document opened
and changed, a reference field chosen, the same document changed on both nodes and the
conflict box): it needed nothing more. Three things a phone does and the renderer did not:
- **A touch of the row already chosen opens it.** A list-view sends its double click and
  ACTIVATE (notNotes: the document opens); a list box its LBN_DBLCLK. The first touch
  chooses, as before, so a program's own Open button still works on one touch. A list-view
  with check boxes keeps its second touch for the box.
- **Android's Back key closes the top dialog**, as its X does (IDCANCEL). A dialog that
  cannot be closed stays. New in `.Android`: the root's event "back", for a program that
  asks for it (`.Android~onRoot("back", target, message)`; operation `device.back`); until
  then, and for a program that does not ask, Back is Android's own.
- **The root's events were lost after the console's first line** (a fault, found here, not
  seen reported): `.Android~clear`, which the console calls after every line, forgets the
  root's handlers, and the renderer asked for them once only. A dialog started from a later
  line was then not laid out again on a turn. The renderer now asks whenever a dialog is
  made.

Tested on the stand-in: tests/notnotesdrive.rex now also touches a chosen row twice and
sends Back: "NOTNOTESDRIVE passed" and "NOTNOTESDRIVE passed: a second touch opened
Customer, Back closed it". OODGDICHECK 20, OODNATIVECHECK 14, OODCHECK 6, ANDROIDCHECK 16,
ANDROIDEXTRA 15, all 0 failed. audit_apk.rex: 257 checks, 0 failed. Pitfall lint: clean.
The Back key itself is Java, compiled only: the stand-in sends the event it would send.

## 0.1-dev26: 0.1-dev25 confirmed; notNotes, a test application made for a phone

No change to the renderer or the app in this version: evidence, a third test application
and a check of it.

On Tom Dyer's phone, 31 Dec 2026 05:27 to 05:37, 0.1-dev25, eleven screenshots (evidence/
studio25-*.jpg, notnotes-*.jpg).
- **The designer's studio fills the screen**, upright and turned, with Menu and X in its
  title; its property grid's text is the size of the text beside it; "Commen", "Question"
  are one line. A control was placed on the form, its code and flow chart shown, the
  with-docs tab, the menu, "The project's forms...", Find and replace, a component placed.
  All three fixes of 0.1-dev25 are confirmed.
- Tom Dyer: "Trying to fit a desktop sized app on a phone is a nightmare. notNotes
  however.." The studio is a desktop application: at 480 by 320 dialog units its panes are
  small on a phone whatever the renderer does. It stays a test of what the renderer covers,
  not of what is pleasant to use on a phone.
- **notNotes** (samples/notNotes.rxa, 0.1-dev1: documents, views and replication with an
  ooDialog front end; architecture Tom Dyer, front end coded by Claude (Fable 5.2), core by
  ChatGPT; not this lane's) is made for a phone: one dialog, 220 by 286 dialog units. In
  native views on the phone its views list customers and orders, a document was saved
  ("Saved PHONE/DOC/3 revision 1") and the list shows it.

New check `tests/notnotesdrive.rex`: notNotes worked by events on the stand-in: New, a text
in every field, Save, Replicate, Close. It prints "Saved PHONE/DOC/3 revision 1", "PHONE
<-> OFFICE: 4 created, 3 unchanged" and "NOTNOTESDRIVE passed"; nothing is "not made yet".
`tools/rxa.rex check samples/notNotes.rxa` is a package test.

Seen in the pictures and left as it is: notNotes gives its columns equal widths, so a long
name ends in an ellipsis ("Acme Engine..."): the program's choice. Turned, the studio's
"Apply" and "< Step" rows overlap: the program's own layout in a window that low.

## 0.1-dev25: 0.1-dev24 confirmed; the designer's studio in native views

On Tom Dyer's phone, 31 Dec 2026 05:15, 0.1-dev24, two screenshots (evidence/stage3c-*.jpg):
"Works now". ooPaint turned and then upright is laid out again at once, with Menu and X in
its title; the check box's text is one line and ends in an ellipsis. Stage 3, as far as it
was made, is seen working.

The same morning, 05:08, two screenshots of the ooDialog Designer's studio (OodStudio.rxa)
in native views, sent without words (evidence/studio-native-*.jpg). It runs: its palette,
its form with the grid, its property grid, its trees, its code editor's frame and scroll
bars, its splitter bars and its buttons are there, drawn by the program through the layer
of stage 3. Three faults, fixed here:
- **It did not fill the screen**: 480 by 320 dialog units, it stood wider than the screen
  upright (no Menu, no X in reach) and higher than it turned. The studio has a sizing
  border and follows its size itself (it asks for RESIZE; it has no sizing rules). Such a
  dialog now fills the screen from when it is shown, and is told its size, as a dialog with
  sizing rules already was. On the stand-in the studio then lays itself out in 400 by 464.
- **What it drew was too large**: the property grid's text stood at about twice the size
  of the text beside it. A drawing call's font was taken at its points' full size while the
  dialog's own font was at six tenths. A size in points now stands to the dialog's font as
  it does on a desktop.
- **A narrow button broke its word in two** ("Comme" over "nt"). A push button is one line,
  cut off where the button ends (`view~lines(1, "clip")`), with less padding; a button made
  MULTILINE keeps its lines.

Named as not made by the studio: a tree-view's pictures (`icons`, `tv.icon`).

Tested on the stand-in: OODGDICHECK 20, OODNATIVECHECK 14, OODCHECK 6, ANDROIDCHECK 16,
ANDROIDEXTRA 15, all 0 failed; the studio and ooPaint build and lay out; the web path,
oodcheck.rex, 1 passed. audit_apk.rex: 257 checks, 0 failed. Pitfall lint: clean.
Not tested here: anything done in the studio by hand (placing a control, the editors).

## 0.1-dev24: 0.1-dev23 seen on the phone; the layout after a turn, check boxes on one line

On Tom Dyer's phone, 31 Dec 2026 04:54 to 04:59, 0.1-dev23, four screenshots (evidence/
stage3b-*.jpg), sent without words: ooPaint in native views. Confirmed by them: closed
curves and rings are drawn as the finger went (the stroke fault of 0.1-dev22 is gone); the
modes are on the menu line (Console, Native, Halt, the menu); turned, ooPaint's rows no
longer overlap; the combo boxes are level with their labels; the check boxes are whole.
ooPaint's own figure: "repainted 2 commands, 1891 marks, in 0.91 s".

Two faults in the pictures:
- **Upright after a turn (04:59), the turned layout still stood**: the canvas ran off the
  right edge, the title had no Menu and no X, the lower half was empty. Read from the
  picture, not reproduced: the new places were queued and went to the screen only with the
  program's next drawing, and ooPaint answers a change of size by painting its whole
  picture again, which takes seconds. The places now go to the screen at once, before the
  program is told. If the picture was taken long after the turn, the cause is another and
  this is not the fix: to be seen.
- **A check box's text ran on into the row below** ("Tilt the canvas (watercolour runs)"
  over the label under it): the higher view of 0.1-dev23 gave it room for a second line. A
  check box or radio button now shows as many lines as its rectangle has rows (new
  operation `view.lines`, `view~lines(n)`); a longer text ends in an ellipsis.

Tested on the stand-in: OODGDICHECK 20, OODNATIVECHECK 14, OODCHECK 6, ANDROIDCHECK 16,
ANDROIDEXTRA 15, all 0 failed. audit_apk.rex: 257 checks, 0 failed. Pitfall lint: clean.
The stand-in's root never changes size, so the first fault cannot be checked here.

## 0.1-dev23: stage 3 seen on the phone; the stroke, the modes on the menu line, the shade

On Tom Dyer's phone, 31 Dec 2026 04:30 to 04:33, 0.1-dev22, three screenshots (evidence/
stage3-*.jpg): ooPaint from its .rxa in native views, upright and turned, with its demo
painted, its palette, both scroll bars, its controls laid out by its sizing rules, and its
menu. Drawing, pictures of marks, the layer over the button, the scroll bars and the sizing
rules work. Tom Dyer's report: "Painting isn't smooth. Can't draw a circle. Move the modes
to the menu line to give more space. Have wasm or native just as one option, selected based
on the selected mode. Plus console mode. Menu stays in play after selection of new."

- **The stroke: an arithmetic error of mine in 0.1-dev22.** The 30 ms limit on MOUSEMOVE
  took the difference of two times of 17 digits at Rexx's usual 9 digits: it was always 0.
  So after the first move every move was held as "the last one" and only that one went out,
  when the finger lifted: a stroke was a straight line from its start to its end. The
  stand-in's check sent one move, and passed. Fixed, and the way moves are sent is changed:
  every point Android gathered is taken, the moves already waiting are taken with it
  (`.Android~takeWaiting`), and the path is thinned to the points that give its shape (Ramer,
  Douglas and Peucker, 1 unit; 2 when more than 60 points wait). A program slow to answer a
  move gets fewer moves and still the shape the finger drew. The contract's limit of one
  move per 30 ms is not kept by this renderer; this takes its place.
- **The modes are on the menu line** (the app's own line, beside Halt): no line of tabs
  under it. There are two: **Console**, and one display, named **WASM** or **Native** by
  the mode. The mode is the menu entry "Mode: native views (off: WASM)". A program that
  makes native views itself (`.Android`) shows them in the display whatever the mode.
  The program's title is shown at the left of the line, cut short if it must be.
- **A modal dialog's shade takes the touch.** In 0.1-dev22 a touch beside a modal dialog
  went through to the dialog under it: ooPaint's menu could be opened over its New picture
  dialog. What lies under a modal dialog is now out of play.
- A combo box is as high as its shown line (it was 32 units at least, so at a small font it
  sat below its label and over the next row). A check box or radio button in a low row is
  made high enough for Android's box and centred on the row (its top and bottom were cut
  off: it looked like "( )").

Tested on the stand-in: OODGDICHECK 20 passed, 0 failed (two new: a straight run of 30
points is one move to its end, after a press; a circle of 72 waiting moves keeps its shape
in 16); OODNATIVECHECK 14, OODCHECK 6, ANDROIDCHECK 16, ANDROIDEXTRA 15. The web path:
oodcheck.rex, 1 passed. audit_apk.rex: 257 checks, 0 failed. Pitfall lint: clean.
Not tested here: the menu line (Java, compiled only), and how the stroke feels.

Still open from the pictures: turned, ooPaint's lowest rows overlap ("Sketch" with "Paint
the demo"): the screen is lower than the dialog at six tenths of its font. The line of tabs
gone gives about 40 units back; whether that is enough is to be seen.

## 0.1-dev22: stage 3 of the native ooDialog renderer: drawing, pictures, the mouse

Not yet seen on a phone. Made and checked on the stand-in only; what the stand-in cannot
show is listed at the end.

What ooDialog programs can now do in native views (`assets/rexx/oodnative.cls`):
- **Drawing (the contract's op `gdi`).** A drawing layer is a transparent canvas over a
  control, or behind the controls of a dialog. Verbs made: line, rect, fillRect, arc (Arc
  and Pie), angleArc, pixel, getPixel, clear, extent, text, flood, image, scroll, ownerDraw,
  size. Pens (colour, width, the five dash styles, the null pen), brushes (a hatched brush is
  filled plain), fonts (size, bold, italic, a fixed-pitch face), text alignment and
  background. `gdiBatch` and `gdiShow` are answered: a layer keeps its commands and sends
  them in one crossing, so a frame appears whole.
- **Units.** A program's pixels are density-independent units, as everywhere in this
  renderer. The canvas is told the density once (command `Z`) and scales every number, so
  Rexx does no arithmetic per call.
- **Pictures.** `image` takes a PNG, JPEG, GIF, BMP or WebP sent as a data URL and keeps it
  by name (`.Android~image`); `hasImage` answers. SVG pictures (the desktop icons ooDialog
  sends) are accepted and not drawn: Android shows its own icons.
- **The mouse (ops `mouseSub`, `mouse`).** The finger is the left button: down, move, up.
  At most one MOUSEMOVE goes out per 30 ms and the last is never dropped, as the contract
  says. A second press within 450 ms and 24 units is LBUTTONDBLCLK in Windows' order. **A
  long press is the right button** (pressed and let go), for a control or dialog that
  connected a right-button event; for such a host the left press is held back until the
  finger moves or lifts, so a long press paints nothing first. An event on a control's layer
  also goes to its dialog, if the dialog connected it. Made for a push button and a static
  (what programs draw on); the mouse on other controls is named as not made.
- **An owner-drawn button** shows no text of its own, and a touch that ends on it is still
  its click.
- **A scroll bar control (SCROLLBAR)**, drawn on a canvas in Rexx: a track and a thumb a
  finger can take, level or upright. It sends SB_THUMBTRACK while dragged, SB_THUMBPOSITION
  and SB_ENDSCROLL when let go; its position stays the program's (`sb.pos`), as the page's.
- **Sizing rules (ResizingAdmin: `ra.init`, `ra.limits`).** On a phone a dialog with sizing
  rules **fills the screen**, and is sized again when the screen turns or the keyboard
  comes; its controls follow by the program's rules (the page's raLayout, in Rexx), and the
  program gets RESIZE, SIZEMOVEENDED and its size-ended method. The program's minimum and
  maximum sizes are not kept: the screen is the size. A dialog made with a sizing border is
  fitted to the screen's height as well as its width (its font goes down to six tenths).

`.Android` and the app (the fixed primitives; Java holds no policy):
- The canvas has new commands: `Z` (scale), `N` and `M` (transparent: all, a part), `D`
  (dashes), `A` (an arc or pie of an oval), `B` (bold, italic, fixed pitch), `G` and `J`
  (where x and y are in a text), `K` (a text's background), `H` (a named picture's part),
  `V` (move a part, ScrollWindow), `Q` (flood fill). A text may have several lines.
- New operations: `image.put`, `image.has` (`.Android~image`, `~hasImage`); `view.order`
  (`view~toBack`, `~toFront`: front also lifts the view above a button's own height, or a
  button would be drawn, and touched, before it); `text.measure` takes a face and a size in
  dp (`.Android~measure(text, size, face, "dp")`).
- A view's `touch` event has a fourth kind, `hold x y`: the finger has rested where it came
  down for Android's long-press time.
- **A table moves sideways** under a level drag when its columns are wider than it is (the
  list-view's third column, out of sight in 0.1-dev21).

New sample `sketch.rex` (in Samples): a sketch pad in ooDialog with an owner-drawn pad, the
mouse, a scroll bar for the pen's width and sizing rules; its status line shows what a piece
of a stroke costs. New test `tests/oodgdicheck.rex`.

Tested, on the stand-in (bionic, ANDROIDFAKE=1):
- OODGDICHECK 18 passed, 0 failed (new): the canvas's commands for a line, a rectangle, a
  whole pie, an arc and a text; the dialog filling the root and its controls following; a
  stroke and a long press as mouse events with their coordinates; the scroll bar's events.
- OODNATIVECHECK 14, OODCHECK 6, ANDROIDCHECK 16, ANDROIDEXTRA 15: all passed, 0 failed.
- ooPaint.rxa's program with its demo, in native views: it builds with nothing "not made
  yet"; its canvas was sent 5,831 commands, its palette 114, and both scroll bars were drawn.
- The web path after the change (Chromium, native ooRexx behind the page): oodcheck.rex and
  oodhello.rex, 2 passed, 0 failed.
- audit_apk.rex: 257 checks, 0 failed. Pitfall lint: clean.
- The stand-in now refuses a canvas command the app does not have and a colour Android
  cannot read (it found ooPaint's `rgb(r,g,b)` colours, which Android would have refused).

What the stand-in cannot show, to be seen on the phone:
- every pixel: the stand-in keeps a canvas's commands, it does not paint them (arc angles,
  text placement, dashes, flood fill, scrolling and pictures are untested as pictures);
- the layer over a button taking the touch (it rests on the height given by `toFront`);
- the long press, the table's sideways drag, and the speed of a stroke in ooPaint;
- a real change of the screen's size (the stand-in's root is always 800 by 1000).

Not made: bitmap buttons (`bitmap`, `bitmapPos`), backdrops, stretched pictures, hatched
brushes as hatching, the mouse wheel (there is none; two fingers are not read), MOUSEHOVER
and MOUSELEAVE, the cursor's shape, the mouse on controls other than a button or a static,
custom draw of list-views and tree-views, dropped files, a sizing border without sizing rules
(such a dialog keeps its size).

## 0.1-dev21: the five fixes seen on the phone; a font kept through a rotation

On Tom Dyer's phone, 31 Dec 2026 03:28 to 03:31, 0.1-dev20, four screenshots (evidence/
stage2b-*.jpg): controls.rex upright and turned (the dialog centred and whole in both, the
shade over all of the screen), views.rex with a row chosen and its box turned. All five
fixes of 0.1-dev20 are confirmed: the rotation; the columns ("Mike Cowlishaw", "Created
Rexx" in full); the tree's rows, one line each, indented; the plus beside the minus, inside
the edit's rectangle, and the edit showing 4 after it; no dialog left from a program before.

Two things the same pictures show:
- After the turn "Styled text" had lost its own font (bold, larger): the new layout gave
  every control the dialog's font again. A font set with pointFont is now kept and given
  back at each layout. Fixed here.
- The list-view's third column ("Since") is out of sight: its columns are 300 wide in a
  list 213 wide, and the table does not scroll sideways as Windows' list-view does. Not
  fixed here; it needs a table that scrolls across (Java), listed for stage 3.

Tested: OODNATIVECHECK 14, OODCHECK 6 on the stand-in; audit 256 checks, 0 failed.

## 0.1-dev20: stage 2 seen on the phone; five faults it showed

On Tom Dyer's phone, 31 Dec 2026 03:12 to 03:16, 0.1-dev19, seven screenshots (evidence/
stage2-*.jpg) of views.rex, controls.rex and menu.rex in native views: "Various tests.
Doesn't resize on rotate". What worked: the tab's three buttons and the tab chosen; the
list-view's rows, a row chosen with "Selected: Mark Miesfeld (ooDialog)" written by the
program, and its box turned by a second touch ([x]); the tree's nodes; the Menu button
opening File and View; the slider; the date button, in the phone's order (14/11/2026), a
date picked with Android's picker (12/11/2026); the static text in its own font and colours.

What was wrong, each mine, each fixed here:
1. No resize on rotation. A dialog and its shade were placed once, for the screen as it was;
   after a turn the dialog sat half off the screen and the shade covered a corner. Now the
   renderer takes the Native tab's resize event (a rotation, the keyboard) and every dialog
   is fitted again (its font, its units, its place) and every control laid out again from
   its dialog units (OodNativeDialog~fit and ~layout, OodNativeControl~layout).
2. Pixels. The renderer told ooDialog's layer sizes in the screen's own pixels, so a
   program's pixel values (a column 110 wide) came out a third of the size meant: the
   list-view's columns read "Na...", "Creat...". Every length is now in density-independent
   units (dp), which stand to a dialog unit as a desktop's pixels do.
3. Rows. A list's rows had Android's own size and padding, so the tree's lines were large
   and broke in two. Lists, combos and tables take the dialog's font, one line a row
   (.Android's view~itemFont; Java: SizedRows).
4. The up-down's plus lay under the track bar: the two buttons were put after a buddy too
   narrow to give them room. They are now always inside the buddy's own rectangle, each a
   third of its width, between 22 and 32 dp.
5. Leftovers. A dialog halted (it had gone off the screen) stayed under the next programs'
   dialogs. The console now clears up after every line it runs: the renderer forgets its
   dialogs and .Android~clear takes the views (console.rex consoleClear; android.cls and
   js.cls name themselves in .local for it).

### Tested for 0.1-dev20

- Stand-in, OOD_RENDERER=native: OODNATIVECHECK 14 passed, 0 failed, now with a resize event
  in the middle (every dialog fitted and laid out again, then the menu still works);
  OODCHECK 6; controls.rex, views.rex, menu.rex, oodhello.rex build with nothing missing;
  console.rex running oodcheck.rex and then asked for the top dialog answers 0 (cleared).
- ANDROIDCHECK 16, ANDROIDEXTRA 15. audit_apk.rex: 256 checks, 0 failed. Lint clean.
- Not run: these five fixes on a phone. A rotation and the sizes are the phone's to show.

## 0.1-dev19: ooDialog's native renderer, stage 2

On Tom Dyer's phone, 31 Dec 2026 02:54 to 02:57, 0.1-dev18 (evidence/
oodhello-native-on-phone-20261231.jpg and oodhello-webview-on-phone-20261231.jpg): oodhello.rex
in native views and in the web view, the same dialog in the same places. "Looks right to me",
"Worked fine", and the rule for this renderer: "On mobile it's mobile." It keeps Android's
look and ways; it does not imitate Windows. Stage 1 is accepted. "Continue."

Stage 2, in assets/rexx/oodnative.cls (no Java policy; one new .Android primitive, pickDate):
- Menu bar: one "Menu" button in the dialog's title that opens the menus one inside the
  other (Android's popup menu); a choice is the command, as on the page. popupMenu the same.
- Tab: a strip of buttons; the two notices SELCHANGING and SELCHANGE; TCM_ messages.
- List-view (report): Android's table (.Android's kind table); columns, rows, cells,
  selection with its notices (CHANGING, SEL, FOC, CLICK), check boxes (a second touch of the
  chosen row turns its box), next, state, the extended styles kept.
- Tree-view: a list with indentation; handles, insert first, last, sorted or after an item,
  relations (child, parent, next, previous), special items, expand, select, with the notices.
- Track bar: Android's slider; TBM_ range and position; TRACK notices.
- Up-down: a minus and a plus beside the buddy, which gives up the room (two arrows 13 dp
  high are not for a finger); range, position, wrap, the buddy's number, DELTAPOS.
- Date and time picker: a button that shows the date in the device's order and opens
  Android's date picker; DATETIMECHANGE. The time part is kept, not edited.
- pointFont; a control whose content changes much (list-view, tree-view, tab) is filled
  again once before the next wait, not once a row.
- .Android~inject(view, event, extra): an event as if the view had sent it, delivered on the
  pump's thread; for tests and for scripts that work a program's screen.

### Tested for 0.1-dev19

- Stand-in, OOD_RENDERER=native: tests/oodnativecheck.rex, a dialog of the stage 2 controls
  made through ooDialog and worked by injected events: OODNATIVECHECK 14 passed, 0 failed
  (ranges, positions, the buddy, cells, counts; then plus, a picked date, a row touched and
  touched again, a tab, a tree node, the menu: every event at its method, in order).
  oodcheck.rex 6 of 6 still. controls.rex, views.rex and menu.rex build with nothing named
  as missing.
- ANDROIDCHECK 16, ANDROIDEXTRA 15. audit_apk.rex: 256 checks, 0 failed. Lint clean.
- Not run: stage 2 on a phone. Not there: a list-view's column click (the table's title row
  takes no touch yet), icon views, in-place editing, the time of a date picker, tool bars,
  status bars, re-bars, month calendar, scroll bars, owner-draw and all drawing (stage 3).

## 0.1-dev18: ooDialog's native renderer, stage 1

On Tom Dyer's phone, 31 Dec 2026 02:40, 0.1-dev17: "Focus fix worked. Scroll worked. Native
app worked all features." So 0.1-dev15's focus fix, dev17's list drag, and the third slice
(tabs, tree, table, program menu, popup menu) are run on the phone.

Plan agreed ("Continue", 02:37): ooDialog's renderer made of native views, in ooRexx on
.Android, in four stages; this is the first.

- assets/rexx/oodnative.cls: OodNativeRenderer answers the renderer's messages of ooDialog's
  layer (oodWeb.cls, unchanged; the contract is the Qt6 lane's RENDERER_CONTRACT.md):
  setHandler, typeof, screen, measure, create, addControl, show, destroy, sub, msg, op,
  msgBox, topDialog, clipboard. Dialog units are computed from the font as Windows does,
  with Android's own text measure; a dialog wider than the screen gets a smaller font
  (down to six tenths) rather than be cut. Controls: static text, push button, check box,
  radio button (groups kept in Rexx), group box (four thin panels and a label), edit and
  multi-line edit, list box, combo box, progress bar. The message box is Android's own.
- State is kept in Rexx (texts, checks, selections, items) and kept current by the views'
  events, so a program's getText or getCheck costs no crossing.
- What is not made yet answers as nothing and is named once on the console
  ("[ooDialog native renderer: not made yet: ...]"), so a program runs and the gap is seen.
- js.cls chooses the renderer from the environment (OOD_RENDERER=native); the app's menu
  entry "Dialogs in native views (trial)" sets it and starts the console again. The web
  view stays the default.
- .Android gained view~gravity and view~compact (a view in a small rectangle).

### Tested for 0.1-dev18

- Stand-in, OOD_RENDERER=native: oodcheck.rex OODCHECK 6 passed, 0 failed (a dialog made,
  an edit set and read, a static written and read, a button handler, the dialog measured,
  OK) at the first run; oodhello.rex builds and waits with nothing named as missing.
- The same way, what stage 2 must make, as the renderer names it: controls.rex needs
  UPDOWN, TRACKBAR, DATETIMEPICKER and pointFont; views.rex needs TAB, LISTVIEW, TREEVIEW;
  menu.rex needs menu bars.
- With the web view (the default) nothing changed: ANDROIDCHECK 16, ANDROIDEXTRA 15.
- audit_apk.rex: 256 checks, 0 failed. Pitfall lint: clean.
- Not run: any of it on a phone. The layout (sizes in dialog units on a real screen) is
  what the stand-in cannot show.

## 0.1-dev16 and dev17: .Android third slice: table, menus, tabs and a tree; a list inside a scroll

Tom Dyer, 31 Dec 2026 02:20: "Continue" (the proposal: menus, tabs, tree and table views,
then ooDialog's native renderer).

- Java (NativeViews): kind "table" (a list whose rows are cells in columns, the titles as
  its first row; view.columns, view.rows, select); view.popup (a menu at a view; the
  answer is the root's event "popup"); device.menu (the program's own entries first in the
  app's three-dots menu; a choice is the root's event "menu"; they go with ~clear).
- Rexx only, no Java ("Java holds no policy"): .AndroidTabs (a strip of buttons and a panel
  each) and .AndroidTree (on a list: nodes open and close, .AndroidTreeNode with text,
  children, level, data). They are tested whole on the stand-in.
- android.cls: view~columns, view~rows=, .Android~menu, .Android~popupMenu (waits, keeps
  other events back as the message box does).
- samples/nativeapp.rex: tabs with a tree, a table with a row menu, an about page, and a
  program menu.
- 0.1-dev17, from the phone at 02:22 (0.1-dev15, nativekit.rex): "When the keyboard is up
  you can't scroll to Rasen falcon on list. When it is hidden you can". With the keyboard
  up the outer scroll view has something to scroll and takes every drag; the list inside
  never gets one. A drag that starts on a list, a table or a memo is now its own. (A
  program that asks for the touch events of such a view replaces this; none does.)

### Tested for 0.1-dev17

- Stand-in: ANDROIDEXTRA 15 passed, 0 failed (was 6: table, popup, tabs, tree added);
  ANDROIDCHECK 16 passed, 0 failed; nativeapp.rex builds its screen and waits.
- audit_apk.rex: 255 checks, 0 failed (tests/audit-0.1-dev17.txt). Pitfall lint: clean.
- Not run: the Java of this slice (table, popup, program menu, the list's own drag).
- Not known: whether 0.1-dev15 cured the native edit ("1 letter per go"); no report yet.

## 0.1-dev15: console output no longer takes the focus

On Tom Dyer's phone, 31 Dec 2026 02:02 to 02:08, 0.1-dev14:
- The picker with a file chosen: picked "/data/user/0/com.rasenfalcon.oorexx/cache/picked/
  call_handling.csv", and the file read by the program. .Android~pickFile is proven both
  ways (chosen, and backed out of).
- "Edit control doesn't work. Takes 1 letter per go" in nativekit.rex; nativehello.rex's
  edit "types normally". His diagnosis: "Maybe it's doing a say on change and that's pulling
  it." It was. The console scrolled to its end after every output with
  ScrollView.fullScroll(FOCUS_DOWN), which also moves the focus into the console, even while
  the console's tab is not shown. nativekit says a line at each change of its edit, so each
  letter took the focus from the edit. The console's 0.1-dev13 lines "edit said n / nn / n"
  show the same struggle; I read that recording as typing that worked, and it was not.
  The fault is as old as the console (0.1-dev1) and touches any program that says while a
  native view or a dialog has the keyboard. Now: scrollTo the end, the focus untouched.
- My two suspects (the light theme, nativekit's following of the keyboard) were both wrong.
Compiled; the phone is the test.

## 0.1-dev14: the whole kit seen working on the phone; three things it showed

Two screen recordings from Tom Dyer's phone, 31 Dec 2026 01:50 to 01:53 (frames of them:
evidence/recording-oopaint-webview-20261231.jpg, evidence/recording-nativekit-20261231.jpg).

nativekit.rex on the Native tab, every part worked by hand: the edit typed into ("edit said
tta"), the memo with several lines, check and radio, the combo's list opened and "two"
taken ("combo said 2"), list rows chosen ("list said 4", "list said 5"), the slider moved
to 69 with the progress bar following, the canvas drawn, the message box with three buttons
("box answered 3"), the File button (picked "", nothing chosen), Close. So the Java of the
0.1-dev11 slice is now run, not only compiled: views, canvas, events, dialog, picker call.

ooPaint.rxa on the Dialogs tab (the web view) in the other recording: New picture, the save
question, strokes in red and blue, the page magnified with two fingers (0.1-dev10's pinch
works). The strokes are made of long straight pieces: few points reach the program. That
is the web view's lag, on film, beside nativepaint.rex's smooth line ten minutes before.

What the recordings showed wrong, fixed here:
- "combo said 1" as nativekit started. A combo has no selection before its first layout
  (-1) and takes the first item then; NativeViews knew -1 and reported the change. It now
  adopts that first selection silently.
- The native views' text was dim grey on the app's dark ground. They are now made in a
  light theme on a light ground, as a dialog is; .Android~rootColor still changes it.
- nativekit.rex did not follow the keyboard: its scroll kept the full height and the lower
  half sat under the keys. It now takes the Native tab's resize event.
Seen and not changed: with "Keep keyboard on Dialogs" on and no keyboard up, the Dialogs
page has only the keyboard-up height, so about two fifths of the screen is empty under
ooPaint. That is 0.1-dev9 doing what was asked; whether it stays is Tom Dyer's call.
Compiled; stand-in checks as before.

## 0.1-dev13: native paint measured on the phone; a combo's false event; leftovers cleared

On Tom Dyer's phone, 31 Dec 2026 01:43 to 01:45, 0.1-dev12 (evidence/
nativepaint-on-phone-20261231.jpg): nativepaint.rex. "ooRexx" written by finger in three
colours; his words: "Silky smooth". The line: "TIMING 869 stroke pieces, 2265 points: 7.64 ms
a piece in Rexx and across". So a touch event handled in Rexx, with its drawing sent across
and awaited, costs 7.6 ms, under one screen frame (16.7 ms); when Rexx is busy Android
gathers the points (2.6 a piece here) and none is lost. This is the measure wanted against
ooPaint through the web view, which works and is not responsive enough. dev12's root.size
fix is confirmed by the same run (the canvas and buttons were laid out before the tab was
ever shown).

The same console showed "combo said 1" during nativepaint: an event of nativekit.rex's combo,
delivered to nativekit's handler. Two faults of mine:
- A combo's false event. Android tells of a combo's selection at each layout; NativeViews
  suppressed only the first telling. It now keeps the position the program knows and
  reports only a change from it.
- Leftovers. A program run from the console that is halted, or stops on an error, leaves
  its views, their handlers and their waiting events to the next program in that console.
  .Android~clear now also throws away the events that wait, and the samples call it when
  they start as well as when they end.
Compiled; the stand-in's checks pass as before (16 of 16, 6 of 6).

## 0.1-dev12: the Native tab's size before it is shown

On Tom Dyer's phone, 31 Dec 2026 01:41, 0.1-dev11: nativekit.rex stopped with "Error 98.900:
Android: canvas.draw: the canvas has no size yet: place it first". Cause: root.size answered
0 0, because the Native tab has no size until it has been shown once, and the sample laid
every view out from that size (a width of minus 32 dp). nativepaint.rex had the same fault.
The stand-in answers a fixed 800 x 1000 and so could not show it: layout is the part of
Android the stand-in does not model. Fix: before the tab has a size, root.size answers with
the size of the frame it will fill. Compiled; the phone is the test.

## 0.1-dev11: .Android second slice: the common views, a canvas, touch, keys, box, file picker

Direction (Tom Dyer, 31 Dec 2026): get .Android working properly next; an own keyboard with
arrows or a mouse mode may be needed for ooDialog programs, after that. His report on dev9
and dev10: the keyboard on the Dialogs tab "pops up and disappears occasionally"; the
studio's file dialog opens but cannot be worked, "double click not registering".

- Kinds of view now: label, button, edit, memo, check, radio, list, combo, progress, slider,
  image, panel, scroll, canvas (java/.../NativeViews.java, CanvasView.java).
- A canvas keeps its picture; a program sends only what is new (commands C W S X L P R F O E
  T, see android.cls). savePicture writes a PNG; pixel reads one back.
- Events: click, change, select, touch (down, move with every point Android gathered, up),
  key. The Native tab's own: resize, after a rotation or the keyboard.
- .Android~messageBox (one to three buttons, waits for the answer), .Android~pickFile
  (Android's picker; the file is copied to the cache and its path is the answer),
  showKeyboard, hideKeyboard, rootSize, rootColor, onRoot. Events of views that arrive
  while a box or the picker waits are kept and delivered afterwards.
- A selection or a check the program makes itself is not an event (no echo to chase).
- samples: nativekit.rex (every kind, the box, the picker), nativepaint.rex (finger paint;
  prints what a stroke piece cost), androidcheck.rex now 16 checks and a stroke timing.
- The page bridge (assets/web/oodbridge.js, this lane's file): two taps on one spot within
  450 ms make a dblclick when the web view sent none. ooDialog's page is not touched.

### Tested for 0.1-dev11

- On the stand-in (bionic, ANDROIDFAKE=1): ANDROIDCHECK 16 passed, 0 failed; ANDROIDEXTRA
  (tests/androidextra.rex: box, picker, kept events, a refused operation) 6 passed, 0 failed;
  nativekit.rex and nativepaint.rex build their screens and wait. The stand-in knows every
  new operation by the same name.
- audit_apk.rex: 254 checks, 0 failed (tests/audit-0.1-dev11.txt). Pitfall lint: clean.
- Not run: all Java of this slice (about 450 lines: views, canvas, touch, dialog, picker)
  and the dblclick shim. Compiled, in the APK; the phone is the test.
- Not done: the keyboard that pops up and goes on the Dialogs tab (dev9's asking-back is
  the likely cause of the popping; left as it is until the own keyboard is decided);
  menus, tabs, tree and table views, images on buttons, fonts by name, drag and drop.

## 0.1-dev10: two fingers magnify the Dialogs page

On Tom Dyer's phone, 31 Dec 2026 01:21, 0.1-dev9 (evidence/studio-on-phone-20261231.jpg):
OodStudio.rxa installed and ran. The ooDialog Designer's studio came up complete in portrait;
a text and a push button were put on the form, one line of code was typed for the button's
click, the flow chart of it was drawn, and the program was run ("MyDialog.rex ended (2)").
His words: "It works ... I have been able to (with very precise movements) use a tiny screen
to write a tiny bit of code". The page kept its keyboard-up height with the keyboard away,
as dev9 intends. The studio's 962-unit window is drawn 411 wide, under half size: usable
only with great care.

- The Dialogs page takes the pinch: two fingers magnify and move it (the web view's own
  zoom, no buttons shown). Compiled only; whether the page's own touch handling lets the
  pinch through is for the phone to say.

## 0.1-dev9: the keyboard stays on the Dialogs tab, and the page does not jump

Requirement (Tom Dyer, 31 Dec 2026): on the Dialogs tab keep the keyboard on screen if
possible, to stop things jumping. Cause of the jumping: a web view gives the keyboard a
connection only while a text field of the page has the focus, so the keyboard went and came
as the focus moved between a field and a button, and the window was resized each time.

- java/.../OodWebView.java: with the setting on, the view is always something to type into
  (keys arrive as key events when no field has the focus), and the keyboard is told not to
  take the whole screen in landscape.
- MainActivity: the keyboard is asked for when the Dialogs tab comes forward, and asked back
  (once, not in a loop) when the page sends it away. The keyboard's height is learnt the
  first time it shows, for portrait and for landscape, and kept; from then on the page has
  the height the screen has with the keyboard up, whether the keyboard is up or not.
- Menu: "Keep keyboard on Dialogs" (on at first, remembered) turns both off, for a big
  dialog that wants the whole screen.
- Limits: the first showing of the keyboard after installation still moves the page once
  (its height is not known before); the Back key hides the keyboard until the page is
  touched or the tab is shown again, and the page keeps its size meanwhile.
- Tested: compiled, in the APK (audit 252 checks, 0 failed). Not run: Android's keyboard
  cannot be run here; the phone is the test.

## 0.1-dev8: .Android measured on a phone; the Rexx Parser; the designer as a test app

On Tom Dyer's phone (Samsung SM-G715FN, Android 13, SDK 33), 31 Dec 2026, 0.1-dev7:
nativehello.rex showed its views on the Native tab and counted 7 presses; SELFTEST 29 of 29,
OODCHECK 6 of 6. androidcheck.rex twice: 9 of 10, then 10 of 10. The check that failed was
wrong, not the app (see below). The timings:

| | run 1 | run 2 |
|---|---|---|
| 1000 view operations in one crossing, queueing included | 130.5 ms (0.13 ms each) | 129.5 ms |
| 200 crossings of one operation (.Android) | 0.60 ms each | 0.88 ms each |
| 200 crossings to the web view (ooDialog's path today) | 3.63 ms each | 3.63 ms each |

A crossing to native code costs a quarter to a sixth of a crossing to the web view, and an
operation in a batch about a 28th. NativeViews.java is now run, not only compiled: device
info, clipboard, text measure, label, button, edit, click and change events, the tab.

- Fault in dev7's check, mine: it compared the time of 1000 batched operations with the time
  of 200 single ones, two totals of different counts, so it passed or failed with the phone's
  mood. It now compares the cost of one operation each way, and times the queueing in Rexx
  apart from the crossing.
- Fault since dev1: the app unpacked assets/rexx flat, so parser.cls was there without its
  parser/ folder and could not load (Error 43.901). Found by running the ooDialog Designer.
  Assets.java now unpacks folders; the APK carries parser/ (66 files).
- samples/OodStudio.rxa: the ooDialog Designer's studio (oorexx_oodialog_designer v0.92:
  src, layouts, data, examples, plugins, unchanged; 177 files, 0.9 MB) as a second, heavier
  test application (Tom Dyer, 31 Dec 2026). Run here by native ooRexx on bionic behind the
  page in Chromium: the studio's window came up complete, at 1000x700 and at the phone's
  411x800 (scaled to the width). Not yet run on a phone.

## 0.1-dev7: the .Android class and native views

Decision (Tom Dyer, 31 Dec 2026): the .Android class first, then ooDialog's native renderer on
it; fixed view primitives, not a reflective bridge to Java.

- assets/rexx/android.cls: `.Android`. The device (info, locale, density, screen, toast,
  title, clipboard, text measurement) and native views (label, button, edit, check, panel;
  place, text, font, colour, enable, show, events as messages, pump and stop).
- Batching is the design: an operation that needs no answer waits in a list, and the list
  crosses to Android's main thread in one call, when an answer is needed, when events are
  waited for, or on flush. Android allows view work only on that thread.
- java/.../NativeViews.java does the operations by name on the main thread, one answer each;
  a third tab, Native, holds the views and comes forward when a program makes its first one.
  A program's views go when it ends.
- native: routines AndroidBatch and AndroidEvent in the in-process package orxhost.
- samples: nativehello.rex (a label, a field, two buttons) and androidcheck.rex (10 checks
  without a finger, and TIMING lines: 1000 operations in one crossing, 200 crossings of one
  operation, 200 crossings to the web view).

### Tested for 0.1-dev7

- androidcheck.rex against the stand-in in tests/hosttest (ANDROIDFAKE=1: the same operations
  by name, kept in a table): ANDROIDCHECK 10 passed, 0 failed. This tests android.cls, the
  wire and the routines. It does not test NativeViews.java, which has only been compiled:
  Android's view classes cannot run here.
- audit_apk.rex: 251 checks, 0 failed (tests/audit-0.1-dev7.txt). Pitfall lint: clean.
- Not rerun for dev7: the ooDialog suite (js.cls and the bridge are unchanged from dev6).

On Tom Dyer's phone, 31 Dec 2026, 0.1-dev6: ooPaint.rxa opened, installed and ran; "it works",
and it is not responsive enough for painting.

## 0.1-dev6: applications in one file (.rxa), and the suite at 115 of 117

- **.rxa**: a Rexx application in one file, as a .jar is a Java one: a ZIP with
  RXA-INF/MANIFEST (Name, Main, Arguments, Needs, Windows-Names). RXA.md is the format.
  The app opens one ("Open script or app"), checks it, unpacks it into its own storage
  (files/rexx/apps/NAME), and runs its Main as the main program with the application's
  folder current. "Apps" lists the installed ones. tools/rxa.rex packs, lists, checks and
  unpacks on a PC. samples/ooPaint.rxa is ooPaint 0.9.0 (animatedads/oorexx d824c8a6,
  oodialog-wasm/demos/oopaint, its two files unchanged) packed with it.
- Programs run in turn: an application is the main program, so the console ends, the
  application runs, and the console comes back when it has ended.
- winnames.cls: Windows file names on a POSIX file system (rc\calc.rc, any case), the rule
  of ooDialog/WASM's site/oodfiles.js in ooRexx. An .rxa asks for it with Windows-Names: yes.
- Host: a program that points .output, .error, .traceOutput or .input somewhere else now
  keeps its lines (the host's exit took them; ooRexxTry collects its SAY lines that way).
- Bridge: a page function added after the first call is found (the name list was kept).

### Tested for 0.1-dev6

- ooDialog/WASM's suite, native ooRexx behind headless Chromium 159: 115 passed, 2 failed,
  of 117 (tests/oodsuite-native-0.1-dev6.txt). 0.1-dev5 had 110. The five gained:
  t16_winnames and treeViewCustomDraw (winnames.cls), t45_dropfiles (the bridge fault),
  ooRexxTry_run and fc08_watch (the redirection fault). The two left, t54_oopaint_sketch and
  t55_oopaint_drop, wait for a status line that says "JavaScript kernels"; why the native
  run does not show it is not confirmed.
- ooPaint.rxa: packed, checked and unpacked with tools/rxa.rex; run as an application by
  tests/hosttest (--dir, --arg demo) against the page: its window came up and the demo
  picture was painted. A manifest with a bad Name and a Main outside the archive is refused.
- audit_apk.rex: 247 checks, 0 failed (tests/audit-0.1-dev6.txt). Pitfall lint: clean.
- Not tested: the Java side of .rxa (the ZIP reader, the Apps list, programs in turn) has
  only been compiled; ooPaint on a phone; an .rxa with Windows-Names on a phone.
- On the phone, dropped files cannot work yet: oodWeb.cls writes them to /drop, which an
  Android app cannot make.

On Tom Dyer's phone, 31 Dec 2026, 0.1-dev5: the Console and Dialogs tabs are independent;
the console shows while a dialog is open on the other tab.

## 0.1-dev5: ooDialog in the app

- ooDialog runs in the app. The dialogs are drawn by ooDialog/WASM's own page runtime
  (oodialog-web.js, carried inside its oodWeb.cls) in an Android WebView; the program and
  ooDialog's classes run in the native interpreter. Nothing of ooDialog/WASM is changed:
  oodialog/ holds its six files as they came (v0.43.2, animatedads/oorexx d824c8a6).
- assets/rexx/js.cls supplies the four things oodWeb.cls uses of js.cls, as the Qt6
  renderer's js.cls does, and forwards every renderer call to the page by name, so a call a
  later oodWeb.cls adds needs nothing new here. assets/web/oodbridge.js is the page side.
- native: three routines in an in-process package "orxhost" (AndroidWebEval, AndroidWebNext,
  AndroidJsString), registered with the interpreter, so nothing is loaded by name.
- Screen: tabs. Design rule (Tom Dyer, 30 Dec 2026): the console is always there; each
  display is a tab beside it and none takes the screen from it. Tabs now: Console, Dialogs.
- Menu: "ooDialog samples" (oodhello, controls, views, menu, oodcheck); Self-test also runs
  oodcheck.rex, an ooDialog check that needs no finger.
- 0.1-dev4 was the same without tabs (the page took the whole screen); it was not submitted.

### Tested for 0.1-dev5

With the Android x86_64 build on Android 9's C library, tests/hosttest as the app's host and
headless Chromium 159 standing in for the WebView (tests/webbridge.py):

- ooDialog/WASM's own suite, its tests, steps and expected output unchanged
  (tests/run-oodsuite.sh, the groups of its tools/oodsuite.sh, printing left out):
  110 passed, 7 failed, of 117.
- The 7: t16_winnames (Windows file names: the page-side helper that adds them to the WASM
  file system has no native counterpart yet); t45_dropfiles (dropPath and the other drop
  calls are for the renderer to supply; not written); t54_oopaint_sketch, t55_oopaint_drop,
  fc08_watch, treeViewCustomDraw, ooRexxTry_run: not investigated.
- samples/oodhello.rex with its steps, samples/oodcheck.rex: pass.
- audit_apk.rex: 244 checks, 0 failed (tests/audit-0.1-dev5.txt). Pitfall lint: clean.

On Tom Dyer's phone, 30 Dec 2026:

- 0.1-dev2: Open script ran hello.rex; prompts, font and the toast (ADDRESS ANDROID) worked;
  Self-test: SELFTEST 29 passed, 0 failed.
- 0.1-dev4: oodhello.rex and controls.rex showed their dialogs and their events came back;
  oodcheck.rex: OODCHECK 6 passed, 0 failed.
- Seen there: the date picker shows the US short date. The format is fixed in the page
  runtime (SHORT: M/d/yyyy); raised with lane oodialog_wasm.

Not tested: the tabs of 0.1-dev5 on a phone; views.rex and menu.rex on a phone; the WebView
with a dialog larger than the screen; the soft keyboard over a dialog.

## 0.1-dev3

One correction to 0.1-dev2: selftest.rex failed on its second run on Linux, because Linux
keeps a named semaphore after its last close and the test asked to create it again. It now
opens and resets a name left behind. Android was not affected. 0.1-dev2 was submitted with
that fault because the submit command did not stop when the test before it failed; the
dev3 submit script stops on the first failure.

## New in 0.1-dev2

- Open a Rexx script: the menu's "Open script" picks a file anywhere on the phone, copies it
  into the app (files/rexx/scripts) and has the console call it. "Scripts" lists the ones
  already opened. A file manager's "open with" works for .rex files where the file manager
  gives the name.
- ADDRESS ANDROID: a command environment that reaches the app. Commands so far: toast TEXT,
  title TEXT. An unknown command raises FAILURE. The reply text is in ANDROID.REPLY.
- The console tells the app when the next line is its own prompt. A line the console takes
  is echoed with ">", a line a program's PULL takes with "?", and the input hint changes.
- Halt stops the running instruction or script and the console goes on. At the console's
  prompt it says there is nothing to halt.
- RESULT is kept from one console line to the next.
- The output font is taken from Android's own monospace font files, because a phone's
  font setting can replace Typeface.MONOSPACE.
- Self-test in the menu: selftest.rex, 29 checks on the device, a pass count at the end.

## What is here

- `oorexx-android.patch`: 8 files changed against ooRexx trunk (GitHub mirror 934f38cb0864, 5.4.0).
  - CMake: on Android the API server (queues, registrations, macrospace) is linked into
    librexxapi and used in-process, with the loopback connection the WebAssembly build
    already has. An app cannot start the rxapi daemon.
  - CMake: the ncurses extension is skipped when curses is not found.
  - SysRexxUtil: named semaphores kept in a table of the process (Android's C library has none).
  - SysSemaphore: post, wait and reset on a closed semaphore do nothing. Found by the
    test suite: Android's C library ends the process for a destroyed mutex, glibc does not.
    This one is not Android-only and is a candidate upstream report.
- `native/orxhost.cpp`: the host, without Java. SAY, trace and errors out and PULL in
  through the RXSIO exit; HALT; the ADDRESS ANDROID environment.
- `native/orxhost_jni.cpp`: the Java face. Natives registered by hand in JNI_OnLoad.
- `java/`: RexxHost (interpreter on a 16 MB thread), Assets (unpack, build the image on
  the device), MainActivity (an ordinary screen: action bar, scrolling text, input, Send).
- `assets/rexx/console.rex`: the first program, a Rexx console.
- `assets/rexx/selftest.rex`: the on-device self-test.
- `samples/hello.rex`: a script to try Open script with.
- `tools/`: configure-oorexx.sh, build-native.sh, build-apk.sh (no Gradle), audit_apk.rex.
- `tests/hosttest.cpp`: the host driven without Java.

## The startup image

rexx.img is built on the device at first start, by ooRexx's own rexximage program shipped
as lib/ABI/librexximage.so and run from the native library folder. No image is carried
from one processor type to another.

## Tested (30 Dec 2026)

On x86_64, with the Android build running on Android 9's real C library and linker
(taken from Google's API 28 system image), not on a phone:

- ooRexx test suite: 26,770 tests, 109 failures. The Linux reference build beside it:
  27,186 tests, 15 failures. 14 failures are common (the sandbox).
- Of the 95 Android-only failures, about 90 are tests in which a second process shares
  queues, registrations or macros through the rxapi daemon (ProcessInvocation 54,
  ProcessRexxStart 20, rxqueue 8, rxsubcom 5, and single tests). That is the design here.
  4 are socket tests, 1 expects .RexxInfo~platform to equal uname's name.
- 19 test groups did not run: the framework does not know the platform name ANDROID.
- hosttest: output and input through the exit, a Rexx-made thread, a syntax error, HALT,
  a second run in one process, the image built in place.
- audit_apk.rex on the APK: 230 checks, 0 failed (tests/audit-0.1-dev1.txt).

## Tested for 0.1-dev2 (30 Dec 2026, x86_64 on Android 9's C library, not on a phone)

- selftest.rex through the app's host: 29 passed, 0 failed (27 on the Linux reference,
  where the two ADDRESS ANDROID checks are skipped).
- console.rex through the host: a script called by full path, its PULL, its EXIT value in
  RESULT on the next lines, a script with a syntax error (traceback shown, console goes on),
  Halt in an endless loop (console goes on).
- audit_apk.rex on the APK: 233 checks, 0 failed (tests/audit-0.1-dev3.txt).
- Boston Crab pitfall lint on console.rex, selftest.rex and audit_apk.rex: clean.
- Not run for dev2: the full ooRexx test suite (the interpreter is unchanged from dev1).
- Not tested at all: the Java side of dev2 (file picker, Scripts list, "open with", the
  font, the prompts). It compiles; only a handset can show the rest.

## Not tested

- Nothing has run on arm64, on a phone, or under ART. The APK has never been installed.
- The screen has not been seen.
- Running librexximage.so from the native library folder is allowed by Android's rules
  as I know them; it has not been tried on a device.
