/* CmTaskSurface.cls -- Task SLAM as a Cornerman plugin: a plan with tests that a person seals, and a verdict that no agent gives
 * (REQ-00015541, TK01-TK20).
 * Architecture: Tom Dyer (26 Dec 2026: "converting programming jobs from an essay writing competition to a testable job").
 * Engine: ChatGPT (oorexx_cornerman_task_slam, not changed).  Code here: Claude (Opus 5.6), 26 Dec 2026.  Lane sleeper-hold.
 *
 * Each tool is a PROTECTED method; the core has checked sign-in, role, scope and the arguments.  A pass that waits for the bench is
 * thrown away by the core and run again, so everything that is kept is written after the last answer of the bench. */
::requires "CornermanPlugins.cls"
::requires "TaskPlan.cls"
::requires "TaskHost.cls"
::requires "TaskJudge.cls"

::class CmTaskSurface public subclass CmPluginSurface
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-27"

/* ---- the tools ---- */
::method toolPropose protected
  v = arg(1, "A")
  c = self~context(v)
  a = self~given("task.propose", v)
  signal on syntax name broke
  p = .TaskPlan~read(a["plan"])
  if p["CODE"] \== "OK" then return self~failed("INVALID_ARGUMENT", p["DETAIL"])
  id = a["task"]
  new = id == ""
  if new then do
    n = self~count(c)
    if n >= 50 then return self~failed("CONFLICT", "an account keeps at most 50 tasks")
    id = "K" || (n + 1)
  end
  else if \self~there(c, id) then return self~nothing(id)
  e = .TaskJudge~engines(c, "engines|" || c~requestId)
  if e["STATE"] == "WAIT" then return self~ok("waiting")
  if e["STATE"] == "NONE" then return self~failed("PLUGIN_UNAVAILABLE", e["DETAIL"])
  t = self~engine(c, id)
  me = self~agent(c)
  s = t~get(me)
  p = .TaskPlan~forEngine(p["PLAN"], e["ENGINES"], s, .TskData)
  if p["CODE"] \== "OK" then return self~failed("INVALID_ARGUMENT", p["DETAIL"])
  h = .TskData~hashRecord(p["PLAN"])
  if self~declined(c, id, h) then return self~failed("CONFLICT", "the person said no to exactly this plan. Ask them what should be different")
  if h == s["PLAN_HASH"] | h == s["DRAFT_HASH"] then return self~ok(self~view(c, id, s, "This plan is there already."))
  q = self~request(c, "PLAN.PROPOSE", s)
  q["PLAN"] = p["PLAN"]
  r = t~execute(me, q)
  if r["CODE"] \== "OK" then return self~refused(r)
  if new then if \c~store("tasks")~put(c~account || "|count", id~substr(2)) then return self~failed("INTERNAL", "it could not be written")
  return self~ok(self~view(c, id, t~get(me), "The plan waits for the person's yes at /approvals. No tool can give it. Tell the person, and stop here until they have answered."))
broke:
  return self~trouble(c, condition("O"))

::method toolList protected
  c = self~context(arg(1, "A"))
  signal on syntax name broke
  out = .array~new
  do i = 1 to self~count(c)
    id = "K" || i
    d = .directory~new
    d["task"] = id
    s = self~stateOf(c, id)
    if s == .nil then do
      d["title"] = ""
      d["state"] = "not sound"
    end
    else do
      d["title"] = self~plan(s)["TITLE"]
      d["state"] = self~word(c, id, s)
    end
    out~append(d)
  end
  d = .directory~new
  d["tasks"] = out
  return self~ok(d)
broke:
  return self~trouble(c, condition("O"))

::method toolShow protected
  v = arg(1, "A")
  c = self~context(v)
  id = self~given("task.show", v)["task"]
  signal on syntax name broke
  if \self~there(c, id) then return self~nothing(id)
  return self~ok(self~view(c, id, self~engine(c, id)~get(self~agent(c)), "", .true))
