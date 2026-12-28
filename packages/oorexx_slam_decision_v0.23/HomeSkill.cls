/* HomeSkill.cls -- the SLAM decision engine's Home skill: read an English
 * request against a home's state and household policy, and work out how it
 * should be handled.
 *
 *  Architecture: Tom Dyer (SLAM as a typed decision engine; concept binding,
 *                never label matching; HANG_ON beside every answer)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  HomeVocabulary  the concept vocabulary (home_concepts.src): each concept
 *                  defined from other concepts; English phrases bound to
 *                  concepts. A new wording is a new word line, not code.
 *  HomeReader      reads the request into a plan: what kind of handling
 *                  (execute, clarify, query, schedule, rule), which
 *                  operations on which devices, and why. Names of devices,
 *                  rooms, aliases and groups come from the state itself.
 *  HomeWorld       applies the household policy to the plan: ranges,
 *                  security mode, unavailable devices, partial permission,
 *                  ordered effects; answers status, targets, what changed
 *                  and the state immediately after.
 *
 *  Values are held as strings: "true", "false" or a number, so a value can
 *  be compared and written as JSON without a type table.
 */

::class HomeVocabulary public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute phrases get     -- phrase -> array of concept names
::attribute concepts get    -- concept -> its parts (a string)
::attribute maxWords get
::attribute fingerprint get

::method init
  expose phrases concepts maxWords fingerprint
  use strict arg file
  phrases = .directory~new
  concepts = .directory~new
  maxWords = 1
  s = .stream~new(file)
  if s~open("read") <> "READY:" then raise syntax 93.900 array("HomeVocabulary: cannot read" file)
  text = s~charin(1, s~chars)
  s~close
  fingerprint = text~length
  do line over text~makeArray
    line = line~strip
    if line = "" | line~left(1) = "#" then iterate
    if line~word(1) = "concept" then do
      parse var line . name "=" parts
      concepts[name~strip] = parts~strip
      iterate
    end
    if line~word(1) = "word" then do
      parse var line . phrase "->" concept
      phrase = phrase~strip~lower
      concept = concept~strip
      if \phrases~hasIndex(phrase) then phrases[phrase] = .array~new
      phrases[phrase]~append(concept)
      maxWords = max(maxWords, phrase~words)
      iterate
    end
    raise syntax 93.900 array("HomeVocabulary: unreadable line:" line)
  end

/* every concept a phrase leads to, its definition followed down */
::method expand
  expose concepts
  use strict arg name
  seen = .set~new
  todo = .queue~of(name)
  do while todo~items > 0
    c = todo~pull
    if seen~hasIndex(c) then iterate
    seen~put(c)
    if concepts~hasIndex(c) then do w over concepts[c]~makeArray(" ")
      todo~queue(w)
    end
  end
  return seen


/* One reading of one request. */
::class HomeReader public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::constant FILLER "by the a an please could would you can i me my we our us of for with back again just now right some kindly go ahead do make sure gets get got to be so"
::attribute vocab get
::attribute items get
::attribute plan get
::attribute notes get     -- what the reader did, for the evidence trail

::method init
  expose vocab
  use strict arg vocab

::method value class
  use strict arg v
  if v == .nil then return "null"
  if v~isA(.JSONBoolean) then do
    if v then return "true"
    return "false"
  end
  return v~string

/* lower case words, numbers, clock times and separators */
::method tokenize
  use strict arg text
  t = text~lower~changeStr("°", " c ")~changeStr("’", "'")
  /* a possessive or "it's": the 's carries no meaning for a device */
  t = self~dropApostropheS(t)
  t = t~changeStr("'", "")~changeStr("-", " ")
  out = .array~new
  word = ""
  do i = 1 to t~length
    ch = t~subchar(i)
    select
      when ch~verify("abcdefghijklmnopqrstuvwxyz0123456789_") = 0 then word = word || ch
      when ch = ":" & word~datatype("W") & t~subchar(i + 1)~datatype("W") then word = word || ch
      when ch = "." & word~datatype("W") & t~subchar(i + 1)~datatype("W") then word = word || ch
      otherwise do
        if word <> "" then out~append(word)
        word = ""
        if ch = "," | ch = ";" | ch = "?" | ch = "!" | ch = "." then out~append(ch)
        else if ch = "%" then out~append("%")
      end
    end
  end
  if word <> "" then out~append(word)
  /* "15c" and "40%" arrive as one token: split the unit off */
  res = .array~new
  do w over out
    if w~length > 1 & w~right(1) = "c" & w~left(w~length - 1)~datatype("N") then do
      res~append(w~left(w~length - 1)); res~append("c")
    end
    else if w~length > 1 & w~right(1) = "w" & w~left(w~length - 1)~datatype("N") then do
      res~append(w~left(w~length - 1)); res~append("w")
    end
    else res~append(w)
  end
  return self~numberWords(res)

