/* JesOracle.cls -- a real JES2 judges JCL: MVS 3.8j (or its 3.7 starter)
 *  under the Hercules emulator.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *
 *  JesOracle~new(dir, log)   dir holds run.sh (starts Hercules with its
 *      console on the FIFO "cmd" and its log in herc.log), oracle.conf
 *      (the IPL device, the card reader, and the reply to $HASP426) and prt.txt, the
 *      printer. run.sh copies the disks afresh and writes the process id to pid.
 *  ~start        IPLs the system and answers its start-up questions.
 *  ~judge(jobs)  jobs: Array of Directory "name", "text". Each deck gets
 *      two steps put before its first EXEC, a program that does not exist: the
 *      job is converted and interpreted, the first abends (S806), and every
 *      later step is flushed. Nothing of a deck ever runs.
 *      Returns a Directory by job name: "verdict" ACCEPT, REJECT, NO_JOB
 *      (JES2 saw no JOB statement of that name) or JES_ABEND (the deck brings
 *      JES2 down) or LOST (read twice, no listing either time: no verdict), "messages" (Array of
 *      "stmt IEFnnnI text") and "listing" (Array: the JCL as JES listed it).
 *  ~stop
 */
::requires "SlamDecisionLog.cls"

::class JesOracle public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method init
  expose dir log ipl reader options logPos
  use strict arg dir, log
  s = .stream~new(dir || "/oracle.conf")
  if s~open("read") \= "READY:" then raise syntax 93.900 array("no oracle.conf in" dir)
  parse value s~linein with ipl reader options .
  s~close
  if options == "" then options = "noreq"
  logPos = 1

::method command
  expose dir
  use strict arg text
  address system "printf '%s\n' '" || text || "' > '" || dir || "/cmd'"

/* what Hercules logged since the last call */
::method news
  expose dir logPos
  f = dir || "/herc.log"
  if \SysFileExists(f) then return ""
  s = .stream~new(f); s~open("read")
  n = s~chars
  size = s~query("SIZE")
  if size < logPos then do; s~close; return ""; end
  t = s~charin(logPos, size - logPos + 1)
  s~close
  logPos = size + 1
  return t

::method start
  expose dir log ipl logPos
  logPos = 1
  address system "sh '" || dir || "/run.sh'"
  call SysSleep 4
  self~command("ipl" ipl)
  log~log(.Log~INFO, "IPL of" ipl)
  up = self~wait("$HASP099 ALL AVAILABLE FUNCTIONS COMPLETE", 300)
  if \up then raise syntax 93.900 array("MVS did not come up; see" dir || "/herc.log")
  /* one initiator: with several, JES2 4.1 on so fast a processor sometimes
     ends itself ($HASP095, $Q02 invalid job queue type) */
  self~command("/$pi2-3")
  call SysSleep 2
  log~log(.Log~INFO, "JES2 is up")

/* wait for a string on the console, answering start-up questions */
::method wait
  expose log options
  use strict arg goal, seconds
  asks = .array~of("IEA101A", "r 0,clpa", "SPECIFY OPTIONS - HASP-II", "r ##," || options, "IFB010D", "r ##,u", "$HASP479", "r ##,y", "$HASP436", "r ##,y", "$HASP441", "r ##,y", "IEF238D", "r ##,cancel")
  t0 = time("F")
  do while time("F") - t0 < seconds * 1000000
    do line over self~news~makeArray("0a"x)
      if line~pos("$HASP098") > 0 then return .false
      if line~pos(goal) > 0 then return .true
      do k = 1 to asks~items by 2
        if line~pos(asks[k]) = 0 then iterate
        parse var line "/*" nn " "
        answer = asks[k + 1]~changeStr("##", nn~left(2))
        call SysSleep 1
        self~command("/" || answer)
        log~log(.Log~INFO, "answered" asks[k] "with" answer)
      end
    end
    call SysSleep 0.3
  end
  return .false

