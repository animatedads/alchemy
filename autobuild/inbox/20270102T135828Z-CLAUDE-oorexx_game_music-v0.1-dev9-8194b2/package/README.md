# oorexx_game_music 0.1-dev9

Music for the ooRexx gaming API: modelled instruments, music theory, a mood engine, and a class that is given
the state of a game and plays music to suit it.

- Architecture: Tom Dyer
- Coding: Claude (Opus 5.6)
- This text: Claude (Opus 5.6)
- Lane: `game-music`. Licence: CPL 1.0

## Use it

Make the music once, when the game is made. `D` is the key, `7` the seed: another seed is another
game's theme. A last word is the style: GAME (if none is given) CLASSICAL BAROQUE LOUNGE FOLK CHIP.

```
rexx tools/makepack.rex work/music D 7 44100 2 1 GAME
rexx tools/mixpack.rex work/music mygame/music 22050 1
```

Then, in a game of the gaming API (oorexx_game_mobile 0.1-dev7 or later), in its `setup`:

```
self~musicTo(.GameMusic~new("mygame/music"))
```

That is all. What the game says in `musicState` and by `announce` is heard. Without that API:

```
music = .GameMusic~new("mygame/music", sound)
music~start
music~state = .directory~of(("DANGER", 0.7), ("HEALTH", 0.4), ("ENEMIES", 2), ("SPEED", 0.8))
music~event("PICKUP")
music~stop
```

State, all optional, 0 to 1 unless said: DANGER (or TENSION), HEALTH, SPEED (or ENERGY), PROGRESS, ENEMIES (a count),
PLACE (HOME FOREST CAVE RUINS SEA TOWN CASTLE SPACE, or your own in `music~engine~places`), SCENE (TITLE PLAY PAUSED WON
OVER), MOOD (a name: then nothing else counts). Events: WIN LOSE PICKUP HIT LEVEL BOSS, and CATCH RING COIN CRASH WON
OVER, which mean some of those; `music~words` takes more. A word that means nothing is let go.

## The parts

| File | What it is |
|---|---|
| `src/MusicInstruments.cls` | 35 instruments and 18 drums, in fourteen kinds of model. The head of the file says what each kind is |
| `src/MusicTheory.cls` | seven scales, chords, progressions of eight bars with a breath and a close, voice leading |
| `src/MusicMood.cls` | valence, energy, tension; a game's state to them; what they mean: mode, tempo, metre, colour, whether it comes home |
| `src/MusicComposer.cls` | one theme from a seed, told anew in each mood by other instruments; bass, chords, drums; six stings |
| `src/MusicStyle.cls` | six manners of playing: which band, which left hand, which bass, which scales and roads of chords, how much swing |
| `src/MusicClassics.cls` | scores free of rights (Bach's Prelude in C, Pachelbel's Canon, the Ode to Joy), a whole piece in any style, and a performer who leans on the phrase |
| `src/MusicRenderer.cls` | notes to sound: places, a room, levels; and the pack |
| `src/MusicKernel.cls` | every loop that touches every sample, in C through the Foreign Runtime, and the same in ooRexx |
| `src/MusicDesk.cls` | the mixing desk: equaliser, compressor, warmth, width, echo, room, limiter; PLAIN CONCERT STUDIO TAPE CHIP ARENA; a guitar amplifier |
| `src/GameMusic.cls` | plays a pack by the state of a game. It needs none of the others but MusicMood |
| `src/MusicSinger.cls` | words to a tune (`MusicLyric`), how words are said (`MusicWords`), and a singer, which is an option |
| `src/MusicSong.cls` | a song: band, singers, loudness by parts, chords that answer with a voice under a tune; the studio that records it |
| `src/MusicSongs.cls` | the songs there are: LOUDER, a power ballad |
| `src/MusicRecorder.cls` | stands where a loudspeaker stands and writes down what would be heard |

Seven moods: CALM JOURNEY WONDER SORROW STEALTH BATTLE TRIUMPH. All share the key, so any may follow any.

To hear a piece by itself:

