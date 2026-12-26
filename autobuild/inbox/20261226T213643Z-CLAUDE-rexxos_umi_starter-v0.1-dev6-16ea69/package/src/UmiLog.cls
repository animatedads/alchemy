/* UmiLog.cls -- the starter's progress log, through the estate's own logging (oorexx_logging).
 * rexxos_umi_starter v0.1-dev1.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 24 Dec 2026; the file target
 * follows BenchLog.cls (Claude (Opus 5.6), lane cornerman-bench).  A line says who, which run, how it ended and how long it
 * took; never a word of a program, its arguments or its answer. */
::class UmiLog public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-24"
::method init
  expose service
  use strict arg path
  service=.LogService~new("umi-starter")
  t=.UmiLogFile~new("file", path); service~addTarget(t)
  service~addRule(.LogRule~new("runs", "umi-starter", "UMILOG", "NOTE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
::method note unguarded
  expose service
  use strict arg text
  service~loggerFor(self, "NOTE")~log(.Log~INFO, umiLogLine(text))
::routine umiLogLine
  use strict arg s
  do while s~verify(xrange("20"x, "7e"x))>0; p=s~verify(xrange("20"x, "7e"x)); if s~substr(p, 2)=="µ" then s=s~overlay("u", p)~delStr(p+1, 1); else s=s~overlay("?", p); end
  return s
::class UmiLogFile
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled path
  use strict arg name, path
  scopeObject=.Log~normalizeScope("INTERNAL"); scope=scopeObject~disclosure; enabled=.true
::method accept guarded
  expose enabled path scopeObject
  use strict arg event
  if \enabled then return .false
  if \scopeObject~equivalent(event~deliveryScopeObject) then return .false
  s=.stream~new(path)
  if s~open("write append")\=="READY:" then return .false
  s~lineout(.DateTime~new~toUtcTime~isoDate~left(19)"Z" event~levelName event~payload); s~close
  return .true
::method enable; expose enabled; enabled=.true; return self
::method disable; expose enabled; enabled=.false; return self
::requires "LoggingCore.cls"
