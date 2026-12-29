/* RsProgress.cls - the running log of a writer, by the estate's logging framework (oorexx_logging v0.7).
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). INFO is said and kept; DEBUG (whole screens) is only kept. */
::requires "LoggingCore.cls"
::class RsProgress public
::method init
  expose service
  use strict arg file
  service = .LogService~new("ringside"); service~addTarget(.RsLogFile~new("file", file))
  service~addRule(.LogRule~new("RINGSIDE-RUN", "ringside", "RsProgress", "TELL", .Log~INTERNAL, .Log~INTERNAL, .Log~DEBUG, .nil, .array~of("file")))
::method tell; expose service; use strict arg text; service~loggerFor(self, "TELL")~log(.Log~INFO, text)
::method keep; expose service; use strict arg text; service~loggerFor(self, "TELL")~log(.Log~DEBUG, text)
::class RsLogFile
::attribute name get
::attribute maximumScope get
::method init; expose name file maximumScope; use strict arg name, file; maximumScope = .Log~INTERNAL
::method accept
  expose file
  use strict arg event, ...
  s = .stream~new(file); s~lineOut(time() event~payload); s~close; if event~level >= .Log~INFO then say time() event~payload; return .true