broke:
  return self~trouble(c, condition("O"))

::method toolClaim protected
  v = arg(1, "A")
  c = self~context(v)
  a = self~given("task.claim", v)
  id = a["task"]
  signal on syntax name broke
  if \self~there(c, id) then return self~nothing(id)
  t = self~engine(c, id)
  me = self~agent(c)
  s = t~get(me)
  if s["PLAN"] == .nil then return self~failed("CONFLICT", "no plan of" id "is sealed. The person says yes at /approvals; a tool cannot")
  q = self~request(c, "STEP.CLAIM", s)
  q["PLAN_HASH"] = s["PLAN_HASH"]
  q["STEP"] = a["step"]
  q["RESERVE"] = "1"
  r = t~execute(me, q)
  if r["CODE"] \== "OK" then do
    if r["DETAIL"] == "lease active" then return self~failed("CONFLICT", "an attempt at" a["step"] "is under way. If it is yours, task.show has its attempt and fence")
    if r["DETAIL"] == "attempt limit" then return self~failed("CONFLICT", self~closedWords(a["step"]))
    if r["DETAIL"] == "PASSED" then return self~failed("CONFLICT", a["step"] "has passed")
    if r["DETAIL"] == "AWAITING_VERIFICATION" then return self~failed("CONFLICT", "a program for" a["step"] "is handed in and has no verdict yet. Call task.check")
    if r["DETAIL"]~word(1) == "dependency" then return self~failed("CONFLICT", r["DETAIL"]~word(2) "must pass before" a["step"])
    return self~refused(r)
  end
  d = self~stepWords(s["STEPS"][a["step"]]["DEF"])
  d["task"] = id
  d["attempt"] = r["ATTEMPT"]
  d["fence"] = r["FENCE"]
  d["until"] = .TaskClock~words(r["EXPIRES"])
  d["next"] = "Write one whole program for this step and give it to task.submit. Cornerman runs every test; you do not report results."
  if d["tests"][1]["driver"] \== .nil then d["next"] = "Write what the driver of each test calls, without the driver itself, and give it to task.submit. Cornerman puts them together and runs every test; you do not report results."
  return self~ok(d)
broke:
  return self~trouble(c, condition("O"))

::method toolSubmit protected
  v = arg(1, "A")
  c = self~context(v)
  a = self~given("task.submit", v)
  id = a["task"]
  signal on syntax name broke
  if \self~there(c, id) then return self~nothing(id)
  t = self~engine(c, id)
  me = self~agent(c)
  s = t~get(me)
  x = self~attempt(s, a["step"])
  if x == .nil then return self~failed("CONFLICT", "claim" a["step"] "first, with task.claim")
  if x["ID"] \== a["attempt"] | x["FENCE"] \== a["fence"] then return self~failed("CONFLICT", "that is not the attempt that is under way")
  sha = .TskData~hash(a["program"])
  if x["STATUS"] \== "RUNNING" then do
    if x["BUILD"] == sha & x["EVIDENCE"] \== "" then return self~ok(self~verdict(c, id, s, a["step"], x, .true))      /* TK15 */
    if x["STATUS"] == "AWAITING_VERIFICATION" then return self~failed("CONFLICT", "a program is handed in for this attempt. Call task.check for its verdict")
    return self~failed("CONFLICT", "this attempt is over. Claim the step again for another")
  end
  if .TaskClock~new(c)~seconds >= x["EXPIRES"] then return self~failed("CONFLICT", "the time of this attempt was over at" .TaskClock~words(x["EXPIRES"]) || ". Claim the step again")
  j = .TaskJudge~judge(c, id, x["ID"], sha, s["STEPS"][a["step"]]["DEF"], a["program"])
  if j["STATE"] == "WAIT" then return self~ok("waiting")
  if j["STATE"] == "UNFIT" then do      /* TK21: a gap of the bench, and nothing against the program */
    d = self~short(id, a["step"], x)
    d["program"] = sha
    d["state"] = "not judged"
    d["why"] = "the bench cannot run this program:" j["DETAIL"]
    d["next"] = "This is no verdict. If that line is sound, the bench has a gap there, and that says nothing against the program. The attempt goes on until" .TaskClock~words(x["EXPIRES"]) || ". Hand in a program that does without it, with the same attempt and fence."
    return self~ok(d)
  end
  /* from here on nothing waits any more, so what is written stays */
  if \.TaskEvidence~new(c, id)~keepProgram(sha, a["program"]) then return self~failed("INTERNAL", "it could not be written")
  q = self~request(c, "STEP.SUBMIT", s)
  q["PLAN_HASH"] = s["PLAN_HASH"]
  q["STEP"] = a["step"]
  q["ATTEMPT"] = x["ID"]
  q["FENCE"] = x["FENCE"]
  q["BUILD"] = sha
  r = t~execute(me, q)
  if r["CODE"] \== "OK" then return self~refused(r)
  return self~enter(c, id, t, a["step"], j)
