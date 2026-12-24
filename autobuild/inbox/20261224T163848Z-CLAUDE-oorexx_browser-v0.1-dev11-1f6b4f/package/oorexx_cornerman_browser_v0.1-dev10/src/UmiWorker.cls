/* UmiWorker.cls - an account's worker whose browser is in a µMI.
   Architecture: Tom Dyer (24 Dec 2026). Code: Claude (Opus 5.6), lane
   cornerman-browser. It runs beside the others in the host's process: what is
   here is the network's side and has met no page. A user and a process of its own
   (WorkerSide) are not needed, for the page's code is behind the µMI's wall. */
::class UmiWorker public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute ended get unguarded
::method init
  expose account spool log ended
  use strict arg account, spool, log
  ended = 0
::method go unguarded
  expose log
  why = self~work
  if why \== "" then log~logLine("a worker ended:" why)
  self~end
::method work private unguarded
  expose account spool
  signal on syntax name failed
  account~warm
  .OrderLoop~new(spool, account)~run(self)
  return ""
  failed:
  return condition("O")["MESSAGE"]
::method goOn unguarded
  expose ended
  return \ended
::method end unguarded
  expose account ended
  ended = 1
  signal on syntax name gone
  account~stop
  gone:
/* what makes the parent object of a µMI: the grid's UmiHost, or one like it */
::class UmiMaker public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method find class
  use strict arg log
  package = .context~package~loadPackage("UmiHost.cls")
  return self~new(package~findClass("UmiHost"), log)
::method init
  expose parent log
  use strict arg parent, log
::method make
  expose parent log
  use strict arg name, folder
  return parent~new(name, folder, 64, .UmiLines~new(log))
::class UmiLines                 /* the grid's class says log, ours logLine */
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method init
  expose log
  use strict arg log
::method log unguarded
  expose log
  use strict arg text
  log~logLine(text)
::requires "OrderLoop.cls"
::requires "UmiAccount.cls"
