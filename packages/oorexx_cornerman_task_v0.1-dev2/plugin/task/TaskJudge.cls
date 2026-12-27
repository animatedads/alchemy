/* TaskJudge.cls -- the verdict: every sealed test of a step, run on Cornerman Bench (TK08-TK10, TK12, REQ-00015541).
 * The bench's plugin (oorexx_cornerman_bench) is used through its own tools and is not changed.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 Dec 2026.  Lane sleeper-hold. */
::class TaskJudge public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-27"
/* The codes of a refusal that name a fault of the program (TK09).  UB_ and the rest is always one.  The words are those that the
   Objective-C interpreter's README lists as "the real program would crash or do anything at all". */
::constant FAULTS "UNCAUGHT_EXCEPTION OVER_RELEASE USE_AFTER_FREE NIL_BLOCK NULL_POINTER DANGLING OUT_OF_BOUNDS UNINITIALIZED FORMAT NO_NIL DEADLOCK DOUBLE_FREE BAD_FREE NULL_CALL GROUP_LEFT_TWICE CONST VA_LIST"
::constant STEPS 1000000               /* asked of the bench; its operator's limit is lower and holds */

/* the engines that the bench offers now: STATE DONE with ENGINES, WAIT, or NONE with DETAIL */
::method engines class
  use strict arg c, key
  r = c~tool("bench.engines", .directory~new, key)
  if r["state"] == "WAIT" then return self~says("WAIT")
  if r["state"] \== "ANSWERED" | \r["ok"] then return self~says("NONE", self~why(r))
  out = self~says("DONE")
  out["ENGINES"] = .directory~new
  do e over r["value"]["engines"]
    d = .directory~new
    do k over .array~of("title", "version", "caution")
      d[k~upper] = ""
      if e[k] \== .nil then d[k~upper] = e[k]~string
    end
    out["ENGINES"][e["engine"]~string] = d
  end
  return out

/* What a run without a verdict leaves for the next one: the tests that are done, under the core's mark, and the uses of a tool that
   the bench turned away.  It gives the same answer to the same request for a quarter of an hour, so those get a new key. */
::method keep class
  use strict arg c, j
  if j["PARTS"] \== .nil then do k over j["PARTS"]~allIndexes
    x = c~store("results")~put(k, c~seal(k || j["PARTS"][k]) || "0a"x || j["PARTS"][k])
  end
  if j["AGAIN"] \== .nil then do k over j["AGAIN"]
    n = c~store("tasks")~get(k)
    if n == .nil then n = 0
    x = c~store("tasks")~put(k, n + 1)
  end
  return .true
::method partOf class private
  use strict arg c, k
  v = c~store("results")~get(k)
  if v == .nil then return .nil
  parse var v mark "0a"x why
  if \c~sealHolds(k || why, mark) then return .nil
  r = self~says("DONE")
  r["WHY"] = why
  return r

/* one attempt: STATE WAIT, NONE with DETAIL (the bench cannot be used now), UNFIT with DETAIL (it cannot run this program, which
   says nothing against the program: TK21), or DONE with VERDICT, TESTS (WHY of each) and VERSION.  All tests go at one time.  The
   keys are made from the attempt and the program, so asking again runs nothing twice (TK12). */
::method judge class
  use strict arg c, task, attempt, sha, step, program
  base = task || "|" || attempt || "|" || sha~left(16) || "|"
  waits = .false
  trouble = ""
  e = self~engines(c, base || "engines")
  if e["STATE"] == "WAIT" then waits = .true
  if e["STATE"] == "NONE" then return e
  tests = step["TESTS"]
  found = .array~new
  unfit = ""
  parts = .directory~new
  again = .array~new
  do i = 1 to tests~items
    kept = c~account || "|" || base || i
    r = self~partOf(c, kept || "|part")
    if r == .nil then do
      n = c~store("tasks")~get(kept || "|again")
      if n == .nil then n = 0
      r = self~one(c, base || i || "|" || n || "|", step, program, tests[i], "task" task step["ID"] "test" i)
    end
    if r["STATE"] == "DONE" then parts[kept || "|part"] = r["WHY"]
    if r["AGAIN"] \== .nil then again~append(kept || "|again")
    if r["STATE"] == "WAIT" then waits = .true
    if r["STATE"] == "NONE" then trouble = r["DETAIL"]
    if r["STATE"] == "UNFIT" then if unfit == "" then unfit = r["DETAIL"]
    found~append(r)
  end
  if waits then return self~says("WAIT")            /* also when one was turned away: the others go on to their end and close */
  if trouble \== "" then do
    out = self~says("NONE", parts~items "of" tests~items "tests are done;" trouble)
    out["PARTS"] = parts
    out["AGAIN"] = again
    return out
  end
  if unfit \== "" then return self~says("UNFIT", unfit)
  out = self~says("DONE")
  out["VERSION"] = ""
  if e["ENGINES"][step["ENGINE"]] \== .nil then out["VERSION"] = e["ENGINES"][step["ENGINE"]]["VERSION"]
  out["VERDICT"] = "PASS"
  out["TESTS"] = .array~new
  do i = 1 to found~items
    d = .directory~new
    d["N"] = i~string
    d["WHY"] = found[i]["WHY"]
    d["VERDICT"] = "PASS"
    if d["WHY"] \== "" then do
      d["VERDICT"] = "FAIL"
      out["VERDICT"] = "FAIL"
    end
    out["TESTS"]~append(d)
  end
  return out