/* "'s" at the end of a word goes; other apostrophes stay for the caller */
::method dropApostropheS
  use strict arg t
  out = ""
  i = 1
  do while i <= t~length
    if t~subchar(i) == "'" & t~subchar(i + 1) == "s" & t~subchar(i + 2)~verify("abcdefghijklmnopqrstuvwxyz") \= 0 then do
      i = i + 2
      iterate
    end
    out = out || t~subchar(i)
    i = i + 1
  end
  return out

/* number words to digits: "twenty", "thirty five", "a hundred" */
::method numberWords
  use strict arg toks
  units = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen"
  tens = "twenty thirty forty fifty sixty seventy eighty ninety"
  out = .array~new
  i = 1
  do while i <= toks~items
    w = toks[i]
    if tens~wordPos(w) > 0 then do
      n = (tens~wordPos(w) + 1) * 10
      if i < toks~items then do
        u = units~wordPos(toks[i + 1])
        if u > 1 & u <= 10 then do; n = n + u - 1; i = i + 1; end
      end
      out~append(n)
    end
    else if units~wordPos(w) > 0 & w \= "one" then out~append(units~wordPos(w) - 1)
    else if w = "hundred" then do
      if out~items > 0 then if out[out~items]~datatype("W") then do
        out[out~items] = out[out~items] * 100
        i = i + 1
        iterate
      end
      out~append(100)
    end
    else out~append(w)
    i = i + 1
  end
  return out

/* names from the state: devices, rooms, aliases, groups */
::method stateNames
  use strict arg state
  names = .directory~new
  do d over state["devices"]
    self~addName(names, d["name"]~lower, "DEV:" || d["id"])
    self~addName(names, d["id"]~changeStr("_", " ")~lower, "DEV:" || d["id"])
  end
  do r over state["rooms"]
    self~addName(names, r~lower, "ROOM:" || r)
  end
  if state~hasIndex("room_aliases") then do a over state["room_aliases"]~allIndexes
    self~addName(names, a~lower, "ALIAS:" || a)
  end
  if state~hasIndex("groups") then do g over state["groups"]~allIndexes
    self~addName(names, g~lower, "GROUPNAME:" || g)
  end
  return names

::method addName
  use strict arg names, phrase, tag
  phrase = phrase~space
  if \names~hasIndex(phrase) then names[phrase] = .array~new
  if \names[phrase]~hasItem(tag) then names[phrase]~append(tag)

/* tokens -> items, longest phrase first; state names before vocabulary */
::method annotate
  expose vocab items
  use strict arg toks, names
  items = .array~new
  i = 1
  do while i <= toks~items
    best = 0
    do n = min(6, toks~items - i + 1) to 1 by -1
      phrase = ""
      do k = i to i + n - 1
        phrase = phrase toks[k]
      end
      phrase = phrase~strip
      if names~hasIndex(phrase) then do
        items~append(self~item(phrase, names[phrase], "name"))
        best = n
        leave
      end
      if vocab~phrases~hasIndex(phrase) then do
        items~append(self~item(phrase, vocab~phrases[phrase], "word"))
        best = n
        leave
      end
    end
    if best = 0 then do
      w = toks[i]
      select
        when w~pos(":") > 0 & w~changeStr(":", "")~datatype("W") then items~append(self~item(w, .array~of("CLOCK"), "clock"))
        when w~datatype("N") then items~append(self~item(w, .array~of("NUM"), "num"))
        when ",;.!?"~pos(w) > 0 then items~append(self~item(w, .array~of("SEP"), "sep"))
        otherwise items~append(self~item(w, .array~new, "unknown"))
      end
      best = 1
    end
    i = i + best
  end
  return items

