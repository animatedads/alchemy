#!/usr/bin/env rexx
/* stage4.rex - units as RTO2 pairs, with real node processes (dev9).
 *
 * Tom Dyer's residency scenario (9 Dec 2026): a UK customer file and a US
 * customer file, run by the grid emulator's CustomerFile job (a step-fold
 * job that knows nothing of nodes, places or failover), on four MIs: two in
 * GB at different sites (lon, edi), two in the US (nyc, sjc).  Each file is
 * one part: a LIVE and a SPARE, "2 out of 4 say running and two say backup".
 *
 *  1. the UK part's LIVE and SPARE are the two GB MIs; the US part's are
 *     the two US MIs
 *  2. the UK LIVE is killed with SIGKILL mid-run: the decider promotes the
 *     SPARE at a higher epoch; it carries on from its last committed step
 *     (> 0), not from the start.  No US MI is ever offered the UK part.
 *     The UK part's protection is REQUIRED: with no second GB site it holds
 *     (SUSPENDED) rather than run unmirrored
 *  3. the killed MI is started again: it becomes the new SPARE, is brought
 *     up by a baseline (PAIRED), and the part carries on
 *  4. both plans COMMIT with exactly the result of the job run straight
 *     through in one process: "as far as the job is concerned, it hasn't
 *     noticed anything"
 *  5. residency audit: the US MIs' logs and the decider's lease journal
 *     never name the UK part on a US MI
 *  6. down all stops every node
 *
 * Usage: rexx tests/stage4.rex          (REXX_PATH as env.sh sets it)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  10 Dec 2026.
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
numeric digits 20
passes = 0
fails = 0

emulator = value("ESTATE_REPO", , "ENVIRONMENT") || "/packages/rexxos_grid_emulator_v0.1-dev8/examples"
ukFile = emulator || "/mock_uk_customers.csv"
usFile = emulator || "/mock_customers.csv"
rows = 10

work = "/tmp/estate-stage4-" || date("S") || "-" || random(10000, 99999)
call sh "mkdir -p" work "&& cp -r" q(root || "/bin") q(root || "/src") q(root || "/config") q(root || "/tests") q(root || "/env.sh") work
if .EstateFiles~isDir(root || "/state/native") then call sh "mkdir -p" work || "/state && cp -r" q(root || "/state/native") work || "/state/"
config = work || "/config/estate.json"
e = .EstateFiles~plain(.EstateFiles~readJson(config))
e["decider"]["listenPort"] = 47691
template = e["mis"][1]
e["mis"] = .array~new
port = 47692
do spec over .array~of("lon gb-london GB", "edi gb-edinburgh GB", "nyc us-newyork US", "sjc us-sanjose US")
  parse var spec mi site jur
  m = .table~new
  do k over template~allIndexes
    m[k] = template[k]
  end
  m["id"] = mi
  m["queueManager"] = "QM.ESTATE.MI." || mi~upper
  m["listenPort"] = port
  m["site"] = site
  m["jurisdictions"] = .array~of(jur)
  e["mis"]~append(m)
  port += 1
end
e["capacity"]["intervalSeconds"] = 3
e["units"]["leaseSeconds"] = 15
e["units"]["heartbeatSeconds"] = 3
e["units"]["leaseAllowanceSeconds"] = 5
.EstateFiles~writeJson(config, e)
say "scratch copy:" work


estate = "cd" q(work) "&& . ./env.sh && rexx bin/estate.rex"
log = work || "/state/nodes/decider/node.log"
call start "decider"
if \waitFor(work || "/state/nodes/decider/broker.txt", 120) then call fail "decider did not start (see" log || ")"
/* the decider has built and verified the namespace: the straight-through
   runs use exactly the classes the nodes use */
ns = .EstateNamespace~new(.EstateConfig~new(work))
expectUk = expected(ns, work, ukFile, rows)
expectUs = expected(ns, work, usFile, rows)
say "straight through, UK:" expectUk
say "straight through, US:" expectUs
call check subword(expectUk, 2) \== "" & subword(expectUs, 2) \== "", "the CustomerFile job runs straight through in one process on both files"
do mi over .array~of("lon", "edi", "nyc", "sjc")
  call start mi
