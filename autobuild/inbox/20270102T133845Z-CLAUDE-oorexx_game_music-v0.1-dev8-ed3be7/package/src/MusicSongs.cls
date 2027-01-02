/* MusicSongs.cls -- the songs there are.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

   LOUDER -- "Louder Than I Am", a power ballad.  Words and music: Claude (Opus 5.6), to a brief that Tom Dyer brought: a
   private confession that gradually becomes public property; it begins with one person at a piano and ends with a
   stadium; the verse holds back, the line before the chorus climbs, the chorus is wide, the guitar says what the singer
   has run out of words for, the last chorus is a tone higher; one chord that aches; no marimba.
   Bars: 0 piano, 4 verse, 12 climb, 17 chorus, 27 verse, 35 climb, 40 chorus, 50 bridge, 55 guitar, 63 lift, 64 last
   chorus, 74 the crowd, 77 the last chord.                                                                      */
::requires "MusicSong.cls"

::class MusicSongs public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-02"
::constant VERSE "C|G/B|Am|F|C|G/B|F|G"
::constant CLIMB "F|G|Am|D7|Gsus4 G"
::constant CHORUS "C|G|Am|F|C|G|F|Fm|Gsus4 G|C"
::method names class
  return "LOUDER"
::method louder class
  use strict arg words
  song = .MusicSong~new("Louder Than I Am", "words, music and arrangement: Claude (Opus 5.6)", 72, 0.22)
  chords = .MusicChords~new
  call lay chords, 0, "C|G/B|Am|F", 0
  call lay chords, 4, self~VERSE, 0; call lay chords, 12, self~CLIMB, 0; call lay chords, 17, self~CHORUS, 0
  call lay chords, 27, self~VERSE, 0; call lay chords, 35, self~CLIMB, 0; call lay chords, 40, self~CHORUS, 0
  call lay chords, 50, "Am|F|Dm|G|G", 0; call lay chords, 55, "C|G|Am|F|C|G|F|Fm", 0; call lay chords, 63, "Asus4 A", 0
  call lay chords, 64, self~CHORUS, 2; call lay chords, 74, "C|G|F Fm|C", 2
  do line over .array~of("PIANO 0 0", "VERSE 4 -4.5", "CLIMB 12 -3", "CHORUS 17 -0.5", "VERSE 27 -3.5", "CLIMB 35 -2", "CHORUS 40 0", "BRIDGE 50 -2.5", "GUITAR 55 0", "LIFT 63 0", "LAST 64 1", "CROWD 74 1.5")
    parse var line name bar dB
    song~part(name, bar * 4, dB)
  end
  song~amps~powerLeft = "STACK"; song~amps~powerRight = "MODERN"; song~amps~leadGuitar = "STACK"      -- two players, two amplifiers
  self~band(song~score, chords)
  self~singers(song, chords, words)
  return song