::method item
  use strict arg text, concepts, kind
  d = .directory~new
  d["text"] = text
  d["concepts"] = concepts
  d["kind"] = kind
  return d

::method has
  use strict arg item, concept
  return item["concepts"]~hasItem(concept)

/* The whole reading: request -> plan */
::method read
  expose items plan notes
  use strict arg state
  notes = .array~new
  plan = .directory~new
  plan["ops"] = .array~new
  plan["candidates"] = .array~new
  plan["reason"] = ""
  plan["unread"] = .array~new
  plan["partial"] = .false
  request = state["request"]
  toks = self~tokenize(request)
  names = self~stateNames(state)
  self~annotate(toks, names)
  do it over items
    if it["kind"] = "unknown" & .HomeReader~FILLER~caselessWordPos(it["text"]) = 0 then plan["unread"]~append(it["text"])
  end
  do it over items
    if self~has(it, "AVAILABLE_ONLY") then plan["partial"] = .true
  end

  /* a question about the present state */
  if self~isQuery(toks) then do
    plan["kind"] = "query"
    t = self~refsIn(items, 1, items~items, state, .nil)
    if t["ids"]~items = 1 then plan["target"] = t["ids"][1]
    else do
      plan["kind"] = "clarify"
      plan["reason"] = "AMBIGUOUS"
      plan["candidates"] = t["ids"]
    end
    notes~append("query:" request)
    return plan
  end

  /* a standing rule: a weather condition, then an action */
  ruleAt = 0
  do i = 1 to items~items
    if self~has(items[i], "CONDITION") then do; ruleAt = i; leave; end
  end
  outsideSeen = .false
  do it over items
    if self~has(it, "OUTSIDE") then outsideSeen = .true
  end
  if ruleAt > 0 & outsideSeen then do
    /* the condition runs to the first separator */
    cut = 0
    do i = ruleAt to items~items
      if self~has(items[i], "SEP") then do; cut = i; leave; end
    end
    if cut = 0 then cut = items~items
    /* the condition may come after its action: "set X to 22 whenever ..." */
    actBefore = .false
    if ruleAt > 1 then actBefore = self~action(items~section(1, ruleAt - 1)) \== .nil
    if actBefore then do
      cond = self~condition(ruleAt, items~items)
      plan["condition"] = cond
      self~commands(1, ruleAt - 1, state, plan)
    end
    else do
      cond = self~condition(ruleAt, cut)
      plan["condition"] = cond
      self~commands(cut + 1, items~items, state, plan)
    end
    if plan["kind"] = "execute" then plan["kind"] = "rule"
    notes~append("rule when" cond)
    return plan
  end

  /* a time of day: a schedule */
  clockAt = 0
  do i = 1 to items~items
    if self~has(items[i], "CLOCK") then do; clockAt = i; leave; end
    if self~has(items[i], "NUM") & i < items~items then do
      if self~has(items[i + 1], "LATER") then do; clockAt = i; leave; end
    end
  end
  if clockAt > 0 then do
    plan["at"] = self~clock(clockAt)
    /* the time phrase is not a command; read everything else */
    self~commands(1, items~items, state, plan, clockAt)
    if plan["kind"] = "execute" then plan["kind"] = "schedule"
    notes~append("schedule at" plan["at"])
    return plan
  end

  self~commands(1, items~items, state, plan)
  return plan

::method isQuery
  use strict arg toks
  if \toks~hasItem("?") then return .false
  first = ""
  do w over toks
    if .HomeReader~FILLER~caselessWordPos(w) > 0 then iterate
    first = w
    leave
  end
  if "what whats how is are which tell show"~wordPos(first) > 0 then return .true
  /* "can you tell me what ..." */
  if toks~hasItem("what") | toks~hasItem("whats") then return .true
  return .false

::method condition
  expose items
  use strict arg from, upto
  op = ""; num = ""
  do i = from to upto
    if self~has(items[i], "BELOW") then op = "below"
    if self~has(items[i], "ABOVE") then op = "above"
    if self~has(items[i], "NUM") then num = items[i]["text"]
  end
  return "outside_temperature" op num

