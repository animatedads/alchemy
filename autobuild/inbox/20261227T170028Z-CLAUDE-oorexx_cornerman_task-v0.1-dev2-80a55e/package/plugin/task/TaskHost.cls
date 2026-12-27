/* TaskHost.cls -- what Task SLAM asks of its host: the record, who may do what, the evidence, the clock and the ids
 * (TK14-TK16, REQ-00015541).  Task SLAM is ChatGPT's (oorexx_cornerman_task_slam) and is used as it is.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 Dec 2026.  Lane sleeper-hold. */

/* ------------------------------------------------------------------ */
::class TaskJournal public
/* One entry for each event: its number, the mark of the one before, and the core's mark over all of it.  A second entry says how
   many there are.  One activity of the core runs all plugin code, so nothing comes between the look and the write. */
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-26"
::method init
  expose c store prefix
  use strict arg c, task
  store = c~store("record")
  prefix = c~account || "|" || task || "|"

::method readVerified
  /* every event in order; raises 88.900 "NOT_SOUND why" and nothing else is done with the task */
  expose c store prefix
  use strict arg task
  out = .array~new
  before = ""
  most = self~kept(task)
  do n = 1
    v = store~get(prefix || right(n, 6, "0"))
    if v == .nil then leave
    parse var v mark "0a"x text
    if \c~sealHolds(prefix || text, mark) then raise syntax 88.900 array("NOT_SOUND event" n "does not hold")
    d = .TskData~copy(.CmJson~parse(text))
    if d["SEQ"] \== n~string | d["BEFORE"] \== before | d["EVENT"]["TASK"] \== task then raise syntax 88.900 array("NOT_SOUND event" n "stands in the wrong place")
    out~append(d["EVENT"])
    before = mark
  end
  /* an event may be there and its count not yet, when the machine stopped between the two writes; never the other way round */
  if out~items < most then raise syntax 88.900 array("NOT_SOUND event" out~items + 1 "is missing")
  return out

::method kept private
  expose c store prefix
  use strict arg task
  v = store~get(prefix || "count")
  if v == .nil then return 0
  parse var v mark "0a"x n
  if \c~sealHolds(prefix || "count" n, mark) then raise syntax 88.900 array("NOT_SOUND the count does not hold")
  return n

::method append
  /* .false when somebody was faster, or it could not be written */
  expose c store prefix
  use strict arg task, expected, event, context
  now = self~readVerified(task)
  if now~items \= expected then return .false
  n = expected + 1
  before = ""
  if expected > 0 then parse value store~get(prefix || right(expected, 6, "0")) with before "0a"x .
  d = .directory~new
  d["SEQ"] = n~string
  d["BEFORE"] = before
  d["EVENT"] = event
  text = .TskData~canonical(.TskData~copy(d))
  mark = c~seal(prefix || text)
  if mark == "" then return .false
  if \store~put(prefix || right(n, 6, "0"), mark || "0a"x || text) then return .false
  x = store~put(prefix || "count", c~seal(prefix || "count" n) || "0a"x || n)
  x = c~record("task.event", mark)      /* a digest in the core's own chain as well */
  return .true

/* ------------------------------------------------------------------ */
::class TaskWho public
/* Who does what.  The caller is made by the surface from the door that was used, never from an argument (TK05, TK08). */
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-26"
::constant AGENT "TASK.GET PLAN.PROPOSE STEP.CLAIM STEP.SUBMIT"
::constant PERSON "TASK.GET PLAN.SEAL"
::constant JUDGE "TASK.GET STEP.VERIFY"
::method caller class
  use strict arg kind, account = ""
  d = .directory~new
  d["KIND"] = kind
  d["ACTOR"] = kind~lower || ":" || account
  if kind == "JUDGE" then d["ACTOR"] = "cornerman:judge"
  return d
::method allowed
  use strict arg context, operation, hash
  if wordpos(context["KIND"], "AGENT PERSON JUDGE") = 0 then return .false
  return wordpos(operation, self~send(context["KIND"])) > 0
::method human
  use strict arg context
  return context["KIND"] == "PERSON"
::method actor
  use strict arg context
  return context["ACTOR"]
::method independent
  use strict arg context, other
  return context["KIND"] == "JUDGE" & other~left(6) == "agent:"

/* ------------------------------------------------------------------ */
::class TaskEvidence public
/* The programs that were handed in, and what Cornerman's own test runs found. */
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-26"
::method init
  expose c prefix
  use strict arg c, task
  prefix = c~account || "|" || task || "|"
::method keepProgram
  expose c prefix
  use strict arg sha, text
  return c~store("programs")~put(prefix || sha, text)
::method program
  expose c prefix
  use strict arg sha
  t = c~store("programs")~get(prefix || sha)
  if t == .nil then return .nil
  if .TskData~hash(t) \== sha then return .nil
  return t
::method artifactExists
  use strict arg sha
  return self~program(sha) \== .nil
::method keepResult
  /* answers the reference, or "" */
  expose c prefix
  use strict arg result
  text = .TskData~canonical(result)
  ref = "E" || .TskData~hash(text)~left(40)
  mark = c~seal(prefix || ref || text)
  if mark == "" then return ""
  if \c~store("results")~put(prefix || ref, mark || "0a"x || text) then return ""
  return ref
::method result
  expose c prefix
  use strict arg ref
  if \.TskData~idOK(ref) then return .nil
  v = c~store("results")~get(prefix || ref)
  if v == .nil then return .nil
  parse var v mark "0a"x text
  if \c~sealHolds(prefix || ref || text, mark) then return .nil
  d = .TskData~copy(.CmJson~parse(text))
  d["RESULT_SHA256"] = .TskData~hash(text)
  return d
::method readVerified
  use strict arg ref
  return self~result(ref)

/* ------------------------------------------------------------------ */
::class TaskClock public
/* Task SLAM takes whole seconds of at most nine digits, so they are counted from 2026. */
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-26"
::method init
  expose c
  use strict arg c
::method seconds
  expose c
  numeric digits 20
  t = .DateTime~fromIsoDate(c~now~left(19) || ".000000")
  return max(0, t~ticks - .DateTime~new(2026, 1, 1)~ticks)~string
::method words class
  /* seconds as a person reads them */
  use strict arg s
  numeric digits 20
  return .DateTime~new(2026, 1, 1)~addSeconds(s)~isoDate~left(16)~translate(" ", "T") "UTC"

/* ------------------------------------------------------------------ */
::class TaskIds public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-26"
::method make
  use strict arg request, purpose, n
  return purpose~left(1)~upper || .TskData~hash(request || "|" || purpose || "|" || n)~left(24)

::requires "TaskSlam.cls"
::requires "CornermanPlugins.cls"
