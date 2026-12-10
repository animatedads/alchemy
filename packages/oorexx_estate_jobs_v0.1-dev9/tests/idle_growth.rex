#!/usr/bin/env rexx
/* idle_growth.rex - how fast Queue Fabric's files grow on three idle nodes
 * (the decider and MIs pc and pc2, no plans), for REQ-00009061.  Samples
 * every node's queue.journal and traffic.log, and the node process's
 * resident memory, once a minute, then prints the growth per hour.
 *
 * Usage: rexx tests/idle_growth.rex [minutes [mi]]     (default 10; "mi"
 *        runs Queue Fabric with its MI retention policy, STANDALONE)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */
parse arg minutes mode .
if minutes == "" then minutes = 10
/* mode "mi": run Queue Fabric with its MI retention policy (STANDALONE) */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
numeric digits 20
passes = 0
fails = 0

work = "/tmp/estate-idle-" || date("S") || "-" || random(10000, 99999)
call sh "mkdir -p" work "&& cp -r" q(root || "/bin") q(root || "/src") q(root || "/config") q(root || "/env.sh") work
/* reuse the native libraries already built by check, if any */
if .EstateFiles~isDir(root || "/state/native") then call sh "mkdir -p" work || "/state && cp -r" q(root || "/state/native") work || "/state/"
config = work || "/config/estate.json"
/* adverts every 6 s, so they expire after 18 s: longer than a decider
   restart, which runs the whole check first (about 5 s here) */
call sh "sed -i 's/47191/47591/; s/47192/47592/; s/\x22intervalSeconds\x22: 15/\x22intervalSeconds\x22: 6/'" q(config)
/* a second MI */
e = .EstateFiles~readJson(config)
m = .directory~new
do k over e["mis"][1]~allIndexes
  m[k] = e["mis"][1][k]
end
m["id"] = "pc2"
m["queueManager"] = "QM.ESTATE.MI.PC2"
m["listenPort"] = 47593
e["mis"]~append(m)
if mode == "mi" then do
  qd = .directory~new
  qd["miRetention"] = "STANDALONE"
  e["queue"] = qd
end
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

if \ok then call fail "the three nodes did not come up"
nodes = .array~of("decider", "pc", "pc2")
first = .directory~new
say "minute  node     journal_B  traffic_B  rss_kB"
do minute = 0 to minutes
  if minute > 0 then call SysSleep 60
  do n over nodes
    j = fsize(work || "/state/nodes/" || n || "/qm/queue.journal")
    t = fsize(work || "/state/nodes/" || n || "/qm/traffic.log")
    r = rss(work, n)
    if minute = 0 then first[n] = j t
    say right(minute, 6) " " left(n, 7) right(j, 10) right(t, 10) right(r, 8)
    last.n = j t r
  end
end
say "growth per hour over" minutes "idle minutes:"
do n over nodes
  parse value first[n] with j0 t0
  parse value last.n with j1 t1 r1
  say "  " left(n, 8) "journal" format((j1 - j0) * 60 / minutes / 1048576, , 2) "MB/h, traffic" format((t1 - t0) * 60 / minutes / 1048576, , 2) "MB/h, rss now" r1 "kB"
end
/* queue depths and broker counters, as each node last reported them */
do n over nodes
  say "---" n "status at the end:"
  st = .stream~new(work || "/state/nodes/" || n || "/status.txt")
  do while st~lines > 0
    l = st~lineIn
    if wordPos(word(l, 1), "broker counts depth version") > 0 then say "   " l
  end
  st~close
end
r = run(estate "down all")
/* what the idle journal growth is made of: records written after minute 0 */
do n over nodes
  parse value first[n] with j0 .
  say "---" n "journal records written while idle:"
  address system "rexx" q(root || "/tests/journal_tags.rex") q(work || "/state/nodes/" || n || "/qm/queue.journal") j0
end
call sh "rm -rf" q(work)
exit 0

fsize: procedure
  use arg path
  s = stream(path, "c", "query size")
  if \datatype(s, "W") then return 0
  return s

/* the node process's VmRSS, read from /proc as a stream */
rss: procedure
  use arg work, node
  pid = sh("pgrep -f" q("[n]ode.rex " || work || " " || node || "$"))
  if \datatype(pid, "W") then return 0
  s = .stream~new("/proc/" || pid || "/status")
  do forever
    l = s~lineIn
    if l == "" & s~state \== "READY" then leave
    if l~left(6) == "VmRSS:" then do
      s~close
      return word(l, 2)
    end
  end
  s~close
  return 0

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
