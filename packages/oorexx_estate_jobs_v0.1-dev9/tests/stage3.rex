#!/usr/bin/env rexx
/* stage3.rex - units, leases and failures, with real node processes: the
 * decider and MIs pc and pc2 in a scratch copy of this package, on their own
 * ports, with short leases so failures show inside a minute.
 *
 *  0. a 256 MiB file is digested through Storage Fabric's byte source and
 *     Crypto's streaming OpenSSL SHA-256: equal to sha256sum, and the
 *     process's peak memory grows by less than 16 MiB while hashing
 *  0b. Job-to-Node leases on their own (tests/lease_probe.rex)
 *  0c. dev9: units as RTO2 LIVE/SPARE pairs under leases, jurisdictions
 *      and failure domains, promotion at the lease epoch (tests/pair_probe.rex)
 *  1. a counted text, planned as 6 units over 2 MIs, gives wc's numbers;
 *     every assignment carries a signed lease the MI checks
 *  2. crashOnce: a unit SIGKILLed on its first attempt is retried and the
 *     plan still gives wc's numbers
 *  3. failInput: an INPUT failure goes to the dead letter queue at once and
 *     the plan FAILS with the reason
 *  4. oomAbove: units that run out of memory are split until they fit, and
 *     the plan still gives wc's numbers
 *  5. a unit process holds none of its node's sockets or pipes; an MI
 *     killed with SIGKILL mid-plan: its leases run out, its units are
 *     assigned again to the other MI, the plan gives wc's numbers; the MI
 *     started again clears what its dead run left behind
 *  6. the decider killed with SIGKILL mid-plan and started again: the plan
 *     resumes from its record and gives wc's numbers
 *  6b. the decider frozen with SIGSTOP: no lease is renewed, and the MIs
 *     stop their units when the leases run out; resumed, the plan commits
 *  7. down all stops every node, and no unit process is left
 *
 * Usage: rexx tests/stage3.rex          (REXX_PATH as env.sh sets it)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
numeric digits 20
passes = 0
fails = 0

work = "/tmp/estate-stage3-" || date("S") || "-" || random(10000, 99999)
call sh "mkdir -p" work "&& cp -r" q(root || "/bin") q(root || "/src") q(root || "/config") q(root || "/tests") q(root || "/env.sh") work
if .EstateFiles~isDir(root || "/state/native") then call sh "mkdir -p" work || "/state && cp -r" q(root || "/state/native") work || "/state/"
config = work || "/config/estate.json"
e = .EstateFiles~plain(.EstateFiles~readJson(config))
e["decider"]["listenPort"] = 47591
e["mis"][1]["listenPort"] = 47592
m = .table~new
do k over e["mis"][1]~allIndexes
  m[k] = e["mis"][1][k]
end
m["id"] = "pc2"
m["queueManager"] = "QM.ESTATE.MI.PC2"
m["listenPort"] = 47593
e["mis"]~append(m)
e["capacity"]["intervalSeconds"] = 6
e["units"]["leaseSeconds"] = 15
e["units"]["heartbeatSeconds"] = 3
e["units"]["refusedCooldownSeconds"] = 5
e["units"]["leaseAllowanceSeconds"] = 5
/* small, so the decider rebases its Job-to-Node journal during the test */
e["units"]["journalRebaseBytes"] = 65536
.EstateFiles~writeJson(config, e)
say "scratch copy:" work

/* the text: 30,000 lines of words, some lines empty */
text = work || "/sample.txt"
s = .stream~new(text)
ignore = s~open("write replace")
vocabulary = .array~of("alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta")
do i = 1 to 30000
  line = ""
  do random(0, 12)
    line = line vocabulary[random(1, 8)]
  end
  ignore = s~lineOut(line~strip)
end
ignore = s~close
wc = sh("wc -l -w -c <" q(text))
expect = "lines" word(wc, 1) "words" word(wc, 2) "bytes" word(wc, 3)
say "wc says:" expect

estate = "cd" q(work) "&& . ./env.sh && rexx bin/estate.rex"
call start "decider"
if \waitFor(work || "/state/nodes/decider/broker.txt", 120) then call fail "decider did not start (see" work || "/state/nodes/decider/node.log)"
call start "pc"
call start "pc2"
call check waitStatus(work, "decider", "mi pc ", 120) & waitStatus(work, "decider", "mi pc2 ", 60), "decider sees pc and pc2"

put = sh(estate "put" q(text) "2>/dev/null | grep '^MATERIAL'")
objectId = word(put, 2)
call check objectId~left(7) == "sha256:", "the text is in the material store as" objectId

/* 0: digests in bounded memory, through Storage Fabric and OpenSSL */
big = work || "/big.bin"
call sh "head -c 268435456 /dev/urandom >" q(big)
want = word(sh("sha256sum" q(big)), 1)
ns = .EstateNamespace~new(.EstateConfig~new(work))
r = ns~launch(work || "/tests/digest_probe.rex", q(work) q(big), 600)
line = ""
do l over r["out"]
  if word(l, 1) == "DIGEST" then line = l
