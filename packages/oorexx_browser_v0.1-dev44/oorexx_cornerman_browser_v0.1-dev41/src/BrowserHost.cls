/* BrowserHost.cls - takes browsing orders from Cornerman's plugin store and
   gives each account its own worker process.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser.

   One process for one account, because the JavaScript engine keeps its state
   for the whole process: two customers in one process would share it. A
   worker has a memory limit, a user of its own (WorkerSide.cls) and an address
   on nothing. An order that takes too long, or too much memory, costs the
   worker its life, not the host's.                                       */
::class BrowserHost public
::method module_version class
  return "0.1-dev11"
::method module_lastChanged class
  return "2027-01-01"
::attribute maxWorkers
::attribute orderSeconds
::attribute maxWaiting
::attribute memoryKb
::attribute umiSource                /* .nil, or what makes a µMI's parent object: make(name, folder) */

::method init
  expose data spool rules here log pids busySince side running
  use strict arg data, spool, rules, here, log, firstUser = ""
  side = .WorkerSide~new(spool, firstUser)
  running = .directory~new

  pids = .directory~new
  busySince = .directory~new
  self~umiSource = .nil
  self~maxWorkers = 8
  self~orderSeconds = 90
  self~maxWaiting = 5
  self~memoryKb = 1500000                /* in use, for one worker */
  dummy = .BrowserFiles~makeDir(spool)
  /* the workers pass through the spool to their own folders and cannot list it */
  if side~separate then x = SysChmod(spool, "rwx--x--x")

::method turn
  /* one look at everything; answers how much there was to do */
  n = self~takeOrders
  n = n + self~giveAnswers
  self~watch
  self~shareWaiting
  return n

::method takeOrders private
  expose data log
  n = 0
  do tenant over .BrowserFiles~folders(data)
    if \.BrowserFiles~safeName(tenant) then iterate
    dir = data || "/" || tenant || "/browser/orders"
    do name over .BrowserFiles~list(dir, ".e")
      n = n + 1
      entry = .BrowserFiles~readEntry(dir || "/" || name)
      .BrowserFiles~remove(dir || "/" || name)
      if entry~identityHash == .nil~identityHash then iterate
      self~order(tenant, entry[1], entry[2])
    end
  end
  return n

::method order private
  expose spool log side
  use strict arg tenant, key, text
  signal on syntax name unreadable
  o = .JsonText~read(text)
  id = o["id"]
  account = o["account"]
  if key \== "o:" || id | \.BrowserFiles~safeName(id) | \.BrowserFiles~safeName(account) then do
    log~logLine("order dropped: its name is not right" tenant)
    return
  end
  if o["verb"] == "answer" & o["args"]~isA(.Directory) then do
    self~decision(tenant, account, id, o["args"])
    return
  end
  if .OrderLoop~VERBS~wordPos(o["verb"]) = 0 | \o["args"]~isA(.Directory) then do
    self~answer(tenant, account, id, self~failure("INVALID_ARGUMENT", "unknown verb"))
    return
  end
  w = tenant || "." || account
  dir = spool || "/" || w
  if \self~worker(w) then do
    self~answer(tenant, account, id, self~failure("RATE_LIMITED", "every browser is in use; try again"))
    return
  end
  side~enter(side~numberOf(w))
  waiting = .BrowserFiles~list(dir || "/in", ".json")~items
  side~leave
  if waiting >= self~maxWaiting then do
    self~answer(tenant, account, id, self~failure("RATE_LIMITED", "orders are waiting already"))
    return
  end
  side~enter(side~numberOf(w))
  .BrowserFiles~write(dir || "/in/" || id || ".json", text)
  side~leave
  log~logLine("order" o["verb"] w)
  return
  unreadable:
  log~logLine("order dropped: it cannot be read" tenant)
  return

/* A person's yes or no, from the plugin's own page method. No tool makes this
   order, and it starts no browser: what waits, waits in one that runs. */
