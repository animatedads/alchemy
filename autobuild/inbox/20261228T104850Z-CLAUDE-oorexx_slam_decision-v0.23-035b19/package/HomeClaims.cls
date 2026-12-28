/* HomeClaims.cls -- the Home skill's reader for questions it has no form
 * for: each option is read as a claim about what the request does, and
 * judged against the outcome the household rules give (HomeWorld). The one
 * option that is true is the answer; none or several true is HANG_ON.
 *
 *  Architecture: Tom Dyer (answers are computed facts; an option is a claim
 *                checked against them, never matched by its wording alone)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  Claims read (by concept words, names from the home's own state):
 *    ask      "Ask which X", "Which room, A or B?", "Which light in R?",
 *             "Should the D be switched off?"        -> the request needs a
 *             clarifying question about exactly those devices or rooms
 *    reason   "below the minimum of N", "exceeds the maximum of N",
 *             "unavailable", "away", "not in the home", "two devices"
 *    now      "It switches off now", "Its power stays as it is"
 *    change   "Yes, it switches off", "No, it is already off", "It switches on"
 *    value    "55%", "22°C", "3" (a count when the question asks how many)
 *    action   "Turn on both Reading Lamps", "Turn on the one in kitchen"
 *  judge answers .true, .false or .nil (the option could not be read).
 */

::class HomeClaims public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method init
  expose state plan world question
  use strict arg state, plan, world, question

/* the key of the one true option, or "" when none or several are true.
   A question asking for a state or value ("final power state", "final
   brightness") is answered by the option stating it; other claims about
   it ("unchanged") count only when no option states it. */
::method choose
  expose question
  use strict arg crit
  q = " " || self~norm(question) || " "
  asksState = q~pos(" state ") > 0 | q~pos(" final ") > 0 | q~pos(" resulting ") > 0
  stateTrue = .array~new; trues = .array~new
  do k over crit~allIndexes~sort
    r = self~stateClaim(crit[k])
    if r \== .nil then do
      if r then stateTrue~append(k)
      iterate
    end
    r = self~judge(crit[k])
    if r \== .nil then if r then trues~append(k)
  end
  if asksState & stateTrue~items = 1 then return stateTrue[1]
  all = stateTrue~copy
  do k over trues; all~append(k); end
  if all~items = 1 then return all[1]
  return ""

/* "On", "Off", "Locked", "Unlocked": the final state of the device the
   question is about; .nil for any other option */
::method stateClaim
  expose world question
  use strict arg option
  o = self~norm(option)
  prop = ""; want = ""
  select
    when o = "on" then do; prop = "power"; want = "true"; end
    when o = "off" then do; prop = "power"; want = "false"; end
    when o = "locked" then do; prop = "locked"; want = "true"; end
    when o = "unlocked" then do; prop = "locked"; want = "false"; end
    otherwise return .nil
  end
  target = self~targetOf(" " || self~norm(question) || " ")
  if target == .nil then return .nil
  if \world~final[target]~hasIndex(prop) then return .false
  return world~final[target][prop] = want

::method targetOf
  expose world
  use strict arg q
  qdevs = self~devicesIn(q)
  if qdevs~items = 1 then return qdevs[1]
  if world~targets~items = 1 then return world~targets[1]
  return .nil

