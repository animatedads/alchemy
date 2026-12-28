/* SlamDecisionLog.cls -- progress logging for the SLAM decision engine.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 2026-12-21.
 * Uses the estate's oorexx_logging (v0.7 LoggingCore), in the shape of
 * Sleeper Hold's FactGuardLog: LoggingCore has no implicit line renderer,
 * so SlamDecisionProgressTarget renders each LogEvent as one progress line
 * on the console and, when given, in a log file.
 */

::class SlamDecisionProgressTarget public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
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


/* One LogService per run. Rules are compiled per class and method, so
 * every logged method is listed here once. */
::class SlamDecisionLogging public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute service get
::attribute target get

::method init
  expose service target
  use strict arg logFile = "", echo = .true
  service = .LogService~new("slam-decision")
  target = .SlamDecisionProgressTarget~new("progress", logFile, echo)
  service~addTarget(target)
  methods = .array~new
  methods~append(.array~of("SLAMDECIDER", "DECIDE"))
  methods~append(.array~of("SLAMDECISIONRUN", "RUN"))
  methods~append(.array~of("SLAMDECISIONRUN", "ROW"))
  methods~append(.array~of("SLAMDECISIONBROKER", "DISPATCH"))
  methods~append(.array~of("ENGSKILL", "ENG"))
  methods~append(.array~of("SHELLSKILL", "SHELL"))
  methods~append(.array~of("PKGIMPORTER", "IMPORT"))
  methods~append(.array~of("REPAIRSECTORS", "RUN"))
  methods~append(.array~of("INTEGRATIONRUNNER", "RUN"))
  methods~append(.array~of("JESORACLE", "RUN"))
  methods~append(.array~of("GSMRUN", "RUN"))
  n = 0
  do pair over methods
    n = n + 1
    rule = .LogRule~new("sd-" || n, "slam-decision", pair[1], pair[2], .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil)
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