::method decision private
  expose pids spool log side
  use strict arg tenant, account, id, args
  w = tenant || "." || account
  dir = spool || "/" || w
  known = 0
  if args~hasIndex("id") & args~hasIndex("answer") then if .BrowserFiles~safeName(args["id"]) & wordpos(args["answer"], "yes no") > 0 then if pids~hasIndex(w) then do
    side~enter(side~numberOf(w))
    known = .File~new(dir || "/pending/" || args["id"] || ".json")~exists
    if known then .BrowserFiles~write(dir || "/decided/" || args["id"], args["answer"] id)
    side~leave
  end
  log~logLine("a person's answer" w known)
  if known then return
  d = .directory~new
  d["ok"] = .JsonFlag~false
  d["state"] = "GONE"
  d["detail"] = "It does not wait any more. Nothing was sent."
  self~answer(tenant, account, id, d)
/* What waits for a person's yes, where the plugin can read it beside a tool
   call. Written before the answer that speaks of it. Only a µMI's gate says it
   whole; of a browser in a process of its own nothing is put here. */
::method shareWaiting private
  expose data spool pids side shared
  if \var("shared") then shared = .directory~new
  do w over pids~allIndexes~union(shared~allIndexes)
    dir = spool || "/" || w || "/pending"
    names = .array~new
    if pids~hasIndex(w) then do
      side~enter(side~numberOf(w))
      names = .BrowserFiles~list(dir, ".json")
      side~leave
    end
    now = names~makeString("L", " ")
    before = ""
    if shared~hasIndex(w) then before = shared[w]
    if now == before then iterate
    out = .array~new
    side~enter(side~numberOf(w))
    texts = .array~new
    do name over names
      t = .BrowserFiles~read(dir || "/" || name)
      if t~identityHash \== .nil~identityHash then texts~append(t)
    end
    side~leave
    do t over texts
      p = self~readAnswer(t)
      if p~hasIndex("whole") then out~append(p["whole"])
    end
    parse var w tenant "." account
    folder = data || "/" || tenant || "/browser/answers"
    if out~items = 0 then .BrowserFiles~removeEntry(folder, "w:" || account)
    else do
      d = .directory~new
      d["account"] = account
      d["waiting"] = out
      .BrowserFiles~writeEntry(folder, "w:" || account, .JsonText~write(d))
    end
    if now == "" then shared~remove(w)
    else shared[w] = now
  end
/* at the start: what an earlier host had waiting is gone with it */
::method forgetWaiting
  expose data
  do tenant over .BrowserFiles~folders(data)
    dir = data || "/" || tenant || "/browser/answers"
    do name over .BrowserFiles~list(dir, ".e")
      e = .BrowserFiles~readEntry(dir || "/" || name)
      if e~identityHash \== .nil~identityHash then if e[1]~left(2) == "w:" then .BrowserFiles~remove(dir || "/" || name)
    end
  end
::method worker private
  /* the worker w, started if need be; 0 when there are too many */
  expose spool pids rules here log side running
  use strict arg w
  if pids~hasIndex(w) then if self~alive(w) then return 1
  if pids~hasIndex(w) then pids~remove(w)
  if pids~items >= self~maxWorkers then return 0
  /* names of folders go to the worker as words */
  if (spool || rules || here)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-./") > 0 then do
    log~logLine("no worker: the paths of the spool, the rules and the program may hold letters, digits, _ - . and / only")
    return 0
  end
  if running~hasIndex(w) then if \running[w]~ended then return 0
  dir = spool || "/" || w
  n = side~numberOf(w)
  if \.BrowserFiles~makeDir(dir) then return 0
  if n \== "" then if SysChown(dir, n, n) \== 0 then return 0
  ok = 1
  side~enter(n)
  do part over .array~of("in", "out", "pending", "decided")
    if \.BrowserFiles~makeDir(dir || "/" || part) then ok = 0
  end
  do f over .array~of("busy", "ready", "stop")
    dummy = .BrowserFiles~remove(dir || "/" || f)
  end
  side~leave
  if \ok then return 0
  if self~umiSource~identityHash \== .nil~identityHash then return self~startInUmi(w, dir)
  program = value("REXX", , "ENVIRONMENT")
  if program == "" then program = "rexx"
  if n == "" then n = "-"
  dummy = .BrowserFiles~remove(spool || "/" || w || ".pid")
  running[w] = .WorkerProcess~new(program here || "/worker.rex" dir rules n spool || "/" || w || ".pid", spool || "/" || w || ".out")
  running[w]~start("go")
  if n == "-" then n = ""
  /* The worker says its number while it is still root and has met nothing of
     the web, in the spool itself, where a worker cannot write later. An MI has
     no /proc to look in. Until then this process must stay root: a program that
     is started while it acts as another user would begin as neither. */
  pid = ""
  do 100
    if running[w]~ended then leave
    pid = .BrowserFiles~read(spool || "/" || w || ".pid")
    if pid~identityHash == .nil~identityHash then pid = ""
    pid = pid~strip
    if pid~datatype("W") then leave
    call SysSleep 0.1
  end
  if \pid~datatype("W") | running[w]~ended then do
    log~logLine("the worker did not start, see" w || ".out in the spool:" w)
    return 0
  end
  pids[w] = pid
  log~logLine("worker starts" w || self~proxyWords(w))
  return 1