broke:
  return self~trouble(c, condition("O"))

::method toolCheck protected
  v = arg(1, "A")
  c = self~context(v)
  a = self~given("task.check", v)
  id = a["task"]
  signal on syntax name broke
  if \self~there(c, id) then return self~nothing(id)
  t = self~engine(c, id)
  s = t~get(self~agent(c))
  x = self~attempt(s, a["step"])
  if x == .nil then return self~failed("CONFLICT", "nothing is handed in for" a["step"])
  if x["EVIDENCE"] \== "" then return self~ok(self~verdict(c, id, s, a["step"], x, .true))
  if x["STATUS"] \== "AWAITING_VERIFICATION" then return self~failed("CONFLICT", "nothing is handed in for" a["step"])
  program = .TaskEvidence~new(c, id)~program(x["BUILD"])
  if program == .nil then return self~failed("INTERNAL", "the program that was handed in is not there as it was")
  j = .TaskJudge~judge(c, id, x["ID"], x["BUILD"], s["STEPS"][a["step"]]["DEF"], program)
  if j["STATE"] == "WAIT" then return self~ok("waiting")
  if j["STATE"] == "UNFIT" then do      /* TK22: the engine has no other way out of a program that is handed in */
    f = .directory~new
    f["N"] = "0"
    f["VERDICT"] = "FAIL"
    f["WHY"] = "no test was judged: the bench cannot run this program. That is a gap of the bench, and nothing against the program." j["DETAIL"]
    j["STATE"] = "DONE"
    j["VERDICT"] = "FAIL"
    j["VERSION"] = ""
    j["TESTS"] = .array~of(f)
  end
  return self~enter(c, id, t, a["step"], j)
broke:
  return self~trouble(c, condition("O"))

/* the verdict of the bench into the record, by Cornerman's own actor (TK08); without one the attempt waits (TK12) */
::method enter private
  use strict arg c, id, t, step, j
  s = t~get(self~agent(c))
  x = self~attempt(s, step)
  if j["STATE"] \== "DONE" then do
    y = .TaskJudge~keep(c, j)
    d = self~short(id, step, x)
    d["state"] = "no verdict yet"
    d["why"] = j["DETAIL"]
    d["next"] = "The program is kept and the attempt is not lost. Call task.check later."
    return self~ok(d)
  end
  def = s["STEPS"][step]["DEF"]
  e = .directory~new
  e["SCHEMA"] = "alchemytest.testbox.result/1"      /* the one form of result that the engine takes; JUDGE says who made it */
  e["JUDGE"] = "cornerman bench"
  e["TASK"] = id
  e["STEP"] = step
  e["REVISION"] = s["PLAN"]["REVISION"]
  e["ATTEMPT"] = x["ID"]
  e["BUILD_SHA256"] = x["BUILD"]
  e["FORM_SHA256"] = .TskData~hash(.TskData~form(def["TEST_TEMPLATE"], id, step, e["REVISION"], x["ID"], x["BUILD"]))
  e["ENGINE"] = def["ENGINE"]
  e["ENGINE_VERSION"] = j["VERSION"]
  e["TESTS"] = j["TESTS"]
  e["VERDICT"] = j["VERDICT"]
  e["AT"] = c~now
  ref = .TaskEvidence~new(c, id)~keepResult(e)
  if ref == "" then return self~failed("INTERNAL", "the verdict could not be written. Call task.check")
  q = self~request(c, "STEP.VERIFY", s)
  q["PLAN_HASH"] = s["PLAN_HASH"]
  q["STEP"] = step
  q["ATTEMPT"] = x["ID"]
  q["FENCE"] = x["FENCE"]
  q["EVIDENCE_REF"] = ref
  r = t~execute(.TaskWho~caller("JUDGE"), q)
  if r["CODE"] \== "OK" then return self~refused(r)
  x = c~meter("task.verdicts", 1)
  s = t~get(self~agent(c))
  return self~ok(self~verdict(c, id, s, step, self~attempt(s, step), .false))