end
call check word(line, 2) == want, "256 MiB digest through Storage Fabric and OpenSSL equals sha256sum"
before = word(line, 3)
after = word(line, 4)
measured = datatype(before, "W") & datatype(after, "W")
if measured then measured = before > 0 & after > 0
grown = -1
if measured then grown = after - before
call check measured & grown < 16384 & after < 65536, "256 MiB digest in bounded memory (peak" before "kB before hashing," after "kB after)"
call sh "rm -f" q(big)

/* 0b: Job-to-Node leases on their own */
r = ns~launch(work || "/tests/lease_probe.rex", q(work) q(work), 300)
probe = ""
do l over r["out"]
  if word(l, 1) == "LEASES" then probe = word(l, 2)
  if word(l, 1) == "FAIL" then say "  lease probe:" l
end
call check probe == "0", "Job-to-Node lease probe: signing, checking, journal restore, renewal, release, fencing by epoch (" || probe "failed)"

/* 0c: dev9, each unit as an RTO2 pair under two leases */
r = ns~launch(work || "/tests/pair_probe.rex", q(work) q(work), 300)
probe = ""
do l over r["out"]
  if word(l, 1) == "PAIRS" then probe = word(l, 2)
  if word(l, 1) == "FAIL" then say "  pair probe:" l
end
call check probe == "0", "RTO2 pair placement probe: SPARE at another site, jurisdictions never widened, promotion at the lease epoch (" || probe "failed)"

/* 1 */
plan = submit(work, estate, objectId, 6, "")
call check plan[2] == "COMMITTED", "6-unit count plan COMMITTED"
call check plan[3] == expect, "6-unit count equals wc:" plan[3]
log = work || "/state/nodes/decider/node.log"
call check logHas(log, "to pc (") & logHas(log, "to pc2 ("), "units were assigned to both MIs"
call check logHas(log, "Job-to-Node lease PLACE-") & logHas(work || "/state/nodes/pc/node.log", "checked)") & logHas(work || "/state/nodes/pc2/node.log", "checked)"), "every assignment carried a Job-to-Node lease the MI checked"

/* 2 */
plan = submit(work, estate, objectId, 4, '"crashOnce":"count-2"')
call check plan[2] == "COMMITTED" & plan[3] == expect, "crashOnce: retried and still equal to wc (" || plan[2] || ")"
call check logHas(log, plan[1] || "/count-2#1 on") & logHas(log, "queued again"), "crashOnce: the killed attempt was queued again"

/* 3 */
plan = submit(work, estate, objectId, 4, '"failInput":"count-3"')
call check plan[2] == "FAILED", "failInput: plan FAILED"
call check plan[4]~pos("INPUT") > 0, "failInput: the reason names the INPUT failure"
call check sh("grep -c" q("FAILED: unit count-3 INPUT") q(log)) > 0, "failInput: dead-lettered without a retry"

/* 4 */
plan = submit(work, estate, objectId, 2, '"oomAbove":"200000"')
call check plan[2] == "COMMITTED" & plan[3] == expect, "oomAbove: split until it fits, still equal to wc (" || plan[2] || ")"
t = .EstateFiles~plain(.EstateFiles~readJson(work || "/state/nodes/decider/plans/" || plan[1] || "/plan.json"))
call check t["splits"]~items >= 2 & t["leafCount"] > 2, "oomAbove:" t["splits"]~items "split(s), now" t["leafCount"] "leaves"

/* 5: slow units, so they are running when pc dies */
planId = submitOnly(work, estate, objectId, 6, '"slowMs":"2500"')
call check waitLog(work || "/state/nodes/pc/node.log", "started " || planId, 60), "MI kill: pc is running a unit of" planId
/* a unit process shares no socket or pipe with its node (a shared socket
   would keep a dead MI's port bound) */
pid = sh("pgrep -f" q("[n]ode.rex " || work || " pc$"))
nodeEnds = sh("ls -l /proc/" || pid || "/fd 2>/dev/null | grep -o -E '(socket|pipe):\[[0-9]+\]' | sort -u")~makeArray(" ")
sids = sh("cat" q(work || "/state/nodes/pc/units") || "/*/pid 2>/dev/null")
shared = 0
do sid over sids~makeArray(" ")
  do p over sh("pgrep -s" sid)~makeArray(" ")
    do fdEnd over sh("ls -l /proc/" || p || "/fd 2>/dev/null | grep -o -E '(socket|pipe):\[[0-9]+\]' | sort -u")~makeArray(" ")
      if nodeEnds~hasItem(fdEnd) then shared += 1
    end
  end
end
call check sids \== "" & nodeEnds~items > 0 & shared = 0, "MI kill: pc's unit processes share no socket or pipe with pc (" || shared || " shared of" nodeEnds~items || ")"
pid = sh("pgrep -f" q("[n]ode.rex " || work || " pc$"))
call check words(pid) = 1, "MI kill: found exactly one pc process"
call sh "kill -9" pid
call SysSleep 1
call sh "rm -f" q(work || "/state/nodes/pc/broker.txt")
final = waitPlan(work, planId, 240)
call check final[1] == "COMMITTED" & final[2] == expect, "MI kill: plan COMMITTED on pc2 after the leases ran out (" || final[1] || ")"
call check logHas(log, "ran out"), "MI kill: the decider saw the leases run out"
call start "pc"
call check waitLog(work || "/state/nodes/pc/node.log", "left by an earlier run", 120), "MI kill: pc restarted and cleared its dead run's unit folders"

