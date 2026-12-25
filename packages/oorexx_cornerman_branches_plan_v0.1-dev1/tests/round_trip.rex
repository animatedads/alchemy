/* round_trip.rex -- BP01-BP10 (REQ-00015453) with the REAL Task SLAM engine dev6 and the REAL branches dev3.
 * Stand-ins: journal, people, test evidence, clock and ids, as in Task SLAM's own acceptance test (ChatGPT), from which they come.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
numeric digits 24
x = .TskCrypto~install; .local~n = 0; .local~bad = 0; .local~rq = 0
b = .BranchBook~new("Move the shop to the new server", .BookClock~new)
call put b, "PLAN", "Copy everything in one night"; call put b, "PLAN", "Run both servers side by side"
call put b, "OPTION", "P2", "database", "Copy it live"; call put b, "OPTION", "P2", "database", "Send each order to both"; call put b, "OPTION", "P2", "address", "Short lifetime"
call put b, "BLOCK", "P1", "The load takes 3 hours", "TESTED", "timed on a copy"
join = .BranchPlan~new(.TskData)
j = .TestJournal~new; ev = .TestEvidence~new; clock = .TestClock~new
t = .TaskSlam~new("TASK1", j, .TestAuthority~new, ev, clock, .TestIds~new)
/* there */
r = join~propose(b, b~chosen, terms("rev1", "", "S1 S3")); call ok "nothing chosen: said", r["CODE"] == "INVALID", r["DETAIL"]
c = put(b, "CHOOSE", "P2", "S1"); draft = c["DRAFT"]
k = .directory~new; k["REVISION"] = "rev1"; k["STEPS"] = .directory~new; r = join~propose(b, draft, k)
call ok "BP02 everything that is missing, at once", r["CODE"] == "MISSING" & r["DETAIL"]~words = 14 & r["DETAIL"]~startsWith("PARENT_HASH BUDGET S1.BUDGET S1.MAX_ATTEMPTS") & r["PLAN"] == .nil, r["DETAIL"]
k = terms("rev1", "", "S1 S3"); k["STEPS"]["S3"]~remove("EFFECT"); r = join~propose(b, draft, k); call ok "BP02 one missing", r["DETAIL"] == "S3.EFFECT", r["DETAIL"]
r = join~propose(b, draft, terms("rev1", "", "S1 S2 S3")); call ok "BP03 a step that the plan does not have", r["CODE"] == "INVALID" & r["DETAIL"]~pos("S2") > 0, r["DETAIL"]
k = terms("rev1", "", "S1 S3"); k["STEPS"]["S1"]["BUGDET"] = "5"; r = join~propose(b, draft, k); call ok "BP03 a misspelt term", r["CODE"] == "INVALID" & r["DETAIL"]~pos("BUGDET") > 0, r["DETAIL"]
r = join~propose(b, draft, terms("rev1", "", "S1 S3")); p1 = r["PLAN"]; call ok "BP01 a whole plan", r["CODE"] == "OK", r["DETAIL"]
a = ask(t, "human", "PLAN.PROPOSE", "PLAN", p1); h1 = a["PLAN_HASH"]; call ok "BP01 the real engine accepts it", a["CODE"] == "OK", a["DETAIL"]
call ok "BP10 it is not sealed by that", t~get("human")["PLAN"] == .nil
a = ask(t, "worker", "PLAN.SEAL", "PLAN_HASH", h1); call ok "BP10 a program cannot seal it", a["CODE"] == "DENIED"
a = ask(t, "human", "PLAN.SEAL", "PLAN_HASH", h1); s = t~get("human"); w = s["PLAN"]["NOT_TAKEN"]
call ok "BP04 the words and the ways not taken are in the sealed record", a["CODE"] == "OK" & s["PLAN"]["STEPS"][1]["TEXT"] == "Copy it live" & w[1]["ID"] == "S2" & s["PLAN"]["IDEA"] == "Move the shop to the new server", w~items
p = .TskData~copy(p1); p["NOT_TAKEN"][1]["WHY"] = "changed"; call ok "BP04 a changed reason changes the hash", .TskData~hashRecord(p1) == h1 & .TskData~hashRecord(p) \== h1
/* back */
call ok "BP06 nothing failed, nothing learnt", join~learn(b, "TASK1", s)~items = 0
call try t, h1, "S1", "rev1", "FAIL", ev; call ok "BP06 it failed once of two: nothing noted", join~learn(b, "TASK1", t~get("human"))~items = 0 & b~state("S1") == "OPEN"
call try t, h1, "S1", "rev1", "FAIL", ev; l = join~learn(b, "TASK1", t~get("human"))
call ok "BP06 twice of two: closed, with task, attempt and evidence", l~items = 1 & l[1]["BASIS"] == "TESTED" & b~state("S1") == "BLOCKED" & b~show(.false)~pos("tested: task TASK1, attempt attempt.") > 0 & b~show(.false)~pos("evidence e1") > 0, b~show(.false)
n = b~journal~items; l = join~learn(b, "TASK1", t~get("human")); call ok "BP08 told again: one blocker", b~journal~items = n & l[1]["CODE"] == "EXISTS", l[1]["CODE"] l[1]["DETAIL"]
r = join~propose(b, draft, terms("rev2", h1, "S1 S3")); call ok "BP05 the old draft gives no plan any more", r["CODE"] == "STALE" & r["DETAIL"]~pos("S1") > 0, r["DETAIL"]
/* the next way */
c = put(b, "CHOOSE", "P2", ""); call ok "BP09 one way is left, and it is taken without asking", c["CODE"] == "OK" & c["DRAFT"]["STEPS"][1]["ID"] == "S2", c["SAYS"]
r = join~propose(b, c["DRAFT"], terms("rev2", h1, "S2 S3")); p2 = r["PLAN"]; call ok "BP04 the failure goes into the new plan as the reason", p2["NOT_TAKEN"][1]["ID"] == "S1" & p2["NOT_TAKEN"][1]["WHY"]~pos("failed its test in task TASK1 after 2 attempts") > 0, p2["NOT_TAKEN"][1]["WHY"]
a = ask(t, "human", "PLAN.PROPOSE", "PLAN", p2); h2 = a["PLAN_HASH"]; call ok "BP09 the engine accepts revision 2", a["CODE"] == "OK", a["DETAIL"]
a = ask(t, "human", "PLAN.SEAL", "PLAN_HASH", h2); s = t~get("human"); call ok "BP09 sealed, with the spending of revision 1", a["CODE"] == "OK" & s["CHARGED"] = 2 & s["PLAN_HASH"] == h2, s["CHARGED"]
call ok "BP09 nothing is stuck", join~stuck(p2, s)~items = 0
/* time that ran out, on S2 */
do 2; a = ask(t, "worker", "STEP.CLAIM", "PLAN_HASH", h2, "STEP", "S2", "RESERVE", "1"); clock~time = clock~time + 100; a = ask(t, "scheduler", "STEP.EXPIRE", "PLAN_HASH", h2, "STEP", "S2", "ATTEMPT", a["ATTEMPT"], "FENCE", a["FENCE"]); end
call ok "    (the engine calls that FAILED too)", t~get("human")["STEPS"]["S2"]["STATUS"] == "FAILED", a["DETAIL"]
l = join~learn(b, "TASK1", t~get("human")); call ok "BP07 time ran out: a guess that closes nothing", l~items = 1 & l[1]["BASIS"] == "GUESSED" & b~state("S2") == "DOUBT", l~items b~state("S2")
call ok "BP06 the closed one stays closed", b~state("S1") == "BLOCKED"
/* a revision that could never run */
p3 = .TskData~copy(p2); p3["REVISION"] = "rev3"; p3["PARENT_HASH"] = h2; w = join~stuck(p3, t~get("human"))
call ok "BP09 a step with no attempt left is named before a person seals", w~items = 1 & w[1] == "S2 has used 2 of 2 attempts", w~makeString("L", "; ")
a = ask(t, "human", "PLAN.PROPOSE", "PLAN", p3); a = ask(t, "human", "PLAN.SEAL", "PLAN_HASH", a["PLAN_HASH"]); call ok "    (the engine seals it all the same)", a["CODE"] == "OK", a["DETAIL"]
a = ask(t, "worker", "STEP.CLAIM", "PLAN_HASH", t~get("human")["PLAN_HASH"], "STEP", "S2", "RESERVE", "1"); call ok "    (and then never lets S2 run)", a["CODE"] == "BLOCKED" & a["DETAIL"] == "attempt limit", a["DETAIL"]
/* a step with an effect outside: a failed test, then a person says it was not done */
b2 = .BranchBook~new("Tell the customers", .BookClock~new); call put b2, "PLAN", "By mail"; call put b2, "OPTION", "P1", "send", "All at once"; c = put(b2, "CHOOSE", "P1", "")
do how over .array~of("TESTED", "SAID")
  j2 = .TestJournal~new; t2 = .TaskSlam~new("TASK1", j2, .TestAuthority~new, ev, clock, .TestIds~new); b3 = .BranchBook~new("Tell the customers", .BookClock~new); call put b3, "PLAN", "By mail"; call put b3, "OPTION", "P1", "send", "All at once"; c = put(b3, "CHOOSE", "P1", "")
  k = terms("rev1", "", "S1"); k["STEPS"]["S1"]["EFFECT"] = "EXTERNAL"; k["STEPS"]["S1"]["MAX_ATTEMPTS"] = "1"; r = join~propose(b3, c["DRAFT"], k); a = ask(t2, "human", "PLAN.PROPOSE", "PLAN", r["PLAN"]); h = a["PLAN_HASH"]; a = ask(t2, "human", "PLAN.SEAL", "PLAN_HASH", h)
  if how == "TESTED" then a = try(t2, h, "S1", "rev1", "FAIL", ev)
  else do; a = ask(t2, "worker", "STEP.CLAIM", "PLAN_HASH", h, "STEP", "S1", "RESERVE", "1"); clock~time = clock~time + 100; q = ask(t2, "scheduler", "STEP.EXPIRE", "PLAN_HASH", h, "STEP", "S1", "ATTEMPT", a["ATTEMPT"], "FENCE", a["FENCE"]); end
  call ok "    ("how": uncertain, so nothing is learnt yet)", t2~get("human")["STEPS"]["S1"]["STATUS"] == "UNCERTAIN" & join~learn(b3, "TASK1", t2~get("human"))~items = 0
  q = ask(t2, "human", "STEP.RECONCILE", "PLAN_HASH", h, "STEP", "S1", "ATTEMPT", a["ATTEMPT"], "FENCE", a["FENCE"], "OUTCOME", "NOT_DONE", "EVIDENCE_REF", "a person looked")
  l = join~learn(b3, "TASK1", t2~get("human"))
  if how == "TESTED" then call ok "BP06 an outside effect whose test failed: TESTED, by the test and not by the person's word", l[1]["BASIS"] == "TESTED" & b3~state("S1") == "BLOCKED" & b3~show(.false)~pos("a person looked") = 0, q["CODE"] q["DETAIL"] b3~state("S1")
  else call ok "BP07 a person's not done proves nothing", l[1]["BASIS"] == "GUESSED" & b3~state("S1") \== "BLOCKED", q["CODE"] q["DETAIL"] b3~state("S1")
