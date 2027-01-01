"""Articles of sphere game-mobile.  Architecture: Tom Dyer.  Written by: Claude (Opus 5.6).
usage: articles.py PACKAGE_DIR SPHERE_DIR"""
import hashlib, json, pathlib, sys
pkg, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
V, PKG, SP = '0.10', 'oorexx_game_mobile_v0.1-dev8', 'game-mobile'
def art(key, title, summary, invariants, procedure, files):
    a = dict(kind='article', id=SP+'.'+key, version=V, sphere=SP, title=title, summary=' '.join(summary.split()), authority='project-artifact',
             invariants=invariants, procedure=procedure,
             provenance=[dict(artifact=PKG, member=m, claim=c, sha256=hashlib.sha256((pkg/m).read_bytes()).hexdigest()) for m, c in files])
    (out/'packs'/SP/'articles'/(a['id']+'.json')).write_text(json.dumps(a, indent=1, ensure_ascii=False)+'\n')
art('start', 'Start here: the ooRexx gaming API on phones and desktops, 2D and 3D', '''
Tom Dyer gave the gaming API to lane game-mobile (Claude) on 1 January 2027; ChatGPT had it. Goal, in his words: mobile gaming,
with support for 2D and 3D; each API example comes with a small, usable example app; the tools allow development with the
ooDialog suite on mobile. Package oorexx_game_mobile 0.1-dev8. It builds on Game Core 0.1-dev8 (rules: GameCore.cls, Platform.cls,
unchanged), ood3d (3D) and ooDialog; it replaces none of them. A game is a subclass of Game: init gives the stage's size in the
game's own units, setup makes the sprites, tick(seconds) is one step of the rules, 30 a second. .GameWindow~new(game, title)~play
shows it in an ooDialog window; .GamePlayer~new(dialog, control, game)~start puts it on a control of any dialog. Parts: GameStage
(box, oval, picture, text; moveTo, jumpTo, angle, colour, z, visible, meets, holds; camera), GameLoop (fixed steps; at most 4 are
made up, the rest let go), GameTouch with GameStick (a stick where the thumb lands; takeFlick is a quick push up), GameButton and
GameSwipe, GameSurface (where it is shown), GameSound (article sound), Game3D (GameWorld3D, GameThing3D, GameChase3D). Example apps, each also an .rxa in
dist/: Starfall (stage, loop, drag), Doubles (swipes), Hopper (one-thumb stick, camera, Game Core's platform rules), Marble (3D;
seen from above where there is no 3D host).''',
['One thread changes a game: the loop. Screen events wait in GameTouch and are taken at the start of a step.',
 'The rules do not know what shows them. A test ticks a game with step(seconds) and no screen.',
 'In ooRexx the counter comes first: do counter n x over y. "do x over y counter n" is taken as an expression and does not fail where it stands.',
 'setMethod is private to an object: to give dialogs a method from outside, define it on .UserDialog before the dialog is made (GameDialog.cls does).',
 'moveTo is seen moving; jumpTo is there at once. Use jumpTo for a thing that starts again elsewhere.'],
['Copy examples/Starfall.cls and Starfall.rex and change them.', 'Test the rules headless, as tests/gamestest.rex does.', 'Pack for a phone with tools/pack.sh as the model.'],
[('README.md', 'The API, its limits, what was tested and what was not.'), ('src/GameStage.cls', 'Stage and sprites.'), ('src/GameTouch.cls', 'Fingers.'), ('src/GameLoop.cls', 'Time.'), ('src/Game.cls', 'The base class.'), ('src/GameDialog.cls', 'Window, player, ordinary surface.'), ('src/Game3D.cls', 'The 3D world.'), ('examples/Starfall.cls', 'Example 1.'), ('examples/Doubles.cls', 'Example 2.'), ('examples/Hopper.cls', 'Example 3.'), ('examples/Marble.cls', 'Example 4.')])
art('music', 'Music that follows a game: what the game says, what a player gets, and the rules for its thread', '''
Tom Dyer's idea (1 January 2027): music that depends on the state of the game. A game overrides musicState and answers a directory of
what it knows: SCENE (TITLE PLAY PAUSED WON OVER), DANGER HEALTH PROGRESS SPEED (0 to 1), ENEMIES (a count), PLACE (a word). Its setup
gives the player: self~musicTo(player). The player is told, each when it has the method: start(game), event(word, value), paused,
resumed, stop. It reads game~mood, a copy of the state that the game's loop makes four times a second. GameSound has for it
add(name, file, "MUSIC"), playTogether(names, volumes, pans), remove(name) and musicMute. Instruments, theory, mood and the choice of what
is played are lane game-music's (oorexx_game_music); this package has only tests/band.cls, the smallest player. Recorded with twenty
effects on top: two layers of two seconds came whole and 0.02 ms apart, by Java's mixer, pygame, Linux's renderer and Chromium.''',
['A player never calls the game, musicState included: the game may be in a step, and two threads that wait for each other stop both. It reads game~mood.',
 'event comes on the game\'s thread: it has to be UNGUARDED and quick. start uses REPLY for a thread of its own. After stop nothing is played.',
 'A missing entry of the mood is .nil: neutral.',
 'stop of a sound that was removed is no fault since 0.1-dev8; before, it ended lane game-music\'s player for good.',
 'An idle PulseAudio null sink loses up to two seconds of its first recording: keep it awake with silence, or a late start is measured that is none.',
 'Everything is added up and cut at full scale: effects go to 0.8, all layers of music together should stay near 0.4.',
 'On Android (to 0.1-dev64) music and effects share sixteen voices, so effects can cut music.'],
['Begin with tests/band.cls.', 'Check a game\'s state headless as tests/musictest.rex does.', 'Record with tests/hearmusic.sh.', 'Measure a real pack in Starfall: tests/hearpack.sh PACK SECONDS OUT QUIET; in the browser tests/browserpack.py and hearpack.py.'],
[('src/Game.cls', 'musicState, musicTo, tellMusic, mood.'), ('src/GameSound.cls', 'MUSIC, playTogether, remove.'), ('tests/band.cls', 'The smallest player.'), ('tests/musictest.rex', 'The checks.')])
art('surface', 'The fast display: the surface contract, its reference for Android, and what it saves', '''
Three surfaces show a stage. GameDialogSurface paints the whole stage at each frame with ooDialog's documented drawing: it is for
desktops. GameCanvasSurface is for the phone app of today: a canvas of its own through .Android, one operation a frame, one finger. GameAndroidSurface sends only what changed, in one crossing, to a view of the kind
surface, which keeps the sprites and draws them on its own thread once a screen refresh, moving each from its last place to its new
one over the tick. Measured with tests/costtest.rex on a PC (not a phone), 100 sprites, 30 moving: 18.55 ms of Rexx time a frame
by ooDialog drawing, about 4 ms on the canvas, 0.55 ms on the surface. The contract is REQ-00018477 to lane oorexx-android, which owns the app. Operation surface.frame ID MS COMMANDS:
Z width height #colour; S id z kind look (R #c, E #c, I name sx sy sw sh, T size align #c text); P id x y w h angle (moving there);
J the same (at once); V id 0|1; D id; C x y zoom. Operation surface.stats: pictures, mean and worst microseconds. Events: touch
"down|move|up|cancel finger x y", several apart by |, in stage units; pause; resume. The API looks for the renderer's method
surfaceOver and takes the fast way by itself when it is there. 3D on a phone waits for an ood3d host for Android: proposed to lane
oodialog-3d as REQ-00018479, with a reference that compiles with ood3d.c unchanged.''',
['The Java surface keeps and interpolates; it has no rule of any game.',
 'The view of surfaceOver is the renderer\'s: do not remove it. 0.1-dev3 to 0.1-dev6 did, and oorexx_android 0.1-dev62 and later ended the game with an error at its close.',
 'Ask .js~page for the renderer on the window thread and only there: .JS is guarded and its nextEvent holds it while the window waits, so another thread that asks can deadlock with it (98.905).',
 'A surface of a game of its own (3D) only shows: GamePlayer connects the mouse and the finger for it (GameFingers), not on a phone in native views.', 'The reference in android/ ran in the Android emulator (Android 11, x86_64) with Marble and Starfall: shown, touched, left and returned to, turned, halted. It was never run on a real phone when this was written, and no sound was heard.',
 'Android can have no canvas for a moment, as when the phone is turned: lockHardwareCanvas gives null. A painter thread must wait and try again, not end; GameAndroidSurface re-places the view when its control has moved.',
 'A program thread that draws by ooDialog in the native renderer of oorexx_android (seen on 0.1-dev30, reproduced on 0.1-dev59) can deadlock with a touch: error 98.905. Either side may be the one ended; if it is the touch, the window is over. Making gdiShow and gdiBatch unguarded is NOT enough (sphere 0.3 said it was): 5 of 20 slowed runs still died. Draw on a canvas of your own through .Android, as GameCanvasSurface does, or only from the window thread.',
 'A frame sent in parts can be seen half made: one frame, one drawing operation.',
 'Test against the version on the phone, and as slow as the phone: two added milliseconds in the touch handler turned 0 of 16 failures into 12 of 12.',
 'The app and its classes belong to lane oorexx-android, ood3d to lane oodialog-3d: this lane proposes and tests against them.',
 'After the app comes back the stage is sent whole again (GameStage~forgetSent). OodScene3D has no such call yet.'],
['Apply android/hooks-for-0.1-dev60.patch to a copy of oorexx_android 0.1-dev60; the Java files are in it.', 'Run tests/costtest.rex on the stand-in with and without it.'],
[('src/GameSurface.cls', 'The surfaces.'), ('android/java/GameScene.java', 'The sprites between two ticks.'), ('android/java/GameSurfaceView.java', 'The view.'), ('android/hooks-for-0.1-dev60.patch', 'The hooks.'), ('android/java/Ood3dSurfaceView.java', 'The 3D host proposed.'), ('android/native/ood3d_android.c', 'Its native side.'), ('tests/costtest.rex', 'The measurement.')])
art('designer', 'The designer component "Game stage", and how the whole is tested without a phone', '''
plugins/gamestage is a component plugin for the ooDialog Designer: a button as the stage and an object, with the game's class and
file as settings (a file beside the program only). On the form: self~gamestage1~begin, pause, resume, finish, game; its event
ANNOUNCED gives what the game announces (word, value), for example OVER and the points. The loop ends itself when the form closes.
To install: merge plugins/index.txt into the designer's index and copy the folder beside its other plugins; the API's src files go
with the program. Tests: apitest 47, gamestest 25, soundtest 20 (the four games played headless), designertest 8 (the real designer makes a form
and reads it back), marble3d 3 and its commands drawn by ood3d's real core on Mesa. On the stand-in of lane oorexx-android,
compiled for plain Linux from its own hosttest.cpp: the four games and the designer-made form in Android's native renderer, by both
surfaces. On a phone: 0.1-dev2 was run by Tom Dyer (a deadlock, some flicker, a bit slow); 0.1-dev3 to 0.1-dev7 not yet. In Google's emulator, with the unmodified app 0.1-dev60: all four games ran in native views; Marble also passed leaving, turning and HALT. tools/emulator/play.py and moments.py do that by the recipe of lane oorexx-android (its tools/emulator.md). The emulator has no hardware help here: it shows that a thing works, not how fast. In the browser (ooDialog/WASM 0.44.0, headless Chromium) all four games run unchanged, with sound, Marble in 3D: tests/browsertest.py. In the WASM display of the Android app Marble was seen in 3D in the emulator, with the js.cls of the proposed patch. On Linux (Qt6 renderer 0.46.0, in Xvfb) all four run with mouse and sound, Marble in 3D: tests/linuxtest.py. Not tested: Windows.''',
['The stand-in builds for plain Linux: g++ orxhost.cpp hosttest.cpp against an ooRexx build, with rexx.img beside the class files. No Android toolchain is needed to test a dialog in the native renderer.',
 'The member is a push button: a static gets no mouse events on Windows.'],
['rexx tests/designertest.rex plugins OUT.rex writes the form as a program.'],
[('plugins/gamestage/OodGameStageComponent.cls', 'The component.'), ('plugins/gamestage/gamestage-component.txt', 'Its description.'), ('tests/designertest.rex', 'The designer test.'), ('tests/phonetest.rex', 'The games on the stand-in.'), ('run-tests.sh', 'The Autobuild tests.')])

