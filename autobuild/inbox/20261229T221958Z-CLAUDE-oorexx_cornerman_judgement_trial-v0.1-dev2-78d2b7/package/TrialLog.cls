/* TrialLog.cls -- progress through the estate's oorexx_logging (v0.7), for build.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29, in the shape of RulesLog.cls. */
::requires "LoggingCore.cls"
::class TrialTarget public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-29"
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
  line = date("I") time("N") event~levelName~left(5) event~payload~string; if file == "" then .error~lineout(line); else do; call lineout file, line; call stream file, "C", "CLOSE"; end; return .true
::method close
  return .true
::class TrialLogging public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-29"
::method init
  expose service
  use strict arg file = ""
  service = .LogService~new("cornerman-judgement-trial"); service~addTarget(.TrialTarget~new(file))
  service~addRule(.LogRule~new("cl-1", "cornerman-judgement-trial", "AGENTLOOP", "RUN", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil))
::method loggerFor
  expose service
  use strict arg receiver, methodName
  return service~loggerFor(receiver, methodName, .array~new)