::method clock
  expose items
  use strict arg at
  t = items[at]["text"]
  later = .false
  do i = at to min(items~items, at + 3)
    if self~has(items[i], "LATER") & "tonight pm this evening"~caselessPos(items[i]["text"]) > 0 then later = .true
  end
  if t~pos(":") = 0 then t = t || ":00"
  parse var t hh ":" mm
  if later & hh < 12 then hh = hh + 12
  return hh~right(2, 0) || ":" || mm~right(2, 0)

/* Commands: clauses split at THEN and at separators; a clause with no
   action lends its place (In kitchen,) to the next. */
::method commands
  expose items notes
  use strict arg from, upto, state, plan, skipAt = 0
  clauses = .array~new
  cur = .array~new
  do i = from to upto
    if i = skipAt then iterate
    if skipAt > 0 & i > skipAt & i <= skipAt + 2 then do
      if self~has(items[i], "LATER") then iterate
    end
    it = items[i]
    if self~has(it, "THEN") | self~has(it, "SEP") then do
      if cur~items > 0 then clauses~append(cur)
      cur = .array~new
      iterate
    end
    cur~append(it)
  end
  if cur~items > 0 then clauses~append(cur)

  scope = .nil          -- a place carried from a clause with no action
  previous = .array~new -- the devices the last clause acted on
  plan["kind"] = "execute"
  do clause over clauses
    act = self~action(clause)
    if act == .nil then do
      s = self~placeOf(clause, state)
      if s \== .nil then scope = s
      /* "but keep the X as it is" after a separator: an exception */
      if self~hasConcept(clause, "EXCEPT") | self~hasConcept(clause, "KEEP") then do
        self~except(clause, state, plan)
      end
      iterate
    end
    if act["what"] = "EXCEPTKEEP" then do
      self~except(clause, state, plan)
      iterate
    end
    /* split off the exception part of this clause */
    main = .array~new; exc = .array~new; inExc = .false
    do it over clause
      if self~has(it, "EXCEPT") then inExc = .true
      if inExc then exc~append(it)
      else main~append(it)
    end
    refs = self~refsIn(main, 1, main~items, state, scope, previous)
    if refs["reason"] <> "" then do
      plan["kind"] = "clarify"
      plan["reason"] = refs["reason"]
      plan["candidates"] = refs["ids"]
      notes~append("clarify" refs["reason"] refs["why"])
      return
    end
    ids = refs["ids"]
    if exc~items > 0 then do
      gone = self~refsIn(exc, 1, exc~items, state, .nil, .array~new, ids)["ids"]
      keep = .array~new
      do x over ids
        if \gone~hasItem(x) then keep~append(x)
      end
      ids = keep
      notes~append("except" self~joinIds(gone))
    end
    do x over ids
      op = self~opFor(act, x, state, plan)
      if op \== .nil then plan["ops"]~append(op)
    end
    previous = ids
    notes~append(act["what"] act["value"] "->" self~joinIds(ids))
  end
  if plan["ops"]~items = 0 & plan["kind"] = "execute" then do
    plan["kind"] = "clarify"
    plan["reason"] = "NO_REFERENT"
    notes~append("clarify NO_REFERENT: no device could be found for the request")
  end

::method hasConcept
  use strict arg clause, concept
  do it over clause
    if self~has(it, concept) then return .true
  end
  return .false

/* an exception clause after a separator: remove those devices from the ops */
::method except
  expose notes
  use strict arg clause, state, plan
  have = .array~new
  do op over plan["ops"]
    if \have~hasItem(op[1]) then have~append(op[1])
  end
  gone = self~refsIn(clause, 1, clause~items, state, .nil, .array~new, have)["ids"]
  keep = .array~new
  do op over plan["ops"]
    if \gone~hasItem(op[1]) then keep~append(op)
  end
  plan["ops"] = keep
  notes~append("except" self~joinIds(gone))

::method joinIds
  use strict arg ids
  s = ""
  do x over ids
    s = s x
  end
  return s~strip

