/* CageLog.cls - the progress log, through the estate's own logging (oorexx_logging).  It is BenchLog.cls of Cornerman Bench (Claude (Opus 5.6)) under another name.
 * Architecture: Tom Dyer.  One line for each call: the tool, how it ended, the request.  Never what somebody typed, and no name. */
::requires "LoggingCore.cls"

::class CageLogFile public                /* a LogService target that writes lines to a file */
::constant module_version "0.1-dev15"
::constant module_lastChanged "2026-12-29"
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled path
  use strict arg name,path,scopeValue="INTERNAL"
  scopeObject=.Log~normalizeScope(scopeValue); scope=scopeObject~disclosure; enabled=.true
::method accept guarded
  expose enabled path scopeObject
  use strict arg event
  if \enabled then return .false
  if \scopeObject~equivalent(event~deliveryScopeObject) then return .false
  now=.DateTime~new~toUtcTime
  s=.stream~new(path)
  if s~open("write append")\=="READY:" then return .false
  s~lineout(now~isoDate~left(19)"Z" event~levelName event~payload); s~close
  return .true
::method enable; expose enabled; enabled=.true; return self
::method disable; expose enabled; enabled=.false; return self

::class CageLog public
::constant module_version "0.1-dev15"
::constant module_lastChanged "2026-12-29"
::attribute service get
::method init
  expose service
  use strict arg folder; target=.CageLogFile~new("cage-file",folder"/cage.log")
  service=.LogService~new("cornerman-cage")
  service~addTarget(target)
  service~addRule(.LogRule~new("cage-calls","cornerman-cage","CAGELOG","NOTE",.Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.nil,.array~of(target~name),.nil))
::method note unguarded
  expose service
  use strict arg text
  service~loggerFor(self,"NOTE")~log(.Log~INFO,text)
