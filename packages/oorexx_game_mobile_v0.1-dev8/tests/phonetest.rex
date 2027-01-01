/* phonetest.rex -- each example as an ooDialog program in Android's own views, on the stand-in of
   lane oorexx-android (see README): started, touched, its frames timed, closed.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
parse arg which seconds .
if seconds == "" then seconds = 4
games = .directory~of(.array~of("Starfall", .Starfall), .array~of("Doubles", .Doubles), .array~of("Hopper", .Hopper), .array~of("Marble", .Marble))
if which == "" then which = "Starfall Doubles Hopper Marble"
failed = 0
do name over which~makeArray(" ")
  game = games[name]~new
  band = .Band~new; game~musicTo(band)    -- (a music thread beside the game's and the window's)
  window = .DrivenWindow~new(game, name)
  window~seconds = seconds
  window~play
  parse value window~player~loop~report with ticks frames dropped mean worst
  say name window~player~game~surface~name":  ticks" ticks "frames" frames "steps let go" dropped "mean" mean "ms, worst" worst "ms; painted" window~painted "touches" window~touches "sprites" game~stage~items "collisions" window~player~collisions
  if window~painted < 2 | window~touches = 0 then failed = failed + 1
  say name "music: bars" band~bars "events" band~events "kept" (game~music \== .nil)
  if band~bars < 5 | game~music == .nil then failed = failed + 1
  if \window~sound then do                -- (the loop ended before the test did: a fault, however much was painted)
    say "FAIL" name "stopped while it was played"
    failed = failed + 1
  end
end
say "PHONETEST" failed "failed"
return failed
::requires "GameDialog.cls"
::requires "Starfall.cls"
::requires "Doubles.cls"
::requires "Hopper.cls"
::requires "Marble.cls"
::requires "band.cls"
::class DrivenWindow subclass GameWindow
::attribute seconds unguarded
::attribute sound unguarded              -- did the loop run to the end?
::attribute touches unguarded
::attribute painted unguarded
::method initDialog
  self~initDialog:super
  self~touches = 0; self~painted = 0; self~sound = .false
  self~start("drive")
::method drive unguarded
  signal on syntax name broke
  call SysSleep 0.5
  fast = self~game~surface~isA(.GameAndroidSurface)
  view = self~game~surface~view          -- (on a phone the game has a view of its own, fast or not)
  self~game~touch~listen(self)          -- (counts what comes through; wants nothing)
  d = .Android~density
  finger = ""
  if fast then do
    finger = "0 "; d = 1                 -- (the surface gives the finger's number and stage units)
  end
  do round = 1 to self~seconds
    .Android~inject(view, "touch", "down" finger || 150 * d 250 * d)
    down = (round // 2 == 0)             -- right, then down: a push that way may find nothing to move
    do i = 1 to 10
      .Android~inject(view, "touch", "move" finger || (150 + i * 8 * \down) * d (250 + i * 8 * down) * d)
      call SysSleep 0.05
    end
    .Android~inject(view, "touch", "up" finger || (150 + 80 * \down) * d (250 + 80 * down) * d)
    call SysSleep 0.5
  end
  self~painted = self~player~game~surface~painted
  self~sound = self~player~loop~running
  if \fast then if value("GAMESHOTS", , "ENVIRONMENT") \== "" then do      -- the canvas's commands, for tools/shot.py
    out = .Stream~new(value("GAMESHOTS", , "ENVIRONMENT")"/"self~getText".txt")
    out~open("write replace")
    out~charout(view~text)
    out~close
  end
  self~cancel
  return
broke:
  say "drive broke: rc" rc "line" sigl condition("C") condition("D") condition("O")~message
  self~cancel
::method game unguarded
  return self~player~game
::method wants unguarded
  use strict arg event
  self~touches = self~touches + 1
  return .false