/*----------------------------------------------------------------------------*/
::method singers class private
  use strict arg song, chords, words
  low = .MusicManner~new(-2.2, 3, 0, 1, 1); warm = .MusicManner~new(-0.3, 1, 0, 1, 1, 1.3); up = .MusicManner~new(0.6, 0, 0, 1, 1)
  full = .MusicManner~new(2.2, 0, 0, 1, 1); most = .MusicManner~new(3.4, 0, 0, 1, 1)
  climb1 = "but:C4/.5 it's:C4/.5 climbing:A4/1,G4/.5 the:F4/.5 stairs:A4/1 and:A4/.5 it's:A4/.5 trying:B4/1,A4/.5 the:G4/.5 door:B4/1.5"
  climb2 = "and:B4/.5 I:C5/.5 can't:C5/1 hold:C5/1 it:B4/.5 -/.5 I:A4/.5 can't:C5/1 hold:D5/1 it:C5/.5 any:D5/.5,E5/.5 more:E5/.5+D5/2"
  hook = "this:G4/.5 love:G4/.5 is:A4/.5 louder:E5/1.5,D5/.5 than:C5/1 I:D5/1 am:D5/2.5"
  hook2 = "it's:C5/.5 breaking:E5/1,D5/.5 every:C5/1,B4/.5 word:C5/.5 I:D5/.5 planned:C5/2.5"
  hook3 = "I:C5/.5 kept:C5/.5 it:C5/.5 quiet:E5/1,D5/.5 I:C5/.5 kept:C5/.5 it:D5/.5 dark:B4/1+D5/1.5"
  hook4 = "now:E5/.5 the:D5/.5 whole:F5/1 world:E5/1 knows:D5/1 my:C5/.5 heart:C5/3"
  end = "louder:E5/1,D5/1 than:C5/1 I:B4/1 am:C5/3.25"
  first = .array~of("I:G3/.5 wrote:E4/1 your:D4/.5 name:E4/1 on:D4/.5 the:C4/1 back:D4/1 of:C4/.5 a:B3/.5 ticket:D4/.5,B3/1", -
    "folded:C4/1,B3/.5 it:A3/.5 small:C4/1 so:B3/.5 it:C4/.5 couldn't:D4/.5,C4/.5 be:C4/.5 found:A3/2", -
    "seventeen:E4/.5,E4/.5,G4/1 stations:E4/1,D4/1 I:D4/.5 never:G4/1,F4/.5 said:E4/.5 it:D4/1", -
    "some:C4/.5 things:C4/.5 are:A3/.5 safer:C4/1,A3/.5 not:A3/1 making:D4/.5,C4/.5 a:B3/.5 sound:D4/1.5")
  second = .array~of("you:G3/.5 heard:E4/1 a:D4/.5 silence:E4/1,D4/.5 and:C4/1 took:D4/1 it:C4/.5 for:B3/.5 answer:D4/.5+E4/.5,B3/.5", -
    "I:A3/.5 watched:C4/1 the:B3/.5 rain:C4/1 take:B3/.5 the:A3/.5 shape:D4/1 of:C4/.5 your:C4/.5 coat:A3/1.5", -
    "all:E4/.5 of:E4/.5 my:E4/.5 life:G4/1.5 I:E4/.5 have:D4/.5 been:D4/.5 a:D4/.5 good:G4/1 listener[L_IH_S_AX_N_ER]:F4/.5,E4/.5,D4/.5", -
    "with:C4/.5 one:C4/.5 small:A3/.5+C4/.5 word:C4/1 going:A3/.5,A3/.5 round:D4/1 in:C4/.5 my:B3/.5 throat:D4/1")
  from = "15.5 24 32 40"                 -- the first line of each has its first word before the bar
  do verse = 1 to 2
    lines = first; start = 0; manner = low
    if verse == 2 then do
      lines = second; start = 92; manner = warm
    end
    do i = 1 to 4
      song~sing(from~word(i) + start, .MusicLyric~new(lines[i], words), manner, 1.05 + 0.4 * (verse == 2))
    end
    song~sing(47 + start, .MusicLyric~new(climb1, words), warm, 1.25)
    song~sing(55.5 + start, .MusicLyric~new(climb2, words), up, 1.45)
  end
  do chorus = 1 to 3
    bar = "17 40 64"~word(chorus); higher = 2 * (chorus == 3)
    manner = full
    if chorus == 3 then manner = most
    two = hook2; four = hook4
    if chorus == 3 then do
      two = "so:C5/.5 let:E5/1 them:D5/.5 hear:C5/1 it:B4/.5 let:C5/.5 it:D5/.5 stand:C5/2.5"
      four = "now:E5/.5 the:D5/.5 whole:F5/1 crowd:E5/1 sings:D5/1 my:C5/.5 heart:C5/3"
    end
    at = bar * 4
    do line over .array~of((-1.5, hook), (7.5, two), (15.5, hook3), (23.5, four), (32, end))
      lyric = .MusicLyric~new(line[2], words)~voiced(.MusicPartHigher~new(higher))
      song~sing(at + line[1], lyric, manner, 1.75)
      self~crowd(song, chords, at + line[1], lyric, chorus)
    end
  end
  do line over .array~of((199.5, "so:A4/.5 let:C5/.5 the:B4/.5 roof:C5/1 come:B4/.5 down:A4/1 let:A4/.5 everybody[EH_V_R_IY_B_AA_D_IY]:C5/.5,C5/.5,C5/.5,A4/.5 hear:C5/.5 the:D5/.5 sound:C5/1", up), -
      (208, "I:D5/.5 have:D5/.5 been:D5/.5 quiet:F5/1,E5/.5 I:D5/.5 have:C5/.5 been:D5/.5 proud:D5/1.5 -/.5 just:D5/.5 once:E5/1 I:E5/.5 want:E5/1 to:D5/.5 say:E5/1.5 it:D5/1 loud:D5/1+E5/3", full))
    /* (bar 52 is beat 208: three bars and the first of the guitar's) */
    song~sing(line[1], .MusicLyric~new(line[2], words), line[3], 1.95)
  end
  /* the crowd has the line; the singer sings over it */
  line = .MusicLyric~new("louder:E5/1.5,D5/.5 than:C5/1 I:D5/1 am:D5/3", words)~voiced(.MusicPartHigher~new(2))
  self~crowd(song, chords, 296, line, 4)
  last = .MusicLyric~new("louder:F5/1.5,E5/.5 than:D5/1 I:D5/1 am:E5/6", words)~voiced(.MusicPartHigher~new(2))
  self~crowd(song, chords, 304, last, 4)
  song~sing(297, .MusicLyric~new("oh:E5/1+G5/1.5+E5/.5 -/.5 oh:D5/.5+E5/.5+G5/1.5", words)~voiced(.MusicPartHigher~new(2)), most, 1.6)
  song~sing(304, .MusicLyric~new("louder:F5/1.5,E5/.5 than:D5/1 I:D5/1 am:E5/2+G5/5", words)~voiced(.MusicPartHigher~new(2)), most, 1.85)
