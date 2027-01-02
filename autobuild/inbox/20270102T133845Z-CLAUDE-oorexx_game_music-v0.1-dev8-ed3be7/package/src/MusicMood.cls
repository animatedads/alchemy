/* MusicMood.cls -- the mood: three numbers, how a game's state moves them, and what they mean in music.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
     VALENCE  -1 sorrow to 1 joy      ENERGY  0 to 1, still to driving      TENSION  0 to 1, safe to dread */

::class MusicMood public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-02"
::attribute valence get unguarded
::attribute energy get unguarded
::attribute tension get unguarded
::method init
  expose valence energy tension
  use strict arg valence, energy, tension
  valence = max(-1, min(1, valence))
  energy = max(0, min(1, energy))
  tension = max(0, min(1, tension))
::method named class
  use strict arg name
  i = wordPos(name~upper, self~names)
  if i == 0 then raise syntax 93.900 array("There is no mood" name)
  return self~new(".4 .6 .1 -.7 -.3 -.35 .9"~word(i), ".12 .5 .22 .1 .35 .9 .8"~word(i), ".05 .15 .45 .2 .7 .8 .05"~word(i))
::method names class
  return "CALM JOURNEY WONDER SORROW STEALTH BATTLE TRIUMPH"
::method distance                        -- joy runs over two units, the others over one
  expose valence energy tension
  use strict arg other
  return rxCalcSqrt(((valence - other~valence) * 0.6) ** 2 + (energy - other~energy) ** 2 + (tension - other~tension) ** 2, 9)
/* The nearest named mood.  The one that is on has the benefit of the doubt, or the music would
   swing to and fro on the border of two.                                                         */
::method nearest
  use strict arg names = (.MusicMood~names), now = ""
  best = ""; least = 1E9
  do name over names~subWords
    d = self~distance(.MusicMood~named(name))
    if name == now then d = d - 0.09
    if d < least then do
      least = d; best = name
    end
  end
  return best
/* NEAREST's sister for things that have a character: lines of "what valence energy tension" */
::method fitting
  use strict arg table
  best = ""; least = 1E9
  do line over table
    parse var line what v e t .
    d = self~distance(.MusicMood~new(v, e, t))
    if d < least then do
      least = d; best = what
    end
  end
  return best
::method text
  expose valence energy tension
  return "valence" valence~format(, 2) "energy" energy~format(, 2) "tension" tension~format(, 2)

/* what it is in music */
::method scale                           -- the brightness of the mode
  expose valence energy tension
  light = valence - 0.55 * tension
  select
    when energy < 0.3 & tension > 0.25 & light > -0.25 then return "LYDIAN"     -- it floats: no pull to go home
    when light > 0.3 then return "IONIAN"
    when light > 0.05 then return "MIXOLYDIAN"
    when light > -0.35 then return "DORIAN"
    when tension > 0.75 then return "HARMONICMINOR"
    when tension > 0.6 then return "PHRYGIAN"
    otherwise return "AEOLIAN"
  end
::method tempo
  expose energy tension
  return (66 + 76 * energy + 12 * tension)~format(, 0, 0)
::method beats                           -- in a bar: three when it floats
  expose energy
  if energy < 0.3 then if self~tension > 0.15 then return 3
  return 4
::method resolves
  expose tension
  return tension < 0.5
::method colours
  expose valence energy tension
  select
    when tension > 0.65 then return "- SUS 7"
    when tension > 0.35 then return "9 SUS 9 7"
    when energy < 0.3 then return "9 - 7 -"
    when valence > 0.8 then return "-"
    otherwise return "- - - 9"
  end

/*----------------------------------------------------------------------------*/
/* A game's state to a mood.  All entries are optional, 0 to 1 unless said:
     DANGER    how near harm is                 ENEMIES   how many are on to the player (a count)
     HEALTH    what is left                     SPEED     how fast things go
     PROGRESS  how far along                    PLACE     a word: see PLACES
     MOOD      a mood's name: the game says it itself, and nothing else counts
     SCENE     TITLE, PLAY, PAUSED, WON or OVER (as the gaming API says it): all but PLAY have a mood of their own
     TENSION   another word for DANGER, and ENERGY for SPEED (the gaming API's)
   A game with other needs makes a subclass and its own TARGET.                                    */
