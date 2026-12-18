/* tests/identity.rex: identities compare exactly (dev2). Claude (Opus 5.5), Cornerman chat, 18 Dec 2026. Fixtures only, no production authority. */
numeric digits 24
installedCrypto = .TskCrypto~install
j = .PJournal~new; a = .PAuth~new; e = .PEv~new; c = .PClock~new; ids = .PIds~new
svc = .TaskSlam~new("TASK1", j, a, e, c, ids)
t = "TEST REQUEST {TASK} {STEP} {REVISION} {ATTEMPT} {BUILD_SHA256}"
p = .Directory~new; p["REVISION"] = "rev1"; p["PARENT_HASH"] = ""; p["BUDGET"] = "20"; p["SCOPE"] = "probe"
d = .Directory~new; d["ID"] = "A"; d["BUDGET"] = "10"; d["MAX_ATTEMPTS"] = "3"; d["LEASE_SECONDS"] = "10"
d["MAX_SECONDS"] = "30"; d["EFFECT"] = "INTERNAL"; d["DEPENDS"] = .Array~new; d["TEST_TEMPLATE"] = t; d["TEMPLATE_HASH"] = .TskData~hash(t)
p["STEPS"] = .Array~of(d)
fails = 0
r = rq("PLAN.PROPOSE", "7", 0); r["PLAN"] = p; res = svc~execute("h", r); ph = res["PLAN_HASH"]
call check res["CODE"], "OK", "ID1 propose with request ID 7"
r = rq("PLAN.SEAL", "07", 1); r["PLAN_HASH"] = ph
res = svc~execute("h", r)
call check res["CODE"], "OK", "ID2 request ID 07 is not a replay of 7"
r = rq("STEP.CLAIM", "c1", 2); r["PLAN_HASH"] = ph; r["STEP"] = "A"; r["RESERVE"] = "1"
res = svc~execute("1001", r); call check res["CODE"], "OK", "ID3 claim by actor 1001"
r2 = rq("STEP.SUBMIT", "s1", 3); r2["PLAN_HASH"] = ph; r2["STEP"] = "A"; r2["ATTEMPT"] = res["ATTEMPT"]; r2["FENCE"] = res["FENCE"]; r2["BUILD"] = "a"~copies(64)
res2 = svc~execute("01001", r2)
call check res2["CODE"], "DENIED", "ID4 actor 01001 cannot submit on the lease of actor 1001"
r2["REQUEST_ID"] = "s1b"; r2["FENCE"] = " " || res["FENCE"] || " "
call check svc~execute("1001", r2)["CODE"], "CONFLICT", "ID5 a padded fence is not the fence"
r2["REQUEST_ID"] = "s1c"; r2["FENCE"] = res["FENCE"]
call check svc~execute("1001", r2)["CODE"], "OK", "ID6 the lease owner submits"
if fails > 0 then do
  say "FAIL" fails "identity check(s)"
  exit 1
end
say "PASS 6 identity checks"
exit 0
check: procedure expose fails
  use arg actual, expected, label
  if actual == expected then say "ok  " label
  else do
    say "FAIL" label "actual=" actual "expected=" expected
    fails = fails + 1
  end
  return
rq: procedure
  use arg op, id, seq
  r = .Directory~new; r["OP"] = op; r["REQUEST_ID"] = id; r["EXPECTED"] = seq~string
  return r
::requires "../TaskSlam.cls"
::class PJournal
::method init
  expose ev; ev = .Array~new
::method readVerified
  expose ev; return .TskData~copy(ev)
::method append
  expose ev; use arg task, expected, event, context
  if ev~items \== expected then return .false
  ev~append(.TskData~copy(event)); return .true
::class PAuth
::method allowed
  return .true
::method human
  use arg context; return context == "h"
::method actor
  use arg context; return context
::method independent
  use arg context, other; return context \== other
::class PEv
::method artifactExists
  return .true
::method readVerified
  return .nil
::class PClock
::method seconds
  return "100"
::class PIds
::method make
  use arg request, purpose, number
  return purpose || "." || .TskData~hash(request || "|" || purpose || "|" || number)~left(24)
