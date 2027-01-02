/* MusicTheory.cls -- scales, chords, progressions, voice leading.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
   Degrees count from 0 (the tonic) and run on over the octaves; semitones are counted from the tonic. */

::class MusicDice public                 -- chance that is the same for the same seed, on every machine
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-02"
::method init
  expose one two
  use strict arg seed
  one = (seed * 631 + 9973) // 30269
  two = (seed * 37 + 1301) // 30307
  if one == 0 then one = 1
  if two == 0 then two = 1
  do 5
    self~real
  end
::method real                            -- 0 up to 1
  expose one two
  one = one * 171 // 30269
  two = two * 172 // 30307
  return (one / 30269 + two / 30307) // 1
::method upTo                            -- a whole number, 1 to N
  use strict arg n
  return (self~real * n) % 1 + 1
::method word                            -- one of the words
  use strict arg words
  return words~word(self~upTo(words~words))
::method item
  use strict arg list
  return list[self~upTo(list~items)]
::method yes
  use strict arg likely
  return self~real < likely

/*----------------------------------------------------------------------------*/
::class MusicScale public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-02"
::attribute name get
::method names class                     -- from the darkest to the brightest
  return "PHRYGIAN HARMONICMINOR AEOLIAN DORIAN MIXOLYDIAN IONIAN LYDIAN"
::method init
  expose name steps
  use strict arg name
  name = name~upper
  select case name
    when "LYDIAN" then steps = "0 2 4 6 7 9 11"
    when "IONIAN" then steps = "0 2 4 5 7 9 11"
    when "MIXOLYDIAN" then steps = "0 2 4 5 7 9 10"
    when "DORIAN" then steps = "0 2 3 5 7 9 10"
    when "AEOLIAN" then steps = "0 2 3 5 7 8 10"
    when "HARMONICMINOR" then steps = "0 2 3 5 7 8 11"
    when "PHRYGIAN" then steps = "0 1 3 5 7 8 10"
    otherwise raise syntax 93.900 array("There is no scale" name)
  end
::method semitone                        -- of any degree, below 0 too
  expose steps
  use strict arg degree
  octave = floorOf(degree / 7)
  return steps~word(degree - octave * 7 + 1) + octave * 12
::method holds                           -- is this semitone in the scale
  expose steps
  use strict arg semitone
  return steps~wordPos(semitone - floorOf(semitone / 12) * 12) > 0
/* where the music goes to breathe (bar 4), what leads home (bar 7), and the walk between */
::method breath
  expose name
  return "2 6 4 3 6 4 1"~word(wordPos(name, self~class~names))  -- degrees from 0: bII, V, v, IV, bVII, V, II
::method homeward
  expose name
  return "1 4 6 6 6 4 1"~word(wordPos(name, self~class~names))
::method walk                            -- where a chord likes to go; a word said twice is twice as likely
  expose name
  use strict arg from
  select
    when wordPos(name, "IONIAN") > 0 then list = "3 5 5 4 2|4 4 3 6|5 5 3|4 4 1 0|5 3 0 0|3 3 1 4|0"
    when wordPos(name, "LYDIAN") > 0 then list = "1 1 4 5|0 4 5|5 1|4|0 1 1 5|1 1 4 2|0"
    when wordPos(name, "MIXOLYDIAN") > 0 then list = "6 6 3 4|3 4|5|0 6 1|3 0 5|6 3 3|3 3 0"
    when wordPos(name, "DORIAN") > 0 then list = "3 3 6 2|3 6|3 6|0 6 2|3 0|6|2 3 0"
    when wordPos(name, "AEOLIAN") > 0 then list = "5 5 3 6 2|4|5 6 3|6 0 4|5 0|2 6 6 3|2 0 5"
    when wordPos(name, "HARMONICMINOR") > 0 then list = "3 5 3 4|4|5|4 4 0 1|0 5|3 1 4|0"
    otherwise list = "1 1 6 5|0 0 2|1 5|6 0|5|1 6 1|5 0 1"
  end
  do from
    parse var list . "|" list
  end
  parse var list now "|" .
  return now

/*----------------------------------------------------------------------------*/
::class MusicChord public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-02"
::attribute root get                     -- the degree
::attribute tones get                    -- semitones from the tonic, 0 to 11, the root first
::method init                            -- COLOUR: "" a triad, 7, 9 (added, no seventh), SUS
  expose root tones scale
  use strict arg scale, root, colour = ""
  degrees = .array~of(0, 2, 4)
  select case colour
    when "7" then degrees~append(6)
    when "9" then degrees~append(8)
    when "SUS" then degrees[2] = 3
    when "79" then degrees = .array~of(0, 2, 6, 8)          -- the fifth is left to the bass
    otherwise nop
  end
  tones = .array~new
  do d over degrees
    s = scale~semitone(root + d)
    tones~append(s - floorOf(s / 12) * 12)
  end