::class MusicMoodEngine public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-02"
::attribute mood get unguarded           -- what it is now
::attribute target get unguarded         -- where it is going
::attribute places unguarded             -- a directory: word -> "valence energy tension", added to what is found
::method init
  expose mood target places pushes
  mood = .MusicMood~named("CALM"); target = mood
  places = .directory~of(("HOME", "0.15 -0.05 0"), ("FOREST", "0 0 0.05"), ("CAVE", "-0.25 -0.1 0.3"), ("RUINS", "-0.2 0 0.25"),-
    ("SEA", "0.1 0.05 0"), ("TOWN", "0.2 0.15 0"), ("CASTLE", "-0.1 0.05 0.15"), ("SPACE", "-0.2 -0.1 0.35"))
  pushes = .array~new
::method pushes unguarded
  expose pushes
  return pushes
::method targetOf                        -- the state's own mood, without its history
  expose places
  use strict arg state
  if given(state, "MOOD") then return .MusicMood~named(state["MOOD"])
  if given(state, "SCENE") then do
    i = wordPos(state["SCENE"]~upper, "TITLE PAUSED WON OVER")
    if i > 0 then return .MusicMood~named("JOURNEY CALM TRIUMPH SORROW"~word(i))
  end
  danger = max(self~share(state, "DANGER", 0), self~share(state, "TENSION", 0))
  health = self~share(state, "HEALTH", 1)
  progress = self~share(state, "PROGRESS", 0.3)
  speed = self~share(state, "SPEED", self~share(state, "ENERGY", 0.3))
  enemies = 0
  if given(state, "ENEMIES") then enemies = self~number(state["ENEMIES"], "ENEMIES")
  fight = enemies / (enemies + 0.7)      -- two are more than one; ten are not ten times one
  if given(state, "DANGER") | given(state, "TENSION") then fight = fight * (0.35 + 0.65 * danger)     -- far off they are less of a fight
  hurt = (1 - health) ** 2
  valence = 0.35 + 0.4 * progress + 0.15 * speed - 1.0 * max(danger, fight) - 1.2 * hurt
  energy = 0.05 + 0.6 * speed + 0.75 * fight + 0.1 * danger - 0.25 * hurt * (1 - fight)
  tension = 0.03 + 0.85 * danger + 0.75 * fight * (1 - 0.6 * danger) + 0.2 * hurt
  if given(state, "PLACE") then if places~hasIndex(state["PLACE"]) then do
    parse value places[state["PLACE"]] with v e t
    valence = valence + v; energy = energy + e; tension = tension + t
  end
  return .MusicMood~new(valence, energy, tension)
::method share private
  use strict arg state, name, default
  if \given(state, name) then return default
  return max(0, min(1, self~number(state[name], name)))
::method number private
  use strict arg value, name
  if \value~datatype("N") then raise syntax 93.900 array("The state's" name "is a number, not" value)
  return max(0, value)
::method push                            -- an event's mark on the mood: fades by half in HALF seconds
  expose pushes
  use strict arg valence, energy, tension, half = 4
  pushes~append(.array~of(valence, energy, tension, half))
::method haste                           -- it is there at once
  expose mood target
  mood = target
/* SECONDS have gone by.  Alarm comes at once and goes slowly, as it does in people. */
::method step
  expose mood target pushes
  use strict arg state, seconds
  base = self~targetOf(state)
  v = base~valence; e = base~energy; t = base~tension
  kept = .array~new
  do p over pushes
    v = v + p[1]; e = e + p[2]; t = t + p[3]
    fade = rxCalcPower(0.5, seconds / p[4], 9)
    do i = 1 to 3
      p[i] = p[i] * fade
    end
    if max(abs(p[1]), abs(p[2]), abs(p[3])) > 0.03 then kept~append(p)
  end
  pushes = kept
  target = .MusicMood~new(v, e, t)
  mood = .MusicMood~new(self~near(mood~valence, target~valence, seconds, 2.5, 1.2), -
    self~near(mood~energy, target~energy, seconds, 0.8, 2.5), self~near(mood~tension, target~tension, seconds, 0.5, 4))
  return mood
::method near private                    -- UP and DOWN: seconds to get most of the way
  use strict arg now, goal, seconds, up, down
  slow = down
  if goal > now then slow = up
  return goal + (now - goal) * rxCalcExp(-seconds / slow, 9)

::routine given                          -- (an entry that is there and .nil is not given)
  use strict arg state, name
  if \state~hasIndex(name) then return .false
  return state[name] \== .nil

::requires "rxmath" LIBRARY
