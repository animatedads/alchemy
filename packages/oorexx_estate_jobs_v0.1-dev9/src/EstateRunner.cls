/* EstateRunner.cls - one attempt at one unit, as the MI sees it: a process
 * of its own, watched from outside.
 *
 * The unit runs as bin/unit.rex under the same verified namespace as the
 * node, in a new session (setsid), so the MI can kill it and everything it
 * started with one signal to the process group. The MI never waits on it:
 * the small shell wrapper writes the exit status to a file, and the MI looks
 * at the folder on every pass.
 *
 * What the MI reports (the disposition):
 *   COMPLETED      the unit wrote result.json (its own verdict: OK, REFUSED
 *                  or FAILED with a class)
 *   KILLED_MEMORY  killed by a signal while the kernel's oom_kill count
 *                  rose, or killed by this MI to keep the machine's memory
 *                  floor
 *   KILLED         killed by a signal, no evidence it was memory
 *   CRASHED        exited without a verdict
 *   STALLED        no heartbeat for units.stallSeconds; killed here
 *   CANCELLED      the decider withdrew the lease; killed here
 *   VANISHED       the process is gone and left no exit status
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
::class EstateUnitProcess public
::attribute attemptId get
::attribute dir get
::attribute pid get
::attribute startedAt get
::attribute assignment get
::attribute nextBeat
::attribute cancelling get
/* the expiry of the Job-to-Node lease the unit runs under, UTC ms */
::attribute leaseExpiresMs

::method init
  expose attemptId dir assignment pid startedAt lastBeat beatText oomBefore cancelling cancelAt killedFor nextBeat
  use strict arg attemptId, dir, assignment
  pid = ""
  numeric digits 20
  startedAt = time("T")
  lastBeat = startedAt
  beatText = ""
  oomBefore = .EstateUnitProcess~oomKills
  cancelling = .false
  cancelAt = 0
  killedFor = ""
  nextBeat = 0
  self~leaseExpiresMs = 0

/* the kernel's count of OOM kills since boot (Linux 4.13 and later) */
::method oomKills class
  do line over .EstateFiles~readLines("/proc/vmstat")
    if word(line, 1) == "oom_kill" then return word(line, 2)
  end
  return 0

/* a file-system-safe folder name for an attempt id */
::method folderName class
  use strict arg attemptId
  return attemptId~translate("___", "/#:")

::method start
  expose dir pid
  use strict arg command
  q = .EstateCommand~quote(dir)
  /* The wrapper. It first closes every descriptor it inherited from the
     node except 0, 1, 2 and bash's own script descriptor (255): the node's
     sockets must not live on in a unit, or a dead MI's port stays bound
     and the pipes of whoever started it stay open. Then the unit, its
     output to unit.log, and its exit status to "exit", written whole by a
     rename so a half-written status is never read. bash, because the
     system sh (dash) cannot name a descriptor above 9. */
  .EstateFiles~writeLines(dir || "/run.sh", .array~of( -
    "for fd in /proc/$$/fd/*; do fd=${fd##*/}; case $fd in 0|1|2|255) ;; *) eval ""exec $fd>&-"" 2>/dev/null ;; esac; done", -
    "cd" q, -
    command "> unit.log 2>&1", -
    "echo $? > exit.part && mv -f exit.part exit"))
  /* not through EstateCommand~run: a captured command is waited for until
     every copy of its output pipe is closed, and the unit would hold one */
  address system "setsid bash" .EstateCommand~quote(dir || "/run.sh") "</dev/null >/dev/null 2>&1 & echo $! >" .EstateCommand~quote(dir || "/pid")
  lines = .EstateFiles~readLines(dir || "/pid")
  if lines~items = 0 then raise syntax 88.900 array("cannot start the unit process in" dir)
  pid = lines[1]~strip
  return pid

/* a zombie is not alive: where no init reaps orphans (some containers),
   a finished wrapper stays in /proc until the machine restarts */