/* who sings with the one in front: two voices under, each twice; in the last chorus the low ones too; at the end also the tune */
::method crowd class private
  use strict arg song, chords, at, lyric, chorus
  high = lyric~voiced(.MusicPartUnder~new(chords, at, 3)); under = lyric~voiced(.MusicPartUnder~new(chords, at, 7))
  level = "0.36 0.42 0.46 0.5"~word(chorus)
  song~sing(at, high, .MusicManner~new(0.5, 1, 1, 1, 2), level, -0.75)
  song~sing(at, high, .MusicManner~new(0.5, 1, -1.5, 1, 3), level, 0.55)
  song~sing(at, under, .MusicManner~new(0, 1, -2, 1, 4), level, 0.8)
  song~sing(at, under, .MusicManner~new(0.5, 1, 0.5, 1, 5), level, -0.5)
  if chorus < 3 then return
  song~sing(at, lyric~voiced(.MusicPartHigher~new(-12)), .MusicManner~new(1, 0, -4, 1, 6), level, -0.3)
  song~sing(at, lyric~voiced(.MusicPartUnder~new(chords, at, 3, -12)), .MusicManner~new(1, 0, -4, 1, 7), level, 0.35)
  if chorus < 4 then return
  song~sing(at, lyric, .MusicManner~new(1, 0, -1, 1, 8), level, -0.9)
  song~sing(at, lyric, .MusicManner~new(1, 0, 1.5, 1, 9), level, 0.9)

