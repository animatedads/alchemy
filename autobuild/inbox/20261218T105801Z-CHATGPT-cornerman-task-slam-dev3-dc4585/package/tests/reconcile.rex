/* Native crypto, reconciliation and dev2 journal replay qualification. */
numeric digits 24
installedCrypto = .TskCrypto~install
if installedCrypto \== "foreign.openssl.crypto" then exit 1
if .TskData~hash("abc") \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then exit 1
n = 0
call check .TskData~hashRecord(.Directory~new), "c1:d4a3e7164dc1ff0b5db02cc00e01fc528d686c8d0bf3433542111556520f59a2", "canonical hash vector"
j = .TestJournal~new
auth = .TestAuthority~new
ev = .TestEvidence~new
clock = .TestClock~new
svc = .TaskSlam~new("TASK1", j, auth, ev, clock, .TestIds~new)
p = .Directory~new
p["REVISION"] = "rev1"; p["PARENT_HASH"] = ""; p["SCOPE"] = "reconciliation"
p["BUDGET"] = "20"; p["STEPS"] = .Array~new
t = "TEST REQUEST {TASK} {STEP} {REVISION} {ATTEMPT} {BUILD_SHA256}"
do stepName over .Array~of("A", "B")
  d = .Directory~new
  d["ID"] = stepName; d["DEPENDS"] = .Array~new; d["EFFECT"] = "EXTERNAL"
  d["BUDGET"] = "10"; d["MAX_ATTEMPTS"] = "3"; d["LEASE_SECONDS"] = "10"; d["MAX_SECONDS"] = "30"
  d["TEST_TEMPLATE"] = t; d["TEMPLATE_HASH"] = .TskData~hash(t)
  p["STEPS"]~append(d)
end
/* Seed a verified dev2 journal entry. Its request and plan hashes lack c1:. */
r = req("PLAN.PROPOSE", "legacy", 0); r["PLAN"] = p
oldPlanHash = .TskData~hash(.TskData~canonical(p))
oldReply = .Directory~new; oldReply["CODE"] = "OK"; oldReply["DETAIL"] = ""; oldReply["PLAN_HASH"] = oldPlanHash
event = .Directory~new
event["TASK"] = "TASK1"; event["REQUEST_ID"] = "legacy"
event["REQUEST_HASH"] = .TskData~hash(.TskData~canonical(r))
event["ACTOR"] = "human"; event["TIME"] = "100"; event["REQUEST"] = r; event["RESULT"] = oldReply
unused = j~append("TASK1", 0, event, "human")
reply = svc~execute("human", r)
call check reply["PLAN_HASH"], oldPlanHash, "legacy replay"
call check left(.TskData~hashRecord(p), 3), "c1:", "versioned hash"
r = req("PLAN.SEAL", "seal", 1); r["PLAN_HASH"] = oldPlanHash
call check svc~execute("human", r)["CODE"], "OK", "seal legacy draft"
r = step("STEP.CLAIM", "claimA", 2, oldPlanHash, "A"); r["RESERVE"] = "1"
reply = svc~execute("worker", r); at = reply["ATTEMPT"]; fence = reply["FENCE"]
r = attempt("STEP.EXPIRE", "expireA", 3, oldPlanHash, "A", at, fence)
clock~time = 110
call check svc~execute("scheduler", r)["CODE"], "OK", "expire"
r = attempt("STEP.RECONCILE", "recA", 4, oldPlanHash, "A", at, fence)
r["OUTCOME"] = "DONE"; r["EVIDENCE_REF"] = "missing"; r["BUILD"] = "a"~copies(64)
call check svc~execute("worker", r)["CODE"], "DENIED", "human authority"
call check svc~execute("human", r)["CODE"], "INCONCLUSIVE", "missing proof"
r["EVIDENCE_REF"] = "proof"
ev~record = proof(t, "A", at, "b"~copies(64), "PASS")
call check svc~execute("human", r)["CODE"], "INCONCLUSIVE", "wrong artefact"
ev~record = proof(t, "A", at, "a"~copies(64), "FAIL")
call check svc~execute("human", r)["CODE"], "INCONCLUSIVE", "failed test cannot complete"
ev~record = proof(t, "A", at, "a"~copies(64), "PASS")
call check svc~execute("human", r)["CODE"], "OK", "reconcile done"
call check svc~get("human")["STEPS"]["A"]["STATUS"], "PASSED", "done state"
r = step("STEP.CLAIM", "claimB", 5, oldPlanHash, "B"); r["RESERVE"] = "1"
reply = svc~execute("worker", r); at = reply["ATTEMPT"]; fence = reply["FENCE"]
clock~time = 120
r = attempt("STEP.EXPIRE", "expireB", 6, oldPlanHash, "B", at, fence)
call check svc~execute("scheduler", r)["CODE"], "OK", "expire B"
r = attempt("STEP.RECONCILE", "recB", 7, oldPlanHash, "B", at, fence)
r["OUTCOME"] = "NOT_DONE"
call check svc~execute("human", r)["CODE"], "INVALID", "evidence required"
r["EVIDENCE_REF"] = "human-decision"
call check svc~execute("human", r)["CODE"], "OK", "reconcile not done"
call check svc~get("human")["STEPS"]["B"]["STATUS"], "FAILED", "retry state"
say "PASS" n "reconciliation checks"
exit 0

check: procedure expose n
  use arg actual, expected, label
  n += 1
  if actual \== expected then do
    say "FAIL" label actual expected
    exit 1
  end
  return
req: procedure
  use arg op, id, seq
  r = .Directory~new; r["OP"] = op; r["REQUEST_ID"] = id; r["EXPECTED"] = seq~string
  return r
step: procedure
  use arg op, id, seq, ph, name
  r = req(op, id, seq); r["PLAN_HASH"] = ph; r["STEP"] = name
  return r
attempt: procedure
  use arg op, id, seq, ph, name, at, fence
  r = step(op, id, seq, ph, name); r["ATTEMPT"] = at; r["FENCE"] = fence
  return r
proof: procedure
  use arg t, name, at, build, verdict
  e = .Directory~new
  e["SCHEMA"] = "alchemytest.testbox.result/1"; e["TASK"] = "TASK1"; e["STEP"] = name
  e["REVISION"] = "rev1"; e["ATTEMPT"] = at; e["BUILD_SHA256"] = build
  e["FORM_SHA256"] = .TskData~hash(.TskData~form(t, "TASK1", name, "rev1", at, build))
  e["RESULT_SHA256"] = "c"~copies(64); e["VERDICT"] = verdict
  return e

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
  if ref == "proof" then return .TskData~copy(record)
  return .nil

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