::method alive
  expose pid
  if pid == "" then return .false
  path = "/proc/" || pid || "/stat"
  if \SysFileExists(path) then return .false
  line = linein(path)
  call stream path, "c", "close"
  /* the command name is in brackets and may itself hold ") " */
  st = word(line~substr(line~lastPos(")") + 1), 1)
  return st \== "Z" & st \== "X" & st \== ""

::method kill
  expose pid killedFor
  use strict arg why
  if killedFor == "" then killedFor = why
  /* the whole group: the shell wrapper, the interpreter, anything it ran */
  if pid \== "" then ignore = .EstateCommand~run("kill -9 --" "-" || pid "2>/dev/null; kill -9" pid "2>/dev/null; true")

/* the decider withdrew the lease: ask first (the cancel file is seen at
   the unit's next read or write window), then kill after ten seconds */
::method cancel
  expose dir cancelling cancelAt
  numeric digits 20
  if cancelling then return
  .EstateFiles~writeLines(dir || "/cancel", .array~of(date("S") time("L")))
  cancelling = .true
  cancelAt = time("T")

/* the unit's own heartbeat: the first word of the file is its time */
::method beatAge
  expose dir lastBeat beatText
  numeric digits 20
  path = dir || "/heartbeat"
  if SysFileExists(path) then do
    lines = .EstateFiles~readLines(path)
    if lines~items > 0 then if lines[1] \== beatText then do
      beatText = lines[1]
      lastBeat = time("T")
    end
  end
  return time("T") - lastBeat

::method phase
  expose beatText
  return subword(beatText, 3)

/* "" while running; otherwise a table: disposition, exitCode, result
   (the unit's result.json as a table, or .nil), detail */
::method poll
  expose dir cancelling cancelAt killedFor oomBefore
  use strict arg stallSeconds
  numeric digits 20
  if cancelling then if time("T") - cancelAt >= 10 then if self~alive then self~kill("CANCELLED")
  exitFile = dir || "/exit"
  if \SysFileExists(exitFile) then do
    if self~alive then do
      if stallSeconds > 0 then if self~beatAge > stallSeconds then do
        self~kill("STALLED")
        return ""
      end
      return ""
    end
    /* gone without a status: the wrapper itself was killed (by us, or by
       the kernel), or the folder was tampered with */
    if \SysFileExists(exitFile) then do
      d = "VANISHED"
      if killedFor \== "" then d = killedFor
      return self~outcome(d, "", "no exit status")
    end
  end
  lines = .EstateFiles~readLines(exitFile)
  code = ""
  if lines~items > 0 then code = lines[1]~strip
  resultFile = dir || "/result.json"
  if SysFileExists(resultFile) & code == "0" & killedFor == "" then do
    t = .EstateFiles~plain(.EstateFiles~readJson(resultFile))
    return self~outcome("COMPLETED", code, "", t)
  end
  select
    when killedFor \== "" then d = killedFor
    when code >= 128 & .EstateUnitProcess~oomKills > oomBefore then d = "KILLED_MEMORY"
    when code >= 128 then d = "KILLED"
    otherwise d = "CRASHED"
  end
  return self~outcome(d, code, "exit status" code || ";" self~logTail)

::method outcome private
  use strict arg disposition, code, detail, verdict = .nil
  /* never a variable called "result": ooRexx keeps a special variable of
     that name, set by every CALL */
  t = .table~new
  t["disposition"] = disposition
  t["exitCode"] = code
  t["detail"] = detail
  if verdict \== .nil then t["result"] = verdict
  return t

/* the last lines of the unit's log, for the decider's record */
::method logTail
  expose dir
  r = .EstateCommand~run("tail -n 3" .EstateCommand~quote(dir || "/unit.log") "2>/dev/null")
  return r["out"]~makeString("L", " | ")~left(400)

/* the resident memory of the unit's whole process group, in kB */
::method residentKB
  expose pid
  if pid == "" then return 0
  r = .EstateCommand~run("ps -o rss= --sid" pid "2>/dev/null")
  kb = 0
  do line over r["out"]
    if datatype(line~strip, "W") then kb += line~strip
  end
  return kb

::method remove
  expose dir
  ignore = .EstateCommand~run("rm -rf" .EstateCommand~quote(dir))

::requires "EstateKit.cls"
