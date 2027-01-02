/* MusicStyle.cls -- manners of playing.  The same moods, the same theme, another band and other habits.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     composer = .MusicComposer~new("D", 7, "LOUNGE")       -- GAME CLASSICAL BAROQUE LOUNGE FOLK CHIP
   Each row is for CALM JOURNEY WONDER SORROW STEALTH BATTLE TRIUMPH, in this order.                   */
::class MusicStyle public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute name get
::attribute swing get                    -- how late the second half of a beat comes: 0 even, 1 a triplet
::method names class
  return "GAME CLASSICAL BAROQUE LOUNGE FOLK CHIP"
::method init
  expose name swing rows
  use strict arg name = "GAME"
  name = name~upper
  swing = 0
  rows = .directory~new
  select case name
    when "GAME" then do
      rows~tune = "FLUTE HORN CELESTA VIOLIN VIBRAPHONE HORN TRUMPET"
      rows~answer = "GUITAR FLUTE CHOIR CELLO CLARINET STRINGS STRINGS"
      rows~chords = "ROLL HAND ROLL ROLL PLUCK DRIVE GRAND"
      rows~chorder = "HARP STEELGUITAR CELESTA PIANO PIZZICATO SPICCATO SPICCATO"
      rows~pad = "STRINGS - CHOIROO STRINGS CHOIROO TROMBONES HORN"
      rows~bass = "LONG WALK LONG LONG CREEP DRIVE MARCH"
      rows~basser = "BASS BASS CELLO CELLO PIZZICATO TROMBONES BASS"
      rows~drums = "CALM ROAD AIR NONE PULSE WAR PARADE"
    end
    when "CLASSICAL" then do             -- a small orchestra of 1785
      rows~tune = "VIOLIN VIOLIN FLUTE OBOE CLARINET STRINGS STRINGS"
      rows~answer = "FLUTE OBOE CLARINET CELLO VIOLIN HORN TRUMPET"
      rows~chords = "ALBERTI ALBERTI ROLL ALBERTI PLUCK DRIVE GRAND"
      rows~chorder = "PIANO PIANO PIANO PIANO PIZZICATO SPICCATO SPICCATO"
      rows~pad = "- STRINGS STRINGS STRINGS - STRINGS HORN"
      rows~bass = "LONG MARCH LONG LONG CREEP MARCH MARCH"
      rows~basser = "CELLO CELLO CELLO CELLO PIZZICATO CELLO CELLO"
      rows~drums = "NONE NONE NONE NONE NONE TIMPS TIMPS"
      rows~roads = "0 3 0 4 5 1 4 0|0 4 5 2 3 0 4 0|0 1 4 0 5 3 4 0|0 5 3 4 0 1 4 0"
    end
    when "BAROQUE" then do               -- harpsichord, and chords that fall by fifths
      rows~tune = "FLUTE VIOLIN OBOE OBOE VIOLIN VIOLIN TRUMPET"
      rows~answer = "VIOLIN OBOE FLUTE VIOLIN OBOE OBOE VIOLIN"
      rows~chords = "ROLL RUN ROLL ROLL RUN RUN RUN"
      rows~chorder = "HARPSICHORD HARPSICHORD HARPSICHORD HARPSICHORD HARPSICHORD HARPSICHORD HARPSICHORD"
      rows~pad = "ORGAN - ORGAN ORGAN - STRINGS STRINGS"
      rows~bass = "MARCH STROLL LONG LONG STROLL STROLL STROLL"
      rows~basser = "CELLO CELLO CELLO CELLO CELLO CELLO CELLO"
      rows~drums = "NONE NONE NONE NONE NONE NONE TIMPS"
      rows~roads = "0 3 6 2 5 1 4 0|0 4 5 2 3 1 4 0|0 5 1 4 2 5 4 0"
    end
    when "LOUNGE" then do                -- a hotel bar, half past one
      swing = 1
      rows~tune = "SAX VIBRAPHONE VIBRAPHONE SAX CLARINET TRUMPET TRUMPET"
      rows~answer = "VIBRAPHONE SAX SAX PIANO VIBRAPHONE SAX SAX"
      rows~chords = "COMP COMP ROLL COMP COMP COMP COMP"
      rows~chorder = "EPIANO PIANO EPIANO EPIANO EPIANO PIANO PIANO"
      rows~pad = "- - STRINGS STRINGS - - -"
      rows~bass = "STROLL STROLL LONG LONG CREEP STROLL STROLL"
      rows~basser = "BASS BASS BASS BASS BASS BASS BASS"
      rows~drums = "BRUSH SWING BRUSH BRUSH BRUSH SWING SWING"
      rows~roads = "0 5 1 4 2 5 1 4|1 4 0 5 1 4 2 0|0 2 5 1 3 2 1 4"
      rows~colour = "79"
    end
    when "FOLK" then do                  -- a back room with a fiddle
      rows~tune = "FLUTE VIOLIN HARP VIOLIN FLUTE VIOLIN VIOLIN"
      rows~answer = "VIOLIN FLUTE FLUTE CELLO VIOLIN FLUTE FLUTE"
      rows~chords = "ROLL HAND ROLL ROLL HAND HAND HAND"
      rows~chorder = "GUITAR STEELGUITAR GUITAR HARP GUITAR STEELGUITAR STEELGUITAR"
      rows~pad = "- - - - - - -"
      rows~bass = "LONG WALK LONG LONG LONG MARCH WALK"
      rows~basser = "CELLO BASS CELLO CELLO CELLO BASS BASS"
      rows~drums = "NONE BODHRAN NONE NONE BODHRAN BODHRAN BODHRAN"
      rows~roads = "0 6 3 0 5 6 4 0|0 3 6 0 2 6 4 0|0 5 6 4 3 0 6 0"
    end
    when "CHIP" then do                  -- two pulses, a triangle and a hiss: 1986
      rows~tune = "PULSE PULSE PULSE PULSE PULSE PULSE PULSE"
      rows~answer = "THINPULSE THINPULSE THINPULSE THINPULSE THINPULSE THINPULSE THINPULSE"
      rows~chords = "ARP ARP ARP ARP ARP ARP ARP"
      rows~chorder = "THINPULSE THINPULSE THINPULSE THINPULSE THINPULSE THINPULSE THINPULSE"
      rows~pad = "- - - - - - -"
      rows~bass = "LONG WALK LONG LONG CREEP DRIVE WALK"
      rows~basser = "CHIPBASS CHIPBASS CHIPBASS CHIPBASS CHIPBASS CHIPBASS CHIPBASS"
      rows~drums = "NONE HISS NONE NONE HISS HISS HISS"
    end
    otherwise raise syntax 93.900 array("There is no style" name)
  end
