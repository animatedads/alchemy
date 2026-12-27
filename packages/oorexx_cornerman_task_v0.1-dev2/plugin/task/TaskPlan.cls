/* TaskPlan.cls -- a plan as an agent writes it, checked, and made into what Task SLAM seals (TK01-TK04, REQ-00015541).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 Dec 2026.  Lane sleeper-hold.
 * It needs no store, no network and no clock. */
::class TaskPlan public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-27"
::constant MOST_STEPS 10
::constant MOST_TESTS 10               /* of one step */
::constant MOST_ALL_TESTS 40           /* so that /approvals can show all: at most 200 fields */
::constant MOST_TEXT 3500              /* characters of an input or an expected output; the page shows 4000 of a field */
::constant MOST_PLAN 40000             /* bytes of the whole plan */
::constant LEASE_MINUTES 60
/* dev2 (TD02, TD05).  In a source of the IBM languages the first program runs, so a driver stands in front of the program. */
::constant DRIVER_FIRST "asm-ibm-cl asm-ibm-rpg asm-ibm-rpgle asm-ibm-mi"
::constant DRIVER_LAST "c cpp objc"
::constant PLATFORM_ENGINES "c cpp"
::constant PLATFORMS "linux ibmi aix64 aix32"
::method driverPlace class
  /* FIRST, LAST, or "" when the engine takes no driver */
  use strict arg engine
  if wordpos(engine, self~DRIVER_FIRST) > 0 then return "FIRST"
  if wordpos(engine, self~DRIVER_LAST) > 0 then return "LAST"
  return ""

/* the text -> CODE OK with PLAN (title scope steps not_taken, plain strings), or CODE INVALID with DETAIL that names the place */
::method read class
  use strict arg text
  if text~length > self~MOST_PLAN then return self~no("the plan is" text~length "bytes; at most" self~MOST_PLAN "can be shown to the person")
  signal on syntax name notJson
  j = .CmJson~parse(text)
  signal off syntax
  signal on syntax name wrong
  call fields j, "the plan", "title scope steps", "not_taken idea for plan missing"
  p = .directory~new
  p["title"] = textOf(j["title"], "title", 1, 100, .true)
  p["scope"] = textOf(j["scope"], "scope", 1, 2000)
  steps = listOf(j["steps"], "steps", 1, self~MOST_STEPS)
  p["steps"] = .array~new
  known = .directory~new
  all = 0
  do i = 1 to steps~items
    at = "steps[" || i || "]"
    x = steps[i]
    call fields x, at, "id text engine tests", "after attempts platform"
    d = .directory~new
    d["id"] = textOf(x["id"], at".id", 1, 12, .true)
    if d["id"]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") > 0 then call bad at".id", "has letters and digits only"
    if known~hasIndex(d["id"]) then call bad at".id", "is used twice:" d["id"]
    d["text"] = textOf(x["text"], at".text", 1, 1000)
    d["engine"] = textOf(x["engine"], at".engine", 1, 32, .true)
    d["platform"] = ""
    if x["platform"] \== .nil then do
      d["platform"] = textOf(x["platform"], at".platform", 1, 16, .true)
      if wordpos(d["engine"], self~PLATFORM_ENGINES) = 0 then call bad at".platform", "is for c and cpp only, not for" d["engine"]
      if wordpos(d["platform"], self~PLATFORMS) = 0 | d["platform"]~words \= 1 then call bad at".platform", "must be one of" self~PLATFORMS
    end
    d["attempts"] = ""                                           /* the host gives 3 more than were used */
    if x["attempts"] \== .nil then d["attempts"] = whole(x["attempts"], at".attempts", 1, 100)
    d["after"] = .array~new
    if x["after"] \== .nil then do
      a = listOf(x["after"], at".after", 0, self~MOST_STEPS)
      do k = 1 to a~items
        b = textOf(a[k], at".after["k"]", 1, 12, .true)
        if \known~hasIndex(b) then call bad at".after["k"]", "must name a step that stands before this one:" b
        if \d["after"]~hasItem(b) then d["after"]~append(b)
      end
    end
    known[d["id"]] = d
    ts = listOf(x["tests"], at".tests", 1, self~MOST_TESTS)
    d["tests"] = .array~new
    do k = 1 to ts~items
      tat = at".tests["k"]"
      call fields ts[k], tat, "expect", "input exit driver"
      t = .directory~new
      t["input"] = ""
      if ts[k]["input"] \== .nil then t["input"] = textOf(ts[k]["input"], tat".input", 0, self~MOST_TEXT)
      t["driver"] = ""
      if ts[k]["driver"] \== .nil then do
        t["driver"] = textOf(ts[k]["driver"], tat".driver", 1, self~MOST_TEXT)
        if self~driverPlace(d["engine"]) == "" then call bad tat".driver", "cannot be used with the engine" d["engine"] || "; it can with" self~DRIVER_FIRST self~DRIVER_LAST
      end
      t["expect"] = textOf(ts[k]["expect"], tat".expect", 0, self~MOST_TEXT)
      t["exit"] = ""
      if ts[k]["exit"] \== .nil then t["exit"] = whole(ts[k]["exit"], tat".exit", -2147483648, 2147483647)
      d["tests"]~append(t)
      all = all + 1
    end
    p["steps"]~append(d)
  end
  if all > self~MOST_ALL_TESTS then call bad "steps", "have" all "tests; the person can be shown" self~MOST_ALL_TESTS
  p["not_taken"] = .array~new
  if j["not_taken"] \== .nil then do
    n = listOf(j["not_taken"], "not_taken", 0, 20)
    do i = 1 to n~items
      at = "not_taken[" || i || "]"
      call fields n[i], at, "text", "id state why"
      d = .directory~new
      d["text"] = textOf(n[i]["text"], at".text", 1, 300)
      do k over .array~of("id", "state", "why")
        d[k] = ""
        if n[i][k] \== .nil then d[k] = textOf(n[i][k], at"."k, 0, 300)
      end
      p["not_taken"]~append(d)
    end
  end
  r = .directory~new
  r["CODE"] = "OK"
  r["PLAN"] = p
  return r