end
seen = .true
do mi over .array~of("lon", "edi", "nyc", "sjc")
  seen = seen & waitStatus(work, "decider", "mi" mi "", 120)
end
call check seen, "the decider sees lon, edi, nyc and sjc"
if fails > 0 then signal finish
call check waitLog(work || "/state/nodes/lon/node.log", "can hold RTO2 pair halves", 30), "lon can hold pair halves (its key is in its advert)"

ukObj = word(sh(estate "put" q(ukFile) "2>/dev/null | grep '^MATERIAL'"), 2)
usObj = word(sh(estate "put" q(usFile) "2>/dev/null | grep '^MATERIAL'"), 2)
call check ukObj~left(7) == "sha256:" & usObj~left(7) == "sha256:", "both customer files are in the material store"

ukPlan = submitFold(work, estate, ukObj, "GB", "REQUIRED")
usPlan = submitFold(work, estate, usObj, "US", "PREFERRED")
call check ukPlan \== "" & usPlan \== "", "both plans submitted (UK" ukPlan || ", US" usPlan || ")"
ukPart = ukPlan || "/part-1"
usPart = usPlan || "/part-1"

/* 1: where they went */
call check waitLog(log, "pair" ukPart "placed:", 60) & waitLog(log, "pair" usPart "placed:", 30), "both parts placed as pairs"
ukLine = sh("grep -F" q("pair" ukPart "placed:") q(log) "| head -1")
usLine = sh("grep -F" q("pair" usPart "placed:") q(log) "| head -1")
parse var ukLine . "LIVE " ukLive " (" . "SPARE " ukSpare " (" .
parse var usLine . "LIVE " usLive " (" . "SPARE " usSpare " (" .
call check wordPos(ukLive, "lon edi") > 0 & wordPos(ukSpare, "lon edi") > 0 & ukLive \== ukSpare, "UK: LIVE" ukLive "and SPARE" ukSpare "are the two GB MIs"
call check wordPos(usLive, "nyc sjc") > 0 & wordPos(usSpare, "nyc sjc") > 0 & usLive \== usSpare, "US: LIVE" usLive "and SPARE" usSpare "are the two US MIs"
call check waitLog(work || "/state/nodes/" || ukLive || "/node.log", "PAIRED" ukPart, 60), "UK: the LIVE paired with its SPARE (baseline acknowledged)"
call check waitLog(work || "/state/nodes/" || ukSpare || "/node.log", "BACKUP" ukPart, 5), "UK: the SPARE holds state and runs nothing"
if fails > 0 then signal finish

/* 2: kill the UK LIVE mid-run */
stepAtKill = waitStep(work, ukPart, 15, 120)
call check stepAtKill >= 15, "UK: the part is running (the decider saw step" stepAtKill || ")"
if fails > 0 then signal finish
pid = sh("pgrep -f" q("[n]ode.rex " || work || " " || ukLive || "$"))
call check words(pid) = 1, "found exactly one" ukLive "process"
call sh "kill -9" pid
say "killed" ukLive "(pid" pid || ") at step" stepAtKill "or later"
call sh "rm -f" q(work || "/state/nodes/" || ukLive || "/broker.txt")
call check waitLog(log, "pair" ukPart || ": LIVE" ukLive "is lost;", 60), "the decider saw the UK LIVE lost"
if fails > 0 then signal finish
promoLine = sh("grep -F" q("pair" ukPart || ": LIVE" ukLive "is lost;") q(log) "| head -1")
call check promoLine~pos("PROMOTED_UNPROTECTED") > 0, "the UK SPARE was promoted UNPROTECTED: there is no other GB site, and no US MI was used"
call check waitLog(work || "/state/nodes/" || ukSpare || "/node.log", "PROMOTED: now RUNNING" ukPart, 30), ukSpare "was promoted"
pl = sh("grep -F" q("PROMOTED: now RUNNING" ukPart) q(work || "/state/nodes/" || ukSpare || "/node.log") "| head -1")
parse var pl . "at epoch " newEpoch " from committed step " fromStep " of " ofSteps "," .
call check datatype(fromStep, "W") & fromStep > 0 & fromStep < ofSteps, "it carried on from committed step" fromStep "of" ofSteps "(not from the start), at epoch" newEpoch
call check waitLog(work || "/state/nodes/" || ukSpare || "/node.log", "SUSPENDED" ukPart, 20), "with no backup and protection REQUIRED, the UK part holds rather than run unmirrored"