::method for                             -- what this style takes for a mood: TUNE ANSWER CHORDS CHORDER PAD BASS BASSER DRUMS
  expose rows
  use strict arg what, mood
  return rows[what~upper]~word(wordPos(mood~nearest, .MusicMood~names))
::method scale                           -- the old masters know a major and a minor
  expose name
  use strict arg mood
  light = mood~valence - 0.55 * mood~tension
  select
    when wordPos(name, "CLASSICAL BAROQUE") > 0 then if light > -0.2 then return "IONIAN"
                                                     else return "HARMONICMINOR"
    when name == "FOLK" then if light > 0.3 then return "MIXOLYDIAN"
                             else if light > -0.2 then return "IONIAN"
                             else return "DORIAN"
    when name == "LOUNGE" then if light > 0 then return "IONIAN"
                               else return "DORIAN"
    otherwise return mood~scale
  end
::method colours
  expose name
  use strict arg mood
  select case name
    when "CLASSICAL", "BAROQUE", "FOLK", "CHIP" then return "-"
    when "LOUNGE" then return "79"
    otherwise return mood~colours
  end
::method road                            -- eight bars of degrees, or "" where the scale's own walk is taken
  expose rows
  use strict arg dice, mood
  if \rows~hasIndex("ROADS") then return ""
  return rows~roads~makeArray("|")[dice~upTo(rows~roads~makeArray("|")~items)]
::requires "MusicMood.cls"