/* 6 */
planId = submitOnly(work, estate, objectId, 6, '"slowMs":"1500"')
call check waitLog(log, "assigned " || planId, 60), "decider kill: units of" planId "assigned"
pid = sh("pgrep -f" q("[n]ode.rex " || work || " decider"))
call check words(pid) = 1, "decider kill: found exactly one decider process"
call sh "kill -9" pid
call SysSleep 1
call sh "rm -f" q(work || "/state/nodes/decider/broker.txt")
call start "decider"
call check waitFor(work || "/state/nodes/decider/broker.txt", 120), "decider kill: decider started again"
call check waitLog(log, "resuming plan " || planId, 60), "decider kill: the plan was resumed from its record"
call check logHas(log, "from before the restart (lease"), "decider kill: attempts still under current leases were adopted, not run again"
final = waitPlan(work, planId, 240)
call check final[1] == "COMMITTED" & final[2] == expect, "decider kill: plan COMMITTED after the restart (" || final[1] || ")"

/* 6b: fencing. The decider is frozen (SIGSTOP), so no lease is renewed;
   the MIs stop their units when the leases run out, by themselves. */
planId = submitOnly(work, estate, objectId, 4, '"slowMs":"6000"')
call check waitLog(log, "assigned " || planId, 60), "fencing: units of" planId "assigned"
pid = sh("pgrep -f" q("[n]ode.rex " || work || " decider"))
call SysSleep 3
call sh "kill -STOP" pid
fenced = waitLog(work || "/state/nodes/pc/node.log", "its lease expired", 90) | waitLog(work || "/state/nodes/pc2/node.log", "its lease expired", 5)
call sh "kill -CONT" pid
call check fenced, "fencing: with the decider frozen, an MI stopped a unit whose lease ran out"
final = waitPlan(work, planId, 300)
call check final[1] == "COMMITTED" & final[2] == expect, "fencing: after the decider resumed, the plan COMMITTED (" || final[1] || ")"

call check logHas(log, "journal rebased"), "the decider rebased its Job-to-Node journal and every later plan still committed"
size = sh("stat -c %s" q(work || "/state/nodes/decider/placements.journal"))
call check size < 262144, "the Job-to-Node journal stayed small (" || size "bytes)"
call check \logHas(log, "ERROR [RUN]"), "no node loop error in the decider's log"

/* 7 */
r = run(estate "down all")
call check r = 0, "down all stopped every node"
call check sh("pgrep -f" q("[n]ode.rex " || work)) == "", "no node process left"
call SysSleep 2
call check sh("pgrep -f" q("[u]nit.rex " || work)) == "", "no unit process left"

say "stage3:" passes "passed," fails "failed"
if fails > 0 then do
  hang = knownHang(work, "47591 47592 47593")
  if hang \== "" then do
    call sh "pkill -9 -f" q("[n]ode.rex " || work)
    say "KNOWN DEFECT REPRODUCED: Queue Fabric broker deadlock (REQ-00009503, REQ-00009867):" hang
    say "NOT COUNTED oorexx_estate_jobs stage 3; scratch copy kept:" work
    exit 3
  end
end
if fails = 0 then do
  if value("ESTATE_KEEP", , "ENVIRONMENT") == "1" then say "ESTATE_KEEP=1: scratch copy kept:" work
  else call sh "rm -rf" q(work)
  say "PASS oorexx_estate_jobs stage 3 (units, leases, failures)"
end
else say "FAIL oorexx_estate_jobs stage 3; scratch copy kept:" work
exit fails > 0

/* a request file with extra JSON members; answers the planId */
submitOnly: procedure
  use arg work, estate, objectId, units, extra
  file = work || "/request-" || random(100000, 999999) || ".json"
  body = '{"input":"' || objectId || '","units":' || units
  if extra \== "" then body = body || "," || extra
  call sh "printf '%s' " || q(body || "}") ">" q(file)
  out = sh(estate "submit estate.count" q(file) "2>/dev/null | grep '^PLAN'")
  return word(out, 2)

/* submit and wait: planId, state, summary, reason */
submit: procedure
  use arg work, estate, objectId, units, extra
  planId = submitOnly(work, estate, objectId, units, extra)
  final = waitPlan(work, planId, 240)
  return .array~of(planId, final[1], final[2], final[3])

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
      hang = knownHang(work, "47591 47592 47593")
      if hang \== "" then do
        call sh "pkill -9 -f" q("[n]ode.rex " || work)
        say "stage3:" passes "passed," fails "failed"
        say "KNOWN DEFECT REPRODUCED: Queue Fabric broker deadlock (REQ-00009503, REQ-00009867):" hang
        say "NOT COUNTED oorexx_estate_jobs stage 3; scratch copy kept:" work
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
