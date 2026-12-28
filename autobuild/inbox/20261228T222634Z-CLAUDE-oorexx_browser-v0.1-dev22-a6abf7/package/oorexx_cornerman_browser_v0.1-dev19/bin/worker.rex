/* worker.rex - one browser, for one account of one tenant.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026.
   rexx worker.rex SPOOLDIR RULESFILE USER PIDFILE   started by host.rex, not by hand.
   It takes one order at a time. If a page hangs it, the host kills it.    */
parse arg spool rulesFile user pidFile .
why = .WorkerSide~becomeUser(user, pidFile)       /* before anything of the web is touched */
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
.OrderLoop~new(spool, session)~run(.Parent~new(parent))
log~logLine("worker ends")
session~close
exit 0

/* the loop goes on while the host is there */
::class Parent
::method init
  expose parent
  use strict arg parent
::method goOn
  expose parent
  return SysGetppid() == parent

::requires "WorkerSide.cls"
::requires "OrderLoop.cls"
::requires "BrowserSession.cls"
::requires "BrowserFiles.cls"
::requires "BrowserLog.cls"
