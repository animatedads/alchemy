/* IBM370LoggingEvidence.cls - Safety30 adapter to ooRexx Logging v0.7. */
::class IBM370LoggingEvidenceSink public
::method init
  expose service level nativeScope
  use strict arg service,level=.nil,nativeScope=.nil
  if level == .nil then level=.Log~INFO
  if nativeScope == .nil then nativeScope=.Log~INTERNAL
  if service == .nil | \service~isA(.LogService) then raise syntax 88.900 array("IBM370LoggingEvidenceSink requires LogService")
  service=service
  level=level
  nativeScope=.Log~normalizeScope(nativeScope)
::method recordEvent
  expose service level nativeScope
  use strict arg event
  if \event~isA(.Directory) then raise syntax 88.900 array("IBM370 evidence event must be a Directory")
  logger=service~loggerFor(self,"recordEvent",.array~of(event),nativeScope)
  return logger~log(level,event,.Log~BODY)
::requires "LoggingCore.cls"
