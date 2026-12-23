/* TechEnglishLog.cls -- progress through the estate's oorexx_logging (v0.7).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22, in the shape
 *  of SlamDecisionLog (Claude (Opus 5.5)). */
::class TechEnglishTarget public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-23"
::attribute name get
::attribute enabled get
::method init
  expose name enabled file
  use strict arg file = ""
  name = "progress"; enabled = .true
::method scope
  return .Log~INTERNAL
::method accept
  expose file
  use strict arg event
  line = time("L")~left(12) event~levelName~left(5) event~receiverClass || "~" || event~methodName || ":" event~payload~string
  if file == "" then .error~lineout(line); else call lineout file, line
  return .true
::method close
  expose file
  if file \== "" then call stream file, "C", "CLOSE"
  return .true

::class TechEnglishLogging public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-23"
::method init
  expose service target
  use strict arg file = ""
  service = .LogService~new("slam-controlled-english"); target = .TechEnglishTarget~new(file); service~addTarget(target); n = 0
  do p over .array~of("TECHENGLISHBROKER DISPATCH", "INTEGRATIONRUNNER RUN", "TECHENGLISHRUN RUN")
    n = n + 1
    service~addRule(.LogRule~new("te-" || n, "slam-controlled-english", p~word(1), p~word(2), .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil))
  end
::method loggerFor
  expose service
  use strict arg receiver, methodName, arguments = (.array~new)
  return service~loggerFor(receiver, methodName, arguments)
::method close
  expose target
  return target~close
::requires "LoggingCore.cls"
