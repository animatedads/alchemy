/* song.rex NAME OUT.wav [DESK] -- a song from MusicSongs.cls, sung if there is a voice.
   MUSIC_VOICE: the folder of a DiffSinger voice.  MUSIC_ONNX: the ONNX Runtime library, libonnxruntime.so.
   MUSIC_WHO: which singer, where the voice has several.  MUSIC_VOCODER: a vocoder's folder, if not the voice's own.
   MUSIC_MOVE: semitones higher, or below 0 lower, to suit the singer.
   MUSIC_BANK: a folder for finished notes: what is there is not made again.
   MUSIC_KEEP: a folder for sung lines, so that they are sung once.  MUSIC_STEMS: a folder for
   band, voice and voices by themselves.  No voice set: an oboe has the tune.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                          */
parse arg name out manner
if out == "" then do
  say "usage: rexx song.rex" .MusicSongs~names "OUT.wav [DESK]"
  exit 2
end
if manner == "" then manner = "ARENA"
began = time("S")
parse source . . me
words = .MusicWords~new(.File~new(me)~absoluteFile~parentFile~parentFile~absolutePath"/lexicon/songs.tsv", env("PHONOM"))
song = .MusicSongs~send(name, words)
if env("MUSIC_MOVE") \== "" then song~move(env("MUSIC_MOVE"))
say "The singer needs MIDI" song~compass
singer = .nil
if env("MUSIC_VOICE") \== "" then do
  singer = .MusicSinger~open(env("MUSIC_VOICE"), env("MUSIC_ONNX"), 0, env("MUSIC_KEEP"), env("MUSIC_WHO"), env("MUSIC_VOCODER"))
  if singer == .nil then do
    say "No singer:" .MusicSinger~whyNot
    exit 1
  end
  say "Vocal:" singer~name "(DiffSinger)"
end
studio = .MusicStudio~new(44100, manner, env("MUSIC_BANK"))
studio~stems = env("MUSIC_STEMS")
sides = studio~record(song, singer, .true)
do line over studio~report
  say "  " line
end
.MusicWave~save(out, 44100, sides[1], sides[2])
say song~title"," song~by"; written:" out "in" (time("S") - began)~format(, 0) "s"
exit 0
env: procedure
  return value(arg(1), , "ENVIRONMENT")
::requires "MusicSongs.cls"
