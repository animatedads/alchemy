/* GameLoop.cls -- a game's time.  The rules move in steps of one fixed length, whatever the
   screen does; a late loop makes up the steps it owes, up to a limit, and then lets the rest go
   (a game that was asleep does not run fast to catch up).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

   The game has tick(seconds) and draw(milliseconds to the next one).                           */

::class GameTime public                  -- the computer's clock; a test gives its own
::constant module_version "0.1-dev4"
::constant module_lastChanged "2027-01-01"
::method init
  expose began
  began = .DateTime~new
::method now unguarded                   -- microseconds since it was made
  expose began
  numeric digits 18
  return (.DateTime~new - began)~totalMicroseconds
::method sleep unguarded
  use strict arg microseconds
  if microseconds > 0 then call SysSleep microseconds / 1000000

::class GameLoop public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2027-01-01"
::attribute ticks get unguarded
::attribute frames get unguarded
::attribute dropped get unguarded        -- steps let go
::attribute running get unguarded
::attribute paused get unguarded

::method init
  expose game rate most clock ticks frames dropped running paused busy worst stopped
  use strict arg game, rate = 30, most = 4, clock = (.GameTime~new)
  if \rate~datatype("W") then raise syntax 93.900 array("The rate is a whole number of ticks a second")
  if rate < 1 | rate > 120 then raise syntax 93.900 array("The rate is from 1 to 120 ticks a second")
  ticks = 0; frames = 0; dropped = 0; running = .false; paused = .false; busy = 0; worst = 0
  stopped = .true

::method start                           -- on a thread of its own
  expose running stopped
  if running then return
  running = .true; stopped = .false
  self~~run
::method run unguarded
  expose game rate most clock ticks frames dropped running paused busy worst stopped
  reply
  signal on syntax name failed
  signal on halt name halted
  numeric digits 18
  step = 1000000 % rate
  due = clock~now
  do while running
    now = clock~now
    if paused then do
      due = now
      game~draw(50)                      -- (the rules stand still; a screen that lost its picture gets it back)
      clock~sleep(50000)
      iterate
    end
    owed = (now - due) % step + 1
    if owed > most then do
      dropped = dropped + owed - most
      due = due + (owed - most) * step
      owed = most
    end
    do owed while running
      game~tick(1 / rate)
      ticks = ticks + 1
      due = due + step
    end
    if running then game~draw(step % 1000)
    frames = frames + 1
    spent = clock~now - now
    busy = busy + spent
    worst = max(worst, spent)
    clock~sleep(due - clock~now)
  end
  stopped = .true
  return
halted:                                  -- the app's Halt: the game stops, and nothing is wrong
  say "GameLoop: halted, rc" rc "line" sigl "condition" condition("C") condition("D")
  running = .false; stopped = .true
  return
failed:
  if rc == 4 then signal halted          -- (a halt that came while the clock slept)
  say "GameLoop: the game failed, rc" rc "line" sigl "condition" condition("C") condition("D")
  say condition("O")~message
  do line over condition("O")~traceback
    say line
  end
  running = .false; stopped = .true
  if game~hasMethod("failed") then game~failed(condition("O")~message)

::method stop unguarded                  -- .true when the last tick has ended; not from the game's own tick
  expose running stopped
  running = .false
  do 80 while \stopped
    call SysSleep 0.025
  end
  return stopped
::method quit unguarded                  -- from the game's own tick: this is the last one
  expose running
  running = .false
::method pause unguarded
  expose paused
  paused = .true
::method resume unguarded
  expose paused
  paused = .false
::method report unguarded                -- "ticks frames dropped mean-ms worst-ms"
  expose ticks frames dropped busy worst
  if frames == 0 then return 0 0 0 0 0
  return ticks frames dropped (busy / frames / 1000)~format(, 2) (worst / 1000)~format(, 2)