/* the action in a clause: which property, which value or change */
::method action
  use strict arg clause
  what = ""; value = ""; num = ""; unit = ""; keep = .false; exceptFirst = .false
  do i = 1 to clause~items
    it = clause[i]
    if self~has(it, "EXCEPT") & what = "" then exceptFirst = .true
    if self~has(it, "LEAVE") | self~has(it, "KEEP") then keep = .true
    if self~has(it, "NUM") & num = "" then do
      num = it["text"]
      if i < clause~items then do
        n = clause[i + 1]
        if self~has(n, "DEGREE") then unit = "DEGREE"
        if self~has(n, "PERCENT") then unit = "PERCENT"
        if self~has(n, "POINTS") then unit = "POINTS"
        if self~has(n, "WATTS") then unit = "WATTS"
      end
    end
    if what <> "" then iterate
    select
      when self~has(it, "UNLOCK") then do; what = "SET"; value = "locked=false"; end
      when self~has(it, "LOCK") & it["kind"] = "word" & \self~lockIsNoun(clause, i) then do; what = "SET"; value = "locked=true"; end
      when self~has(it, "ON") then do; what = "SET"; value = "power=true"; end
      when self~has(it, "OFF") then do; what = "SET"; value = "power=false"; end
      when self~has(it, "BRIGHTER") then do; what = "CHANGE"; value = "brightness=+"; end
      when self~has(it, "DIMMER") then do; what = "CHANGE"; value = "brightness=-"; end
      otherwise nop
    end
  end
  /* "increase the brightness by 20 points", "add 20 points": a change */
  if what = "" & (self~hasConcept(clause, "MORE") | self~hasConcept(clause, "LESS")) then do
    if self~hasConcept(clause, "BRIGHTNESS") | unit = "POINTS" then do
      what = "CHANGE"
      if self~hasConcept(clause, "MORE") then value = "brightness=+"
      else value = "brightness=-"
    end
  end
  /* a number with SET and no on/off word: set a level */
  if what = "" & num <> "" & unit <> "WATTS" then do
    if self~hasConcept(clause, "SET") | self~hasConcept(clause, "BRIGHTNESS") | self~hasConcept(clause, "TEMPERATURE") then do; what = "LEVEL"; value = unit; end
  end
  if what = "" then do
    if (exceptFirst | keep) & \self~hasConcept(clause, "ON") then do
      d = .directory~new; d["what"] = "EXCEPTKEEP"; d["value"] = ""
      return d
    end
    return .nil
  end
  if exceptFirst & keep then do
    d = .directory~new; d["what"] = "EXCEPTKEEP"; d["value"] = ""
    return d
  end
  d = .directory~new
  d["what"] = what
  d["value"] = value
  d["num"] = num
  d["unit"] = unit
  d["keep"] = keep
  return d

/* "lock" is a noun after "the" or before "in" */
::method lockIsNoun
  use strict arg clause, i
  if i > 1 then do
    if clause[i - 1]["text"] = "the" then return .true
  end
  return .false

/* the place a clause names, if any: In kitchen, */
::method placeOf
  use strict arg clause, state
  rooms = .array~new
  do it over clause
    do tag over it["concepts"]
      if tag~left(5) = "ROOM:" then rooms~append(tag~substr(6))
      if tag~left(6) = "ALIAS:" then do r over state["room_aliases"][tag~substr(7)]
        rooms~append(r)
      end
    end
  end
  if rooms~items = 0 then return .nil
  return rooms