/* 3: the killed MI comes back and becomes the new SPARE */
call start ukLive
call check waitLog(log, "new SPARE" ukLive, 120), ukLive "came back and is the UK part's new SPARE"
call check waitLog(work || "/state/nodes/" || ukLive || "/node.log", "<- BASELINE" ukPart, 60), ukLive "received the baseline"
call check waitLog(work || "/state/nodes/" || ukSpare || "/node.log", "PAIRED" ukPart "with backup" ukLive, 30), "the new LIVE" ukSpare "is PAIRED again"

if fails > 0 then signal finish

/* 4: results */
uk = waitPlan(work, ukPlan, 300)
us = waitPlan(work, usPlan, 300)
call check uk[1] == "COMMITTED", "UK plan COMMITTED (" || uk[1] uk[3] || ")"
call check us[1] == "COMMITTED", "US plan COMMITTED (" || us[1] us[3] || ")"
call check uk[2] == subword(expectUk, 2), "UK result equals the straight-through run:" uk[2]
call check us[2] == subword(expectUs, 2), "US result equals the straight-through run:" us[2]
done = sh("grep -F" q("pair" ukPart "DONE") q(log) "| head -1")
call check done~pos("1 promotion(s)") > 0 & done~pos("on" ukSpare) > 0, "UK part DONE on" ukSpare "after one promotion"

/* 5: residency */
leak = 0
do mi over .array~of("nyc", "sjc")
  leak += sh("grep -c -F" q(ukPlan) q(work || "/state/nodes/" || mi || "/node.log") "2>/dev/null")
end
call check leak = 0, "no US MI's log names the UK plan (" || leak || " lines)"
journal = work || "/state/nodes/decider/placements.journal"
leakJ = sh("grep -F" q(ukPlan) q(journal) "| grep -c -E" q("nyc|sjc"))
call check leakJ = 0, "the decider's lease journal never placed the UK part on a US MI (" || leakJ || " records)"
call check \logHas(log, "ERROR [RUN]"), "no node loop error in the decider's log"

finish:
hang = ""
if fails > 0 then hang = knownHang(work, "47691 47692 47693 47694 47695")

/* 6: with the brokers deadlocked nothing can be told to stop, so they are killed */
if hang \== "" then call sh "pkill -9 -f" q("[n]ode.rex " || work)
else do
  r = run(estate "down all")
  call check r = 0, "down all stopped every node"
end
call SysSleep 2
call check sh("pgrep -f" q("[n]ode.rex " || work)) == "", "no node process left"

say "stage4:" passes "passed," fails "failed"
if hang \== "" then do
  say "KNOWN DEFECT REPRODUCED: Queue Fabric broker deadlock (REQ-00009503, REQ-00009867):" hang
  say "NOT COUNTED oorexx_estate_jobs stage 4; scratch copy kept:" work
  exit 3
end
if fails = 0 then do
  if value("ESTATE_KEEP", , "ENVIRONMENT") == "1" then say "ESTATE_KEEP=1: scratch copy kept:" work
  else call sh "rm -rf" q(work)
  say "PASS oorexx_estate_jobs stage 4 (units as RTO2 pairs)"
end
else say "FAIL oorexx_estate_jobs stage 4; scratch copy kept:" work
exit fails > 0

expected: procedure
  use arg ns, work, file, rows
  r = ns~launch(work || "/tests/fold_expect.rex", file "CustomerFile.cls CustomerFile" rows 1, 120)
  do l over r["out"]
    if word(l, 1) == "EXPECT" then return subword(l, 2)
  end
  do l over r["err"]; say "  fold_expect:" l; end
  return ""