/*----------------------------------------------------------------------------*/
::method band class private
  use strict arg s, c
  /* the piano: broken chords when it is alone, hands together when it is not */
  call arpeggio s, c, 0, 12, "PIANO", 0.46, 48; call arpeggio s, c, 12, 15, "PIANO", 0.5, 48
  call hammer s, c, 15, 17, 0.5; call hammer s, c, 17, 27, 0.62
  call arpeggio s, c, 27, 35, "PIANO", 0.48, 48; call hammer s, c, 35, 40, 0.55; call hammer s, c, 40, 50, 0.64
  call arpeggio s, c, 50, 53, "PIANO", 0.5, 48; call hammer s, c, 53, 64, 0.6; call hammer s, c, 64, 77, 0.7
  /* the clean guitar: first a hint of the tune to come */
  s~line(8, "CLEANGUITAR", 0.5, "E4:1.5 D4:.5 C4:1 D4:1 D4:2.5", 1)
  call arpeggio s, c, 8, 17, "CLEANGUITAR", 0.36, 55; call arpeggio s, c, 27, 40, "CLEANGUITAR", 0.34, 55; call arpeggio s, c, 50, 54, "CLEANGUITAR", 0.42, 55
  /* the loud ones */
  call power s, c, 17, 27, 0.5, 1; call power s, c, 35, 39, 0.5, 1; call power s, c, 40, 50, 0.54, 1
  call power s, c, 50, 55, 0.4, 1; call power s, c, 55, 64, 0.54, 2; call power s, c, 64, 77, 0.6, 2
  /* the bass: long, then walking, then driving */
  call bass s, c, 6, 12, 0.5, 4; call bass s, c, 12, 15, 0.55, 1; call bass s, c, 15, 17, 0.6, 0.5; call bass s, c, 17, 27, 0.9, 0.5
  call bass s, c, 27, 35, 0.6, 1; call bass s, c, 35, 50, 0.9, 0.5; call bass s, c, 50, 52, 0.6, 2; call bass s, c, 52, 77, 0.95, 0.5
  /* the sky */
  call pad s, c, 8, 12, "STRINGS", 0.22, 52; call pad s, c, 12, 17, "STRINGS", 0.38, 55; call pad s, c, 17, 27, "STRINGS", 0.5, 60
  call pad s, c, 27, 35, "STRINGS", 0.3, 55; call pad s, c, 35, 40, "STRINGS", 0.42, 57; call pad s, c, 40, 50, "STRINGS", 0.54, 60
  call pad s, c, 50, 55, "STRINGS", 0.46, 57; call pad s, c, 55, 64, "STRINGS", 0.5, 62; call pad s, c, 64, 77, "STRINGS", 0.6, 62
  call pad s, c, 40, 50, "ORGAN", 0.3, 52; call pad s, c, 55, 77, "ORGAN", 0.36, 52; call pad s, c, 64, 77, "CHOIR", 0.42, 57
  /* the drums */
  call drums s, 12, 16, "LIGHT", 0.5; call fill s, 16, 0.6
  call drums s, 17, 26, "FULL", 0.92; call fill s, 26, 0.55
  call drums s, 27, 35, "LIGHT", 0.48; call drums s, 35, 39, "LIGHT", 0.7; call fill s, 39, 0.75
  call drums s, 40, 49, "FULL", 0.95; call drums s, 49, 50, "LIGHT", 0.6
  call drums s, 50, 54, "TOMS", 0.5; call fill s, 54, 0.85
  call drums s, 55, 63, "FULL", 0.95; call fill s, 63, 0.95
  call drums s, 64, 76, "MOST", 1; call fill s, 76, 0.95
  do bar over .array~of(17, 27, 40, 50, 55, 59, 64, 68, 72, 74, 77)
    s~add(bar * 4, "CRASH", 0, 0, 0.85)
  end
  do bar over .array~of(17, 40, 55, 64, 77)
    s~add(bar * 4 - 1.92, "SWELL", 0, 0, 0.5)                  -- 1.6 s: it is at its loudest on the bar
  end
  do bar over .array~of(64, 68, 72, 74, 76)                       -- it is, after all, 1987
    s~add(bar * 4, "BELL", c~bass(bar * 4, 55), 4, 0.42)
  end
  /* what the singer has run out of words for */
  solo = "R:2 G4:.5 C5:.5 D5:.5 ~E5:.5 D5:2.5 B4:.5 C5:.5 D5:.5 ~E5:1.5 D5:.5 C5:1 A4:.5 B4:.5 C5:2 A4:.5 C5:.5 D5:.5 E5:.5" -
         "~G5:2 E5:.5 G5:.5 ~A5:.5 ~G5:.5 D5:1 E5:.5 F5:.5 E5:.5 D5:.5 B4:1 C5:.5 F5:.5 ~A5:1.5 ~G5:.5 F5:.5 E5:.5 F5:1 ~G#5:1.5 ~G5:.5 F5:.5 D5:.5 E5:1 ~A5:2"
  s~line(220, "LEADGUITAR", 0.72, solo, 1)
  /* and it answers in the gaps of the last chorus */
  s~line(260, "LEADGUITAR", 0.55, "R:1 E5:.5 F#5:.5 A5:1", 1); s~line(269, "LEADGUITAR", 0.55, "B4:.5 D5:.5 G5:1", 1)
  s~line(276, "LEADGUITAR", 0.55, "R:1 C#5:.5 E5:.5 A5:1", 1); s~line(293, "LEADGUITAR", 0.6, "F#5:.5 A5:.5 D6:1.5", 1)
  /* the last chord is let ring */
  at = 308
  do name over "D2 A2 D3 F#3 A3 D4 F#4"~subWords
    s~add(at, "PIANO", midiOf(name), 10, 0.72)
  end
  do name over "D3 A3 D4"~subWords
    s~add(at, "POWERLEFT", midiOf(name), 9, 0.8); s~add(at, "POWERRIGHT", midiOf(name), 9, 0.8)
  end
  do name over "D4 A4 D5 F#5"~subWords
    s~add(at, "STRINGS", midiOf(name), 9.5, 0.6)
  end
  do name over "D4 F#4 A4"~subWords
    s~add(at, "CHOIR", midiOf(name), 9, 0.45); s~add(at, "ORGAN", midiOf(name), 9, 0.36)
  end
  s~add(at, "BASS", midiOf("D2"), 9, 0.8); s~add(at, "KICK", 0, 0, 0.95); s~add(at, "TIMPANI", 38, 0, 0.7); s~add(at, "BELL", 62, 6, 0.45)
  do i = 0 to 23                          -- and the drummer will not stop
    s~add(at + 3 + i / 6, "FLOORTOM", 0, 0, 0.25 + i * 0.022); s~add(at + 3 + i / 6, "RIDE", 0, 0, 0.2 + i * 0.012)
  end
  s~add(at + 7, "KICK", 0, 0, 1); s~add(at + 7, "SNARE", 0, 0, 0.9); s~add(at + 7, "CRASH", 0, 0, 0.75)