::method has
  expose tones
  use strict arg semitone
  return tones~hasItem(semitone - floorOf(semitone / 12) * 12)
::method text
  expose root tones
  return root + 1":"tones~makeString("L", " ")

/*----------------------------------------------------------------------------*/
/* Eight bars of chords.  RESOLVES: the last bar is home; else it is left hanging before it. */
::class MusicProgression public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-02"
::attribute chords get
::method init
  expose chords
  use strict arg scale, dice, resolves, colours = "", road = ""
  at = .array~new
  at[1] = 0
  at[2] = dice~word(scale~walk(0))
  at[3] = dice~word(scale~walk(at[2]))
  if at[3] == scale~breath then at[3] = dice~word("0 5")
  at[4] = scale~breath
  at[5] = dice~word("0 5 3")
  if at[5] == at[4] then at[5] = 0
  at[6] = dice~word(scale~walk(at[5]))
  at[7] = scale~homeward
  at[8] = 0
  if \resolves then do
    at[8] = at[7]
    at[7] = dice~word("5 3")
    if at[7] == at[8] then at[7] = 0
  end
  if at[6] == at[7] then at[6] = dice~word("3 5 0")
  if at[6] == at[7] then at[6] = 0
  if road \== "" then do i = 1 to 8
    at[i] = road~word(i)
  end
  /* no two bars are the two bars of another place */
  do pair = 2 to 4
    i = pair * 2 - 1
    do other over "3 5 1 2 0"~subWords
      twice = .false
      do j = 1 to i - 2 by 2
        if at[j] == at[i] & at[j + 1] == at[i + 1] then twice = .true
      end
      if \twice then leave
      if other \= at[i + 1] & other \= at[i - 1] then at[i] = other
    end
  end
  chords = .array~new
  do i = 1 to 8
    colour = ""
    if colours \== "" then if i \= 8 | \resolves | colours == "79" then colour = dice~word(colours)
    if colour == "-" then colour = ""
    chord = .MusicChord~new(scale, at[i], colour)
    /* in a minor key the chord that leads home has its third raised */
    if scale~name == "AEOLIAN" then if at[i] == 4 then if i >= 7 then chord = .MusicChord~new(.MusicScale~new("HARMONICMINOR"), 4, colour)
    chords~append(chord)
  end

/*----------------------------------------------------------------------------*/
/* The notes of one chord after another so that each voice moves as little as it can, and no two
   voices run in fifths or octaves.                                                                */
::class MusicVoices public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-02"
::method init
  expose tonic low high last
  use strict arg tonic, low, high
  last = .nil
::method next                            -- an array of MIDI notes, the lowest first
  expose tonic low high last
  use strict arg chord
  best = .nil; cost = 1E9
  tones = chord~tones
  n = tones~items
  do top = high to high + 12 by 4 until best \== .nil      -- (a wide chord in a narrow place may stand out above)
    do turn = 0 to n - 1
      do base = low to high
        if (base - tonic - tones[turn + 1]) // 12 \= 0 then iterate
        notes = .array~of(base)
        do k = 1 to n - 1
          next = tonic + tones[(turn + k) // n + 1]
          do while next <= notes[k]
            next = next + 12
          end
          do while next - 12 > notes[k]
            next = next - 12
          end
          notes~append(next)
        end
        if notes[n] > top then iterate
        c = self~price(notes)
        if c < cost then do
          cost = c; best = notes
        end
      end
    end
  end
  last = best
  return best
::method price private
  expose low high last
  use strict arg notes
  middle = (low + high) / 2
  c = abs(notes[1] + notes[notes~items] - 2 * middle) * 0.25
  if last == .nil then return c
  n = min(notes~items, last~items)
  do i = 1 to n
    c = c + abs(notes[i] - last[i])
    do j = i + 1 to n
      apart = notes[j] - notes[i]
      if wordPos(apart // 12, "0 7") > 0 then if apart == last[j] - last[i] then if notes[i] \= last[i] then c = c + 7
    end
  end
  return c

::routine floorOf public
  use strict arg x
  n = x % 1
  if n > x then n = n - 1
  return n