/* ---- the person's page: the core shows it and asks these two (TK05, TK06) ---- */
::method listWaiting protected
  c = self~context(arg(1, "A"))
  signal on syntax name broke
  out = .array~new
  do i = 1 to self~count(c)
    id = "K" || i
    s = self~stateOf(c, id)
    if s == .nil then iterate
    if s["DRAFT"] == .nil then iterate
    if self~declined(c, id, s["DRAFT_HASH"]) then iterate
    p = s["DRAFT"]
    d = .directory~new
    d["id"] = self~pageId(c, id, s)
    d["kind"] = "DECIDE"
    d["what"] = "Seal the plan of" id || ":" p["TITLE"]
    if s["PLAN"] \== .nil then d["what"] = "Seal a new plan of" id "in place of" s["PLAN"]["REVISION"] || ":" p["TITLE"]
    d["fields"] = .TaskPlan~shown(p)
    d["expires"] = self~pageEnd(c)
    out~append(d)
  end
  d = .directory~new
  d["waiting"] = out
  return self~ok(d)
broke:
  return self~trouble(c, condition("O"))

::method takeAnswer protected
  v = arg(1, "A")
  c = self~context(v)
  a = self~given("task.approval_answer", v)
  signal on syntax name broke
  d = .directory~new
  d["state"] = "GONE"
  d["detail"] = ""
  parse value a["id"] with id "_" .
  if \self~there(c, id) then return self~ok(d)
  t = self~engine(c, id)
  person = .TaskWho~caller("PERSON", c~account)
  s = t~get(person)
  if s["DRAFT"] == .nil then return self~ok(d)
  if self~pageId(c, id, s) \== a["id"] | self~declined(c, id, s["DRAFT_HASH"]) then return self~ok(d)
  if a["answer"] \== "yes" then do
    if \c~store("tasks")~put(c~account || "|" || id || "|no|" || s["DRAFT_HASH"], c~now) then return self~failed("INTERNAL", "it could not be written")
    d["state"] = "DECLINED"
    return self~ok(d)
  end
  q = self~request(c, "PLAN.SEAL", s)
  q["PLAN_HASH"] = s["DRAFT_HASH"]
  r = t~execute(person, q)
  if r["CODE"] == "OK" then do
    d["state"] = "DONE"
    d["detail"] = "The plan of" id "is sealed. Work on it can begin."
  end
  else do
    d["state"] = "FAILED"
    d["detail"] = r["DETAIL"]
    x = c~store("tasks")~put(c~account || "|" || id || "|tries", self~tries(c, id) + 1)
    if r["DETAIL"] == "resolve active work before sealing" then d["detail"] = "An attempt under the old plan is still under way. Say yes again when it is over."
  end
  return self~ok(d)
broke:
  return self~trouble(c, condition("O"))