::method judge
  expose state plan world question
  use strict arg option
  o = " " || self~norm(option) || " "
  q = " " || self~norm(question) || " "
  st = world~status
  devs = self~devicesIn(o)
  rooms = self~roomsIn(o)
  kinds = self~kindsIn(o)

  /* yes or no about the household rules: "Does the away-mode policy block
     unlocking?", "Is the request allowed?", "Will it be carried out?" */
  if o = " yes " | o = " no " then do
    prop = .nil
    if q~pos(" block") > 0 then do
      prop = st = "blocked"
      if q~pos(" away") > 0 | q~pos(" security") > 0 then prop = prop & world~reason~pos("away") > 0
      if q~pos(" unavailable") > 0 then prop = prop & world~reason~pos("unavailable") > 0
    end
    else if q~pos(" allowed ") > 0 | q~pos(" carried out ") > 0 | q~pos(" permitted ") > 0 then prop = "execute execute_partial no_change"~wordPos(st) > 0
    else if q~pos(" rejected ") > 0 | q~pos(" refused ") > 0 then prop = "blocked unsupported"~wordPos(st) > 0
    else if q~pos(" clarif") > 0 | q~pos(" ask ") > 0 then prop = st = "clarify"
    if prop == .nil then return .nil
    if o = " yes " then return prop
    return \prop
  end

  /* an option that is a device: "Which light is targeted for switching off?" */
  if q~pos(" which ") > 0 & (q~pos(" target") > 0 | q~pos(" change") > 0 | q~pos(" switch") > 0 | q~pos(" turn") > 0 | q~pos(" affected ") > 0) then do
    named = self~devicesIn(o)
    if named~items > 0 & self~norm(option) = self~norm(self~dev(named[1])["name"]) then do
      acted = .array~new
      do op over plan["ops"]
        if \acted~hasItem(op[1]) then acted~append(op[1])
      end
      if "execute execute_partial no_change schedule rule"~wordPos(st) = 0 then return .false
      hit = .false
      do d over named
        if acted~hasItem(d) then hit = .true
      end
      return hit
    end
  end

  /* a question back to the person */
  if o~pos(" ask ") > 0 | o~left(7) = " which " | o~pos(" should ") > 0 | option~strip~right(1) = "?" then do
    if st \= "clarify" then return .false
    cands = plan["candidates"]
    if cands~items = 0 then return o~pos(" which ") = 0 & devs~items = 0
    if devs~items > 0 then do
      names = .array~new
      do d over devs; names~append(self~dev(d)["name"]~lower); end
      do c over cands
        if \names~hasItem(self~dev(c)["name"]~lower) then return .false
      end
    end
    do k over kinds
      do c over cands
        if self~dev(c)["kind"] \= k then return .false
      end
    end
    if rooms~items >= 2 then do
      have = .array~new
      do c over cands
        r = self~dev(c)["room"]
        if \have~hasItem(r) then have~append(r)
      end
      return self~sameSet(have, rooms)
    end
    if rooms~items = 1 then do
      do c over cands
        if self~dev(c)["room"] \= rooms[1] then return .false
      end
    end
    return .true
  end

  /* a reason the request is not carried out */
  n = self~numberIn(o)
  if o~pos(" minimum ") > 0 | o~pos(" below the ") > 0 & o~pos(" min") > 0 then do
    if st \= "unsupported" then return .false
    op = self~rangeOp
    if op == .nil then return .false
    lo = world~original[op[1]]["min_temperature"]
    return op[3] < lo & (n = "" | n = lo | self~numbersIn(o)~hasItem(lo))
  end
  if o~pos(" maximum ") > 0 | o~pos(" exceeds ") > 0 then do
    if st \= "unsupported" then return .false
    op = self~rangeOp
    if op == .nil then return .false
    hi = world~original[op[1]]["max_temperature"]
    return op[3] > hi & self~numbersIn(o)~hasItem(hi)
  end
  if o~pos(" unavailable ") > 0 | o~pos(" offline ") > 0 then do
    if devs~items = 0 & kinds~items = 0 then return st = "blocked" & world~reason~pos("unavailable") > 0
    do d over self~allMatching(devs, kinds)
      if world~original[d]["available"] = "false" & st = "blocked" then return .true
    end
    return .false
  end
  if o~pos(" away ") > 0 | o~pos(" security ") > 0 then return st = "blocked" & world~reason~pos("away") > 0
  if o~pos(" not in the home ") > 0 | o~pos(" no such ") > 0 | o~pos(" does not have ") > 0 then return st = "clarify" & plan["reason"] = "NO_REFERENT"

  /* what happens now, to the device the question is about */
  qdevs = self~devicesIn(q)
  target = .nil
  if devs~items = 1 then target = devs[1]
  else if qdevs~items = 1 then target = qdevs[1]
  else if world~targets~items = 1 then target = world~targets[1]
  stays = o~pos(" stays ") > 0 | o~pos(" as it is ") > 0 | o~pos(" unchanged ") > 0 | o~pos(" nothing ") > 0 | o~pos(" already ") > 0
  powerWord = ""
  if o~pos(" switches off ") > 0 | o~pos(" turns off ") > 0 | o~pos(" goes off ") > 0 | o~right(5) = " off " then powerWord = "false"
  if o~pos(" switches on ") > 0 | o~pos(" turns on ") > 0 | o~pos(" comes on ") > 0 | o~right(4) = " on " then powerWord = "true"
  if (stays | powerWord \= "") & o~pos(" turn on ") = 0 & o~pos(" turn off ") = 0 then do
    if target == .nil then return .nil
    before = world~original[target]["power"]
    after = world~final[target]["power"]
    changedNow = before \= after
    if stays then do
      if o~pos(" already ") > 0 & powerWord \= "" then return \changedNow & before = powerWord
      return \changedNow
    end
    return changedNow & after = powerWord
  end

  /* a value or a count */
  if self~isValue(option) then do
    v = self~numbersIn(o)[1]
    if q~pos(" how many ") > 0 then do
      if q~pos(" change") > 0 then return v = world~changed~items
      return .nil
    end
    prop = ""
    if q~pos(" bright") > 0 | o~pos("%") > 0 then prop = "brightness"
    if q~pos(" temperat") > 0 | q~pos(" thermostat") > 0 | o~pos(" c ") > 0 then prop = "temperature"
    if q~pos(" volume") > 0 then prop = "volume"
    if prop = "" | target == .nil then return .nil
    if \world~final[target]~hasIndex(prop) then return .false
    return world~final[target][prop] = v
  end

  /* an action on named devices: "Turn on both Reading Lamps" */
  if o~pos(" turn on ") > 0 | o~pos(" turn off ") > 0 | o~pos(" switch on ") > 0 | o~pos(" switch off ") > 0 then do
    if st \= "execute" & st \= "no_change" & st \= "execute_partial" then return .false
    want = "true"
    if o~pos(" off ") > 0 then want = "false"
    if devs~items = 0 & kinds~items = 0 then devs = self~devicesIn(" " || self~norm(state["request"]) || " ")
    set = .array~new
    if o~pos(" both ") > 0 | o~pos(" all ") > 0 | o~pos(" every ") > 0 then set = self~allMatching(devs, kinds)
    else if o~pos(" the one in ") > 0 & rooms~items = 1 then do d over self~allMatching(devs, kinds)
      if self~dev(d)["room"] = rooms[1] then set~append(d)
    end
    else set = devs
    if set~items = 0 then return .nil
    acted = .array~new
    do op over plan["ops"]
      if op[2] = "power" & op[3] = want & \acted~hasItem(op[1]) then acted~append(op[1])
    end
    return self~sameSet(acted, set)
  end
  return .nil

