#!/usr/bin/env rexx
/* freeze_soak.rex - the transport under a frozen peer, round after round.
 *
 * Three node processes (decider, pc, pc2) in a scratch copy of this
 * package, on their own ports. Each round:
 *   1. a count plan of slow units starts on both MIs, so every link carries
 *      traffic both ways: assignments, renewals and cancels out, heartbeats,
 *      adverts and results back;
 *   2. the victim (the decider, by default) is frozen with SIGSTOP for
 *      freezeSeconds, then resumed with SIGCONT;
 *   3. every node must be live again within liveSeconds: its status file
 *      rewritten, and a ping from the decider answered by pc and pc2;
 *   4. the plan must finish (COMMITTED or FAILED; either is an answer).
 * A node that is not live is a hang. The harness then records, for each
 * node, its threads' kernel wait channels, its TCP sockets with their
 * accept queues, and native stacks if gdb is installed, in
 * <scratch>/evidence/round-<n>/, and stops with the scratch copy kept.
 *
 * Usage (from the package root, after rexx bin/estate.rex check):
 *   rexx tests/freeze_soak.rex [rounds [freezeSeconds [victim]]]
 * Defaults: 10 rounds, 20 s, decider. Prints one line per round, then
 *   SOAK <rounds run> <hangs>
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */
parse arg rounds freezeSeconds victim .
if \datatype(rounds, "W") then rounds = 10
if \datatype(freezeSeconds, "W") then freezeSeconds = 20
if victim == "" then victim = "decider"
liveSeconds = 30
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
numeric digits 20

work = "/tmp/estate-soak-" || date("S") || "-" || random(10000, 99999)
call sh "mkdir -p" work "&& cp -r" q(root || "/bin") q(root || "/src") q(root || "/config") q(root || "/tests") q(root || "/env.sh") work
if .EstateFiles~isDir(root || "/state/native") then call sh "mkdir -p" work || "/state && cp -r" q(root || "/state/native") work || "/state/"
config = work || "/config/estate.json"
e = .EstateFiles~plain(.EstateFiles~readJson(config))
e["decider"]["listenPort"] = 47791
e["mis"][1]["listenPort"] = 47792
m = .table~new
do k over e["mis"][1]~allIndexes
  m[k] = e["mis"][1][k]
end
m["id"] = "pc2"
m["queueManager"] = "QM.ESTATE.MI.PC2"
m["listenPort"] = 47793
e["mis"]~append(m)
e["capacity"]["intervalSeconds"] = 6
e["units"]["leaseSeconds"] = 15
e["units"]["heartbeatSeconds"] = 3
e["units"]["leaseAllowanceSeconds"] = 5
e["units"]["refusedCooldownSeconds"] = 5
.EstateFiles~writeJson(config, e)
say "soak: scratch copy" work || ";" rounds "round(s), freeze" victim freezeSeconds "s"

text = work || "/sample.txt"
s = .stream~new(text)
ignore = s~open("write replace")
do i = 1 to 20000
  ignore = s~lineOut("alpha beta gamma delta" i)
end
ignore = s~close

estate = "cd" q(work) "&& . ./env.sh && rexx bin/estate.rex"
nodes = .array~of("decider", "pc", "pc2")
do n over nodes
  call start n
  if n == "decider" then call SysSleep 8
end
if \waitAllLive(work, nodes, 120) then do
  say "soak: the estate did not come up; see" work
  exit 2
end
objectId = word(sh(estate "put" q(text) "2>/dev/null | grep '^MATERIAL'"), 2)
if objectId == "" then do
  say "soak: put failed; see" work
  exit 2
end

hangs = 0
done = 0
do r = 1 to rounds
  planId = submit(work, estate, objectId)
  call SysSleep 6
  pid = sh("pgrep -f" q("[n]ode.rex " || work || " " || victim || "$"))
  if words(pid) \= 1 then do
    say "round" r || ": no single" victim "process (" || pid || ")"
    hangs += 1
    leave
  end
  call sh "kill -STOP" pid
  call SysSleep freezeSeconds
  call sh "kill -CONT" pid
  live = waitAllLive(work, nodes, liveSeconds)
  pings = live
  if live then pings = ping(work, "pc") & ping(work, "pc2")
  final = ""
  if pings then final = waitPlan(work, planId, 180)
  done = r
  if \live | \pings | final == "TIMEOUT" then do
    hangs += 1
    dir = work || "/evidence/round-" || r
    call evidence work, nodes, dir
    say "round" r || ": HANG (live=" || live "pings=" || pings "plan=" || final || "); evidence in" dir
    leave
  end
  say "round" r || ": live in time, pings answered, plan" final
