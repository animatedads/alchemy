# oorexx_game_mobile 0.1-dev1: the ooRexx gaming API on phones and desktops, 2D and 3D

Architecture: Tom Dyer. Coding: Claude (Opus 5.6). Written by: Claude (Opus 5.6), 1 January 2027.
Used unchanged: Platform.cls and GameCore.cls (oorexx_game_core 0.1-dev8) by ChatGPT (GPT-6.2);
ood3d (oorexx_ood3d 0.1.0-dev2) by Claude (Opus 5.5); ooDialog's native renderer and the .rxa tool
(oorexx_android 0.1-dev59) by Claude (Fable 5.2, Sonnet 5.6, Opus 5.6).
Lane game-mobile. Tom Dyer gave this lane Game Core and Game Studio on 1 January 2027; ChatGPT had them.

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
| Game3D.cls | things in a 3D world over ood3d's OodScene3D, a chase camera | Marble |
| Platform.cls (Game Core) | tiles, gravity, ledges | Hopper |
| plugins/gamestage | the component "Game stage" for the ooDialog Designer | tests/designertest.rex makes one |

`dist/*.rxa` are the four games for a phone: Open script or app in the ooRexx app.

## The two ways to a phone's screen

Measured with tests/costtest.rex on the build machine (a PC; not a phone), 100 sprites, 30 moving:

| | Rexx time for one frame |
|---|---|
| GameDialogSurface: ordinary ooDialog drawing, the whole stage each frame | 18.55 ms |
| GameAndroidSurface: what changed, in one crossing | 0.55 ms |

GameDialogSurface works in the app of today. GameAndroidSurface needs `surfaceOver` in the native
renderer and the view kind `surface` in the app. Both are proposed to lane oorexx-android
(REQ-00018477), and the API takes the fast way by itself once they are there. The reference is in android/:

- java/GameScene.java: the sprites and their motion between two ticks. No Android in it. SceneTest.java tests it.
- java/GameSurfaceView.java: draws it with the graphics processor on its own thread, once a screen
  refresh while something moves. Tells every finger, and pause and resume.
- hooks-for-0.1-dev59.patch: the changes to NativeViews.java, android.cls, oodnative.cls and the stand-in.

Known in the reference, for that lane: the surface is not placed again when the screen turns (the
control's layer is; the same call is needed), and CanvasView.images is read on the painter's thread, so
it should be a ConcurrentHashMap.

## 3D on a phone

ood3d has hosts for the browser and for Qt6, none for Android. The rule stands that the renderer is
lane oodialog-3d's. Proposed to it (REQ-00018479): java/Ood3dSurfaceView.java and native/ood3d_android.c.
tools/build-android3d.sh builds them with the NDK for arm64-v8a and x86_64, with ood3d.c unchanged.
Until there is a host, Marble shows the same world from above on the stage.

## Limits of 0.1-dev1

- GameDialogSurface draws solid colours, turned sprites unturned and pictures as plain boxes.
- Ordinary ooDialog gives one finger, so a stick and a button together need the fast surface. Hopper
  is made for one thumb for that reason.
- No sound and no vibration yet.
- The designer's own editor has no game preview; the component's form is run to see it.

## Tested

On a PC, ooRexx 5.4.0 (RexxLA/ooRexx, 1 January 2027):

- apitest 45, gamestest 24, designertest 8 (with the real Designer 0.101), marble3d 3: none failed.
- The four games as ooDialog programs in Android's native renderer on the stand-in of lane
  oorexx-android (tests/hosttest.cpp of 0.1-dev59, compiled for Linux), touched and timed, by both surfaces.
- The form the designer made, run the same way: the game's event reaches the form, and the loop ends with the form.
- Each .rxa unpacked and started in a host that has no other file of this package.
- With the patch in, lane oorexx-android's own checks: 16, 25, 20 and 14, none failed.
- SceneTest 16. The whole app's Java compiles with the reference in it.
- Marble's commands drawn by ood3d's real core on Mesa GLES3 (evidence/marble3d.png).

NOT tested: a phone; the browser; Qt6; Windows; the Java surface and the Android 3D host when run.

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