/* who wants to search what an account has read signs in to the proxy under this name */
::method proxyWords private
  expose rules
  use strict arg w
  settings = .ProxySettings~forRules(.SessionRules~fromFile(rules))
  if settings~identityHash == .nil~identityHash then return ""
  if settings~problem \== "" then return "; NO WAY OUT:" settings~problem
  return "," settings~describe(w)
::method startInUmi private
  /* page and JavaScript in a µMI, the network here */
  expose pids running rules log bundle here
  use strict arg w, dir
  signal on syntax name failed
  if \var("bundle") then bundle = .UmiBundle~make(here~left(here~lastPos("/", here~lastPos("/") - 1) - 1))
  ruleSet = .SessionRules~fromFile(rules)
  if ruleSet~problem \== "" then log~logLine("RULES REFUSED" ruleSet~problem)
  account = .UmiAccount~new(self~umiSource~make(w, dir || "/umi"), bundle, ruleSet, log, w)
  account~seconds = max(5, self~orderSeconds - 5)       /* it says so itself before the host's patience ends */
  running[w] = .UmiWorker~new(account, dir, log)
  running[w]~start("go")
  pids[w] = "umi"
  log~logLine("worker starts, its browser in a µMI" w || self~proxyWords(w))
  return 1
  failed:
  log~logLine("no µMI for" w || ":" condition("O")["MESSAGE"])
  return 0

::method alive private
  /* a worker is this process's child, and running waits for it */
  expose running
  use strict arg w
  if \running~hasIndex(w) then return 0
  return \running[w]~ended
::method watch private
  /* a worker that is too long on one order is ended */
  expose data spool pids busySince log side
  do w over pids~allIndexes
    dir = spool || "/" || w
    side~enter(side~numberOf(w))
    busy = .BrowserFiles~read(dir || "/busy")
    side~leave
    if busy~identityHash == .nil~identityHash then busy = ""
    gone = \self~alive(w)
    size = ""
    if \gone & pids[w] \== "umi" then size = .WorkerSide~look(pids[w])[2]
    big = 0
    if size~datatype("W") then big = size > self~memoryKb
    if busy == "" & \gone & \big then do
      busySince~remove(w)
      iterate
    end
    if \gone & big then do
      self~finish(w)
      log~logLine("worker ended: it used" size "kilobytes" w)
      why = "the page used too much memory; the browser was ended and its session is lost"
    end
    else if busy \== "" & \gone then do
      if busySince~hasIndex(w) then do
        if busySince[w][1] == busy then do
          if .DateTime~new~ticks - busySince[w][2] <= self~orderSeconds then iterate
        end
        else do
          busySince[w] = .array~of(busy, .DateTime~new~ticks)
          iterate
        end
      end
      else do
        busySince[w] = .array~of(busy, .DateTime~new~ticks)
        iterate
      end
      self~finish(w)
      log~logLine("worker ended after" self~orderSeconds "seconds on one order" w)
      why = "the page took over" self~orderSeconds "seconds; the browser was ended and its session is lost"
    end
    else why = "the browser stopped; its session is lost"
    pids~remove(w)
    busySince~remove(w)
    self~giveAnswers
    parse var w tenant "." account
    side~enter(side~numberOf(w))
    lost = .BrowserFiles~list(dir || "/in", ".json")
    /* it may have taken an order, or finished one, since the look above: now that it
       has ended, what it says is final */
    busy = .BrowserFiles~read(dir || "/busy")
    if busy~identityHash == .nil~identityHash then busy = ""
    if busy~right(5) == ".json" then lost~append(busy)
    do name over lost
      .BrowserFiles~remove(dir || "/in/" || name)
    end
    .BrowserFiles~remove(dir || "/busy")
    do name over .BrowserFiles~list(dir || "/pending", ".json")
      .BrowserFiles~remove(dir || "/pending/" || name)
    end
    side~leave
    do name over lost
      id = name~left(max(0, name~length - 5))
      if \.BrowserFiles~safeName(id) then iterate
      if .BrowserFiles~readEntry(data || "/" || tenant || "/browser/answers/" || .BrowserFiles~digest("a:" || id) || ".e")~identityHash \== .nil~identityHash then iterate   /* its own answer was in time */
      d = self~failure("INTERRUPTED", why)
      d["state"] = "FAILED"                  /* if it was a person's yes */
      self~answer(tenant, account, id, d)
    end
  end

