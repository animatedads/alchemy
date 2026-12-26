/* Lab.cls -- a task with ways, dead ends and causes that go away, for the trial of explored thought branches. A building has wings, a wing has
 * rooms, a room has cupboards. A door can need a thing that lies in some cupboard elsewhere. One cupboard has the folder.
 * The seed gives the building. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
::class Lab public
::constant THINGS "badge key fuse permit lamp"
::constant WINGS "north south east west"
::constant ROOMS "archive boiler canteen darkroom engine foundry garage hall icehouse joinery kiln laundry mailroom nursery office pantry"
::constant CUPBOARDS "amber birch cedar delta ember flint grove hazel ivory jade kelp linen maple nickel olive pearl quartz raven slate tulip"
::constant MOST 90
::attribute tries get
::attribute repeats get                 -- goes that could tell nothing new: the way back into a dead end
::attribute solved get
::attribute code get
::method init
  expose seed tries repeats solved code have seen
  use strict arg first
  seed = first * 7919 + 17; code = "K" || right(self~next(9000) + 999, 4, "0")
  do until self~reachable; self~build; end
  tries = 0; repeats = 0; solved = .false; have = .set~new; seen = .directory~new
::method next private                    -- 1 to n; a generator of its own, the same on every computer
  expose seed
  use strict arg n
  numeric digits 20
  seed = (seed * 48271) // 2147483647
  return (seed % 7) // n + 1
::method mixed private
  use strict arg a
  do i = a~items to 2 by -1; j = self~next(i); x = a[i]; a[i] = a[j]; a[j] = x; end
  return a
::method build private                   -- 4 wings, 12 rooms, 48 cupboards; what each needs, and what lies in it
  expose under needs holds
  under = .directory~new; needs = .directory~new; holds = .directory~new; leaves = .array~new
  rooms = self~mixed(self~ROOMS~makeArray(" ")); under[""] = self~WINGS~makeArray(" "); r = 0
  do w over under[""]
    under[w] = .array~new
    do 3
      r = r + 1; under[w]~append(rooms[r]); p = w"/"rooms[r]; cups = self~mixed(self~CUPBOARDS~makeArray(" ")); under[p] = cups~section(1, 4)
      if self~next(100) <= 45 then needs[p] = self~THINGS~word(self~next(5))
      do c over under[p]; leaves~append(p"/"c); if self~next(100) <= 35 then needs[p"/"c] = self~THINGS~word(self~next(5)); end
    end
  end
  do w over self~mixed(under[""]~copy)~section(1, 2); needs[w] = self~THINGS~word(self~next(5)); end
  leaves = self~mixed(leaves); do i = 1 to 5; holds[leaves[i]] = self~THINGS~word(i); end
  holds[leaves[6]] = "folder"
::method reachable                       -- the folder can be had, but only with at least three of the things
  expose holds
  if \var("holds") then return .false
  got = .set~new; rounds = 0
  do forever
    new = .array~new; do l over holds~allIndexes; if \got~hasIndex(holds[l]) then if self~stop(l, got) == "" then new~append(holds[l]); end
    if new~items = 0 then return .false
    if new~hasItem("folder") then return got~items >= 3 & rounds >= 3
    do t over new; got~put(t); end; rounds = rounds + 1
  end
::method stop private                    -- the first door on this way that does not open: "place thing", or ""
  expose needs
  use strict arg way, got
  p = ""
  do part over way~makeArray("/")
    p = p"/"part; p = p~strip("L", "/")
    if needs[p] \== .nil then if \got~hasIndex(needs[p]) then return p needs[p]
  end
  return ""
/* one go: "OK words", "NO words" or "BAD words" (there is no such way) */
::method go
  expose under holds have seen tries repeats solved code
  use strict arg text
  way = text~lower~space(0)~strip("B", "/"); p = ""
  do part over way~makeArray("/")
    if part == "" then iterate
    if p \== "" & under[p] == .nil then return "BAD" p "has nothing under it."
    if \under[p]~hasItem(part) then return "BAD there is no" part "in" word(p "the_building", 1)~changeStr("the_building", "the building") || ". There is:" under[p]~makeString("L", ", ") || "."
    p = strip(p"/"part, "L", "/")
  end
  if p == "" then return "OK The building has the wings" under[""]~makeString("L", ", ") || "."
  if tries >= self~MOST then return "BAD there are no goes left."
  tries = tries + 1; at = self~stop(p, have)
  if at \== "" then a = "NO You are stopped at" at~word(1) || ": the door needs the" at~word(2) || ", and you have not got it."
  else if under[p] \== .nil then a = "OK" p "is open. In it:" under[p]~makeString("L", ", ") || "."
  else select
    when holds[p] == .nil then a = "NO The cupboard" p "is open and empty."
    when holds[p] == "folder" then do; solved = .true; a = "OK The folder is here. Its code is" code || "."; end
    otherwise do; if have~hasIndex(holds[p]) then a = "NO The cupboard" p "is empty now."; else a = "OK You find the" holds[p] || ". You take it with you."; have~put(holds[p]); end
  end
  if seen[p] == a | at \== "" & seen["!" || at] \== .nil then repeats = repeats + 1        -- known already, or behind a door known to be shut
  seen[p] = a; if at \== "" then seen["!" || at] = 1
  return a self~MOST - tries "goes are left."