art('sound', 'Sound and buzz: a provider for each platform, and what was found on the way', '''
Tom Dyer's design (1 January 2027): on a desktop the ooRexx Java or Python bridge is the way to a proper audio control; on Android it
is control work in the app's renderer with the platform's own API. GameSound is what a game sees: add (a GameTone made in ooRexx, or a
WAV file), play name volume side, loop, stop, buzz, mute. openBest takes the first provider that works: GameAndroidSound (operations
sound.start, load, play, loop, stop, end and device.vibrate, proposed to lane oorexx-android with GameSounds.java on SoundPool), GameRendererSound (ooDialog's own renderer where typeof("soundLoad") is function: the browser from layer 0.44.0, tried; Linux from Qt6 renderer 0.46.0, tried),
GameJavaSound (BSF4ooRexx and GameMixer.java: one open line, sixteen voices), GamePythonSound (the ooRexx/Python bridge and pygame),
else GameSilentSound. tried says why each other one was not taken. Nothing in it stops a game. Both desktop ways were recorded from a
virtual sound card and measured (tests/hear.sh): pitch, level, side, two at once and a stopped loop right.''',
['ooDialog\'s PLAY answered 0 and played nothing on every renderer but Windows\' before layer 0.44.0: a return code is no proof of sound. Record the output.',
 'A browser plays nothing before the first touch or key and soundPlay then answers 0: that is no fault. A loop has to be asked for again until it plays (wake).',
 'The Java renderer 0.1-dev32 lost sounds and the side in a recording: on Java the mixer is taken before it.',
 'A sound can be judged without ears: on the oscilloscope beside a physical one the crash of 0.1-dev5 was a hiss (a tenth of its peak after 230 ms, a 1 kg block 20 ms). GameTone~crash is shaped by that (Tom Dyer\'s idea).',
 'A javax.sound Clip played again soon after its end may not be heard, without an error: use one open SourceDataLine and add the sounds up.',
 'INIT and START are methods of every ooRexx object: reach Java\'s by bsf.invoke and Python\'s by invoke. An object that has a method START of its own calls that by self~start("X"), not Object\'s: use REPLY.',
 'A Rexx "1" goes to Python as a number: python~str(1) where a string is needed.',
 'A tone costs about a sixth of its playing time to make on a PC: it is made when a provider first needs it, off the game\'s thread.'],
['bash tests/hear.sh PATH_OF_THE_BRIDGE, with a PulseAudio null sink called test.', 'The browser: tests/browserhear.py OODIALOG_WASM_DIR SOUND.wav HEARD.wav (Chromium without --mute-audio).', 'How a sound looks: tests/crashscope.rex OUT_DIR, on the oscilloscope of rexxtronics 0.1-dev33; any object with voltageAt(picoseconds) can be a probe, so a WAV file can.'],
[('src/GameSound.cls', 'The API and the providers.'), ('java/GameMixer.java', 'The mixer.'), ('android/java/GameSounds.java', 'The Android reference.'), ('tests/hear.sh', 'The recording.'), ('evidence/heard.txt', 'What was heard.')])
