/* GameTouch.cls -- fingers, and what they mean in a game.
   Events come from the screen's thread and wait here; the game takes them at the start of a
   tick (takeAll), so the game's state is changed by one thread only.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     GameTouch    the fingers now down, by number, and the events since the last tick
     GameStick    a stick under the thumb, wherever it lands in its part of the stage
     GameButton   a part of the stage that is pressed and held
     GameSwipe    tap, left, right, up, down                                                     */

::class GameTouchEvent public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute what get                     -- DOWN MOVE UP CANCEL
::attribute finger get                   -- 0 the first
::attribute x get
::attribute y get
::attribute at get                       -- microseconds, the surface's clock (0: not known)
::method init
  expose what finger x y at
  use strict arg what, finger, x, y, at = 0
  what = what~upper
  if wordpos(what, "DOWN MOVE UP CANCEL") == 0 then raise syntax 93.900 array("Not a touch event:" what)

::class GameTouch public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose waiting listeners keys
  waiting = .queue~new; listeners = .array~new; keys = .directory~new
::method listen                          -- a listener has the method touched(event); it is asked in order of z: last added first
  expose listeners
  use strict arg listener
  listeners~insert(listener, .nil)
  return listener
::method post                            -- the screen's side: any thread
  expose waiting
  use strict arg what, finger, x, y, at = 0
  waiting~queue(.GameTouchEvent~new(what, finger, x, y, at))
::method key                             -- a key pressed, by the game's own word (LEFT, FIRE): a tap of a key
  expose waiting
  use strict arg word
  waiting~queue(word~upper)
::method drain private
  expose waiting
  got = waiting
  waiting = .queue~new
  return got
/* the game's side, once a tick: each event goes to the first listener that wants it, and a
   finger stays with the listener that took its DOWN.  Answers the key words pressed. */
::method takeAll
  expose listeners owners
  if \var("OWNERS") then owners = .table~new
  pressed = .array~new
  do event over self~drain
    if \event~isA(.GameTouchEvent) then do
      pressed~append(event)
      iterate
    end
    if event~what == "DOWN" then do
      owners~remove(event~finger)
      do listener over listeners
        if listener~wants(event) then do
          owners[event~finger] = listener
          leave
        end
      end
    end
    owner = owners[event~finger]
    if owner \== .nil then owner~touched(event)
    if event~what == "UP" | event~what == "CANCEL" then owners~remove(event~finger)
  end
  return pressed
::method clear                           -- the app left the screen: every finger is up
  expose waiting owners
  waiting = .queue~new
  if \var("OWNERS") then return
  do finger over owners~allIndexes
    owners[finger]~touched(.GameTouchEvent~new("CANCEL", finger, 0, 0))
  end
  owners~empty

/* a part of the stage: x y width height */
::class GameZone public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose left top width height
  use strict arg left, top, width, height
::method wants
  expose left top width height
  use strict arg event
  if event~x < left then return .false
  if event~y < top then return .false
  if event~x >= left + width then return .false
  return event~y < top + height
::method touched
  use strict arg event

/* The stick is where the thumb came down.  x and y are -1 to 1.  A thumb that goes further than
   the reach pulls the stick after it, so turning back is felt at once.  A quick push up is a flick
   (takeFlick): run and jump with one thumb. */
::class GameStick public subclass GameZone
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute x get
::attribute y get
::attribute held get
::method init
  expose reach dead x y held flick armed
  use strict arg left, top, width, height, reach = 40, dead = 0.15
  self~init:super(left, top, width, height)
  x = 0; y = 0; held = .false; flick = .false; armed = .true
::method touched
  expose reach dead x y held flick armed baseX baseY
  use strict arg event
  if event~what == "UP" | event~what == "CANCEL" then do
    x = 0; y = 0; held = .false
    return
  end
  if event~what == "DOWN" then do
    baseX = event~x; baseY = event~y; held = .true; armed = .true
  end
  dx = event~x - baseX; dy = event~y - baseY
  if abs(dx) > reach then do
    baseX = event~x - dx~sign * reach
    dx = dx~sign * reach
  end
  if abs(dy) > reach then do
    baseY = event~y - dy~sign * reach
    dy = dy~sign * reach
  end
  x = self~level(dx / reach); y = self~level(dy / reach)
  if y < -0.5 then do
    if armed then flick = .true
    armed = .false
  end
  else if y > -0.25 then armed = .true
::method level private
  expose dead
  use strict arg value
  if abs(value) < dead then return 0
  return value
::method takeFlick                       -- was it pushed up since the last call?
  expose flick
  was = flick
  flick = .false
  return was

::class GameButton public subclass GameZone
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute held get
::method init
  expose held pressed fingers
  use strict arg left, top, width, height
  self~init:super(left, top, width, height)
  held = .false; pressed = .false; fingers = .set~new
::method touched
  expose held pressed fingers
  use strict arg event
  if event~what == "DOWN" then do
    fingers~put(event~finger); pressed = .true
  end
  if event~what == "UP" | event~what == "CANCEL" then fingers~remove(event~finger)
  held = (fingers~items > 0)
::method takePress
  expose pressed
  was = pressed
  pressed = .false
  return was

/* TAP LEFT RIGHT UP DOWN, each with the place the finger came down */
::class GameSwipe public subclass GameZone
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose least made startX startY
  use strict arg left, top, width, height, least = 24
  self~init:super(left, top, width, height)
  made = .queue~new; startX = .nil; startY = .nil
::method touched
  expose least made startX startY
  use strict arg event
  if event~what == "DOWN" then do
    startX = event~x; startY = event~y
    return
  end
  if startX == .nil then return
  if event~what == "CANCEL" then do
    startX = .nil
    return
  end
  dx = event~x - startX; dy = event~y - startY
  far = max(abs(dx), abs(dy))
  if far < least then do
    if event~what \== "UP" then return
    word = "TAP"
  end
  else if abs(dx) >= abs(dy) then word = "LEFT RIGHT"~word(1 + (dx > 0))
  else word = "UP DOWN"~word(1 + (dy > 0))
  made~queue(.array~of(word, startX, startY))
  startX = .nil                          -- (one finger makes one swipe: it need not lift for it to be seen)
::method take                            -- the next one, .array~of(word, x, y), or .nil
  expose made
  if made~items == 0 then return .nil
  return made~pull
