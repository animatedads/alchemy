/* ga_console_target.cls -- rexxos_umi_ga: console delivery for oorexx_logging (the timestamped progress log) and a
   one-call progress logger for the package's tools.  Architecture: Tom Dyer.  Claude (Opus 5.5), 15 Dec 2026. */

::class GaConsoleTarget public
::method module_version class
  return "0.1-dev1.1"
::method module_lastChanged class
  return "2026-12-15"
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled
  use strict arg name, scopeValue
  scopeObject = .Log~normalizeScope(scopeValue)
  scope = scopeObject~disclosure
  enabled = .true
::method accept
  expose enabled
  use strict arg event
  if \enabled then return .false
  say event~occurredAt event~levelName event~payload
  return .true

/* .GaProgress~for(receiver, methodName): a logger for that method, delivering to the console at INFO and above */
::class GaProgress public
::method module_version class
  return "0.1-dev1.1"
::method module_lastChanged class
  return "2026-12-15"
::method for class
  use strict arg receiver, methodName, serviceId
  service = .LogService~new(serviceId)
  service~addTarget(.GaConsoleTarget~new("console", .Log~INTERNAL))
  service~addRule(.LogRule~new(serviceId"-progress", "rexxos_umi_ga", receiver~class~id, methodName~upper, .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("console")))
  return service~loggerFor(receiver, methodName~upper)

::requires "LoggingCore.cls"