::method pageId private
  /* each proposal has an id of its own, also when the same plan comes again, and so has each yes that did not work: the page keeps
     an answer for an hour */
  use strict arg c, id, s
  n = 0
  do i = 1 to s["HISTORY"]~items
    if s["HISTORY"][i]["REQUEST"]["OP"] == "PLAN.PROPOSE" then n = i
  end
  return id || "_" || n || "_" || self~tries(c, id) || "_" || .TskData~hash(s["DRAFT_HASH"])~left(32)

::method tries private
  use strict arg c, id
  n = c~store("tasks")~get(c~account || "|" || id || "|tries")
  if n == .nil then return 0
  return n

::method pageEnd private
  /* the page may be answered until the half hour after the next: 30 to 60 minutes, and the same text for each load in between */
  use strict arg c
  numeric digits 20
  t = .DateTime~fromIsoDate(c~now~left(19) || ".000000")
  t = t~addMinutes(60 - t~minutes // 30)~addSeconds(-t~seconds)
  return t~isoDate~left(19) || "Z"

/* ---- what is told ---- */
::method view private
  /* the whole task, for task.show and after task.propose */
  use strict arg c, id, s, next = "", all = .false
  d = .directory~new
  p = self~plan(s)
  d["task"] = id
  d["title"] = p["TITLE"]
  d["state"] = self~word(c, id, s)
  d["events"] = .CmJsonNum~new(s["SEQUENCE"])
  if s["DRAFT"] \== .nil then do
    d["waitingPlan"] = s["DRAFT"]["REVISION"]
    if self~declined(c, id, s["DRAFT_HASH"]) then d["waitingPlan"] = s["DRAFT"]["REVISION"] "(the person said no)"
  end
  if all then d["scope"] = p["SCOPE"]
  d["steps"] = .array~new
  if s["PLAN"] == .nil then do x over p["STEPS"]
    y = self~stepLine(x)
    if all then y = self~stepWords(x)
    y["state"] = "not sealed"
    d["steps"]~append(y)
  end
  else do x over s["PLAN"]["STEPS"]
    y = self~stepLine(x)
    if all then y = self~stepWords(x)
    st = s["STEPS"][x["ID"]]
    y["state"] = self~stepState(s, x)
    used = s["COUNTS"][x["ID"]]
    if used == .nil then used = 0
    y["attemptsUsed"] = .CmJsonNum~new(used)
    y["attemptsAllowed"] = .CmJsonNum~new(x["MAX_ATTEMPTS"])
    if all then do
      n = st["ATTEMPTS"]~items
      if n > 0 then do
        z = st["ATTEMPTS"][n]
        if z["STATUS"] == "RUNNING" then do
          y["attempt"] = z["ID"]
          y["fence"] = z["FENCE"]
          y["until"] = .TaskClock~words(z["EXPIRES"])
        end
        if z["EVIDENCE"] \== "" then y["last"] = self~tests(c, id, z["EVIDENCE"])
      end
    end
    d["steps"]~append(y)
  end
  if next == "" then next = self~nextWords(c, id, s)
  d["next"] = next
  return d

::method verdict private
  /* of one attempt, from the evidence that is kept (TK09, TK11) */
  use strict arg c, id, s, step, x, again
  d = self~short(id, step, x)
  d["state"] = "FAILED"
  if x["STATUS"] == "PASSED" then d["state"] = "PASSED"
  d["evidence"] = x["EVIDENCE"]
  d["tests"] = self~tests(c, id, x["EVIDENCE"])
  if again then d["repeated"] = .CmJsonBool~true
  def = s["STEPS"][step]["DEF"]
  n = s["COUNTS"][step]
  d["attemptsUsed"] = .CmJsonNum~new(n)
  d["attemptsAllowed"] = .CmJsonNum~new(def["MAX_ATTEMPTS"])
  if d["state"] == "PASSED" then d["next"] = self~nextWords(c, id, s)
  else if n < def["MAX_ATTEMPTS"] then d["next"] = "Claim" step "again and hand in a corrected program. bench.open, bench.run and bench.why show where a program goes wrong."
  else do
    d["next"] = self~closedWords(step)
    b = .directory~new      /* for branches.add, as it stands there */
    b["what"] = "blocker"
    b["basis"] = "TESTED"
    b["text"] = .CmJson~cut("failed its tests in task" id "after" n "attempts", 300)
    b["source"] = "task" id || ", attempt" x["ID"] || ", evidence" x["EVIDENCE"]
    d["branchesBlocker"] = b
  end
  return d

::method short private
  use strict arg id, step, x
  d = .directory~new
  d["task"] = id
  d["step"] = step
  d["attempt"] = x["ID"]
  d["program"] = x["BUILD"]
  return d

::method tests private
  use strict arg c, id, ref
  e = .TaskEvidence~new(c, id)~result(ref)
  out = .array~new
  if e == .nil then return out
  do t over e["TESTS"]
    d = .directory~new
    d["test"] = .CmJsonNum~new(t["N"])
    d["result"] = t["VERDICT"]
    if t["WHY"] \== "" then d["why"] = t["WHY"]
    out~append(d)
  end
  return out

::method stepLine private
  use strict arg x
  d = .directory~new
  d["step"] = x["ID"]
  d["text"] = x["TEXT"]
  return d

::method stepWords private
  use strict arg x
  d = self~stepLine(x)
  d["engine"] = x["ENGINE"]
  if x["PLATFORM"] \== .nil then d["platform"] = x["PLATFORM"]
  d["after"] = x["DEPENDS"]
  if x["CAUTION"] \== "" then d["caution"] = x["CAUTION"]
  d["tests"] = .array~new
  do t over x["TESTS"]
    y = .directory~new
    if t["DRIVER"] \== .nil then y["driver"] = t["DRIVER"]
    y["input"] = t["INPUT"]
    y["expect"] = t["EXPECT"]
    y["exit"] = .CmJsonNum~new(.TaskPlan~exitOf(t))
    d["tests"]~append(y)
  end
  return d

::method stepState private
  use strict arg s, x
  st = s["STEPS"][x["ID"]]
  used = s["COUNTS"][x["ID"]]
  if used == .nil then used = 0
  select
    when st["STATUS"] == "PASSED" then return "passed"
    when st["STATUS"] == "RUNNING" then return "under way"
    when st["STATUS"] == "AWAITING_VERIFICATION" then return "handed in, no verdict yet"
    when used >= x["MAX_ATTEMPTS"] then return "closed"
    otherwise nop
  end
  do k over x["DEPENDS"]
    if s["STEPS"][k]["STATUS"] \== "PASSED" then return "waits for" k
  end
  if st["STATUS"] == "FAILED" then return "failed, may be tried again"
  return "open"

::method word private
  use strict arg c, id, s
  if s["PLAN"] == .nil then do
    if self~declined(c, id, s["DRAFT_HASH"]) then return "the person said no"
    return "waits for the person's yes"
  end
  left = 0
  shut = 0
  do x over s["PLAN"]["STEPS"]
    w = self~stepState(s, x)
    if w \== "passed" then left = left + 1
    if w == "closed" then shut = shut + 1
  end
  if left = 0 then return "done"
  if shut > 0 then return "needs a new plan"
  return "under way"

::method nextWords private
  use strict arg c, id, s
  if s["DRAFT"] \== .nil then if \self~declined(c, id, s["DRAFT_HASH"]) then return "A plan waits for the person's yes at /approvals. No tool can give it."
  if s["PLAN"] == .nil then return "The person said no. Ask them what should be different, and propose another plan for this task."
  do x over s["PLAN"]["STEPS"]
    w = self~stepState(s, x)
    if w == "open" | w == "failed, may be tried again" then return "Claim" x["ID"] "with task.claim."
    if w == "under way" then return x["ID"] "is under way."
    if w == "handed in, no verdict yet" then return "Call task.check for" x["ID"] || "."
    if w == "closed" then return self~closedWords(x["ID"])
  end
  return "Every step has passed its sealed tests. That shows these tests and no more; tell the person so."

::method closedWords private
  use strict arg step
  return step "has used its last attempt. Look at another way (branches.show), then propose a new plan for this task, with more attempts or another step. It needs the person's yes."

/* ---- the engine and its record ---- */
::method engine private
  use strict arg c, id
  return .TaskSlam~new(id, .TaskJournal~new(c, id), .TaskWho~new, .TaskEvidence~new(c, id), .TaskClock~new(c), .TaskIds~new)
::method agent private
  use strict arg c
  return .TaskWho~caller("AGENT", c~account)
::method request private
  use strict arg c, op, s
  q = .directory~new
  q["OP"] = op
  q["REQUEST_ID"] = c~requestId || "." || op
  q["EXPECTED"] = s["SEQUENCE"]
  return q
::method stateOf private
  /* for lists: .nil when the record is not sound */
  use strict arg c, id
  signal on syntax name broke
  return self~engine(c, id)~get(self~agent(c))
broke:
  if self~unsound(condition("O")) == "" then raise propagate
  return .nil
::method plan private
  use strict arg s
  if s["PLAN"] \== .nil then return s["PLAN"]
  return s["DRAFT"]
::method attempt private
  use strict arg s, step
  if s["PLAN"] == .nil then return .nil
  st = s["STEPS"][step]
  if st == .nil then return .nil
  if st["ATTEMPTS"]~items = 0 then return .nil
  return st["ATTEMPTS"][st["ATTEMPTS"]~items]
::method declined private
  use strict arg c, id, hash
  if hash == "" then return .false
  return c~store("tasks")~get(c~account || "|" || id || "|no|" || hash) \== .nil
::method count private
  use strict arg c
  n = c~store("tasks")~get(c~account || "|count")
  if n == .nil then return 0
  return n
::method there private
  use strict arg c, id
  if id~length < 2 | id~length > 4 | id~left(1) \== "K" then return .false
  n = id~substr(2)
  if n~verify("0123456789") > 0 | n~left(1) == "0" then return .false
  return n <= self~count(c)

/* ---- refusals ---- */
::method nothing private
  use strict arg id
  return self~failed("NOT_FOUND", "there is no task" .CmJson~cut(id, 40))
::method refused private
  use strict arg r
  code = "CONFLICT"
  if r["CODE"] == "INVALID" then code = "INVALID_ARGUMENT"
  if r["CODE"] == "DENIED" then code = "REFUSED_SCOPE"
  return self~failed(code, r["DETAIL"])
::method unsound private
  /* the reason, when a record did not hold; else "" */
  use strict arg o
  if o~additional == .nil then return ""
  if o~additional~items = 0 then return ""
  t = o~additional[1]~string
  if t~word(1) \== "NOT_SOUND" then return ""
  return t~subWord(2)
::method trouble private
  use strict arg c, o
  t = self~unsound(o)
  if t \== "" then do
    x = c~log("a task's record is not sound:" t)
    return self~failed("CONFLICT", "the record of this task is not sound (" || t || "). Nothing was done with it")
  end
  if o~message~string~pos("Task SLAM") > 0 then do      /* the engine takes no other SHA-256 than the estate's OpenSSL */
    x = c~log(o~message)
    return self~failed("PLUGIN_UNAVAILABLE", "tasks cannot be kept on this node now")
  end
  x = c~log("an error at" o~position || ":" o~message)
  return self~failed("INTERNAL", "it could not be done")

::method given private                  /* every argument as text; what was not given is "" */
  use strict arg tool, v
  a = self~toolArgs(tool, v)
  d = .CmTaskArgs~new
  do k over a~allIndexes
    if a[k] \== .nil then d[k] = a[k]~string
  end
  return d

::class CmTaskArgs subclass Directory
::method unknown
  return ""
::method "[]"
  use strict arg k
  if self~hasIndex(k) then return self~at(k)
  return ""
