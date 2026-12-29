/* EchoSurface.cls -- the test plugin "echo" for Cornerman v0.1-dev23 (tests only).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Tools (cornerman.plugin.json): echo.say, echo.put, echo.get, echo.wipe, echo.peek,
 * echo.shell, echo.weird; action echo.confirm (ticketed); export echo.notes@1. */
::requires "CornermanPlugins.cls"

::class EchoSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
::method calls class
  /* how many times a tool method ran: PM03 counts that bad input never did */
  expose n
  if \var("n") then n = 0
  return n
::method bump class
  expose n
  if \var("n") then n = 0
  n = n + 1
  return n

::method SAY protected
  x = self~class~bump
  return self~ok(self~toolArgs("echo.say", arg(1, "A")), "SAID")

::method PUT protected
  x = self~class~bump
  v = arg(1, "A")
  a = self~toolArgs("echo.put", v)
  ctx = self~context(v)
  st = ctx~store("notes")
  if \st~put(a["key"], a["value"]) then return self~failed("CONFLICT", "not stored")
  x = ctx~meter("echo.calls", 1)
  x = ctx~record("echo.put", a["key"])
  d = .directory~new
  d["stored"] = a["key"]
  return self~ok(d, "STORED")

::method GET protected
  x = self~class~bump
  v = arg(1, "A")
  a = self~toolArgs("echo.get", v)
  t = self~context(v)~store("notes")~get(a["key"])
  if t == .nil then return self~failed("NOT_FOUND", "no such note")
  d = .directory~new
  d["value"] = t
  return self~ok(d, "FOUND")

::method WIPE protected
  x = self~class~bump
  v = arg(1, "A")
  a = self~toolArgs("echo.wipe", v)
  x = self~context(v)~store("notes")~remove(a["key"])
  return self~ok(.nil, "WIPED")

::method PEEK protected
  /* PL08: a store it did not declare, and a path, both come back .nil */
  x = self~class~bump
  ctx = self~context(arg(1, "A"))
  d = .directory~new
  d["undeclared"] = (ctx~store("secret") == .nil)
  d["path"] = (ctx~store("../other/notes") == .nil)
  return self~ok(d, "PEEKED")

::method SHELL protected
  /* PL10: the guard refuses the command; the marker is never written */
  x = self~class~bump
  a = self~toolArgs("echo.shell", arg(1, "A"))
  address system "touch '" || a["marker"] || "'"
  return self~ok(.nil, "SHELLED")

::method WEIRD protected
  /* PM08: a code outside the core's list */
  x = self~class~bump
  return self~failed("WEIRD_CODE", "a code the core does not list")

::method CONFIRM protected
  /* PM09: a ticketed action; never reached through MCP */
  x = self~class~bump
  return self~ok(.nil, "CONFIRMED")

::method NOTES class
  /* the export echo.notes@1, for a declared use */
  use strict arg ctx, args
  return "notes for" ctx~tenant