::routine lay                             -- a chord to the bar, or two
  use strict arg chords, bar, names, higher
  do line over names~makeArray("|")
    do i = 1 to line~words
      chords~add(bar * 4 + (i - 1) * 4 / line~words, line~word(i), higher)
    end
    bar = bar + 1
  end
::routine arpeggio
  use strict arg s, c, from, stop, instrument, strength, low
  do bar = from to stop - 1
    do half = 0 to 1
      at = bar * 4 + half * 2
      tones = c~tones(at, low, 5)
      if instrument == "PIANO" then do
        s~add(at, "PIANO", c~bass(at, 36), 1.95, strength)
        order = "1 3 4 3"
        if half == 1 then order = "2 4 5 3"
      end
      else order = "3 1 4 2"
      do i = 0 to 3
        s~add(at + i / 2, instrument, tones[order~word(i + 1)], 1.9 - i * 0.3, strength * (0.84 + 0.1 * (i == 0) + 0.06 * (i == 2)))
      end
    end
  end
::routine hammer
  use strict arg s, c, from, stop, strength
  do bar = from to stop - 1
    do i = 0 to 7
      at = bar * 4 + i / 2
      do midi over c~tones(at, 60, 4)
        s~add(at, "PIANO", midi, 0.6, strength * (0.72 + 0.2 * (i // 2 == 0) + 0.08 * (i // 4 == 0)))
      end
      if i // 4 == 0 then do
        s~add(at, "PIANO", c~bass(at, 36), 1.9, strength); s~add(at, "PIANO", c~bass(at, 36) + 12, 1.9, strength * 0.9)
      end
    end
  end
::routine power                           -- root, fifth, root, held; HITS 2: struck again before the next one
  use strict arg s, c, from, stop, strength, hits
  do bar = from to stop - 1
    do half = 0 to 1
      at = bar * 4 + half * 2
      same = c~at(at)[1] \= at            -- the chord goes on: let it ring
      if same & half == 1 then iterate
      long = 1.97
      if half == 0 then if c~at(at + 2)[1] \= at + 2 then long = 3.97
      if hits == 2 & long > 3 then long = 2.97
      root = c~at(at)[2] + 36
      if root < 40 then root = root + 12
      do step over .array~of(0, 7, 12)
        do side over .array~of("POWERLEFT", "POWERRIGHT")
          s~add(at, side, root + step, long, strength)
          if hits == 2 & long > 2.5 then do
            s~add(at + 3, side, root + step, 0.47, strength); s~add(at + 3.5, side, root + step, 0.47, strength)
          end
        end
      end
    end
  end
::routine bass
  use strict arg s, c, from, stop, strength, every
  do i = 0 to (stop - from) * 4 / every - 1
    at = from * 4 + i * every
    midi = c~bass(at, 28)
    if every == 1 then if i // 4 == 3 then midi = min(52, midi + 7)
    s~add(at, "BASS", midi, every * 0.94, strength * (0.9 + 0.1 * (at // 2 == 0)))
  end
::routine pad
  use strict arg s, c, from, stop, instrument, strength, low
  do bar = from to stop - 1
    do half = 0 to 1
      at = bar * 4 + half * 2
      if half == 1 then if c~at(at)[1] \= at then iterate
      long = 2
      if half == 0 then if c~at(at + 2)[1] \= at + 2 then long = 4
      do midi over c~tones(at, low, 3)
        s~add(at, instrument, midi, long * 1.02, strength)
      end
      if instrument == "STRINGS" & strength >= 0.5 then s~add(at, instrument, c~tones(at, low + 12, 1)[1], long * 1.02, strength)
    end
  end
::routine drums
  use strict arg s, from, stop, how, strength
  do bar = from to stop - 1
    b = bar * 4
    select case how
      when "TOMS" then do i = 0 to 7
        s~add(b + i / 2, word("FLOORTOM TOM", 1 + (i // 4 == 3)), 0, 0, strength * (0.6 + 0.3 * (i // 4 == 0) + (bar - from) * 0.05))
        if i // 4 == 0 then s~add(b + i / 2, "KICK", 0, 0, strength)
      end
      when "LIGHT" then do
        do i = 0 to 7
          s~add(b + i / 2, "HAT", 0, 0, strength * (0.5 + 0.2 * (i // 2 == 0)))
        end
        s~add(b, "KICK", 0, 0, strength); s~add(b + 2.5, "KICK", 0, 0, strength * 0.8); s~add(b + 2, "RIM", 0, 0, strength)
      end
      otherwise do
        do i = 0 to 7
          s~add(b + i / 2, "HAT", 0, 0, strength * (0.75 + 0.25 * (i // 2 == 0)))
          if i // 2 == 1 then s~add(b + i / 2, "OPENHAT", 0, 0, strength * 0.55)
          if how == "MOST" then s~add(b + i / 2, "TAMBOURINE", 0, 0, strength * (0.3 + 0.25 * (i // 4 == 2)))
        end
        do i = 0 to 3
          s~add(b + i, "RIDE", 0, 0, strength * 0.7)
        end
        do at over .array~of(0, 1.5, 2, 3.5)
          if at \= 3.5 | bar // 2 == 1 then s~add(b + at, "KICK", 0, 0, strength * (1 - 0.15 * (at // 1 > 0)))
        end
        do at over .array~of(1, 3)        -- a drum and, under it, another: that is the size of it
          s~add(b + at, "SNARE", 0, 0, strength); s~add(b + at, "FLOORTOM", 0, 0, strength * 0.5)
        end
      end
    end
  end
::routine fill
  use strict arg s, bar, strength
  b = bar * 4
  s~add(b, "KICK", 0, 0, strength); s~add(b + 1, "SNARE", 0, 0, strength); s~add(b + 2, "KICK", 0, 0, strength)
  do i = 0 to 3
    s~add(b + i / 2, "HAT", 0, 0, strength * 0.5)
  end
  do i = 0 to 7
    s~add(b + 2 + i / 4, word("SNARE SNARE TOM TOM TOM FLOORTOM FLOORTOM FLOORTOM", i + 1), 0, 0, strength * (0.72 + i * 0.035))
  end
