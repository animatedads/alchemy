/* BrowserHost.cls - takes browsing orders from Cornerman's plugin store and
   gives each account its own worker process.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser.

   One process for one account, because the JavaScript engine keeps its state
   for the whole process: two customers in one process would share it. A
   worker has a memory limit and an address on nothing. An order that takes
   too long costs the worker its life, not the host's.                    */
::class BrowserHost public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"
::attribute maxWorkers
::attribute orderSeconds
::attribute maxWaiting
::attribute memoryKb

::method init
  expose data spool rules here log pids busySince
  use strict arg data, spool, rules, here, log
  pids = .directory~new
  busySince = .directory~new
  self~maxWorkers = 8
  self~orderSeconds = 90
  self~maxWaiting = 5
  self~memoryKb = 4000000
  dummy = .BrowserFiles~makeDir(spool)

::method turn
  /* one look at everything; answers how much there was to do */
  n = self~takeOrders
  n = n + self~giveAnswers
  self~watch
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
  expose spool log
  use strict arg tenant, key, text
  signal on syntax name unreadable
  o = .JsonText~read(text)
  id = o["id"]
  account = o["account"]
  if key \== "o:" || id | \.BrowserFiles~safeName(id) | \.BrowserFiles~safeName(account) then do
    log~logLine("order dropped: its name is not right" tenant)
    return
  end
  if .BrowserSession~VERBS~wordPos(o["verb"]) = 0 | \o["args"]~isA(.Directory) then do
    self~answer(tenant, account, id, self~failure("INVALID_ARGUMENT", "unknown verb"))
    return
  end
  w = tenant || "." || account
  dir = spool || "/" || w
  if \self~worker(w) then do
    self~answer(tenant, account, id, self~failure("RATE_LIMITED", "every browser is in use; try again"))
    return
  end
  if .BrowserFiles~list(dir || "/in", ".json")~items >= self~maxWaiting then do
    self~answer(tenant, account, id, self~failure("RATE_LIMITED", "orders are waiting already"))
    return
  end
  .BrowserFiles~write(dir || "/in/" || id || ".json", text)
  log~logLine("order" o["verb"] w)
  return
  unreadable:
  log~logLine("order dropped: it cannot be read" tenant)
  return

::method worker private
  /* the worker w, started if need be; 0 when there are too many */
  expose spool pids rules here log
  use strict arg w
  if pids~hasIndex(w) then if self~alive(pids[w]) then return 1
  if pids~hasIndex(w) then pids~remove(w)
  if pids~items >= self~maxWorkers then return 0
  dir = spool || "/" || w
  do part over .array~of("in", "out", "pending", "decided")
    if \.BrowserFiles~makeDir(dir || "/" || part) then return 0
  end
  do f over .array~of("busy", "ready", "stop", "pid")
    dummy = .BrowserFiles~remove(dir || "/" || f)
  end
  /* names are letters, digits, _ and - only (safeName), with one full stop */
  address system "sh '" || here || "/worker.sh' '" || dir || "' '" || rules || "' " || self~memoryKb || " > /dev/null 2>&1 &"
  do 50
    pid = .BrowserFiles~read(dir || "/pid")
    if pid~identityHash \== .nil~identityHash then if pid~strip~datatype("W") then leave
    call SysSleep 0.1
    pid = ""
  end
  if pid~identityHash == .nil~identityHash | pid == "" then return 0
  pids[w] = pid~strip
  log~logLine("worker starts" w)
  return 1

::method alive private
  use strict arg pid
  return SysIsFileDirectory("/proc/" || pid)

::method watch private
  /* a worker that is too long on one order is ended */
  expose spool pids busySince log
  do w over pids~allIndexes
    dir = spool || "/" || w
    busy = .BrowserFiles~read(dir || "/busy")
    if busy~identityHash == .nil~identityHash then busy = ""
    gone = \self~alive(pids[w])
    if busy == "" & \gone then do
      busySince~remove(w)
      iterate
    end
    if busy \== "" & \gone then do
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
      address system "kill -9" pids[w]
      log~logLine("worker ended after" self~orderSeconds "seconds on one order" w)
      why = "the page took over" self~orderSeconds "seconds; the browser was ended and its session is lost"
    end
    else why = "the browser stopped; its session is lost"
    pids~remove(w)
    busySince~remove(w)
    self~giveAnswers
    parse var w tenant "." account
    lost = .BrowserFiles~list(dir || "/in", ".json")
    if busy~right(5) == ".json" then lost~append(busy)
    do name over lost
      .BrowserFiles~remove(dir || "/in/" || name)
      self~answer(tenant, account, name~left(name~length - 5), self~failure("INTERRUPTED", why))
    end
    .BrowserFiles~remove(dir || "/busy")
    do name over .BrowserFiles~list(dir || "/pending", ".json")
      .BrowserFiles~remove(dir || "/pending/" || name)
    end
  end

::method giveAnswers private
  expose spool
  n = 0
  do w over .BrowserFiles~folders(spool)
    parse var w tenant "." account
    if \.BrowserFiles~safeName(tenant) | \.BrowserFiles~safeName(account) then iterate
    dir = spool || "/" || w || "/out"
    do name over .BrowserFiles~list(dir, ".json")
      n = n + 1
      answer = self~readAnswer(dir || "/" || name)
      .BrowserFiles~remove(dir || "/" || name)
      self~answer(tenant, account, name~left(name~length - 5), answer)
    end
  end
  return n
::method readAnswer private
  /* the worker has met hostile pages: what it says is checked again */
  expose log
  use strict arg file
  signal on syntax name damaged
  return .JsonText~read(.BrowserFiles~read(file))
  damaged:
  log~logLine("a worker's answer cannot be read:" condition("O")["ADDITIONAL"][1]~string)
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
  expose spool pids
  do w over pids~allIndexes
    .BrowserFiles~write(spool || "/" || w || "/stop", "stop")
  end

::requires "BrowserFiles.cls"
::requires "BrowserSession.cls"
::requires "JsonText.cls"