```
rexx tools/perform.rex PRELUDE out.wav
rexx tools/perform.rex LOUNGE:CALM:F:23 out.wav 44100 TAPE
```

## A singer

An option. Nothing else here needs it, and no voice is in this package. It takes two things that are fetched from their makers:

1. A DiffSinger voice, unpacked in a folder. Used here: CHiAKi 1.8.3, `Chiaki.zip` from huggingface.co/chiakic/chiaki-diffsinger, 451 MB, SHA-256
   2fe632a2b28c7151422da4b1c9d706477717b1d86bbd69615d5c3c33ad6540b3. Read its terms first: https://chiaki.ch/en/character/chiaki
2. ONNX Runtime 1.17 or later: `onnxruntime-linux-x64-1.29.0.tgz` from github.com/microsoft/onnxruntime/releases (MIT).

```
export MUSIC_VOICE=/voices/Chiaki
export MUSIC_ONNX=/onnxruntime/lib/libonnxruntime.so
export MUSIC_KEEP=work/sung
mkdir -p work/sung
rexx tools/song.rex LOUDER louder.wav
```

Other DiffSinger voices: the singer reads the voice's own settings. `MUSIC_WHO` picks one of several singers in a voice, `MUSIC_VOCODER` is the folder
of a vocoder where the voice brings none, `MUSIC_MOVE=-7` puts the song seven semitones lower. Only CHiAKi has been run.

Without the first two an oboe has the tune. With a voice it must be credited, with its version, where it is used: `singer~name` gives both. By CHiAKi's
terms it may be built into a game; it may not be passed on by itself, nor its weights taken out to train others; who charges players tells its maker.

The voice is not a set of recorded sounds. It is seven trained models: how long each sound lasts, how the pitch moves, how tense and how breathy the
throat is, the spectrum, the sound. `native/musicvoice.c` runs them and knows nothing of singing; the rest is ooRexx: words to sounds (Phonom SLAM, or
`lexicon/songs.tsv`), sounds to notes, a vowel on each beat, manner (`MusicManner`: tension, air, size of the throat). No Python. Two processors sing about
as fast as the song goes; so sing before the game is shipped, not in it. The models throw dice: the same line sung twice differs a little, which is what makes two
of them a choir. `MUSIC_KEEP` keeps each line once sung; `MUSIC_STEMS`, a folder, gets band, voice and voices by themselves.

## What was wrong in 0.1-dev1

Tom Dyer listened, and two parts of CALM were the same. They were: the last phrase was the first again but for a note, and the second
tune was the first an octave down, in every mood; TRIUMPH had two bars of chords twice. Nothing tested for it. Now the second tune
has a theme of its own, each phrase is held against all that were sung before it and made again while it is too like one, and
`tests/theorytest.rex` fails if two are more than half alike. No stroke of an instrument is
exactly the one before it either: the bank holds three of every note that is repeated, each with the finger, felt, bow or stick a little aside.

## How it reacts

- In the same mood: drums and bass come up with the energy at the next two bars (not in a pack that was mixed down).
- To another mood: at the next two bars, which is 3 to 6 seconds.
- When danger jumps and stays for a third of a second: at once, but not twice in twelve seconds. What sounds is cut, an alarm covers the cut, the new mood starts two beats on.
- WIN, LOSE and BOSS have the stage to themselves; the music comes back after them.
- Tension rises in half a second and falls in four; on the border of two moods the one that is on stays.

## The native kernel

`native/musickernel.c` (52 small functions, gcc, libm only) is called through `oorexx_foreign_runtime` 0.22.6. Both have to be found:

```
export REXX_PATH=$PWD/src:$ESTATE/packages/oorexx_foreign_runtime_v0.22.6/rexx
export LD_LIBRARY_PATH=$ESTATE/packages/oorexx_foreign_runtime_v0.22.6/build
```

Where they are not, or on another machine than Linux on x86-64, ooRexx's own kernel does the work: the same sums in the same order, over a
hundred times slower. `say .MusicKernel~current~name` says which it is, `.MusicKernel~whyNot` why. `sh native/build.sh` builds the library again.

