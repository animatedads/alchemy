/* GtLog.cls - the gate's running log, through oorexx_logging.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "LoggingCore.cls"
::class GtLogTarget
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled path
  use strict arg path
  name="gate"; scopeObject=.Log~normalizeScope("INTERNAL"); scope=scopeObject~disclosure; enabled=.true
::method accept guarded
  expose path
  use strict arg event
  l=.DateTime~new~toUtcTime~isoDate~left(19)"Z" event~payload
  if path=="" then .error~lineout(l)
  else do; s=.stream~new(path); s~open("write append"); s~lineout(l); s~close; end
  return .true
::class GtLog public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose service
  use strict arg path=""
  service=.LogService~new("cpp-gate"); target=.GtLogTarget~new(path)
  service~addTarget(target)
  service~addRule(.LogRule~new("all","cpp-gate","GTLOG","NOTE",.Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.nil,.array~of(target~name),.nil))
::method say
  expose service
  use strict arg text
  service~loggerFor(self,"NOTE")~log(.Log~INFO,text)
