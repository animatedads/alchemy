/* testpack.cls -- a pack whose sounds are twenty samples of silence, and its removal.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                       */
::routine makeTestPack public
  use strict arg folder, rate
  composer = .MusicComposer~new("D", 3)
  lines = .array~of("musicpack 1")
  silence = .MusicKernel~current~tape(20)
  do name over .MusicMood~names~subWords
    p = composer~piece(name); m = p~mood
    lines~append("mood" name m~valence m~energy m~tension p~tempo p~beats p~seconds p~SEGMENTS p~scale~name)
    do layer over .array~of("DRUMS 1", "BASS 1", "CHORDS 1", "TUNE 1", "TUNE 2")
      parse var layer what variant
      do segment = 1 to 4
        if p~layer(what, variant, segment)~items == 0 then iterate
        file = name"_"what"_"variant"_"segment".wav"
        .MusicWave~save(folder"/"file, rate, silence)
        lines~append("layer" name what variant segment file)
      end
    end
  end
  do name over composer~stingNames~subWords
    .MusicWave~save(folder"/STING_"name".wav", rate, silence)
    lines~append("sting" name "STING_"name".wav 2")
  end
  out = .Stream~new(folder"/pack.txt")
  out~open("write replace"); out~arrayOut(lines); out~close

::routine dropFolder public
  use strict arg folder
  call SysFileTree folder"/*", "F.", "FO"
  do i = 1 to f.0
    call SysFileDelete f.i
  end
  call SysRmDir folder
::requires "MusicComposer.cls"
::requires "MusicWave.cls"