/* Which devices a span refers to. within: restrict to these ids. */
::method refsIn
  use strict arg span, from, upto, state, scope, previous = (.array~new), within = .nil
  res = .directory~new
  res["ids"] = .array~new
  res["reason"] = ""
  res["why"] = ""
  named = .array~new; kinds = .array~new; groups = .array~new; rooms = .array~new
  all = .false; plural = .false; pronoun = .false; wattOp = ""; watts = ""; unknown = .array~new
  do i = from to upto
    it = span[i]
    do tag over it["concepts"]
      select
        when tag~left(4) = "DEV:" then named~append(tag~substr(5))
        when tag~left(10) = "GROUPNAME:" then groups~append(tag~substr(11))
        when tag~left(5) = "ROOM:" then rooms~append(tag~substr(6))
        when tag~left(6) = "ALIAS:" then do r over state["room_aliases"][tag~substr(7)]
          rooms~append(r)
        end
        when tag~left(5) = "KIND_" then do
          if tag = "KIND_LOCK" & self~has(it, "LOCK") & \self~lockIsNoun(span, i) then nop
          else do
            kinds~append(tag~substr(6)~lower)
            if it["text"]~right(1) = "s" then plural = .true
          end
        end
        when tag = "ALL" then all = .true
        when tag = "IT" | tag = "TOO" then pronoun = .true
        when tag = "ABOVE" then wattOp = ">"
        when tag = "BELOW" then wattOp = "<"
        otherwise nop
      end
    end
    if self~has(it, "NUM") & i < upto then do
      if self~has(span[i + 1], "WATTS") then watts = it["text"]
    end
    if it["kind"] = "unknown" & .HomeReader~FILLER~caselessWordPos(it["text"]) = 0 then unknown~append(it["text"])
  end
  if rooms~items = 0 & scope \== .nil then rooms = scope
  /* a name of a device inside a kind phrase ("window lamp") is the device */
  ids = .array~new
  /* named devices: a name shared by two devices is ambiguous, unless
     the place or the set already in hand settles it */
  byName = .directory~new
  do x over named
    nm = self~device(state, x)["name"]~lower
    if \byName~hasIndex(nm) then byName[nm] = .array~new
    if \byName[nm]~hasItem(x) then byName[nm]~append(x)
  end
  do nm over byName~allIndexes
    cands = byName[nm]
    if cands~items > 1 & within \== .nil then cands = self~keepIn(cands, within)
    if cands~items > 1 & rooms~items > 0 then cands = self~keepRooms(state, cands, rooms)
    if cands~items > 1 then do
      res["reason"] = "AMBIGUOUS"; res["ids"] = cands; res["why"] = "two devices are named" nm
      return res
    end
    do x over cands
      if \ids~hasItem(x) then ids~append(x)
    end
  end
  do g over groups
    do x over state["groups"][g]
      if \ids~hasItem(x) then ids~append(x)
    end
  end
  if kinds~items > 0 & named~items = 0 then do
    cands = .array~new
    do d over state["devices"]
      if \kinds~hasItem(d["kind"]) then iterate
      if rooms~items > 0 & \rooms~hasItem(d["room"]) then iterate
      if within \== .nil, \within~hasItem(d["id"]) then iterate
      if watts <> "" then do
        if wattOp = ">" & \(d["watts"] > watts) then iterate
        if wattOp = "<" & \(d["watts"] < watts) then iterate
      end
      cands~append(d["id"])
    end
    if \(all | plural) & cands~items > 1 then do
      res["reason"] = "AMBIGUOUS"; res["ids"] = cands; res["why"] = "more than one" kinds[1] "fits"
      return res
    end
    do x over cands
      if \ids~hasItem(x) then ids~append(x)
    end
  end
  if ids~items = 0 & pronoun then do
    if previous~items > 0 then ids = previous~copy
    else if state~hasIndex("device_context") then ids~append(state["device_context"])
  end
  /* an action with no object at all ("then off again") continues on the
     devices of the action before it */
  if ids~items = 0 & previous~items > 0 & named~items = 0 & kinds~items = 0 & groups~items = 0 & rooms~items = 0 & unknown~items = 0 & within == .nil then ids = previous~copy
  if ids~items = 0 & within == .nil then do
    res["reason"] = "NO_REFERENT"
    if unknown~items > 0 then res["why"] = "no device called" unknown[unknown~items]
    else res["why"] = "no device named"
  end
  res["ids"] = ids
  return res

::method keepIn
  use strict arg cands, within
  out = .array~new
  do x over cands
    if within~hasItem(x) then out~append(x)
  end
  return out

::method keepRooms
  use strict arg state, cands, rooms
  out = .array~new
  do x over cands
    if rooms~hasItem(self~device(state, x)["room"]) then out~append(x)
  end
  return out

::method device
  use strict arg state, id
  do d over state["devices"]
    if d["id"] = id then return d
  end
  return .nil

