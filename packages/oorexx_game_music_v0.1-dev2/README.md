# oorexx_game_music 0.1-dev2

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
rexx tools/makepack.rex work/music D 7 44100 2 2 GAME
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
| `src/MusicInstruments.cls` | 31 instruments and 18 drums, in thirteen kinds of model. The head of the file says what each kind is |
| `src/MusicTheory.cls` | seven scales, chords, progressions of eight bars with a breath and a close, voice leading |
| `src/MusicMood.cls` | valence, energy, tension; a game's state to them; what they mean: mode, tempo, metre, colour, whether it comes home |
| `src/MusicComposer.cls` | one theme from a seed, told anew in each mood by other instruments; bass, chords, drums; six stings |
| `src/MusicStyle.cls` | six manners of playing: which band, which left hand, which bass, which scales and roads of chords, how much swing |
| `src/MusicClassics.cls` | scores free of rights (Bach's Prelude in C, Pachelbel's Canon, the Ode to Joy), a whole piece in any style, and a performer who leans on the phrase |
| `src/MusicRenderer.cls` | notes to sound: places, a room, levels; and the pack |
| `src/GameMusic.cls` | plays a pack by the state of a game; `MusicRecorder` writes down what would be heard |

Seven moods: CALM JOURNEY WONDER SORROW STEALTH BATTLE TRIUMPH. All share the key, so any may follow any.

To hear a piece by itself:

```
rexx tools/perform.rex PRELUDE out.wav 44100 notebank 2
rexx tools/perform.rex LOUNGE:CALM:F:23 out.wav 32000 notebank 2
```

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

## What it costs

- In the game: 0.06 % of one processor here, the longest step 4 to 6 ms (`tests/costtest.rex`), without the sound's own reading of a file.
- Making a pack: see `evidence/measured.txt` (0.1-dev1's; three strokes of a note take longer). ooRexx needs about 1 to 6 seconds for a second of one instrument at 44100. It cannot
  be done while a game is played. A kernel in C would change that; there is none yet.
- Size: see `evidence/measured.txt`.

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

Tom Dyer listened to 0.1-dev1: "a good computer midi track". NOT tested: nobody had listened to the styles when this was written. Not played through a real
loudspeaker by GameSound; not on a phone; not in a browser.