/* end the emulator, and do not return while it lives: two on one set of
   disks would ruin them */
::method stop
  expose dir log
  s = .stream~new(dir || "/pid"); s~open("read"); pid = s~linein~strip; s~close
  self~command("quit")
  do k = 1 to 60
    call SysSleep 0.5
    if k = 20 & pid~dataType("W") then address system "kill" pid "2>/dev/null"
    if k = 40 & pid~dataType("W") then address system "kill -9" pid "2>/dev/null"
    address system "kill -0" pid "2>/dev/null"
    if rc \= 0 then do; log~log(.Log~INFO, "the emulator has ended"); return; end
  end
  raise syntax 93.900 array("the emulator, process" pid || ", did not end")

/* the deck with the abending step before its first EXEC */
::method armed class
  use strict arg text
  L = text~makeArray("0a"x)
  at = 0; inProc = .false
  do k = 1 to L~items
    u = L[k]~upper~strip
    if u~left(3) == "//*" | u~left(2) \== "//" then iterate
    w = u~substr(3)~translate(" ", "09"x)
    if w~wordPos("PROC") > 0 & w~wordPos("PROC") <= 2 then inProc = .true
    if w~word(1) == "PEND" | w~word(2) == "PEND" then inProc = .false
    e = w~wordPos("EXEC")
    if e > 0 & e <= 2 & \inProc then do; at = k; leave; end
  end
  if at = 0 then return text
  /* the second takes the DDs of a step whose own EXEC card is not read */
  put = .array~new
  do k = 1 to L~items
    if k = at then do
      put~append("//ORA0     EXEC PGM=NOSUCHPG")
      put~append("//ORA1     EXEC PGM=NOSUCHPG")
    end
    put~append(L[k])
  end
  L = put
  return L~makeString("L", "0a"x) || "0a"x

::method judge
  expose dir log reader seen
  use strict arg jobs
  out = .directory~new
  todo = .array~new
  do j over jobs
    todo~append(j)
  end
  size = 40; b = 0; again = .set~new
  do while todo~items > 0
    b = b + 1
    now = .array~new; rest = .array~new
    do j over todo
      if now~items < size then now~append(j); else rest~append(j)
    end
    from = self~printed
    f = dir || "/deck.jcl"
    call SysFileDelete f
    s = .stream~new(f); s~open("write replace")
    do j over now
      s~charout(.JesOracle~armed(j["text"]) || "//" || "0a"x)
    end
    end_ = "ZEND" || right(b, 4, "0")
    s~charout("//" || end_ "JOB (A),'END',CLASS=A,MSGLEVEL=(1,1)" || "0a"x || "//Z EXEC PGM=IEFBR14" || "0a"x || "//" || "0a"x)
    s~close
    self~command("devinit" reader "deck.jcl eof trunc ascii")
    good = self~finished(end_, 90)
    call SysSleep 1
    self~collect(from, out)
    if good then do
      do j over now
        if out~hasIndex(j["name"]) then iterate
        if \seen~hasIndex(j["name"]) then out[j["name"]] = self~none("NO_JOB")
        else do
          /* read, and its listing lost: once more, and then say so */
          if again~hasIndex(j["name"]) then out[j["name"]] = self~none("LOST")
          else do; again~put(j["name"]); rest~append(j); end
        end
      end
      todo = rest
      size = min(40, size * 2)
    end
    else do
      /* some deck stopped JES2 itself: start again and close in on it */
      left = .array~new
      do j over now
        if \out~hasIndex(j["name"]) then left~append(j)
      end
      if now~items = 1 then do
        out[now[1]["name"]] = self~none("JES_ABEND")
        log~log(.Log~WARN, "JES2 itself fails on" now[1]["name"])
        left = .array~new
      end
      size = max(1, left~items % 4)
      do j over rest
        left~append(j)
      end
      todo = left
      log~log(.Log~WARN, "JES2 stopped; restarting," todo~items "jobs left, batches of" size)
      self~stop
      self~start
    end
    log~log(.Log~INFO, jobs~items - todo~items "of" jobs~items "judged")
  end
  return out