/* open, run to the end, read the end, close.  Each needs the answer of the one before. */
::method one class private
  use strict arg c, key, step, program, test, title
  engine = step["ENGINE"]
  a = .directory~new
  a["engine"] = engine
  a["source"] = self~whole(engine, program, test["DRIVER"])
  if step["PLATFORM"] \== .nil then a["platform"] = step["PLATFORM"]
  a["input"] = test["INPUT"]
  a["title"] = title
  o = c~tool("bench.open", a, key || "open")
  if o["state"] == "WAIT" then return self~says("WAIT")
  if o["state"] == "ANSWERED" & \o["ok"] & o["code"] == "INVALID_ARGUMENT" then return self~says("UNFIT", self~inWords(o["detail"], engine, program, test["DRIVER"]))      /* it does not take this source */
  if o["state"] \== "ANSWERED" | \o["ok"] then return self~away(o)
  a = .directory~new
  a["session"] = o["value"]["session"]~string
  a["count"] = self~STEPS
  r = c~tool("bench.run", a, key || "run")
  if r["state"] == "WAIT" then return self~says("WAIT")
  if r["state"] \== "ANSWERED" | \r["ok"] then return self~away(r)
  a = .directory~new
  a["session"] = o["value"]["session"]~string
  a["step"] = self~plain(r["value"]["step"])
  s = c~tool("bench.state", a, key || "state")
  if s["state"] == "WAIT" then return self~says("WAIT")
  if s["state"] \== "ANSWERED" | \s["ok"] then return self~away(s)
  a = .directory~new
  a["session"] = o["value"]["session"]~string
  x = c~tool("bench.close", a, key || "close")
  if x["state"] == "WAIT" then return self~says("WAIT")      /* whether it could be closed does not change the verdict */
  f = r["value"]["refusal"]
  if f \== .nil then f = self~placed(f, engine, program, test["DRIVER"])
  if f \== .nil then if \self~counts(f, engine) & self~of(r["value"], "outcome") \== "LIMIT" then return self~says("UNFIT", self~refusalWords(f))
  if self~of(r["value"], "outcome") == "LIMIT" & f \== .nil then if wordpos(self~of(f, "code"), "LIMIT_STEPS STEP_LIMIT") = 0 then return self~says("UNFIT", self~refusalWords(f))
  out = self~says("DONE")
  out["WHY"] = self~compared(test, r["value"], s["value"], engine, f)
  return out

/* ---- dev2: the driver, and the IBM engines ---- */
::method ibm class
  use strict arg engine
  return engine~left(8) == "asm-ibm-"

::method whole class
  /* one source of the driver and the program (TD02) */
  use strict arg engine, program, driver
  if driver == .nil then return program
  nl = "0a"x
  if .TaskPlan~driverPlace(engine) == "FIRST" then return driver~strip("T", nl) || nl || program
  return program~strip("T", nl) || nl || driver
::method lineOf class
  /* a line of the whole source -> "on line N" of what was handed in, or "on line N of the driver" (TD03) */
  use strict arg n, engine, program, driver
  if n == "" | n == "0" | \datatype(n, "W") then return ""
  if driver == .nil then return "on line" n
  nl = "0a"x
  if .TaskPlan~driverPlace(engine) == "FIRST" then do
    d = driver~strip("T", nl)~countStr(nl) + 1
    if n <= d then return "on line" n "of the driver"
    return "on line" n - d
  end
  p = program~strip("T", nl)~countStr(nl) + 1
  if n <= p then return "on line" n
  return "on line" n - p "of the driver"
