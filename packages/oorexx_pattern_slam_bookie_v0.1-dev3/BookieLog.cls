/* BookieLog.cls -- Pattern SLAM Bookmaker progress logging through the estate's
   oorexx_logging framework (LoggingCore.cls, oorexx_logging_v0.7).
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 10 December 2026.

   Each coder asks for a logger once:
       log = bookieLogger('bookie')
       log~log(.Log~INFO, 'bookie e 5500/55000')
   Events go to a progress target that writes one line per event to stderr,
   so stdout stays free for results. Set BOOKIE_QUIET=1 to silence it.       */
::requires "LoggingCore.cls"

::routine bookieLogger public
  use strict arg serviceId
  quiet = (value('BOOKIE_QUIET', , 'ENVIRONMENT') == '1')
  service = .LogService~new(serviceId)
  progress = .BkProgressTarget~new('progress', .Log~INTERNAL)
  progress~quiet = quiet
  service~addTarget(progress)
  targets = .array~of('progress')
  fields = .array~of(.Log~BODY)
  cond = .LogConditionAlways~new
  rule = .LogRule~new(serviceId'-run', serviceId, 'BKRUN', 'RUN', .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, cond, targets, fields)
  service~addRule(rule)
  return service~loggerFor(.BkRun~new, 'RUN', .array~new, .Log~INTERNAL)

::class BkRun public
/* The receiver the coders' log rule is keyed on (class BKRUN, method RUN). */
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.1-dev3"
::method module_lastChanged
  return "2026-12-10"
::method run
  return 0

::class BkProgressTarget public
/* An oorexx_logging target that prints each event as one progress line on stderr. */
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.1-dev3"
::method module_lastChanged
  return "2026-12-10"
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::attribute quiet

::method init
  expose name scope scopeObject enabled quiet
  use strict arg name = "progress", scopeValue = "INTERNAL"
  scopeObject = .Log~normalizeScope(scopeValue)
  scope = scopeObject~disclosure
  enabled = .true
  quiet = .false

::method accept
  expose enabled quiet
  use strict arg event
  if \enabled then return .false
  if \quiet then call lineout 'stderr', '[bookie]' event~payload
  return .true
