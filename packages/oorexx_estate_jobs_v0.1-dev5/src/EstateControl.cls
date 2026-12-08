/* EstateControl.cls - the local operator's side of estate.rex: down,
 * status, ping. It never loads Queue Fabric: it talks to a running node only
 * through that node's request folder (mode 700) and reads the status file
 * the node writes. Remote and application doors are ApplicationAuthorization
 * (stage 3).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
::class EstateControl public

::method init
  expose config topology
  use strict arg config
  topology = .EstateTopology~new(config)

::method nodeDir
  expose config
  use strict arg id
  return .EstateFiles~join(config~stateDir, "nodes/" || id~lower)

::method running
  use strict arg id
  return .EstateFiles~exists(self~nodeDir(id) || "/broker.txt")

::method request
  use strict arg id, text, nonce = (self~nonce)
  dir = self~nodeDir(id) || "/requests"
  if \.EstateFiles~isDir(dir) then raise syntax 88.900 array("node" id "has never run here (no" dir || ")")
  /* the nonce ends the request line, so the node can report on it */
  .EstateFiles~writeLines(dir || "/" || date("S") || time("L")~changeStr(":", "")~changeStr(".", "") || "-" || nonce || ".req", .array~of(text nonce))
  return nonce

::method nonce
  r = .EstateCommand~run("od -An -tx1 -N6 /dev/urandom | tr -d ' \n'")
  if \r["ok"] | r["out"]~items = 0 then raise syntax 88.900 array("cannot read /dev/urandom")
  return r["out"][1]

::method down
  expose topology
  use strict arg which
  numeric digits 20
  ids = .array~new
  if which~lower == "all" then do
    /* MIs first, then the decider, so nothing is left talking to nobody */
    do n over topology~mis
      ids~append(n["id"])
    end
    ids~append(topology~decider["id"])
  end
  else do
    if topology~node(which) == .nil then raise syntax 88.900 array("no node called" which)
    ids~append(topology~node(which)["id"])
  end
  ok = .true
  do id over ids
    if \self~running(id) then do
      .EstateLog~progress("DOWN", id "is not running")
      iterate
    end
    pid = ""
    do line over .EstateFiles~readLines(self~nodeDir(id) || "/broker.txt")
      if word(line, 1) == "pid" then pid = word(line, 2)
    end
    ignore = self~request(id, "stop")
    .EstateLog~progress("DOWN", id "asked to drain and stop")
    limit = time("T") + 30
    do while self~running(id) & time("T") < limit
      call SysSleep 0.25
    end
    /* the node removes broker.txt as its last step; then the process
       itself must be gone, or the port is not free for the next start */
    if pid \== "" then do while SysFileExists("/proc/" || pid) & time("T") < limit + 10
      call SysSleep 0.1
    end
    if self~running(id) then do
      .EstateLog~error("DOWN", id "did not stop within 30 s; see" self~nodeDir(id) || "/node.log")
      ok = .false
    end
    else if pid \== "" & SysFileExists("/proc/" || pid) then do
      .EstateLog~error("DOWN", id "said it stopped, but process" pid "is still there")
      ok = .false
    end
    else .EstateLog~progress("DOWN", id "stopped (process" pid "gone)")
  end
  return ok

::method status
  expose topology
  use strict arg which = ""
  ids = .array~new
  if which == "" then do n over topology~nodes
    ids~append(n["id"])
  end
  else ids~append(which)
  do id over ids
    path = self~nodeDir(id) || "/status.txt"
    if \.EstateFiles~exists(path) then do
      say id": never run here"
      iterate
    end
    say "==" id "(" || word("stopped running", 1 + self~running(id)) || ")"
    do line over .EstateFiles~readLines(path)
      say "  " line
    end
  end
  return .true

/* decider -> MI -> decider, through the topics; waits for the answer */
::method roundTrip
  expose topology
  use strict arg verb, mi
  if topology~node(mi) == .nil | topology~isDecider(mi) then raise syntax 88.900 array("no MI called" mi)
  decider = topology~decider["id"]
  if \self~running(decider) then do
    .EstateLog~error(verb~upper, "the decider is not running: rexx bin/estate.rex up" decider)
    return .false
  end
  nonce = self~request(decider, verb mi~lower)
  .EstateLog~progress(verb~upper, "sent to" mi "through the decider, nonce" nonce)
  return self~waitAnswer(decider, nonce, mi, 30)