end
/* failed, then passed, then out of time in the next revision */
b4 = .BranchBook~new("Print the list", .BookClock~new); call put b4, "PLAN", "From the till"; call put b4, "OPTION", "P1", "print", "Direct"; c = put(b4, "CHOOSE", "P1", "")
t4 = .TaskSlam~new("TASK1", .TestJournal~new, .TestAuthority~new, ev, clock, .TestIds~new); h = ""
do rev over .array~of("rev1", "rev2")
  k = terms(rev, h, "S1"); if rev == "rev2" then k["STEPS"]["S1"]["MAX_ATTEMPTS"] = "3"
  r = join~propose(b4, c["DRAFT"], k); a = ask(t4, "human", "PLAN.PROPOSE", "PLAN", r["PLAN"]); h = a["PLAN_HASH"]; a = ask(t4, "human", "PLAN.SEAL", "PLAN_HASH", h)
  if rev == "rev1" then do; call try t4, h, "S1", rev, "FAIL", ev; call try t4, h, "S1", rev, "PASS", ev; end
end
a = ask(t4, "worker", "STEP.CLAIM", "PLAN_HASH", h, "STEP", "S1", "RESERVE", "1"); clock~time = clock~time + 100; q = ask(t4, "scheduler", "STEP.EXPIRE", "PLAN_HASH", h, "STEP", "S1", "ATTEMPT", a["ATTEMPT"], "FENCE", a["FENCE"])
l = join~learn(b4, "TASK1", t4~get("human")); call ok "BP07 a pass cancels an older failure", l~items = 1 & l[1]["BASIS"] == "GUESSED" & b4~state("S1") \== "BLOCKED", q["CODE"] l~items b4~state("S1")
call ok "the book reads back from its lines, blockers included", .BranchBook~load(b~lines, .BookClock~new)~show(.false) == b~show(.false)
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
put: procedure                          -- book, operation, its arguments; must succeed
  use arg b, op; a = .array~new; do i = 3 to arg(); a~append(arg(i)); end
  r = b~do("me", op, a); if r["CODE"] \== "OK" then do; say "SETUP" op r["CODE"] r["SAYS"]; exit 1; end
  return r
