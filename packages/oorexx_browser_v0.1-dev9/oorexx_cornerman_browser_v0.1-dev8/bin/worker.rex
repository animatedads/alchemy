/* worker.rex - one browser, for one account of one tenant.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026.
   rexx worker.rex SPOOLDIR RULESFILE USER     started by host.rex, not by hand.
   It takes one order at a time. If a page hangs it, the host kills it.    */
parse arg spool rulesFile user .
why = .WorkerSide~becomeUser(user)       /* before anything of the web is touched */
if why \== "" then do
  say "the worker does not start:" why
  exit 3
end
call directory spool
parent = SysGetppid()
log = .BrowserLog~new(spool || "/browser.log")
rules = .SessionRules~fromFile(rulesFile)
if rules~problem \== "" then log~logLine("RULES REFUSED" rules~problem)
session = .BrowserSession~new(rules, log)
dummy = .JSForeign~accelerationInfo
warm = .Rexxmas~new                      /* the engine's slow first start, before an order waits */
.BrowserFiles~write(spool || "/ready", "yes")
idle = 0
do while idle < 9000                      /* 15 minutes with nothing to do */
  if .File~new(spool || "/stop")~exists then leave
  if SysGetppid() \== parent then leave      /* the host is gone */
  names = .BrowserFiles~list(spool || "/in", ".json")
  decided = .BrowserFiles~list(spool || "/decided", "")
  if names~items = 0 & decided~items = 0 then do
    call SysSleep 0.1
    idle = idle + 1
    iterate
  end
  idle = 0
  do id over decided
    if id~right(4) == ".tmp" then iterate
    word = .BrowserFiles~read(spool || "/decided/" || id)
    if word~identityHash == .nil~identityHash then iterate
    word = word~strip
    .BrowserFiles~remove(spool || "/decided/" || id)
    .BrowserFiles~write(spool || "/busy", "approval-" || id)
    if word == "yes" then answer = session~approve(id)
    else dummy = session~refuse(id)
    call showPending session, spool
    .BrowserFiles~remove(spool || "/busy")
  end
  do name over names
    file = spool || "/in/" || name
    text = .BrowserFiles~read(file)
    .BrowserFiles~write(spool || "/busy", name)
    .BrowserFiles~remove(file)            /* taken: an order runs at most once */
    answer = run(session, text)
    call showPending session, spool
    .BrowserFiles~write(spool || "/out/" || name, .JsonText~write(answer))
    .BrowserFiles~remove(spool || "/busy")
  end
end
log~logLine("worker ends")
.BrowserFiles~remove(spool || "/ready")
exit 0

::routine showPending
  use strict arg session, spool
  waiting = .set~new
  do p over session~pending
    waiting~put(p["id"])
    .BrowserFiles~write(spool || "/pending/" || p["id"] || ".json", .JsonText~write(p))
  end
  do old over .BrowserFiles~list(spool || "/pending", ".json")
    if \waiting~hasIndex(old~left(old~length - 5)) then .BrowserFiles~remove(spool || "/pending/" || old)
  end

::routine run
  use strict arg session, text
  signal on syntax name bad
  order = .JsonText~read(text)
  return session~perform(order["verb"], order["args"])
  bad:
  d = .directory~new
  d["ok"] = .JsonFlag~false
  d["code"] = "INVALID_ARGUMENT"
  d["detail"] = "the order cannot be read"
  return d

::requires "WorkerSide.cls"
::requires "BrowserSession.cls"
::requires "BrowserFiles.cls"
::requires "BrowserLog.cls"
