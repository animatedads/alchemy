/* theorytest.rex -- scales, chords, moods, scores.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
check = .Check~new("theory, mood, composer")
s = .MusicScale~new("DORIAN")
check~is(s~semitone(0) s~semitone(6) s~semitone(7) s~semitone(-1), "0 10 12 -2", "degrees run on over the octaves")
check~that(s~holds(-2), "a note below the tonic is in the scale")
check~that(\s~holds(-1), "and one that is not is not")
c = .MusicChord~new(.MusicScale~new("IONIAN"), 4, "7")
check~is(c~tones~makeString("L", " "), "7 11 2 5", "the seventh on the fifth degree")

/* voices: small steps, nothing in parallel */
far = 0; parallel = 0; moves = 0
do seed = 1 to 12
  do name over .MusicMood~names~subWords
    mood = .MusicMood~named(name)
    p = .MusicProgression~new(.MusicScale~new(mood~scale), .MusicDice~new(seed), mood~resolves, "")
    v = .MusicVoices~new(62, 50, 74)
    last = .nil
    do chord over p~chords
      now = v~next(chord)
      if last \== .nil then do i = 1 to 3
        moves = moves + 1
        if abs(now[i] - last[i]) > 7 then far = far + 1
        do j = i + 1 to 3
          if (now[j] - now[i]) // 12 == 7 then if now[j] - now[i] == last[j] - last[i] then if now[i] \= last[i] then parallel = parallel + 1
        end
      end
      last = now
    end
    want = mood~resolves
    check~is(p~chords[8]~root == 0, want, name "seed" seed": home at the end only when the mood lets it")
  end
end
check~is(far, 0, "no voice moves over a fifth")
check~that(parallel * 50 < moves, "parallel fifths are rare:" parallel "in" moves)

/* every mood is itself, and its own music */
do name over .MusicMood~names~subWords
  check~is(.MusicMood~named(name)~nearest, name, name "is nearest to itself")
end
e = .MusicMoodEngine~new
do line over .array~of("CALM SPEED=0.15", "JOURNEY SPEED=0.7 PROGRESS=0.5", "STEALTH DANGER=0.7 SPEED=0.3", "BATTLE DANGER=0.8 ENEMIES=3 SPEED=0.8",-
  "SORROW HEALTH=0.1 SPEED=0.05", "WONDER PLACE=CAVE SPEED=0.2", "BATTLE MOOD=BATTLE")
  parse var line want entries
  check~is(e~targetOf(stateOf(entries))~nearest, want, "the state" entries)
end
check~fails(e, "TARGETOF", .array~of(stateOf("DANGER=high")), "a state that is no number is refused")
/* alarm comes quickly and goes slowly */
e~step(stateOf("SPEED=0.2"), 10)
before = e~mood~tension
e~step(stateOf("SPEED=0.2 DANGER=1"), 1)
up = e~mood~tension - before
e~step(stateOf("SPEED=0.2 DANGER=1"), 30)
top = e~mood~tension
e~step(stateOf("SPEED=0.2"), 1)
check~that(up > 2 * (top - e~mood~tension), "tension rises faster than it falls")

/* scores: in the instrument's compass, in time, in the scale */
range = .MusicRange~new; band = .MusicInstruments~new(22050)
outside = 0; late = 0; strange = 0; all = 0; empty = 0
do seed = 1 to 15
  key = "C C# D Eb E F F# G Ab A Bb B"~word(seed // 12 + 1)
  composer = .MusicComposer~new(key, seed)
  do name over composer~stingNames~subWords
    do n over composer~sting(name)
      if \band~isDrum(n~instrument) then if n~midi < range~low(n~instrument) | n~midi > range~high(n~instrument) then outside = outside + 1
    end
  end
  do name over .MusicMood~names~subWords
    p = composer~piece(name)
    do layer over .array~of("DRUMS", "BASS", "CHORDS", "TUNE")
      do variant = 1 to 2
        do segment = 1 to 4
          notes = p~layer(layer, variant, segment)
          if notes~items == 0 then if layer == "TUNE" & \(variant == 2 & segment == 1) then empty = empty + 1
          do n over notes
            all = all + 1
            if n~at < -0.01 | n~at >= 2 * p~beats then late = late + 1
            if band~isDrum(n~instrument) then iterate
            if n~midi < range~low(n~instrument) | n~midi > range~high(n~instrument) then outside = outside + 1
            if layer == "TUNE" then if \p~scale~holds(n~midi - composer~tonic) then strange = strange + 1
          end
        end
      end
    end
  end
end
say "  " all "notes composed, tune notes outside the scale:" strange
check~is(outside, 0, "every note is one its instrument has")
check~is(late, 0, "every note is in its two bars")
check~is(empty, 0, "every tune sings in every segment it should")
check~that(strange * 100 < all, "the tune keeps to the scale")
one = .MusicComposer~new("D", 5)~piece("JOURNEY")~layer("TUNE", 1, 2); two = .MusicComposer~new("D", 5)~piece("JOURNEY")~layer("TUNE", 1, 2)
same = one~items == two~items
if same then do i = 1 to one~items
  if one[i]~text \== two[i]~text then same = .false
end
check~that(same, "the same seed is the same music")
check~that(.MusicComposer~new("D", 6)~theme~moves~makeString \== .MusicComposer~new("D", 5)~theme~moves~makeString, "another seed is another")
exit check~end

::routine stateOf
  use strict arg text
  s = .directory~new
  do word over text~subWords
    parse var word name "=" value
    s[name] = value
  end
  return s
::requires "check.cls"
::requires "MusicComposer.cls"
