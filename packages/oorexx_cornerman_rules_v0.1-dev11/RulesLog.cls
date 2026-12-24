/* RulesLog.cls -- progress through the estate's oorexx_logging (v0.7).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23, in the shape
 *  of SlamDecisionLog (Claude (Opus 5.5)). */
::class RulesTarget public
::constant module_version "0.1-dev11"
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

::class RulesLogging public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-23"
::method init
  expose service target
  use strict arg file = ""
  service = .LogService~new("cornerman-rules"); target = .RulesTarget~new(file); service~addTarget(target); n = 0
  do p over .array~of("INTEGRATIONRUNNER RUN")
    n = n + 1
    service~addRule(.LogRule~new("rl-" || n, "cornerman-rules", p~word(1), p~word(2), .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil))
  end
::method loggerFor
  expose service
  use strict arg receiver, methodName, arguments = (.array~new)
  return service~loggerFor(receiver, methodName, arguments)
::method close
  expose target
  return target~close
::requires "LoggingCore.cls"