::method inWords class
  /* a source that is not taken: the bench's words have "line N" somewhere, or not at all */
  use strict arg detail, engine, program, driver
  if driver == .nil then return detail
  out = ""
  rest = detail
  do while rest~pos("line ") > 0
    parse var rest a "line " rest
    k = rest~verify("0123456789")
    if k = 0 then k = rest~length + 1
    n = rest~left(k - 1)
    rest = rest~substr(k)
    out = out || a || "line "
    if n == "" then iterate
    w = self~lineOf(n, engine, program, driver)
    if w == "" then out = out || n
    else out = out || w~substr(9)                 /* behind "on line " */
  end
  return out || rest
::method placed class
  /* the bench's refusal with PLACE in words.  In a run of an IBM engine the line is one of the translated program, so none is given */
  use strict arg f, engine, program, driver
  d = f~copy
  d["place"] = ""
  if \self~ibm(engine) then d["place"] = self~lineOf(self~of(f, "line"), engine, program, driver)
  return d
::method counts class
  /* TK09, TD06: a fault of the program?  For an IBM engine: where the real machine ends the program too */
  use strict arg f, engine
  code = self~of(f, "code")
  if self~ibm(engine) then return wordpos(code, "MESSAGE UNINITIALISED") > 0 | self~of(f, "hint")~left(21) == "The machine sends MCH"
  return self~isFault(code)

::method away class private
  /* no answer, or the bench turned this use away */
  use strict arg r
  d = self~says("NONE", self~why(r))
  if r["state"] == "ANSWERED" then d["AGAIN"] = .true
  return d

::method isFault class
  use strict arg code
  if code~left(3) == "UB_" then return .true
  return wordpos(code, self~FAULTS) > 0 & code~words = 1

::method refusalWords class private
  use strict arg f
  t = self~of(f, "code")
  if f["place"] \== .nil then if f["place"] \== "" then t = t f["place"]
  t = t || "." self~of(f, "message")
  if self~of(f, "hint") \== "" then t = t self~of(f, "hint")
  return t~strip

/* "" when the end is what the test asks for, else why not, in one or a few lines (TK09, TK10) */
::method compared class
  use strict arg test, run, state, engine, f
  if f \== .nil then if self~counts(f, engine) then do
    if self~ibm(engine) then return "it ended with an error:" self~refusalWords(f)
    return "it did something that the language does not allow:" self~refusalWords(f)
  end
  if \self~yes(run["ended"]) | self~of(run, "outcome") == "LIMIT" then return "it had not ended after" self~plain(run["step"]) "steps, and the bench runs no more for this account"
  want = self~trimmed(test["EXPECT"])
  got = self~trimmed(self~of(state, "output"))
  if state["shownDifferently"] \== .nil then return "its output is not text, or far too long"
  if want \== got then return self~difference(want, got)
  exit = .TaskPlan~exitOf(test)
  value = self~of(run, "value")
  if value == "" then do                 /* a chip has no value of main */
    if test["EXIT"] == "" then return ""
    return "it must end with" exit || ", and this engine gives no such value"
  end
  if value \== exit then return "the output is right, and it ended with" value "where" exit "is asked for"
  return ""

::method difference class private
  use strict arg want, got
  w = want~makeArray("0a"x)
  g = got~makeArray("0a"x)
  do i = 1 to max(w~items, g~items)
    a = w[i]
    b = g[i]
    if a \== .nil & b \== .nil then if a == b then iterate
    if a == .nil then return "line" i "should not be there:" self~quoted(b)
    if b == .nil then return "line" i "is missing:" self~quoted(a)
    t = "line" i "differs: expected" self~quoted(a) "and came" self~quoted(b)
    if a~strip == b~strip then t = t || ". Only blanks at the start or the end of the line differ"
    return t
  end
  return "the output differs"

::method quoted class private
  use strict arg t
  if t~length > 200 then t = .CmJson~cut(t, 200) || " [...]"
  return '"' || t || '"'

::method trimmed class private
  use strict arg t
  do while t~right(1) == "0a"x & t \== ""
    t = t~left(t~length - 1)
  end
  return t

::method plain class
  use strict arg v
  if v~isA(.CmJsonNum) then v = v~text
  return v~string
::method of class private
  use strict arg d, k
  v = d[k]
  if v == .nil then return ""
  return self~plain(v)
::method yes class private
  use strict arg v
  if v == .nil then return .false
  if v~isA(.JSONBoolean) | v~isA(.CmJsonBool) then return v~value = 1
  return v~string == "1"
::method why class private
  use strict arg r
  if r["state"] == "ANSWERED" then return "the bench says" r["code"] || ":" r["detail"]
  return "the bench cannot be used now:" r["detail"]
::method says class private
  use strict arg state, detail = ""
  d = .directory~new
  d["STATE"] = state
  d["DETAIL"] = detail
  return d

::requires "TaskPlan.cls"
::requires "CornermanPlugins.cls"