terms: procedure
  use arg rev, parent, ids; d = .directory~new; d["REVISION"] = rev; d["PARENT_HASH"] = parent; d["BUDGET"] = "20"; d["STEPS"] = .directory~new
  do id over ids~makeArray(" ")
    x = .directory~new; x["BUDGET"] = "10"; x["MAX_ATTEMPTS"] = "2"; x["LEASE_SECONDS"] = "10"; x["MAX_SECONDS"] = "30"; x["EFFECT"] = "INTERNAL"; x["TEST_TEMPLATE"] = form(); d["STEPS"][id] = x
  end
  return d
form: procedure; return "TEST REQUEST" || "0a"x || "IDENTITY task={TASK} step={STEP} revision={REVISION} attempt={ATTEMPT}" || "0a"x || "build={BUILD_SHA256}"
ask: procedure                          -- engine, who, operation, names and values
  use arg t, who, op; .local~rq = .local~rq + 1; r = .directory~new; r["OP"] = op; r["REQUEST_ID"] = "r" || .local~rq; r["EXPECTED"] = t~get("human")["SEQUENCE"]
  do i = 4 to arg() by 2; r[arg(i)] = arg(i + 1); end
  return t~execute(who, r)
try: procedure                          -- one whole attempt with a verdict
  use arg t, h, id, rev, verdict, ev
  a = ask(t, "worker", "STEP.CLAIM", "PLAN_HASH", h, "STEP", id, "RESERVE", "1"); if a["CODE"] \== "OK" then do; say "SETUP claim" a["DETAIL"]; exit 1; end
  build = "a"~copies(64); r = ask(t, "worker", "STEP.SUBMIT", "PLAN_HASH", h, "STEP", id, "ATTEMPT", a["ATTEMPT"], "FENCE", a["FENCE"], "BUILD", build)
  e = .directory~new; e["SCHEMA"] = "alchemytest.testbox.result/1"; e["TASK"] = "TASK1"; e["STEP"] = id; e["REVISION"] = rev; e["ATTEMPT"] = a["ATTEMPT"]; e["BUILD_SHA256"] = build
  e["FORM_SHA256"] = .TskData~hash(.TskData~form(form(), "TASK1", id, rev, a["ATTEMPT"], build)); e["RESULT_SHA256"] = "c"~copies(64); e["VERDICT"] = verdict; ev~record = e
  r = ask(t, "verifier", "STEP.VERIFY", "PLAN_HASH", h, "STEP", id, "ATTEMPT", a["ATTEMPT"], "FENCE", a["FENCE"], "EVIDENCE_REF", "e1"); if r["CODE"] \== "OK" then do; say "SETUP verify" r["DETAIL"]; exit 1; end
  return a
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::class BookClock
::method init; expose n; n = 0
::method now; expose n; n = n + 1; return "t" || n
::class TestJournal
::method init
  expose events
  events = .Array~new