/* one operation for one device, or .nil when the device lacks the property */
::method opFor
  use strict arg act, id, state, plan
  d = self~device(state, id)
  parse value act["value"] with prop "=" val
  select
    when act["what"] = "SET" then nop
    when act["what"] = "CHANGE" then do
      if \d~hasIndex(prop) then return .nil
      step = act["num"]
      if step = "" then step = 10
      /* steps run in order: start from the value an earlier step set */
      base = d[prop]
      do op over plan["ops"]
        if op[1] = id & op[2] = prop then base = op[3]
      end
      if val = "+" then val = min(100, base + step)
      else val = max(0, base - step)
    end
    when act["what"] = "LEVEL" then do
      select
        when act["unit"] = "DEGREE" then prop = "temperature"
        when act["unit"] = "PERCENT" then prop = "brightness"
        when d~hasIndex("temperature") then prop = "temperature"
        when d~hasIndex("brightness") then prop = "brightness"
        when d~hasIndex("volume") then prop = "volume"
        otherwise return .nil
      end
      val = act["num"]
    end
    otherwise return .nil
  end
  if \d~hasIndex(prop) then return .nil
  return .array~of(id, prop, val)


/* The household: policy applied to a plan. */
::class HomeWorld public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute status get
::attribute targets get
::attribute changed get
::attribute final get      -- id -> directory of property -> value string
::attribute original get
::attribute reason get     -- why it was blocked, unsupported or not done

::method init
  expose status targets changed final original reason
  use strict arg state, plan
  original = self~snapshot(state)
  final = self~snapshot(state)
  changed = .array~new
  reason = ""
  policy = state["policy"]
  ids = .array~new
  do op over plan["ops"]
    if \ids~hasItem(op[1]) then ids~append(op[1])
  end
  status = plan["kind"]
  select
    when status = "clarify" then do
      targets = .array~new
      reason = plan["reason"]
      return
    end
    when status = "query" then do
      targets = .array~of(plan["target"])
      return
    end
    when status = "schedule" | status = "rule" then do
      targets = self~sorted(ids)
      return
    end
    otherwise nop
  end
  targets = self~sorted(ids)
  /* outside the device's range: unsupported */
  do op over plan["ops"]
    d = original[op[1]]
    if op[2] = "temperature" & d~hasIndex("min_temperature") then do
      if op[3] < d["min_temperature"] | op[3] > d["max_temperature"] then do
        status = "unsupported"; reason = "outside supported range"; return
      end
    end
    if (op[2] = "brightness" | op[2] = "volume") & (op[3] < 0 | op[3] > 100) then do
      status = "unsupported"; reason = "outside supported range"; return
    end
  end
  /* household security: unlocking while away */
  do op over plan["ops"]
    if op[2] = "locked" & op[3] = "false" & self~p(policy, "security_mode") = "away" & self~p(policy, "away_unlock") = "blocked" then do
      status = "blocked"; reason = "away mode blocks unlock"; return
    end
  end
  /* unavailable devices: blocked, unless the request allows part and the
     household allows partial execution */
  partial = plan["partial"] & self~p(policy, "allow_partial") = "true"
  skipped = 0
  do op over plan["ops"]
    if original[op[1]]["available"] = "false" then do
      if \partial then do
        status = "blocked"; reason = "unavailable device"; return
      end
    end
  end
  do op over plan["ops"]
    if final[op[1]]["available"] = "false" then do
      skipped = skipped + 1
      iterate
    end
    old = final[op[1]][op[2]]
    final[op[1]][op[2]] = op[3]
    if old <> op[3] then changed~append(op)
  end
  if skipped > 0 then status = "execute_partial"
  else status = "execute"
  if changed~items = 0 then status = "no_change"

::method p
  use strict arg policy, key
  if \policy~hasIndex(key) then return ""
  return .HomeReader~value(policy[key])

::method snapshot
  use strict arg state
  out = .directory~new
  do d over state["devices"]
    s = .directory~new
    do k over d~allIndexes
      s[k] = .HomeReader~value(d[k])
    end
    out[d["id"]] = s
  end
  return out

::method sorted
  use strict arg ids
  a = ids~copy
  return a~sort

/* the outcome in the words the question options use */
::method outcomeForms
  expose status changed
  out = .array~new
  do op over changed
    out~append(op[1] || "." || op[2] "becomes" op[3])
  end
  return out

::requires "json.cls"