/* wait until JES2 has read the last job and purged every job it read:
   several initiators run at once, so the last job need not end last */
::method finished
  expose seen
  use strict arg lastJob, seconds
  read = .set~new; seen = read; gone = .set~new
  t0 = time("F")
  do while time("F") - t0 < seconds * 1000000
    do line over self~news~makeArray("0a"x)
      if line~pos("$HASP098") > 0 then return .false
      if line~pos("IEF238D") > 0 then do
        parse var line "/*" nn " "
        self~command("/r" nn~left(2) || ",cancel")
      end
      if line~pos("$HASP100") > 0 & line~pos("READER") > 0 then do; parse var line "$HASP100" jn .; read~put(jn); end
      if line~pos("$HASP250") > 0 then do; parse var line "$HASP250" jn .; gone~put(jn); end
    end
    if read~hasIndex(lastJob) then if read~difference(gone)~items = 0 then return .true
    call SysSleep 0.3
  end
  return .false

::method none
  use strict arg verdict
  d = .directory~new
  d["verdict"] = verdict; d["messages"] = .array~new; d["listing"] = .array~new
  return d

::method printed
  expose dir
  s = .stream~new(dir || "/prt.txt")
  if s~open("read") \= "READY:" then return 0
  n = s~query("SIZE"); s~close
  return n

/* read the listings printed since offset "from" */
::method collect
  expose dir
  use strict arg from, out
  s = .stream~new(dir || "/prt.txt"); s~open("read")
  t = s~charin(from + 1, s~query("SIZE") - from); s~close
  cur = .nil; inMsg = .false
  do line over t~changeStr("0d"x, "")~translate("0a"x, "0c"x)~makeArray("0a"x)
    if line~pos("J E S 2   J O B   L O G") > 0 then do
      cur = .directory~new
      cur["verdict"] = "REJECT"; cur["messages"] = .array~new; cur["listing"] = .array~new
      inMsg = .false
      iterate
    end
    if cur == .nil then iterate
    /* accepted means it ran: the guard step has abended */
    if line~pos("ORA0") > 0 & line~pos("806") > 0 then cur["verdict"] = "ACCEPT"
    if line~pos("STMT NO. MESSAGE") > 0 then do; inMsg = .true; iterate; end
    if line~left(4) == "****" then do; cur = .nil; inMsg = .false; iterate; end
    if line~pos("JOB NOT RUN - JCL ERROR") > 0 | line~pos("JOB FAILED - JCL ERROR") > 0 then do
      cur["verdict"] = "REJECT"
    end
    card = line~substr(11)
    if \inMsg & (card~left(2) == "//" | card~left(2) == "/*" | card~left(2) == "XX") & (line~left(10)~strip == "" | line~left(10)~strip~dataType("W")) then do
      if cur["listing"]~items = 0 then do
        jn = card~substr(3)~word(1)
        cur["name"] = jn; out[jn] = cur
      end
      cur["listing"]~append(line~left(10)~strip~left(4) || card~left(72)~strip("T"))
    end
    w = line~space
    if inMsg & w~word(1)~dataType("W") & w~word(2)~left(3) == "IEF" then cur["messages"]~append(w)
  end

/* an accepted deck JES did not read as written: it generated a //SYSIN DD *
   for a stray card, or turned a card into a comment */
::method misread class
  use strict arg text, listing
  was = 0; is = 0
  do line over text~makeArray("0a"x)
    if line~left(3) == "//*" then was = was + 1
  end
  do line over listing
    card = line~substr(5)
    if card~left(3) == "//*" then is = is + 1
    if card~pos("GENERATED STATEMENT") > 0 then return .true
  end
  return is > was