end
say "SOAK" done hangs
if hangs = 0 then do
  call sh estate "down all >/dev/null 2>&1"
  call sh "rm -rf" q(work)
end
else say "soak: scratch copy kept, nodes left running for inspection:" work
exit hangs > 0

/* --- the estate ------------------------------------------------------- */
start: procedure expose work
  use arg node
  address system "cd" q(work) "&& . ./env.sh && nohup rexx bin/estate.rex up" node ">>" q(work || "/up-" || node || ".out") "2>&1 &"
  return

submit: procedure
  use arg work, estate, objectId
  file = work || "/request-" || random(100000, 999999) || ".json"
  call sh "printf '%s' " || q('{"input":"' || objectId || '","units":4,"slowMs":"2000"}') ">" q(file)
  return word(sh(estate "submit estate.count" q(file) "2>/dev/null | grep '^PLAN'"), 2)

ping: procedure
  use arg work, mi
  return sh("cd" q(work) "&& . ./env.sh && timeout 30 rexx bin/estate.rex ping" mi "2>&1 | grep -c ANSWER") > 0

/* every node has rewritten its status file in the last 10 s */
waitAllLive: procedure
  use arg work, nodes, seconds
  numeric digits 20
  limit = time("T") + seconds
  do while time("T") < limit
    fresh = 0
    do n over nodes
      age = sh("echo $(( $(date +%s) - $(stat -c %Y" q(work || "/state/nodes/" || n || "/status.txt") "2>/dev/null || echo 0) ))")
      if datatype(age, "W") then if age < 10 then fresh += 1
    end
    if fresh = nodes~items then return .true
    call SysSleep 1
  end
  return .false

waitPlan: procedure
  use arg work, planId, seconds
  numeric digits 20
  path = work || "/state/nodes/decider/plans/" || planId || "/plan.json"
  limit = time("T") + seconds
  do while time("T") < limit
    if SysFileExists(path) then do
      t = .EstateFiles~plain(.EstateFiles~readJson(path))
      if t["state"] == "COMMITTED" | t["state"] == "FAILED" then return "" || t["state"]
    end
    call SysSleep 1
  end
  return "TIMEOUT"

/* --- evidence of a hang ----------------------------------------------- */
evidence: procedure
  use arg work, nodes, dir
  call sh "mkdir -p" q(dir)
  gdb = sh("command -v gdb")
  do n over nodes
    pid = sh("pgrep -f" q("[n]ode.rex " || work || " " || n || "$"))
    if words(pid) \= 1 then iterate
    out = dir || "/" || n || ".txt"
    /* each thread's kernel wait channel */
    call sh "for t in /proc/" || pid || "/task/*; do echo $(basename $t) $(cat $t/wchan) >>" q(out) "; done"
    /* each TCP socket of the process, with its queues (state 0A = LISTEN:
       the rx queue is the accept backlog) */
    call sh "echo SOCKETS >>" q(out)
    call sh "for f in /proc/" || pid || "/fd/*; do l=$(readlink $f); case $l in socket:*) i=${l#socket:[}; i=${i%]}; grep -h "" $i "" /proc/net/tcp /proc/net/tcp6 >>" q(out) ";; esac; done"
    if gdb \== "" then call sh "timeout 60 gdb -p" pid "-batch -ex 'thread apply all bt 16' >" q(dir || "/" || n || ".gdb.txt") "2>&1"
  end
  return

/* --- small helpers ---------------------------------------------------- */
sh: procedure
  use arg cmd
  out = .array~new
  address system cmd with output using (out) error using (.array~new)
  return out~makeString("L", " ")~strip

q: procedure
  use arg s
  return "'" || s~changeStr("'", "'\''") || "'"

::requires "EstateKit.cls"
::requires "json.cls"
