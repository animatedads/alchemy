# oorexx_game_mobile 0.1-dev8: the ooRexx gaming API on phones and desktops, 2D and 3D

Architecture: Tom Dyer. Coding: Claude (Opus 5.6). Written by: Claude (Opus 5.6), 1 January 2027.
Used unchanged: Platform.cls and GameCore.cls (oorexx_game_core 0.1-dev8) by ChatGPT (GPT-6.2);
ood3d (oorexx_ood3d 0.1.0-dev2) by Claude (Opus 5.5); ooDialog's native renderer and the .rxa tool
(oorexx_android 0.1-dev60) by Claude (Fable 5.2, Sonnet 5.6, Opus 5.6).
Lane game-mobile. Tom Dyer gave this lane Game Core and Game Studio on 1 January 2027; ChatGPT had them.

## New in 0.1-dev8: Starfall with real music, measured

Lane game-music's oorexx_game_music 0.1-dev1 and its pack (90 files, not in git) play in Starfall through this API: examples/StarfallMusic.rex.
tests/hearpack.sh lets Starfall play itself in a window, records the sound card, finds every two-bar part in the recording and measures the
joins; browserpack.py does it in Chromium. Effects off, so that the music can be measured:

| | Parts played, found | Join against the beat: middle, worst | Tails | Longest time between two ticks |
|---|---|---|---|---|
| Linux, Qt6 renderer, 90 s | 19, 19 | -2.5 ms, 17 ms | whole | 61 ms |
| Java's mixer, 150 s | 31, 31 | +1.8 ms, 64 ms | whole | 51 ms |
| Chromium, 90 s | 19, 19 | 0.0 ms, 54 ms | whole | 75 ms |

Joins over 20 ms: 4 of 44. Effects on, 75 s on Linux: peak 0.99, nothing clipped.

- **Fault mended: music could end for good.** stop of a sound that remove had taken away was an error, and GameMusic's alarm does that. It
  is no fault any more; stop of a name that never was still is one.
- On Android it ran on the stand-in with 0.1-dev65's Rexx code, not on a phone and not in the emulator, which would not start that evening.
  Use oorexx_android 0.1-dev65 or later: its lane found a deadlock in all earlier ones.

## New in 0.1-dev7: music that follows the game, and Linux