| | ooRexx's kernel | native |
|---|---|---|
| a game's music (D, 7, 44100, two channels) | 1966 s, two processes, 0.1-dev2 | 24 s, one process, and the desk besides |
| Bach's Prelude, 129 s | about 20 minutes, two processes, 0.1-dev2 | 5 s |
| all 49 instruments, half a second at 11025 | 8.5 s | 0.07 s |

In a game none of it runs: 0.06 % of one processor, the longest step 4 to 6 ms (`tests/costtest.rex`), without the sound's own reading of a file.

## The desk

Each instrument has a strip (filter, equaliser, compressor, warmth, width, echo), then the nearest walls and the room, then a master for all
with a limiter that sees ahead. Compressors and levels set themselves by the first part they hear and then stay, or the music would change its
loudness every two bars. A pack of layers has the strips only; `mixpack` adds the master. The level is about -19 LUFS for CONCERT and -15 for
STUDIO and TAPE, and no louder on purpose: the first setting gave -8, and there was no life left in it.

## A tune that somebody hummed

```
rexx tools/sketch.rex examples/hum.txt out.wav LOUNGE
```

`src/MusicSketch.cls` reads a tune and taps from a text file (the format is at its head), finds the key if the file does not say it, gives each bar a chord that
holds the notes leaned on, and sets a band to it: PIANO BALLAD LOUNGE FOLK CHIP. The tune keeps its timing and its steps; a last number, 0 to 1, draws it to the clock. Notes
marked ? are asked about and not hidden. Listening to a recording is not done here: that is Muse's part.

`sketch~settled` (the last word SETTLE of the tool) hears it as a musician would: the slide between two notes is no note, a long unsure note outside the key goes into it, the bar begins where
the chords have most to hold, and one line of taps becomes kick, snare, tom and hat by where in the bar each falls. What was sure is not touched, nothing is moved in time, and `changes` says what
was done. It also says when the beat crowds better at another tempo than the one written down.

## The bank of notes

Give the renderer a folder (or `tools/song.rex` a `MUSIC_BANK`) and every note that is made is kept there: pitch, strength, four strokes of each, a few
lengths. What was struck or plucked is cut from the next longer one and let go as a hand would. In a tune `~D5` slides to D5 from the note before it, with no new
stroke; slides are kept as well. It fills as it is used. `MusicRenderer~BANKED` names the models it was made by: change it when they change.

## The amplifiers

MEASURED GLASS TWEED STACK MODERN: `desk~plug("POWERLEFT", "MODERN")`, or in a song `song~amps~powerLeft = "MODERN"`. The player's notes stay as they are.

```
rexx tools/amps.rex amps.wav
```

## Layers or one file

`makepack` gives four layers: with their tails, up to eight voices. They start on the same sample where the sound has
`playTogether` (game-mobile 0.1-dev7). `mixpack` makes one file of them for each two bars: two voices, a smaller folder, for a phone.
Files are given to the sound two bars ahead, and taken from it again 15 seconds after their mood has gone.

The volume is 0.35 at first, which leaves the effects their room; `music~volume` sets it.

## What was tried and put away

- The bow as a loop with friction, and the flute's jet as a loop with a cubic. Measured: the violin jumped to its octave from D5 up,
  and the flute had odd partials only, as a clarinet has. Both are now models of the motion itself; the clarinet's reed loop stayed.
- Strings whose losses were set by one number: two octaves up they had no partials left. The loss is now set from two ring times.

## Tested, and not

`sh run-tests.sh`: pitch, partials and brightness of the models; 54,145 composed notes in six styles in compass, in time and in scale; no phrase a repeat of another in 42 seeds; the class
on a clock of its own and on its thread; faults that must not stop a game.

Tom Dyer listened to 0.1-dev1 and 0.1-dev2: "a good computer midi track", and of the instruments that they were very good. Lane game-mobile
played a 0.1-dev1 pack through Linux's renderer, Java's mixer and Chromium (REQ-00018931): no gaps, tails whole.

NOT tested: whether each sung word can be understood has not been measured, only that the notes are right; nothing has been heard on a phone; the native libraries have been run on
Linux x86-64 only.
