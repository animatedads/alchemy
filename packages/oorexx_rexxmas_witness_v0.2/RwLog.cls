/* RwLog.cls -- progress through the estate's oorexx_logging (v0.7).
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24, in the
 *  shape of SlamDecisionLog.cls (Claude (Opus 5.5)).
 */
::class RwProgressTarget public
::constant module_version "0.2"
::constant module_lastChanged "2026-12-24"
::attribute name get
::attribute enabled get
::method init
  expose name enabled file
  use strict arg file = ""
  name = "progress"; enabled = .true
::method scope
  return .Log~INTERNAL
::method accept
  expose enabled file
  use strict arg event
  if \enabled then return .false
  line = time("N") event~levelName~left(5) event~payload~string
  .error~say(line)
  if file \== "" then call lineout file, line
  return .true
::method close
  expose file
  if file \== "" then call stream file, "C", "CLOSE"
  return .true

::class RwLogging public
::constant module_version "0.2"
::constant module_lastChanged "2026-12-24"
::method init
  expose service target
  use strict arg file = ""
  service = .LogService~new("rexxmas-witness"); target = .RwProgressTarget~new(file); service~addTarget(target)
  service~addRule(.LogRule~new("rw-1", "rexxmas-witness", "RWRUN", "JUDGE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil))
::method loggerFor
  expose service
  use strict arg who, method
  return service~loggerFor(who, method, .array~new)
::method close
  expose target
  return target~close
::requires "LoggingCore.cls"
