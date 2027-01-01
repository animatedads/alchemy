/* Doubles.cls -- example 2: swipes.  Push the tiles; two alike become one of twice the worth.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
::requires "Game.cls"

/* the board and its rules, with nothing to see: 16 places, 0 for an empty one */
::class DoublesBoard public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::attribute points get
::method init
  expose cells points
  cells = .array~new
  do 16
    cells~append(0)
  end
  points = 0
::method at
  expose cells
  use strict arg place
  return cells[place]
::method put
  expose cells
  use strict arg place, worth
  cells[place] = worth
::method row                             -- the places a push takes together, the end it goes to first
  use strict arg way, n
  select case way
    when "LEFT" then return .array~of(n * 4 - 3, n * 4 - 2, n * 4 - 1, n * 4)
    when "RIGHT" then return .array~of(n * 4, n * 4 - 1, n * 4 - 2, n * 4 - 3)
    when "UP" then return .array~of(n, n + 4, n + 8, n + 12)
    when "DOWN" then return .array~of(n + 12, n + 8, n + 4, n)
  end
::method push                            -- answers the moves, each .array~of(from, to, joined)
  expose cells points
  use strict arg way
  moves = .array~new
  do n = 1 to 4
    places = self~row(way, n)
    to = 1; open = .false                -- open: the tile at TO may still take one like it
    do i = 1 to 4
      worth = cells[places[i]]
      if worth == 0 then iterate
      cells[places[i]] = 0
      joined = .false
      if open then joined = (cells[places[to]] = worth)
      if joined then do
        cells[places[to]] = worth * 2
        points = points + worth * 2
        open = .false
        target = to
        to = to + 1
      end
      else do
        if open then to = to + 1
        cells[places[to]] = worth
        open = .true
        target = to
      end
      if target \== i then moves~append(.array~of(places[i], places[target], joined))
    end
  end
  return moves
::method empties
  expose cells
  free = .array~new
  do i = 1 to 16
    if cells[i] == 0 then free~append(i)
  end
  return free
::method stuck
  expose cells
  do i = 1 to 16
    if cells[i] == 0 then return .false
    if i // 4 \== 0 then if cells[i] = cells[i + 1] then return .false
    if i <= 12 then if cells[i] = cells[i + 4] then return .false
  end
  return .true

::class Doubles public subclass Game
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::attribute board get
::attribute over get
::method init
  self~init:super(360, 480, "#faf8ef", 30)
::method setup
  expose swipes tiles score notice
  stage = self~stage
  score = stage~text(20, 20, "", 26, "#776e65", 5)
  notice = stage~text(180, 448, "", 18, "#a04020", 9, "CENTER")
  stage~box(14, 74, 332, 332, "#bbada0", 0)
  do place = 1 to 16
    stage~box(self~left(place), self~top(place), 74, 74, "#cdc1b4", 1)
  end
  tiles = .table~new
  self~sound~add("PUSH", .GameTone~noise(50, 0.3, 0.9))
  self~sound~add("JOIN", .GameTone~sweep(520, 780, 90, 0.4))
  self~sound~add("OVER", .GameTone~tune("E4 160 C4 160 A3 320"))
  swipes = .GameSwipe~new(0, 0, 360, 480)
  self~touch~listen(swipes)
  self~begin
::method begin
  expose board tiles over notice moving
  do tile over tiles~allItems
    tile[1]~remove; tile[2]~remove
  end
  tiles = .table~new
  board = .DoublesBoard~new
  over = .false; moving = .array~new
  notice~text = "Swipe to push the tiles"
  self~deal
  self~deal
  self~tell
::method left
  use strict arg place
  return 22 + (place - 1) // 4 * 80
::method top
  use strict arg place
  return 82 + (place - 1) % 4 * 80
::method musicState                      -- danger is a board that fills up
  expose board over
  state = .directory~new
  state~scene = "PLAY"
  if over then state~scene = "OVER"
  state~danger = ((16 - board~empties~items) / 16) ** 2
  state~health = 1 - state~danger
  state~progress = min(1, board~points / 20000)
  return state
::method tell private
  expose board score
  score~text = "Points" board~points
::method deal
  expose board
  free = board~empties
  if free~items == 0 then return
  place = free[random(1, free~items)]
  board~put(place, 2 + 2 * (random(1, 10) == 1))
  self~show(place)
::method show private                    -- a tile made where the board has one
  expose board tiles
  use strict arg place
  worth = board~at(place)
  face = "#eee4da"
  palette = "#eee4da #ede0c8 #f2b179 #f59563 #f67c5f #f65e3b #edcf72 #edcc61 #edc850 #edc53f #edc22e"
  step = 1; n = worth
  do while n > 2
    n = n % 2; step = step + 1
  end
  if step <= palette~words then face = palette~word(step)
  ink = "#776e65"
  if worth >= 8 then ink = "#f9f6f2"
  size = 34 - 4 * max(0, worth~length - 2)
  tile = self~stage~box(self~left(place), self~top(place), 74, 74, face, 2)
  words = self~stage~text(self~left(place) + 37, self~top(place) + 37 - size * 0.6, worth, size, ink, 3, "CENTER")
  tiles[place] = .array~of(tile, words)
::method key
  use strict arg word
  if word == "FIRE" then self~act("TAP")
  else self~act(word)
::method act
  expose board tiles over moving notice
  use strict arg word
  if over then do
    if word == "TAP" then self~begin
    return
  end
  if word == "TAP" then return
  self~settle                             -- (a push during the last one's slide: that one ends now)
  moves = board~push(word)
  if moves~items == 0 then return
  notice~text = ""
  joined = .false
  do move over moves
    if move[3] then joined = .true
  end
  if joined then self~sound~play("JOIN")
  else self~sound~play("PUSH")
  before = tiles; tiles = .table~new
  from = .set~new
  do move over moves
    from~put(move[1])
    pair = before[move[1]]
    dx = self~left(move[2]) - self~left(move[1]); dy = self~top(move[2]) - self~top(move[1])
    moving~append(.array~of(pair, dx / 4, dy / 4, 4, move[2]))
  end
  do place over before~allIndexes        -- what stood still
    if \from~hasIndex(place) then tiles[place] = before[place]
  end
::method settle private                  -- every slide at its end, and the board shown as it is
  expose board tiles moving over notice
  if moving~items == 0 then return
  redraw = .set~new
  do slide over moving
    slide[1][1]~remove; slide[1][2]~remove
    redraw~put(slide[5])
  end
  moving = .array~new
  do place over redraw
    old = tiles[place]
    if old \== .nil then do
      old[1]~remove; old[2]~remove
    end
    self~show(place)
  end
  self~deal
  self~tell
  if board~stuck then do
    over = .true
    notice~text = "No more pushes.  Tap to start again"
    self~sound~play("OVER")
    self~announce("OVER", board~points)
  end
::method tick
  expose swipes moving
  use strict arg seconds
  next = swipes~take
  do while next \== .nil
    self~act(next[1])
    next = swipes~take
  end
  if moving~items == 0 then return
  do slide over moving
    slide[1][1]~moveBy(slide[2], slide[3])
    slide[1][2]~moveBy(slide[2], slide[3])
    slide[4] = slide[4] - 1
  end
  if moving[1][4] <= 0 then self~settle