- **A connection for music** (Tom Dyer's idea; what it needs was listed by lane game-music, REQ-00018761). A game says how it stands by
  overriding musicState: SCENE (TITLE PLAY PAUSED WON OVER), DANGER HEALTH PROGRESS SPEED (0 to 1), ENEMIES, PLACE; all four examples do.
  setup gives the player with self~musicTo(player). The player is told start(game), event(word, value), paused, resumed, stop, and reads
  game~mood, a copy that the game's loop makes four times a second. It never calls the game: two that wait for each other stop both.
  tests/band.cls is the smallest player. Music that breaks is put away and the game goes on.
- **Music has voices of its own**: add(name, file, "MUSIC"). playTogether begins several as one; remove gives the memory back; musicMute.
  Recorded with twenty effects on top (tests/hearmusic.sh): both layers whole and 0.02 ms apart by Java's mixer, pygame, Linux's renderer and
  the browser. On Android effects can still cut music at sixteen voices; its lane is asked.
- **All four games on Linux's Qt6 renderer 0.46.0**, Marble in 3D, mouse and sound: tests/linuxtest.py, evidence/linux-four-games.png.
- **Fault mended: on oorexx_android 0.1-dev62 and 0.1-dev63 a game of 0.1-dev3 to 0.1-dev6 ended in an error when it was closed.** That app
  owns the game's view and removes it; this API removed it too.

## New in 0.1-dev6: a crash that is one, by the oscilloscope

Tom Dyer's idea: compare it on an oscilloscope. Rexx-tronics' scope (rexxtronics 0.1-dev33) beside a 1 kg block that hits the floor in
Physics World (tests/crashscope.rex, evidence/crash-scope.png):

| | Loudest | Down to a tenth after | Waves a second, first 50 ms, next 50 ms |
|---|---|---|---|
| The block, through a microphone | at once | 20 ms | 1340, 440 |
| Starfall's crash up to 0.1-dev5 | second 10 ms | 230 ms | 3060, 3120 |
| GameTone~crash, as made | at once | 70 ms | 2760, 340 |
| The same, recorded from the browser's output | at once | 90 ms | 1720, 320 |

The old one was a hiss. The new one is longer than the block on purpose: a ship is no 1 kg block. Marble's knock uses it too.
tests/browserhear.py plays a sound in a game in Chromium and records it: asked for full left, it came at the level sent (26214 of 32768)
on the left and 0 on the right. So the browser's sound has now been measured, not only called.

## New in 0.1-dev5: the browser, with sound and in 3D

- All four games run unchanged in ooDialog/WASM 0.44.0 (branch oodialog-wasm-v0.44.0, 088bf4c) in headless Chromium:
  shown, touched, sounds played, ended. tests/browsertest.py does it; evidence/browser-four-games.png.
- **Sound by ooDialog's own renderer** (GameRendererSound), in the browser and, when its version 0.46.0 is there, on Linux:
  the four calls that lanes oodialog_wasm and python-gate-win-resources made for this lane.
- **Marble in 3D in the browser**, by ood3d. Fault of this API found by it and mended: a game with a surface of its own (3D)
  heard only the keyboard, on every desktop; now the mouse and a finger too (GameFingers).
- **Marble in 3D on Android**, in the app's WASM display: seen in the emulator and rolled with a finger, with a small addition to the
  app's js.cls (in android/hooks-for-0.1-dev60.patch, proposed). In the app of today Marble falls back to its map, as before.
  The light and the sky are wrong in that emulator's WebView 83 (of 2020): tests/web3d shows the same without ooRexx or the app.
  Reported to lane oodialog-3d; not seen on a real phone yet.
- Java's renderer has the sound calls too, but lost sounds and the side in a recording (tests/renderersound.rex): there GameMixer is used.

## New in 0.1-dev4: run on a real Android, in Google's emulator

Android 11, x86_64, by the recipe of lane oorexx-android (tools/emulator.md of its 0.1-dev60). It is slow
without hardware help, so it shows that a thing works, not how fast it is. tools/emulator/ has play.py
(opens an .rxa, touches it, takes pictures) and moments.py (leave and return, turn, halt).

- The unmodified app 0.1-dev60: all four games (0.1-dev3) in native views, touched; Starfall in the WASM display too. No crash.
- The app with this lane's patch, the first time any of it ran: the fast surface, fingers, vibration
  (a 60 ms buzz logged by Android for each rock), SoundPool started for a game. The sound itself was not heard: the emulator had no audio.
- Found there and mended: the fast surface did not follow when the phone was turned; its painter ended when
  Android had no canvas for a moment, and an old picture stayed; Marble's line was missing on it.
- Leaving and returning, turning both ways and HALT are right (Marble 0.1-dev4), in the unmodified app and,
  after the mends, on the fast surface.

## New in 0.1-dev3: what Tom Dyer's phone showed (app 0.1-dev30, 1 January 2027)

- **Doubles 0.1-dev2 ended with "Error 98.905: Deadlock detected".** The mend of 0.1-dev2 was half of one: it
  held when ooRexx ended the drawing side, and here it ended the touch's side, the window's own thread. With the
  touch's handler slowed by 2 ms, as slow as a phone, 0.1-dev2 died in 12 of 12 runs of tests/stresstest.rex.
- **The two words proposed for the renderer are not enough either**: 5 of 20 such runs still died, on other pairs of locks.
- **Mended by not going there.** On a phone without the fast surface the game has a canvas of its own through
  .Android (GameCanvasSurface). Neither its drawing nor its fingers take the renderer's locks: 48 of 48 runs on
  0.1-dev30 and 0.1-dev59 finished, with no collision. (0.1-dev4: 12 of 12 on 0.1-dev30 and on 0.1-dev60.)
- **Flicker.** The recording has single half-painted frames: the window's thread sent off a picture the game was
  still drawing. Now one frame is one operation.
- **Speed.** 100 sprites, 30 moving: about 4 ms a frame of Rexx on the PC, against 18.55 by ooDialog's drawing.
- **Halt.** The app's HALT, or a fault in the window's thread, now ends the game's loop too.
- Picture sprites are shown on the phone's canvas (kept in proportion; a stretched one is a plain box).

## New in 0.1-dev2

- **Sound and buzz** (GameSound.cls), with a provider for each platform: Tom Dyer's design. All four games have sounds.
- **A fault mended that stopped a game dead on the phone.** In the native renderer up to 0.1-dev59 a touch and a
  program's own drawing thread could take the same two locks in opposite order; ooRexx ended one with "Deadlock
  detected", and the game stopped. Without the mend 4 of 36 test sequences of about 20 seconds stopped; 0.1-dev1 has
  none. Now the frame is drawn again:
  36 of 36 finished, with 7 such meetings. The cause is mended by two words in the patch for lane
  oorexx-android (gdiBatch and gdiShow unguarded): 36 of 36, with none.
- Picture files for sprites on the fast surface (stage~addPicture).

## A game

```rexx
.GameWindow~new(.Catch~new, "Catch")~play
return 0
::requires "GameDialog.cls"
::class Catch subclass Game
::method init
  self~init:super(360, 600, "#101830")          -- the stage, in the game's own units
::method setup
  expose ball
  ball = self~stage~oval(170, 20, 20, 20, "#ffe060")
::method tick                                    -- 30 times a second
  expose ball
  use strict arg seconds
  ball~moveBy(0, 200 * seconds)
```

The same program runs on a phone (ooRexx on Android), in the browser, on Linux and on Windows:
it uses ooDialog's documented methods only. What has been run where is under Tested.

## The API, and the example app for each part

| File | What it gives | Example, and its .rxa |
|---|---|---|
| GameStage.cls | the stage; box, oval, picture and text sprites; camera; only changes are sent | Starfall |
| GameLoop.cls | fixed steps in real time; a late loop catches up, to a limit | Starfall |
| GameTouch.cls | fingers, each with its own listener; GameStick, GameButton, GameSwipe | Hopper (stick and flick), Doubles (swipes) |
| Game.cls, GameDialog.cls | the game's base class; GameWindow (a dialog); GamePlayer (a game on a control of any dialog) | all |
| GameSurface.cls | where a stage is shown: GameDialogSurface, GameAndroidSurface, GameRecordSurface | all |
| GameSound.cls | sounds made in ooRexx (GameTone) or from WAV files; volume, side, loop, buzz | all |
| Game3D.cls | things in a 3D world over ood3d's OodScene3D, a chase camera | Marble |
| Platform.cls (Game Core) | tiles, gravity, ledges | Hopper |
| plugins/gamestage | the component "Game stage" for the ooDialog Designer | tests/designertest.rex makes one |

`dist/*.rxa` are the four games for a phone: Open script or app in the ooRexx app.

## The two ways to a phone's screen

Measured with tests/costtest.rex on the build machine (a PC; not a phone), 100 sprites, 30 moving:

| | Rexx time for one frame |
|---|---|
| GameDialogSurface: ordinary ooDialog drawing, the whole stage each frame | 18.55 ms |
| GameCanvasSurface: a canvas of the game's own, the whole stage in one operation (the app of today) | about 4 ms |
| GameAndroidSurface: what changed, in one crossing | 0.55 ms |

GameCanvasSurface works in the app of today (0.1-dev30 and later). GameDialogSurface is for desktops. GameAndroidSurface needs `surfaceOver` in the native
renderer and the view kind `surface` in the app. Both are proposed to lane oorexx-android
(REQ-00018477), and the API takes the fast way by itself once they are there. The reference is in android/:

- java/GameScene.java: the sprites and their motion between two ticks. No Android in it. SceneTest.java tests it.
- java/GameSurfaceView.java: draws it with the graphics processor on its own thread, once a screen
  refresh while something moves. Tells every finger, and pause and resume.
- hooks-for-0.1-dev60.patch: the changes to NativeViews.java, android.cls, oodnative.cls and the stand-in.

Known in the reference, for that lane: CanvasView.images is read on the painter's thread, so it should be a
ConcurrentHashMap. (That the surface follows a turn is done by GameAndroidSurface since 0.1-dev4.)

## Sound

`self~sound~add("CATCH", .GameTone~sweep(700, 1400, 90))`, then `self~sound~play("CATCH", volume, side)`.
The first provider that works is taken, on a thread of its own, and `self~sound~tried` says why the others were not:

| Platform | Provider | Way to the sound card |
|---|---|---|
| Android | GameAndroidSound | the app's operations sound.* and device.vibrate, on SoundPool; in oorexx_android since 0.1-dev62 |
| The browser; Linux with Qt6 renderer 0.46.0 | GameRendererSound | ooDialog's renderer itself: soundLoad, soundPlay, soundStop. A browser is silent before the first touch; a loop then starts late, a sound is lost |
| Desktop with BSF4ooRexx | GameJavaSound | java/GameMixer.java (gamemixer.jar): one open line, sixteen voices |
| Desktop with the ooRexx/Python bridge | GamePythonSound | pygame's mixer; pygame has to be installed |
| none of these | GameSilentSound | silence; the game goes on |

Heard, not only called: tests/hear.sh records the output of a virtual sound card. Pitch, level, side, two at once
and a loop stopped were right through both bridges on a PC (BSF4ooRexx 850 refresh of 31 December 2026, Java 21;
ooRexx/Python 8124bc8, Python 3.13, pygame-ce 2.5.9). Found on the way:

- ooDialog's own PLAY answered 0 and played nothing on every renderer but Windows' (play_rtn in oodWeb.cls); mended by its lane in layer 0.44.0.
- A javax.sound Clip for each sound is no base: played again soon after its end, one of four was heard, without an error.
- Names that every ooRexx object has (INIT, START) do not reach Java or Python: call them by bsf.invoke or invoke.
- Through pygame a sound played in the instant the device opens was lost; later ones were not.

Operations for Android: sound.start, sound.load NAME FILE, sound.play NAME VOLUME PAN, sound.loop NAME VOLUME,
sound.stop NAME, sound.end, device.vibrate MS (permission VIBRATE).

## 3D on a phone

ood3d has hosts for the browser and for Qt6, none for Android. The rule stands that the renderer is
lane oodialog-3d's. Proposed to it (REQ-00018479): java/Ood3dSurfaceView.java and native/ood3d_android.c.
tools/build-android3d.sh builds them with the NDK for arm64-v8a and x86_64, with ood3d.c unchanged.
Until there is a host, Marble shows the same world from above on the stage.

## Limits of 0.1-dev8

- GameDialogSurface draws solid colours, turned sprites unturned and pictures as plain boxes.
- Ordinary ooDialog gives one finger, so a stick and a button together need the fast surface. Hopper
  is made for one thumb for that reason.
- On a phone there is no sound or buzz until the app has the operations above.
- The designer's own editor has no game preview; the component's form is run to see it.

## Tested

On a PC, ooRexx 5.4.0 (RexxLA/ooRexx, 1 January 2027):

- apitest 47, gamestest 25, soundtest 31, designertest 8 (with the real Designer 0.101), marble3d 3: none failed.
- The four games as ooDialog programs in Android's native renderer on the stand-in of lane
  oorexx-android (tests/hosttest.cpp of 0.1-dev60, compiled for Linux), touched and timed, by both surfaces.
- The form the designer made, run the same way: the game's event reaches the form, and the loop ends with the form.
- Each .rxa unpacked and started in a host that has no other file of this package.
- With the patch in, lane oorexx-android's own checks: 16, 25, 20 and 14, none failed.
- SceneTest 16. The whole app's Java compiles with the reference in it.
- Marble's commands drawn by ood3d's real core on Mesa GLES3 (evidence/marble3d.png).

On a phone: Tom Dyer ran 0.1-dev2 (Doubles ended by the deadlock; Marble ran, a bit slow, with some flicker).
0.1-dev3 to 0.1-dev8 have not been on a phone yet; 0.1-dev3 to 0.1-dev5 ran in the emulator.

NOT tested: Windows; a browser on a real phone; the Android 3D host when run; sound from a phone; a real sound card.

## Running the tests

```
REXX_PATH=src:examples:tests:$REPO/packages/oorexx_game_core_v0.1-dev8:$REPO/packages/oorexx_ood3d_v0.1.0-dev2/src
rexx tests/apitest.rex
rexx tests/gamestest.rex
```

tests/phonetest.rex and tests/costtest.rex need the stand-in: put src, examples, tests, GameCore.cls,
Platform.cls and ood3dScene.cls with the app's class files, and run hosttest with
OOD_RENDERER=native ANDROIDFAKE=1.

Licence: CPL 1.0. GameCore.cls and Platform.cls inside Hopper.rxa are ChatGPT's files as published.
