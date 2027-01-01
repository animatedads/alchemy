/* stresstest.rex NAME SECONDS -- a finger that never rests while the game draws as fast as it can.
   Found on Tom Dyer's phone, 1 January 2027: a touch and the drawing thread deadlocked and the touch's
   side, the window's own thread, was the one ended.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
parse arg name seconds .
if seconds == "" then seconds = 10
if name == "" then name = "Starfall"
games = .directory~of(.array~of("Starfall", .Starfall), .array~of("Doubles", .Doubles), .array~of("Hopper", .Hopper), .array~of("Marble", .Marble))
game = games[name]~new; game~musicTo(.Band~new)
w = .StressWindow~new(game, name)
w~seconds = seconds
w~play
say "STRESS" name "finished, loop to the end:" w~whole "touches" w~sent "collisions" w~player~collisions "painted" w~player~game~surface~painted
return \w~whole
::requires "GameDialog.cls"
::requires "Starfall.cls"
::requires "Doubles.cls"
::requires "Hopper.cls"
::requires "Marble.cls"
::requires "band.cls"
::class StressWindow subclass GameWindow
::attribute seconds unguarded
::attribute whole unguarded
::attribute sent unguarded
::method initDialog
  self~initDialog:super
  self~whole = .false; self~sent = 0
  self~start("drive")
  self~start("dirty")
::method dirty unguarded                 -- every tick has something to draw
  i = 0
  do while \self~whole
    i = i + 1
    self~player~repaint
    call SysSleep 0.01
  end
::method drive unguarded
  signal on syntax name broke
  call SysSleep 0.5
  view = self~player~game~surface~view
  d = .Android~density
  call time "R"
  do round = 1 while time("E") < self~seconds
    .Android~inject(view, "touch", "down" 100 * d 250 * d)
    do i = 1 to 40
      .Android~inject(view, "touch", "move" (100 + i * 4) * d (250 + i // 7 * 9) * d)
      self~sent = self~sent + 1
      call SysSleep 0.008
    end
    .Android~inject(view, "touch", "up" 260 * d 250 * d)
  end
  self~whole = self~player~loop~running
  self~cancel
  return
broke:
  say "drive broke: rc" rc "line" sigl condition("C") condition("D") condition("O")~message
  self~cancel