notJson:
  return self~no("the plan is not sound JSON")
wrong:
  o = condition("O")
  if o~code \= 88.900 then raise propagate
  why = o~additional[1]~string
  if why~word(1) \== "WRONG" then raise propagate
  return self~no(why~substr(7))

::method no class private
  use strict arg detail
  r = .directory~new
  r["CODE"] = "INVALID"
  r["DETAIL"] = detail
  return r

/* What Task SLAM takes.  engines: id -> directory TITLE VERSION CAUTION, as the bench offers them now.  state: what TaskSlam~get
   gives.  CODE OK with PLAN, or INVALID with DETAIL.  BranchPlan (oorexx_cornerman_branches_plan) says what could never run. */
::method forEngine class
  use strict arg p, engines, state, hasher
  numeric digits 20
  out = .directory~new
  out["REVISION"] = "r" || (state["REVISIONS"]~items + 1)
  out["PARENT_HASH"] = state["PLAN_HASH"]
  out["TITLE"] = p["title"]
  out["SCOPE"] = p["scope"]
  out["STEPS"] = .array~new
  budget = state["CHARGED"]
  do s over p["steps"]
    e = engines[s["engine"]]
    if e == .nil then return self~no("the step" s["id"] "names an engine that the bench does not offer:" s["engine"] || ". It offers" engines~allIndexes~sort~makeString("L", " "))
    used = state["COUNTS"][s["id"]]
    if used == .nil then used = 0
    most = s["attempts"]
    if most == "" then most = used + 3
    d = .directory~new
    d["ID"] = s["id"]
    d["TEXT"] = s["text"]
    d["DEPENDS"] = s["after"]~copy
    d["ENGINE"] = s["engine"]
    d["ENGINE_TITLE"] = e["TITLE"]
    d["ENGINE_VERSION"] = e["VERSION"]
    d["CAUTION"] = e["CAUTION"]
    if s["platform"] \== "" then d["PLATFORM"] = s["platform"]      /* only when given: without it the hash is that of dev1 (TD08) */
    d["TESTS"] = .array~new
    do t over s["tests"]
      y = .directory~new
      y["INPUT"] = t["input"]
      y["EXPECT"] = t["expect"]
      y["EXIT"] = t["exit"]
      if t["driver"] \== "" then y["DRIVER"] = t["driver"]
      d["TESTS"]~append(y)
    end
    /* one unit of the budget is one attempt */
    d["BUDGET"] = most~string
    d["MAX_ATTEMPTS"] = most~string
    d["LEASE_SECONDS"] = (self~LEASE_MINUTES * 60)~string
    d["MAX_SECONDS"] = (self~LEASE_MINUTES * 60)~string
    d["EFFECT"] = "INTERNAL"
    d["TEST_TEMPLATE"] = self~template(d, hasher)
    d["TEMPLATE_HASH"] = hasher~hash(d["TEST_TEMPLATE"])
    budget = budget + max(0, most - used)
    out["STEPS"]~append(d)
  end
  out["BUDGET"] = budget~string
  out["NOT_TAKEN"] = .array~new
  do n over p["not_taken"]
    d = .directory~new
    do k over n~allIndexes
      d[k~upper] = n[k]
    end
    out["NOT_TAKEN"]~append(d)
  end
  never = .BranchPlan~new(hasher)~stuck(out, state)
  if never~items > 0 then return self~no("this revision could never be finished:" never~makeString("L", "; ") || ". Give more attempts")
  r = .directory~new
  r["CODE"] = "OK"
  r["PLAN"] = out
  return r