::method processOf
  expose pids
  use strict arg w
  return pids[w]
::method isUmi
  expose pids
  use strict arg w
  return pids[w] == "umi"
::method workersAlive
  expose pids
  n = 0
  do w over pids~allIndexes
    n = n + self~alive(w)
  end
  return n

::method finish private
  expose pids side
  use strict arg w
  if \self~alive(w) then return
  if pids[w] == "umi" then running[w]~end
  else x = SysKill(pids[w], 9)
  do 50 while self~alive(w)
    call SysSleep 0.1
  end

::method giveAnswers private
  expose spool side
  n = 0
  do w over .BrowserFiles~folders(spool)
    parse var w tenant "." account
    if \.BrowserFiles~safeName(tenant) | \.BrowserFiles~safeName(account) then iterate
    dir = spool || "/" || w || "/out"
    side~enter(side~numberOf(w))
    texts = .directory~new
    do name over .BrowserFiles~list(dir, ".json")
      n = n + 1
      if .File~new(dir || "/" || name)~length <= 20000000 then texts[name] = .BrowserFiles~read(dir || "/" || name)
      else texts[name] = ""
      .BrowserFiles~remove(dir || "/" || name)
    end
    side~leave
    if texts~items > 0 then self~shareWaiting
    do name over texts~allIndexes~sort
      if \.BrowserFiles~safeName(name~left(name~length - 5)) then iterate
      answer = self~readAnswer(texts[name])
      self~answer(tenant, account, name~left(name~length - 5), answer)
    end
  end
  return n
::method readAnswer private
  /* the worker has met hostile pages: what it says is checked again */
  expose log
  use strict arg text
  signal on syntax name damaged
  return .JsonText~read(text)
  damaged:
  log~logLine("a worker's answer cannot be read")
  return self~failure("INTERNAL", "the browser's answer cannot be read")

::method failure private
  use strict arg code, detail
  d = .directory~new
  d["ok"] = .JsonFlag~false
  d["code"] = code
  d["detail"] = detail
  return d

::method answer private
  expose data
  use strict arg tenant, account, id, answer
  d = .directory~new
  d["id"] = id
  d["account"] = account
  d["answer"] = answer
  .BrowserFiles~writeEntry(data || "/" || tenant || "/browser/answers", "a:" || id, .JsonText~write(d))

::method tidy
  /* answers that nobody fetched within an hour */
  expose data
  limit = .DateTime~new~addHours(-1)~toTimeZone(0)~isoDate~left(19)
  do tenant over .BrowserFiles~folders(data)
    dir = data || "/" || tenant || "/browser/answers"
    do name over .BrowserFiles~list(dir, ".e")
      t = .BrowserFiles~read(dir || "/" || name)
      if t~identityHash == .nil~identityHash then iterate
      parse var t . . when "Z"
      if when~left(19) << limit then .BrowserFiles~remove(dir || "/" || name)
    end
  end

::method stopAll
  expose spool pids side
  do w over pids~allIndexes
    side~enter(side~numberOf(w))
    .BrowserFiles~write(spool || "/" || w || "/stop", "stop")
    side~leave
  end
  /* nothing is left behind: a worker that is busy is ended */
  do 100
    if pids~allIndexes~items = 0 then leave
    do w over pids~allIndexes
      if \self~alive(w) then pids~remove(w)
    end
    call SysSleep 0.1
  end
  do w over pids~allIndexes
    self~finish(w)
  end

::requires "TransportChoice.cls"
::requires "BrowserFiles.cls"
::requires "WorkerSide.cls"
::requires "UmiWorker.cls"
::requires "UmiBundle.cls"
::requires "OrderLoop.cls"
::requires "JsonText.cls"
