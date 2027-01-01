/* BenchLog.cls - the bench's progress log, through the estate's own logging (oorexx_logging).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * One line for each call: request, tenant, tool, how it ended, steps, milliseconds.
 * Never a word of a user's program, a value or a title.                                          */
::requires "LoggingCore.cls"

::class BenchLogFile public                /* a LogService target that writes lines to a file */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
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

::class BenchLog public
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
::attribute service get
::method init
  expose service
  use strict arg target
  service=.LogService~new("cornerman-bench")
  service~addTarget(target)
  service~addRule(.LogRule~new("bench-calls","cornerman-bench","BENCHLOG","NOTE",.Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.nil,.array~of(target~name),.nil))
::method note unguarded
  expose service
  use strict arg text
  service~loggerFor(self,"NOTE")~log(.Log~INFO,text)
