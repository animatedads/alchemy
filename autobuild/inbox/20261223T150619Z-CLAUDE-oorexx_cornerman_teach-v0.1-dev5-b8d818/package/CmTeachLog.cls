/* CmTeachLog.cls -- Cornerman Teach's running log through the estate's logging framework (oorexx_logging v0.7).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026. Package oorexx_cornerman_teach v0.1-dev2.
 * One LogService "cornerman-teach", one rule per class that logs, one line target (file and/or screen).
 * Lines carry ids, states and reasons; never a lesson's content, a token or a code.                   */

::options digits 20

::class CmTeachLineTarget public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-19"
::attribute name get
::attribute lines get

::method init
  expose name fileName echo lines
  use strict arg name, fileName, echo = .true
  lines = 0

::method accept public unguarded
  expose fileName echo lines
  use strict arg event
  guard on
  line = .DateTime~new~utcIsoDate~left(19) event~levelName~left(5) event~receiverClass || "~" || event~methodName~lower ":" event~payload~string
  if fileName \= "" then do
    call lineout fileName, line
    call lineout fileName
  end
  if echo then say line
  lines += 1
  return .true

::class CmTeachLog public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-19"
::attribute service get
::attribute target get

::method init
  expose service target
  use strict arg logFile = "", echo = .true
  service = .LogService~new("cornerman-teach")
  target = .CmTeachLineTarget~new("teach-line", logFile, echo)
  service~addTarget(target)
  do cls over .array~of("CMTEACHSTORE", "CMTEACHMCP", "CMTEACHHTTP", "CMTEACHSURFACE", "TEACHTOOL")
    rule = .LogRule~new("teach-" || cls~lower, "cornerman-teach", cls, "TEACH", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("teach-line"), .array~of(.Log~BODY))
    service~addRule(rule)
  end

::method info unguarded
  expose service
  use strict arg receiver, methodName, text
  service~loggerFor(receiver, methodName)~log(.Log~INFO, text)
  return .true

::method warn unguarded
  expose service
  use strict arg receiver, methodName, text
  service~loggerFor(receiver, methodName)~log(.Log~WARN, text)
  return .true

::requires "LoggingCore.cls"
