/* Game.cls -- a game: a stage, the fingers, and its rules.  It needs no dialog: a test ticks it.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     ::class MyGame subclass Game
     ::method init
       self~init:super(360, 600, "#101830")       -- stage width, height, background [, ticks a second]
     ::method setup                                -- the sprites, and who listens to the fingers
     ::method tick                                 -- the rules, one step
       use strict arg seconds
     ::method key                                  -- (if it wants keys) LEFT RIGHT UP DOWN FIRE
       use strict arg word

   On a screen:  .GameWindow~new(.MyGame~new, "My game")~play                (GameDialog.cls)   */

::requires "GameStage.cls"
::requires "GameTouch.cls"
::requires "GameLoop.cls"
::requires "GameSurface.cls"
::requires "GameSound.cls"

::class Game public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::attribute stage get unguarded
::attribute touch get unguarded
::attribute rate get unguarded
::attribute status unguarded             -- a line under the stage, for a game that wants one (wantsStatus)
::attribute surface unguarded            -- where it is shown; .nil in a test
::attribute sound get unguarded          -- its sounds (GameSound.cls): silent in a test
::attribute audience unguarded           -- who hears what the game announces: it has announced(word, value)
::attribute music get unguarded          -- who plays music to it, or .nil: see musicTo
::attribute mood get unguarded           -- the last musicState, for the music to read from its own thread
::attribute held unguarded               -- the keys held down: a .set of words

::method init
  expose stage touch rate status surface held audience sound music mood steps
  music = .nil; mood = .directory~new; steps = 0
  use strict arg width, height, background = "#000000", rate = 30
  stage = .GameStage~new(width, height, background)
  touch = .GameTouch~new
  status = ""; sound = .GameSound~new; surface = .nil; audience = .nil; held = .set~new
::method setup
::method tick
  use strict arg seconds
::method key
  use strict arg word
::method announce                        -- OVER, LEVEL, ...: for the form around it, a score table, a sound
  expose audience
  use strict arg word, value = ""
  if audience \== .nil then audience~announced(word~upper, value)
  self~tellMusic("event", word~upper, value)

/* Music that follows the game.  A game says how it stands by overriding musicState: a directory, any of
     SCENE     TITLE PLAY PAUSED WON OVER
     DANGER HEALTH PROGRESS SPEED     0 to 1
     ENEMIES   a count;   PLACE   a word
   and by announce, for what happens at once.  setup gives the player: self~musicTo(.SomeMusic~new(...)).
   It is told start(game), event(word, value), paused, resumed, stop, each when it has that method, and it
   reads game~mood when it likes.  It never calls the game: the game may be in a step, and two that wait
   for each other stop both.  For the same reason its event has to be UNGUARDED and quick.
   Music that breaks is put away; the game goes on without it.                                     */
::method musicState
  return .directory~new
::method musicTo
  expose music
  use strict arg music
::method tellMusic unguarded
  expose music
  use arg message
  player = music
  if player == .nil then return
  if \player~hasMethod(message) then return
  signal on any name broke
  player~sendWith(message, arg(2, "A"))
  return
broke:
  say "Game: the music broke at" message", rc" rc "line" sigl "condition" condition("C") condition("D")
  music = .nil
::method takeMood private unguarded
  expose mood
  signal on syntax name broke
  mood = self~musicState
  return
broke:
  say "Game: musicState failed, rc" rc "line" sigl "condition" condition("C") condition("D")
::method wantsStatus
  return .false
::method leaving                         -- the app leaves the screen
::method returning
/* the surface over a dialog's control, or .nil for the usual one (a 3D game gives its view) */
::method surfaceFor
  use strict arg window, control
  return .nil

::method step                            -- one step as the loop makes it: the fingers, the keys, the rules
  expose touch music steps rate
  use strict arg seconds
  if music \== .nil then do
    if steps // max(1, rate % 4) == 0 then self~takeMood
    steps = steps + 1
  end
  do word over touch~takeAll
    self~key(word)
  end
  self~tick(seconds)