/* The form that a verdict is bound to.  The texts of the tests stand in the plan; here are their digests, so that nothing in a
   test can look like a field of the form. */
::method template class
  use strict arg step, hasher
  t = "CORNERMAN TASK TEST 1" || "0a"x || "task: {TASK}" || "0a"x || "step: {STEP}" || "0a"x || "revision: {REVISION}" || "0a"x || "attempt: {ATTEMPT}" || "0a"x || "build-sha256: {BUILD_SHA256}" || "0a"x || "engine:" step["ENGINE"]
  if step["PLATFORM"] \== .nil then t = t || "0a"x || "platform:" step["PLATFORM"]
  do i = 1 to step["TESTS"]~items
    x = step["TESTS"][i]
    t = t || "0a"x || "test" i || ": exit" self~exitOf(x) "input" hasher~hash(x["INPUT"]) "expect" hasher~hash(x["EXPECT"])
    if x["DRIVER"] \== .nil then t = t "driver" hasher~hash(x["DRIVER"])
  end
  return t

::method exitOf class
  use strict arg test
  if test["EXIT"] == "" then return "0"
  return test["EXIT"]

/* What the person sees: name and value of each field, everything that the hash covers and a person can judge (TK05). */
::method shown class
  use strict arg plan
  out = .array~new
  out~append(pair("What it is for", plan["SCOPE"]))
  do s over plan["STEPS"]
    n = "Step" s["ID"]
    after = ""
    if s["DEPENDS"]~items > 0 then after = ", after" s["DEPENDS"]~makeString("L", " and ")
    out~append(pair(n || after || ", in" s["ENGINE_TITLE"] "(" || s["ENGINE"] s["ENGINE_VERSION"] || "), at most" s["MAX_ATTEMPTS"] "attempts", s["TEXT"]))
    if s["PLATFORM"] \== .nil then out~append(pair(n || ": it is run as on this platform", s["PLATFORM"]))
    if s["CAUTION"] \== "" then out~append(pair(n || ": the bench warns about this language", s["CAUTION"]))
    do i = 1 to s["TESTS"]~items
      t = s["TESTS"][i]
      if t["DRIVER"] \== .nil then out~append(pair(n "test" i || ": this source calls the program", t["DRIVER"]))
      if t["INPUT"] \== "" then out~append(pair(n "test" i || ": the program reads", t["INPUT"]))
      out~append(pair(n "test" i || ": it must print exactly this, and end with" self~exitOf(t), t["EXPECT"]))
    end
  end
  do d over plan["NOT_TAKEN"]
    w = d["STATE"]
    if d["WHY"] \== "" then w = w || ":" d["WHY"]
    out~append(pair("Way not taken:" d["TEXT"], w~strip("L", ":")~strip))
  end
  return out

/* ---- small checks; each raises WRONG with the place ---- */
::routine bad
  use strict arg at, why
  raise syntax 88.900 array("WRONG" at why)

::routine fields
  use strict arg x, at, must, may
  if x == .nil then call bad at, "must be an object"
  if \x~isA(.MapCollection) then call bad at, "must be an object"
  dot = at || "."
  if at == "the plan" then dot = ""
  do k over x~allIndexes~sort
    if wordpos(k, must may) = 0 | k~words \= 1 then call bad dot || k~left(40)~strip, "is not a field of a plan"
  end
  do k over must~makeArray(" ")
    if x[k] == .nil then call bad dot || k, "is missing"
  end
  return

::routine listOf
  use strict arg x, at, least, most
  if \x~isA(.Array) then call bad at, "must be a list"
  if x~items < least | x~items > most then call bad at, "must have" least "to" most "entries, not" x~items
  return x

::routine textOf
  use strict arg x, at, least, most, line = .false
  if \x~isA(.String) then call bad at, "must be text"
  if x~class == .String then call bad at, "must be text in quotes"
  t = x~string
  n = t~length - t~translate(copies("80"x, 64), xrange("80"x, "bf"x))~countStr("80"x)      /* characters of UTF-8 */
  if n < least | n > most then call bad at, "must have" least "to" most "characters, not" n
  if line then if t~verify(xrange("00"x, "1f"x), "M") > 0 then call bad at, "must be one line"
  if t~pos("00"x) > 0 then call bad at, "holds a character that no text has"
  return t

::routine whole
  use strict arg x, at, least, most
  if x~isA(.JSONBoolean) | \x~isA(.String) then call bad at, "must be a whole number"
  t = x~string
  if \datatype(t, "W") then call bad at, "must be a whole number"
  if t < least | t > most then call bad at, "must be from" least "to" most
  return (t + 0)~string

::routine pair
  use strict arg n, v
  d = .directory~new
  d["name"] = n
  d["value"] = v
  return d

::requires "CornermanPlugins.cls"
::requires "BranchPlan.cls"
