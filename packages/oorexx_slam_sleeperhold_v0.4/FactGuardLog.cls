/* FactGuardLog.cls -- progress logging for the Sleeper Hold fact guard.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 2026-11-29.
 * Uses the estate's oorexx_logging (v0.7 LoggingCore). LoggingCore has no
 * implicit line renderer, so FactGuardProgressTarget renders each LogEvent
 * as one progress line on the console and in a log file.
 */

::class FactGuardProgressTarget public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute name get
::attribute enabled get
::attribute logFile get
::attribute lines get

::method init
  expose name enabled logFile lines echo
  use strict arg name = "progress", logFile = "", echo = .true
  enabled = .true
  lines = .array~new

::method scope
  return .Log~INTERNAL

::method accept
  expose enabled logFile lines echo
  use strict arg event
  if \enabled then return .false
  line = time("L")~left(12) event~levelName~left(5) event~receiverClass || "~" || event~methodName || ":" event~payload~string
  lines~append(line)
  if echo then say line
  if logFile <> "" then call lineout logFile, line
  return .true

::method close
  expose logFile
  if logFile <> "" then call stream logFile, "C", "CLOSE"
  return .true


/* One LogService per guard run. Rules are compiled per class and method,
 * so every logged method is listed here once. */
::class FactGuardLogging public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute service get
::attribute target get

::method init
  expose service target
  use strict arg logFile = "", echo = .true
  service = .LogService~new("sleeper-hold-factguard")
  target = .FactGuardProgressTarget~new("progress", logFile, echo)
  service~addTarget(target)
  methods = .array~new
  methods~append(.array~of("FACTREGISTRY", "OPEN"))
  methods~append(.array~of("FACTREGISTRY", "REGISTER"))
  methods~append(.array~of("FACTREGISTRY", "CORROBORATE"))
  methods~append(.array~of("FACTREGISTRY", "LOADALIASES"))
  methods~append(.array~of("FACTGUARD", "REVIEW"))
  n = 0
  do pair over methods
    n = n + 1
    ruleId = "fg-" || n
    rule = .LogRule~new(ruleId, "sleeper-hold", pair[1], pair[2], .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil)
    service~addRule(rule)
  end

::method loggerFor
  expose service
  use strict arg receiver, methodName, arguments = (.array~new)
  return service~loggerFor(receiver, methodName, arguments)

::method close
  expose target
  return target~close

::requires "LoggingCore.cls"
