/* notes.rex FOLDER [RATE] [NAME ...] -- three notes of each instrument, soft and loud, as WAV files
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                              */
parse arg folder rate names
if folder == "" then do
  say "usage: rexx notes.rex FOLDER [RATE] [NAME ...]"
  exit 2
end
if rate == "" then rate = 44100
call SysMkDir folder
band = .MusicInstruments~new(rate)
where = .MusicRange~new
if names == "" then names = band~names~makeString("L", " ")
do name over names~subWords
  notes = "0"
  if \band~isDrum(name) then notes = where~low(name) where~middle(name) where~high(name)
  do midi over notes~subWords
    do strength over .array~of(0.4, 0.9)
      call time "R"
      a = band~note(name, midi, 1.5, strength)
      say name~left(13) midi~right(3) strength a~items~right(7) "samples in" time("E")~format(3, 2) "s"
      .MusicWave~save(folder"/"name"_"midi"_"strength".wav", rate, a)
    end
  end
end
::requires "MusicInstruments.cls"
::requires "MusicWave.cls"