::method waitAnswer
  use strict arg decider, nonce, mi, seconds
  numeric digits 20
  limit = time("T") + seconds
  path = self~nodeDir(decider) || "/status.txt"
  do while time("T") < limit
    if .EstateFiles~exists(path) then do line over .EstateFiles~readLines(path)
      if word(line, 1) == "request" & word(line, 2) == nonce then do
        if line~pos("answeredBy=" || mi~lower) > 0 then do
          .EstateLog~progress("ANSWER", mi "answered nonce" nonce)
          return .true
        end
      end
    end
    call SysSleep 0.25
  end
  .EstateLog~error("ANSWER", "no answer from" mi "within" seconds "s (nonce" nonce || ")")
  return .false

/* --- plans ------------------------------------------------------------ */
/* Hand a request to the decider: a copy of the request file in its
   submissions folder, and a submit line naming it. Answers the plan id. */
::method submit
  expose topology
  use strict arg appId, requestFile
  decider = topology~decider["id"]
  if \self~running(decider) then raise syntax 88.900 array("the decider is not running: rexx bin/estate.rex up" decider)
  /* the decider would refuse a file that is not JSON; refuse it here first */
  ignore = .EstateFiles~readJson(requestFile)
  nonce = self~nonce
  dir = self~nodeDir(decider) || "/submissions"
  r = .EstateCommand~run("umask 077 && mkdir -p" .EstateCommand~quote(dir) "&& cp" .EstateCommand~quote(requestFile) .EstateCommand~quote(dir || "/" || nonce || ".json"))
  if \r["ok"] then raise syntax 88.900 array("cannot copy" requestFile "to" dir)
  ignore = self~request(decider, "submit" appId dir || "/" || nonce || ".json", nonce)
  planId = "plan-" || nonce
  .EstateLog~progress("SUBMIT", appId "request" requestFile "submitted as" planId)
  return planId

::method planFile
  expose topology
  use strict arg planId
  return self~nodeDir(topology~decider["id"]) || "/plans/" || planId || "/plan.json"

/* the plan's record, or .nil while the decider has not made it yet */
::method planRecord
  use strict arg planId
  path = self~planFile(planId)
  if \.EstateFiles~exists(path) then return .nil
  return .EstateFiles~plain(.EstateFiles~readJson(path))

::method planLine
  use strict arg t
  line = t["planId"] t["appId"] t["state"] "units" t["leavesDone"] || "/" || t["leafCount"]
  if t["summary"] \== "" then line = line "-" t["summary"]
  if t["reason"] \== "" then line = line "-" t["reason"]
  return line

/* wait for COMMITTED or FAILED; answers the final state, or TIMEOUT */
::method waitPlan
  use strict arg planId, seconds
  numeric digits 20
  limit = time("T") + seconds
  last = ""
  do while time("T") < limit
    t = self~planRecord(planId)
    if t \== .nil then do
      line = self~planLine(t)
      if line \== last then .EstateLog~progress("PLAN", line)
      last = line
      if t["state"] == "COMMITTED" | t["state"] == "FAILED" then return "" || t["state"]
    end
    call SysSleep 0.5
  end
  .EstateLog~error("PLAN", planId "not finished within" seconds "s")
  return "TIMEOUT"

::method plans
  expose topology
  use strict arg which = ""
  dir = self~nodeDir(topology~decider["id"]) || "/plans"
  ids = .array~new
  if which \== "" then ids~append(which)
  else ids = .EstateCommand~run("ls -1" .EstateCommand~quote(dir) "2>/dev/null")["out"]
  if ids~items = 0 then say "no plans"
  do id over ids
    t = self~planRecord(id)
    if t == .nil then say id "- no record"
    else say self~planLine(t)
  end
  return .true

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "EstateTopology.cls"
