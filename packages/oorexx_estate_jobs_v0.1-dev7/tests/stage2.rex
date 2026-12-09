#!/usr/bin/env rexx
/* stage2.rex - three real node processes on this machine: the decider and
 * MIs pc and pc2, on their own ports, in a scratch copy of this package.
 *
 *  1. all three come up; the decider sees both MIs' capacity adverts
 *  2. ping pc is answered by pc, and pc2 never sees it (topic routing)
 *  3. assign-test pc2 is answered by pc2
 *  4. the decider is killed with SIGKILL and started again: its estate view
 *     comes back from the retained adverts at once, and ping pc works again
 *  5. down all stops every node
 *  6. no link key appears in any log or status file
 *
 * Usage: rexx tests/stage2.rex          (REXX_PATH as env.sh sets it)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
numeric digits 20
passes = 0
fails = 0

work = "/tmp/estate-stage2-" || date("S") || "-" || random(10000, 99999)
call sh "mkdir -p" work "&& cp -r" q(root || "/bin") q(root || "/src") q(root || "/config") q(root || "/env.sh") work
/* reuse the native libraries already built by check, if any */
if .EstateFiles~isDir(root || "/state/native") then call sh "mkdir -p" work || "/state && cp -r" q(root || "/state/native") work || "/state/"
config = work || "/config/estate.json"
/* adverts every 6 s, so they expire after 18 s: longer than a decider
   restart, which runs the whole check first (about 5 s here) */
call sh "sed -i 's/47191/47391/; s/47192/47392/; s/\x22intervalSeconds\x22: 15/\x22intervalSeconds\x22: 6/'" q(config)
/* a second MI */
e = .EstateFiles~readJson(config)
m = .directory~new
do k over e["mis"][1]~allIndexes
  m[k] = e["mis"][1][k]
end
m["id"] = "pc2"
m["queueManager"] = "QM.ESTATE.MI.PC2"
m["listenPort"] = 47393
e["mis"]~append(m)
s = .stream~new(config)
ignore = s~open("write replace")
ignore = s~charOut(.json~new~toJSON(e))
ignore = s~close
say "scratch copy:" work

estate = "cd" q(work) "&& . ./env.sh && rexx bin/estate.rex"
call start "decider"
if \waitFor(work || "/state/nodes/decider/broker.txt", 90) then call fail "decider did not start (see" work || "/state/nodes/decider/node.log)"
call start "pc"
call start "pc2"
ok = waitStatus(work, "decider", "mi pc ", 90) & waitStatus(work, "decider", "mi pc2 ", 30)
call check ok, "decider sees capacity adverts from pc and pc2"

r = run(estate "ping pc")
call check r = 0, "ping pc answered by pc"
nonce = lastNonce(work)
call check \logHas(work || "/state/nodes/pc2/node.log", "received PING"), "pc2 never received pc's ping"

r = run(estate "assign-test pc2")
call check r = 0, "assign-test pc2 answered by pc2"

/* "[n]ode.rex": the pattern must not match the shell that runs pgrep,
   whose own command line contains the pattern text */
pid = sh("pgrep -f" q("[n]ode.rex " || work || " decider"))
call check words(pid) = 1, "found exactly one decider process"
call sh "kill -9" pid
call SysSleep 1
call sh "rm -f" q(work || "/state/nodes/decider/broker.txt")
call start "decider"
call check waitFor(work || "/state/nodes/decider/broker.txt", 90), "decider started again after SIGKILL"
call check waitLog(work || "/state/nodes/decider/node.log", "seeded from 2 retained", 30), "restarted decider seeded its view from 2 retained adverts"
r = run(estate "ping pc")
call check r = 0, "ping pc answered after the decider restart"

r = run(estate "down all")
call check r = 0, "down all stopped every node"
left = sh("pgrep -f" q("[n]ode.rex " || work))
call check left == "", "no node process left"

keys = sh("cat" q(work || "/state/secrets") || "/*.psk")
leak = .false
do k over keys~makeArray(" ")
  if k~length = 64 then if sh("grep -rl" k q(work || "/state/nodes") "2>/dev/null") \== "" then leak = .true
end
call check \leak, "no link key in any log or status file"
mode = sh("stat -c %a" q(work || "/state/secrets/decider-pc.psk"))
call check mode~strip == "600", "link key file has mode 600"

say "stage2:" passes "passed," fails "failed"
if fails = 0 then do
  call sh "rm -rf" q(work)
  say "PASS oorexx_estate_jobs stage 2 (three nodes)"
end
else say "FAIL oorexx_estate_jobs stage 2; scratch copy kept:" work
exit fails > 0

start: procedure expose work
  use arg node
  address system "cd" q(work) "&& . ./env.sh && nohup rexx bin/estate.rex up" node ">" q(work || "/up-" || node || ".out") "2>&1 &"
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
  return sh("grep -c" q(text) q(path) "2>/dev/null") > 0

lastNonce: procedure
  use arg work
  return word(sh("grep -o 'nonce [0-9a-f]*' " q(work || "/state/nodes/decider/node.log") "| tail -1"), 2)

check: procedure expose passes fails
  use arg ok, label
  if ok then do
    passes += 1
    say "PASS" label
  end
  else do
    fails += 1
    say "FAIL" label
  end
  return

fail: procedure expose fails
  use arg label
  say "FAIL" label
  exit 1

::requires "EstateKit.cls"
::requires "json.cls"
