/* DeskLog.cls -- Cornerman desktop: the running log, through the estate's oorexx_logging v0.7. One line for each event:
 * what was asked of Cornerman and how it ended, the sign-in, and any fault of the app. Never what the person typed,
 * a value, an answer, or a token. The file is desktop.log in the app's own folder, for its owner only.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "LoggingCore.cls"
::class DeskLog public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::method init
  expose service
  use strict arg file
  service = .LogService~new("cornerman-desktop")
  service~addTarget(.DeskLogFile~new(file))
  service~addRule(.LogRule~new("desktop", "cornerman-desktop", "DeskLog", "NOTE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("desktop"), .nil))
::method note unguarded
  expose service
  use strict arg words, level = (.Log~INFO)
  signal on syntax name lost               -- a log that cannot be written must not stop the work
  service~loggerFor(self, "NOTE", .array~new)~log(level, words)
  return
lost:
  .error~lineout("cornerman-desktop: the log cannot be written: rc" rc "sigl" sigl condition("C"))
::class DeskLogFile
::attribute name get
::attribute enabled get
::method init
  expose name enabled file
  use strict arg file
  name = "desktop"; enabled = .true
::method scope
  return .Log~INTERNAL
::method accept guarded
  expose file
  use strict arg event
  trace "OFF"                              -- where there is no chmod, nothing is said of it
  fresh = \SysIsFile(file)
  call lineout file, .DateTime~new~isoDate~left(23) event~levelName~left(5) "desktop" event~payload~string~translate("  ", "0d0a"x)
  call lineout file
  if fresh & .RexxInfo~platform~caselessPos("WINDOWS") = 0 then address system "chmod 600 '" || file~changeStr("'", "'\''") || "'"
  return .true
