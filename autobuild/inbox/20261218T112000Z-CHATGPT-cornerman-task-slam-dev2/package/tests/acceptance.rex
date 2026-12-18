/* In-memory adapters are test fixtures, never production authority. */
numeric digits 24
n = 0
j = .TestJournal~new
auth = .TestAuthority~new
ev = .TestEvidence~new
clock = .TestClock~new
ids = .TestIds~new
svc = .TaskSlam~new("TASK1", j, auth, ev, clock, ids)
call equal .TskData~hash("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "SHA256"
call equal .TskData~canonical(.Directory~new), "{}", "empty canonical"
d = .Directory~new
d["z"] = "line" || "0a"x
d["a"] = '"'
call equal .TskData~canonical(d), '{"a":"\"","z":"line\n"}', "canonical sorting and escaping"
call equal .TskData~form("0d0a"x || "abc  " || "0d0a"x, "a","b","c","d","e"), "abc", "normalisation"
r = req("STEP.CLAIM", "r0", 0)
r["STEP"] = "A"
call code svc~execute("worker", r), "BLOCKED", "unsealed"
p = plan()
bad = .TskData~copy(p)
bad["STEPS"][1]["DEPENDS"] = .Array~of("B")
r = req("PLAN.PROPOSE", "badcycle", 0)
r["PLAN"] = bad
call code svc~execute("human", r), "INVALID", "cycle"
bad = .TskData~copy(p)
bad["STEPS"][1]["TEMPLATE_HASH"] = "0"~copies(64)
r = req("PLAN.PROPOSE", "badhash", 0)
r["PLAN"] = bad
call code svc~execute("human", r), "INVALID", "template hash"
r = req("PLAN.PROPOSE", "r1", 0)
r["PLAN"] = p
res = svc~execute("human", r)
call code res, "OK", "propose"
ph = res["PLAN_HASH"]
call code svc~execute("human", r), "OK", "idempotent replay"
r["PLAN"]["BUDGET"] = "999"
call code svc~execute("human", r), "CONFLICT", "request reuse"
r = req("PLAN.SEAL", "r2", 1)
r["PLAN_HASH"] = ph
call code svc~execute("worker", r), "DENIED", "model cannot seal"
call code svc~execute("human", r), "OK", "seal"
r = stepReq("STEP.CLAIM", "r3", 2, ph, "B")
r["RESERVE"] = "1"
call code svc~execute("worker", r), "BLOCKED", "dependency"
r = stepReq("STEP.CLAIM", "r4", 2, ph, "A")
r["RESERVE"] = "11"
call code svc~execute("worker", r), "BLOCKED", "budget"
r["RESERVE"] = "3"
res = svc~execute("worker", r)
call code res, "OK", "claim"
at = res["ATTEMPT"]
fence = res["FENCE"]
r = attemptReq("STEP.RENEW", "r5", 3, ph, "A", at, fence)
clock~time = 105
call code svc~execute("other", r), "DENIED", "renew owner"
call code svc~execute("worker", r), "OK", "renew"
r = attemptReq("STEP.SUBMIT", "r6", 4, ph, "A", at, fence)
r["BUILD"] = "a"~copies(64)
call code svc~execute("other", r), "DENIED", "submit owner"
call code svc~execute("worker", r), "OK", "submit"
r = attemptReq("STEP.VERIFY", "r7", 5, ph, "A", at, fence)
r["EVIDENCE_REF"] = "e1"
ev~record = evidence("A", at, "a"~copies(64), "FAIL")
call code svc~execute("worker", r), "DENIED", "independent review"
ev~record["BUILD_SHA256"] = "b"~copies(64)
call code svc~execute("verifier", r), "INCONCLUSIVE", "wrong build"
ev~record = evidence("A", at, "a"~copies(64), "FAIL")
call code svc~execute("verifier", r), "OK", "valid failure"
call equal svc~get("human")["STEPS"]["A"]["STATUS"], "FAILED", "failure state"
r = stepReq("STEP.CLAIM", "r8", 6, ph, "A")
r["RESERVE"] = "3"
res = svc~execute("worker2", r)
call code res, "OK", "retry"
at2 = res["ATTEMPT"]
f2 = res["FENCE"]
r = attemptReq("STEP.SUBMIT", "stale", 7, ph, "A", at, fence)
r["BUILD"] = "a"~copies(64)
call code svc~execute("worker", r), "CONFLICT", "fenced old attempt"
r = attemptReq("STEP.SUBMIT", "r9", 7, ph, "A", at2, f2)
r["BUILD"] = "a"~copies(64)
call code svc~execute("worker2", r), "OK", "retry submit"
r = attemptReq("STEP.VERIFY", "r10", 8, ph, "A", at2, f2)
r["EVIDENCE_REF"] = "e2"
ev~record = evidence("A", at2, "a"~copies(64), "PASS")
call code svc~execute("verifier", r), "OK", "pass"
call equal svc~get("human")["STEPS"]["A"]["STATUS"], "PASSED", "passed state"
r = stepReq("STEP.CLAIM", "r11", 9, ph, "B")
r["RESERVE"] = "2"
res = svc~execute("worker", r)
call code res, "OK", "external claim"
at3 = res["ATTEMPT"]
f3 = res["FENCE"]
clock~time = 120
r = attemptReq("STEP.EXPIRE", "r12", 10, ph, "B", at3, f3)
call code svc~execute("scheduler", r), "OK", "expire external"
call equal svc~get("human")["STEPS"]["B"]["STATUS"], "UNCERTAIN", "uncertain persisted"
r = stepReq("STEP.CLAIM", "r13", 11, ph, "B")
r["RESERVE"] = "1"
call code svc~execute("worker2", r), "BLOCKED", "no automatic external retry"
r = attemptReq("STEP.RECONCILE", "r14", 11, ph, "B", at3, f3)
r["SAFE_TO_RETRY"] = "YES"
r["EVIDENCE_REF"] = "human-decision-1"
call code svc~execute("worker", r), "DENIED", "reconciliation needs human"
call code svc~execute("human", r), "OK", "reconcile"
p2 = plan()
p2["REVISION"] = "rev2"
p2["PARENT_HASH"] = ph
r = req("PLAN.PROPOSE", "r15", 12)
r["PLAN"] = p2
res = svc~execute("human", r)
call code res, "OK", "amend proposal"
r = req("PLAN.SEAL", "r16", 13)
r["PLAN_HASH"] = res["PLAN_HASH"]
call code svc~execute("human", r), "OK", "amend seal"
state = svc~get("human")
call equal state["CHARGED"], "8", "budget survives revision"
call equal state["STEPS"]["A"]["STATUS"], "PENDING", "reverify after revision"
call equal state["STEPS"]["A"]["CHARGED"], "6", "step spend survives revision"
call code svc~get("outsider"), "DENIED", "read authorization"
ph2 = state["PLAN_HASH"]
r = stepReq("STEP.CLAIM", "r17", 14, ph2, "A")
r["RESERVE"] = "3"
res = svc~execute("worker", r)
call code res, "OK", "claim after amendment"
at4 = res["ATTEMPT"]
f4 = res["FENCE"]
clock~time = 129
r = attemptReq("STEP.RENEW", "r18", 15, ph2, "A", at4, f4)
call code svc~execute("worker", r), "OK", "first renewal"
clock~time = 138
r = attemptReq("STEP.RENEW", "r19", 16, ph2, "A", at4, f4)
call code svc~execute("worker", r), "OK", "second renewal"
clock~time = 147
r = attemptReq("STEP.RENEW", "r20", 17, ph2, "A", at4, f4)
res = svc~execute("worker", r)
call code res, "OK", "bounded renewal"
call equal res["EXPIRES"], "150", "absolute deadline"
clock~time = 150
r = attemptReq("STEP.EXPIRE", "r21", 18, ph2, "A", at4, f4)
call code svc~execute("scheduler", r), "OK", "expire internal"
r = stepReq("STEP.CLAIM", "r22", 19, ph2, "A")
r["RESERVE"] = "1"
call code svc~execute("worker", r), "BLOCKED", "attempt limit persists"
r = stepReq("STEP.CLAIM", "r23", 1, ph2, "B")
r["RESERVE"] = "1"
call code svc~execute("worker", r), "CONFLICT", "stale sequence"
/* Numeric-looking principals and request IDs must remain distinct. */
j2 = .TestJournal~new
svc2 = .TaskSlam~new("TASK1", j2, auth, ev, clock, ids)
clock~time = 100
r = req("PLAN.PROPOSE", "7", 0)
r["PLAN"] = plan()
res = svc2~execute("human", r)
call code res, "OK", "numeric request ID"
ph = res["PLAN_HASH"]
r = req("PLAN.SEAL", "07", 1)
r["PLAN_HASH"] = ph
call code svc2~execute("human", r), "OK", "distinct numeric request ID"
r = stepReq("STEP.CLAIM", "claim-num", 2, ph, "A")
r["RESERVE"] = "1"
res = svc2~execute("1001", r)
call code res, "OK", "numeric actor claim"
at = res["ATTEMPT"]; fence = res["FENCE"]
r = attemptReq("STEP.RENEW", "renew-num", 3, ph, "A", at, fence)
call code svc2~execute("01001", r), "DENIED", "distinct actor renew"
r = attemptReq("STEP.SUBMIT", "submit-num", 3, ph, "A", at, fence)
r["BUILD"] = "a"~copies(64)
call code svc2~execute("01001", r), "DENIED", "distinct actor submit"
say "PASS" n "checks"
exit 0

req: procedure
  use arg op, id, seq
  r = .Directory~new
  r["OP"] = op
  r["REQUEST_ID"] = id
  r["EXPECTED"] = seq~string
  return r

stepReq: procedure
  use arg op, id, seq, ph, step
  r = req(op, id, seq)
  r["PLAN_HASH"] = ph
  r["STEP"] = step
  return r

attemptReq: procedure
  use arg op, id, seq, ph, step, at, fence
  r = stepReq(op, id, seq, ph, step)
  r["ATTEMPT"] = at
  r["FENCE"] = fence
  return r

plan: procedure
  t = "TEST REQUEST" || "0a"x || "IDENTITY task={TASK} step={STEP} revision={REVISION} attempt={ATTEMPT}" || "0a"x || "build={BUILD_SHA256}"
  p = .Directory~new
  p["REVISION"] = "rev1"
  p["PARENT_HASH"] = ""
  p["BUDGET"] = "20"
  p["SCOPE"] = "test project"
  steps = .Array~new
  do id over .Array~of("A", "B")
    d = .Directory~new
    d["ID"] = id
    d["BUDGET"] = "10"
    d["MAX_ATTEMPTS"] = "3"
    d["LEASE_SECONDS"] = "10"
    d["MAX_SECONDS"] = "30"
    d["EFFECT"] = "INTERNAL"
    d["DEPENDS"] = .Array~new
    if id = "B" then do
      d["DEPENDS"] = .Array~of("A")
      d["EFFECT"] = "EXTERNAL"
    end
    d["TEST_TEMPLATE"] = t
    d["TEMPLATE_HASH"] = .TskData~hash(t)
    steps~append(d)
  end
  p["STEPS"] = steps
  return p

evidence: procedure
  use arg step, at, build, verdict
  t = "TEST REQUEST" || "0a"x || "IDENTITY task={TASK} step={STEP} revision={REVISION} attempt={ATTEMPT}" || "0a"x || "build={BUILD_SHA256}"
  e = .Directory~new
  e["SCHEMA"] = "alchemytest.testbox.result/1"
  e["TASK"] = "TASK1"
  e["STEP"] = step
  e["REVISION"] = "rev1"
  e["ATTEMPT"] = at
  e["BUILD_SHA256"] = build
  e["FORM_SHA256"] = .TskData~hash(.TskData~form(t, "TASK1", step, "rev1", at, build))
  e["RESULT_SHA256"] = "c"~copies(64)
  e["VERDICT"] = verdict
  return e

equal: procedure expose n
  use arg actual, expected, label
  n += 1
  if actual \= expected then do
    say "FAIL" label "actual=" actual "expected=" expected
    exit 1
  end
  return

code: procedure expose n
  use arg response, expected, label
  call equal response["CODE"], expected, label
  return

::requires "../TaskSlam.cls"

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
  if context = "worker" | context = "worker2" | context == "1001" | context == "01001" then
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
