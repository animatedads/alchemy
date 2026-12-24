/* BrowserLog.cls - one line for each step, through the estate's logging
   framework (oorexx_logging v0.7). Architecture: Tom Dyer. Code: Claude
   (Opus 5.6), 23 Dec 2026, lane cornerman-browser.
   A line holds verbs, hosts and outcomes. It never holds page text, typed
   text, form data or cookies.                                             */
::class BrowserLog public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"
::method init
  expose log
  use strict arg file, echo = 0
  service = .LogService~new("cornerman-browser")
  service~addTarget(.BrowserLogFile~new("file", file, echo))
  service~addRule(.LogRule~new("browser", "cornerman-browser", "BROWSERLOG", "LOGLINE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  log = service~loggerFor(self, "LOGLINE")
::method logLine
  expose log
  use strict arg text
  log~log(.Log~INFO, text)

::class BrowserLogFile subclass LogMemoryTarget
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-23"
::method init
  expose file echo
  use strict arg name, file, echo
  self~init:super(name)
::method accept public
  expose file echo
  use strict arg event
  line = .DateTime~new~toTimeZone(0)~isoDate~left(19) || "Z" event~payload~string~translate("", xrange("00"x, "1f"x), " ")
  if file \== "" then do
    call lineout file, line
    call lineout file
  end
  if echo then .stderr~~lineout(line)~flush
  return .true
::requires "LoggingCore.cls"