/* ---------- helpers ---------- */
::method norm
  use strict arg text
  t = text~lower~changeStr("°c", " c")~changeStr("°", " ")~changeStr("’", "")~changeStr("'", "")
  out = ""
  do i = 1 to t~length
    c = t~subchar(i)
    if c~verify("abcdefghijklmnopqrstuvwxyz0123456789%") = 0 then out = out || c
    else if c == "." & out~right(1)~datatype("W") & t~subchar(i + 1)~datatype("W") then out = out || c
    else out = out || " "
  end
  return out~space

::method isValue
  use strict arg option
  t = self~norm(option)~changeStr("%", "")~changeStr(" c", "")~changeStr("degrees", "")~strip
  return t~datatype("N")

::method numbersIn
  use strict arg o
  out = .array~new
  do w over o~changeStr("%", " ")~makeArray(" ")
    if w~datatype("N") then out~append(w)
  end
  return out

::method numberIn
  use strict arg o
  n = self~numbersIn(o)
  if n~items = 0 then return ""
  return n[1]

/* the op whose value is outside its device's range */
::method rangeOp
  expose plan world
  do op over plan["ops"]
    d = world~original[op[1]]
    if op[2] = "temperature" & d~hasIndex("min_temperature") then do
      if op[3] < d["min_temperature"] | op[3] > d["max_temperature"] then return op
    end
  end
  return .nil

::method dev
  expose state
  use strict arg id
  do d over state["devices"]
    if d["id"] = id then return d
  end
  return .nil

/* devices named in a text (by name), each name standing for every device
   with that name; plurals ("Reading Lamps") count */
::method devicesIn
  expose state
  use strict arg text
  out = .array~new
  do d over state["devices"]
    nm = " " || self~norm(d["name"]) || " "
    if text~pos(nm) > 0 | text~pos(" " || self~norm(d["name"]) || "s ") > 0 then out~append(d["id"])
  end
  return out

::method roomsIn
  expose state
  use strict arg text
  out = .array~new
  do r over state["rooms"]
    if text~pos(" " || self~norm(r) || " ") > 0 then out~append(r)
  end
  return out

::method kindsIn
  use strict arg text
  out = .array~new
  if text~pos(" light ") > 0 | text~pos(" lights ") > 0 | text~pos(" lamp ") > 0 then out~append("light")
  if text~pos(" thermostat ") > 0 then out~append("thermostat")
  if text~pos(" lock ") > 0 | text~pos(" door ") > 0 then out~append("lock")
  if text~pos(" speaker ") > 0 then out~append("speaker")
  return out

/* named devices, or all devices of the kinds named */
::method allMatching
  expose state
  use strict arg devs, kinds
  if devs~items > 0 then return devs
  out = .array~new
  do d over state["devices"]
    if kinds~hasItem(d["kind"]) then out~append(d["id"])
  end
  return out

::method sameSet
  use strict arg a, b
  if a~items \= b~items then return .false
  do x over a
    if \b~hasItem(x) then return .false
  end
  return .true