::method readVerified
  expose events
  use arg task
  return .TskData~copy(events)
::method append
  expose events
  use arg task, expected, event, context
  if events~items \= expected then return .false
  events~append(.TskData~copy(event))
  return .true

::class TestAuthority
::method allowed
  use arg context, op, hash
  if context = "human" then return .true
  if context = "worker" | context = "worker2" then
    return wordpos(op, "TASK.GET STEP.CLAIM STEP.RENEW STEP.SUBMIT STEP.VERIFY STEP.RECONCILE PLAN.SEAL") > 0
  if context = "verifier" then return wordpos(op, "TASK.GET STEP.VERIFY") > 0
  if context = "scheduler" then return wordpos(op, "TASK.GET STEP.EXPIRE") > 0
  return .false
::method human
  use arg context
  return context = "human"
::method actor
  use arg context
  return context
::method independent
  use arg context, actor
  return context = "verifier" & context \= actor

::class TestEvidence
::attribute record
::method artifactExists
  use arg hash
  return hash = "a"~copies(64)
::method readVerified
  expose record
  use arg ref
  if ref \= "e1" & ref \= "e2" then return .nil
  return .TskData~copy(record)

::class TestClock
::attribute time
::method init
  self~time = 100
::method seconds
  return self~time~string

::class TestIds
::method make
  use arg request, purpose, number
  return purpose || "." || .TskData~hash(request || "|" || purpose || "|" || number)~left(24)
::requires "TaskSlam.cls"
::requires "BranchBook.cls"
::requires "BranchPlan.cls"