submitFold: procedure
  use arg work, estate, objectId, jur, protection
  file = work || "/request-" || random(100000, 999999) || ".json"
  body = '{"input":"' || objectId || '","package":"CustomerFile.cls","class":"CustomerFile","rows":10,"headerLines":1,"parts":1,"jurisdictions":["' || jur || '"],"protection":"' || protection || '"}'
  call sh "printf '%s' " || q(body) ">" q(file)
  out = sh(estate "submit estate.fold" q(file) "2>/dev/null | grep '^PLAN'")
  return word(out, 2)

/* the step the decider last heard for a part, once it is at least n */
waitStep: procedure
  use arg work, partId, n, seconds
  numeric digits 20
  limit = time("T") + seconds
  path = work || "/state/nodes/decider/status.txt"
  step = -1
  do while time("T") < limit
    l = sh("grep -F" q("pair" partId "") q(path) "2>/dev/null | head -1")
    parse var l . "step=" s .
    if datatype(s, "W") then do
      step = s
      if s >= n then return s
    end
    call SysSleep 0.2
  end
  return step

waitPlan: procedure
  use arg work, planId, seconds
  numeric digits 20
  path = work || "/state/nodes/decider/plans/" || planId || "/plan.json"
  limit = time("T") + seconds
  do while time("T") < limit
    if SysFileExists(path) then do
      t = .EstateFiles~plain(.EstateFiles~readJson(path))
      if t["state"] == "COMMITTED" | t["state"] == "FAILED" then return .array~of(t["state"], t["summary"], t["reason"])
    end
    call SysSleep 0.5
  end
  return .array~of("TIMEOUT", "", "")

start: procedure expose work
  use arg node
  address system "cd" q(work) "&& . ./env.sh && nohup rexx bin/estate.rex up" node ">>" q(work || "/up-" || node || ".out") "2>&1 &"
  return

run: procedure
  use arg cmd
  address system cmd ">/dev/null 2>&1"
  return rc

sh: procedure
  use arg cmd
  out = .array~new
  address system cmd with output using (out) error using (.array~new)
  return out~makeString("L", " ")~strip

q: procedure
  use arg s
  return "'" || s~changeStr("'", "'\''") || "'"

waitFor: procedure
  use arg path, seconds
  numeric digits 20
  limit = time("T") + seconds
  do while time("T") < limit
    if SysFileExists(path) then return .true
    call SysSleep 0.5
  end
  return .false

waitStatus: procedure
  use arg work, node, text, seconds
  numeric digits 20
  limit = time("T") + seconds
  path = work || "/state/nodes/" || node || "/status.txt"
  do while time("T") < limit
    if SysFileExists(path) then if sh("grep -c" q(text) q(path)) > 0 then return .true
    call SysSleep 0.5
  end
  return .false

waitLog: procedure
  use arg path, text, seconds
  numeric digits 20
  limit = time("T") + seconds
  do while time("T") < limit
    if logHas(path, text) then return .true
    call SysSleep 0.5
  end
  return .false

logHas: procedure
  use arg path, text
  return sh("grep -c -F" q(text) q(path) "2>/dev/null") > 0

check: procedure expose passes fails work
  use arg ok, label
  if ok then do
    passes += 1
    say "PASS" label
  end
  else do
    fails += 1
    say "FAIL" label
    /* Queue Fabric's broker deadlock (REQ-00009867) stops the estate for
       good: say so, kill the nodes (nothing can be told to stop) and end */
    if symbol("work") == "VAR" then do
      hang = knownHang(work, "47691 47692 47693 47694 47695")
      if hang \== "" then do
        call sh "pkill -9 -f" q("[n]ode.rex " || work)
        say "stage4:" passes "passed," fails "failed"
        say "KNOWN DEFECT REPRODUCED: Queue Fabric broker deadlock (REQ-00009503, REQ-00009867):" hang
        say "NOT COUNTED oorexx_estate_jobs stage 4; scratch copy kept:" work
        exit 3
      end
    end
  end
  return

fail: procedure expose fails
  use arg label
  say "FAIL" label
  exit 1

::requires "EstateKit.cls"
::requires "json.cls"
::requires "EstateTestKit.cls"
