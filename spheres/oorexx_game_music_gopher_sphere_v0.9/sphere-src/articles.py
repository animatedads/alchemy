"""Articles of sphere game-music.  Architecture: Tom Dyer.  Written by: Claude (Opus 5.6).
usage: articles.py PACKAGE_DIR SPHERE_DIR"""
import hashlib, json, pathlib, sys
pkg, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
V, PKG, SP = '0.9', 'oorexx_game_music_v0.1-dev9', 'game-music'
def art(key, title, summary, invariants, procedure, files):
    a = dict(kind='article', id=SP+'.'+key, version=V, sphere=SP, title=title, summary=' '.join(summary.split()), authority='project-artifact',
             invariants=invariants, procedure=procedure, selectors=[],
             provenance=[dict(artifact=PKG, member=m, claim=c, sha256=hashlib.sha256((pkg/m).read_bytes()).hexdigest()) for m, c in files])
    (out/'packs'/SP/'articles'/(a['id']+'.json')).write_text(json.dumps(a, indent=1, ensure_ascii=False)+'\n')
art('start', 'Start here: music that follows the state of a game', '''
Tom Dyer asked for it on 1 January 2027: better models of musical instruments than the estate had, music theory, a mood engine, and a class
that is given game state and makes music to suit it, behind the games API. Package oorexx_game_music 0.1-dev9, lane game-music, coded by
Claude (Opus 5.6). The music is made once, when the game is made: tools/makepack.rex FOLDER KEY SEED writes a pack (WAV files and
pack.txt), tools/mixpack.rex makes of it a small one for a phone. In a game of the gaming API (game-mobile 0.1-dev7), in its setup:
self~musicTo(.GameMusic~new(folder)); musicState and announce are then heard. Elsewhere: .GameMusic~new(folder, sound), start, state = a
directory (DANGER or TENSION, HEALTH, SPEED or ENERGY, PROGRESS, ENEMIES, PLACE, SCENE, MOOD), event(word), stop. examples/StarfallMusic.cls puts
music to Starfall without a change to it; examples/adventure.rex plays a game that is not there and writes the music down.''',
['Whoever hears a fault should say which file and second: Tom Dyer heard in one evening what no measurement had looked for (two parts of CALM the same).',
 'The music is made before the game is played; in the game only the choosing is done. GameMusic.cls needs neither the instruments nor the kernel.',
 'The music asks a game for nothing but MOOD, from its own thread; its EVENT is unguarded and quick. Two threads that wait for each other stop both.',
 'Near misses are no siren: an alarm needs a third of a second of danger, and the next comes twelve seconds later at the soonest.',
 'A word the music does not know is let go and is no error. A state that is not a number is an error, and ends the music, not the game.'],
['rexx tools/makepack.rex work/music D 7 44100 2 1 GAME', 'rexx tools/mixpack.rex work/music mygame/music 22050 1', 'Give your game a musicState that says what it knows; examples/StarfallMusic.cls shows the rest.'],
[('README.md', 'Use, costs, limits, what was not tested.'), ('src/GameMusic.cls', 'The class that follows a game.'), ('examples/StarfallMusic.cls', 'The example.')])
art('instruments', 'The instruments: the kinds of model, and how each was checked', '''
MusicInstruments.cls has 35 instruments and 18 drums. note(name, MIDI, seconds, strength) answers samples of even loudness. Plucked: two
loops of delay a hair apart, losses set from two ring times, the pluck's width and place, a resonant body. Electric guitars: the same string without the body; the amplifier is the desk's (MusicDesk~amp), fitted to a real one by measure. Struck (piano): stiff partials,
each with a fast and a slow decay, a felt that is harder when it is faster. Bars and bells: the partials of the thing itself. Bowed:
Helmholtz's motion, with a slip that is wider under a light bow. Brass: the wave grows steep in the tube (Fubini's solution), so loud is
bright. Clarinet: a reed on a closed tube, measured and tuned. Flute: a jet over an edge out of its middle, breath heard through the tube.
Voices: pulses through the resonances of a vowel. Oboe and saxophone: puffs of a reed through a cone's resonances. Organ: a rank for each partial. Electric piano: a tine beside a magnet. Sound chip: pulses, and a triangle in steps. Drums: skins that drop in pitch, wires, plates. The estate's earlier guitar and drum
renderers (oorexx_guitar_tab_audio, by ChatGPT) work at 8000 and 10000 samples a second by default: nothing above 4 or 5 kHz can be in them.''',
['A model that is right in physics can sound the wrong note: the friction loop of a bow jumped an octave from D5 up. Measure the pitch AND the first partial.',
 'A recurrence for a sine loses itself in nine digits below about 20 Hz at 44100: use the table (MusicDriven~sine).',
 'format(, 0) of a very small number gives an exponent: write format(, 0, 0) before D2C.',
 'Strength must change the partials and not only the level: there is a test for it.'],
['rexx tools/tour.rex tour.wav: each instrument in turn.', 'rexx tools/notes.rex FOLDER 22050 NAME: single notes, soft and loud.', 'rexx tests/instrumenttest.rex'],
[('src/MusicInstruments.cls', 'The models.'), ('tests/instrumenttest.rex', 'Pitch, partials, brightness.'), ('evidence/measured.txt', 'What was measured.')])
art('mood', 'Mood, theory and composing', '''
A mood is three numbers: valence -1 to 1, energy 0 to 1, tension 0 to 1. MusicMoodEngine makes them from the state, moves towards them
(alarm comes in half a second and goes in four) and keeps the mood that is on when two are as near. They set the mode (Ionian for joy, Lydian
where it floats, Dorian, Aeolian, Phrygian for stealth, harmonic minor for battle), the tempo, three or four in a bar, the colour of the
chords, whether the eighth bar comes home, and by nearness which instruments play and how. One theme is made from the seed: steps, a leap to
be known by, lengths. Each mood tells it anew: at half speed when it is quiet, broken up when it is driven, upside down in the third
phrase. MusicStyle.cls has six manners (GAME CLASSICAL BAROQUE LOUNGE FOLK CHIP): another band, left hand, bass, scales and roads of chords, and swing. Voices go the shortest way without running in fifths or octaves.''',
['All moods have one key, so any may follow any at a bar.',
 'With tension from 0.5 the last bar does not come home: the ear waits for the next.',
 'No phrase may be more than half like one sung before it, in any octave: MusicComposer~likeness, and a test.',
 'A tune that never stops is a nuisance: every third round of a quiet mood is without it.'],
['rexx tests/theorytest.rex', 'For another game: put your places into music~engine~places, or make a subclass of MusicMoodEngine with its own targetOf.'],
[('src/MusicMood.cls', 'Mood and state.'), ('src/MusicTheory.cls', 'Scales, chords, voices.'), ('src/MusicComposer.cls', 'The composer.'), ('src/MusicStyle.cls', 'The styles.'), ('src/MusicClassics.cls', 'Old scores, and the performer.')])
art('kernel', 'The kernel and the desk: C through the Foreign Runtime, and ooRexx when it is not there', '''
Tom Dyer's word of 2 January 2027: effects, and "ideal use of some foreign runtimes". MusicKernel.cls has every loop that touches every sample,
twice: MusicKernelNative calls native/libmusickernel.so through oorexx_foreign_runtime 0.22.6 on buffers of binary64 (a MusicTape);
MusicKernelRexx does the same sums on arrays. .MusicKernel~current takes the native one where it can be had; use("REXX") or the environment's
MUSIC_KERNEL chooses. A game's music takes 24 s instead of 1966. MusicDesk.cls is the mixing desk on the same kernel: strip for an
instrument, space for the room, master for the whole; PLAIN CONCERT STUDIO TAPE CHIP ARENA.''',
['A new loop over samples goes into both kernels, and into tests/kerneltest.rex, which holds them to one sound.',
 'A filter or an envelope that hears silence must come to a true 0 (quiet() in musickernel.c): numbers near 1E-308 made the desk five times slower.',
 'The bank: MusicRenderer~new(rate, channels, folder) keeps every note it makes there. When a model sounds otherwise, change MusicRenderer~BANKED, or old notes are played.',
 'An amplifier is the desk\'s, not the guitar\'s: desk~plug(instrument, name); names in MusicDesk~ampNames.',
 'The garbage collector does not see memory of the Foreign Runtime: mark = kernel~mark, work, kernel~sweep(mark).',
 'Never name a method STRING on an object that is used as a stem\'s tail or in text: ooRexx calls it without arguments.',
 'Compressors and levels are set by the first part and kept: a desk that sets itself anew every two bars pumps.',
 'Peaks at full scale are not loudness: the first master gave -8 LUFS. It now aims at a mean strength.'],
['export LD_LIBRARY_PATH to the build folder of the Foreign Runtime and REXX_PATH to its rexx folder.', 'sh native/build.sh', 'rexx tests/kerneltest.rex NEED; rexx tests/desktest.rex'],
[('src/MusicKernel.cls', 'Both kernels.'), ('native/musickernel.c', 'The C.'), ('src/MusicDesk.cls', 'The desk.'), ('tests/kerneltest.rex', 'One sound.'), ('tests/desktest.rex', 'Each effect by measure.')])
art('singer', 'The singer and the song: an option, and whose voice it is', '''
Asked for by Tom Dyer on 2 January 2027. MusicSinger.cls: MusicLyric holds words to a tune (love:G4/.5 louder:E5/1.5,D5/.5), MusicWords how they
are said (lexicon/songs.tsv, else Phonom SLAM), MusicSinger sings them with a DiffSinger voice, which is seven trained models and no set of recorded
sounds. native/musicvoice.c runs the models in ONNX Runtime through the Foreign Runtime; all that knows of singing is ooRexx. MusicSong.cls has the song, chords that
answer with a voice under a tune, and the studio; MusicSongs.cls has LOUDER, a power ballad. tools/song.rex makes the record. Without a voice an instrument has the
tune. The voice used is CHiAKi 1.8.3 (Chiaki.zip, huggingface.co/chiakic/chiaki-diffsinger); Tom Dyer agreed to its terms on 2 January 2027.''',
['The voice is never put into the estate or passed on by itself. Point to its maker\'s page: chiaki.ch/en/character/chiaki.',
 'Credit it with its version wherever it is heard: Vocal: CHiAKi v1.8.3 (DiffSinger). Who charges players tells its maker. No weights are taken out of it.',
 'A vowel falls on the beat; the consonants before it take their time from the note before. A group is a vowel and all up to the next vowel.',
 'HH is a sound of all languages to this voice: its name has no en/ before it.',
 'Sing when the game is made, not while it is played: two processors sing about as fast as the song goes.'],
['MUSIC_VOICE=folder MUSIC_ONNX=libonnxruntime.so MUSIC_KEEP=folder rexx tools/song.rex LOUDER out.wav', 'rexx tests/singertest.rex (with MUSIC_VOICE and MUSIC_ONNX set it sings a line and measures it)'],
[('src/MusicSinger.cls', 'Words, lyric, singer.'), ('src/MusicSong.cls', 'Song, chords, studio.'), ('src/MusicSongs.cls', 'The song.'), ('native/musicvoice.c', 'What runs the models.'), ('README.md', 'What to fetch, and the terms.')])
art('sketch', 'From a hum to a band: the text file between the one who listens and the one who plays', '''
Tom Dyer's idea of 2 January 2027: a person hums and taps the desk, and it becomes music. Muse turns the recording into notes; MusicSketch.cls turns the notes
into music. Between them is a text file: tempo, key (or UNKNOWN), beats, downbeat, tune NOTE:BEATS, KICK SNARE HAT TOM FLOORTOM RIM as BEAT:STRENGTH, drift, reference.
~ is a slide, R a rest, ? not sure. examples/hum.txt is one. tools/sketch.rex FILE OUT.wav MANNER makes the sound; manners PIANO BALLAD LOUNGE FOLK CHIP.''',
['His timing is his: times as played, in decimals, never rounded by the one who listens. tight draws them to the clock later, if he wants it.',
 'What is not sure is marked and asked about, and not passed off as his tune.',
 'The recording is his voice: it stays out of the estate and out of the mailbox.',
 'sketch~settled is the musicology: slides are no notes, the key draws long unsure notes in, the place in the bar makes drums of one sound. What was sure stays.',
 'Many short unsure notes outside the key are not a bad singer: they are the voice between two notes. Look at their length before you correct them.',
 'Measure the tempo; do not write down the one a record is known by. A remix may run at another.',
 'The chords are weighed over the whole tune at once; a note that is not sure counts a third.'],
['rexx tools/sketch.rex examples/hum.txt out.wav LOUNGE', 'rexx tests/sketchtest.rex'],
[('src/MusicSketch.cls', 'The format, at its head; key, chords, band.'), ('examples/hum.txt', 'An example.'), ('tests/sketchtest.rex', 'What is held to.')])
