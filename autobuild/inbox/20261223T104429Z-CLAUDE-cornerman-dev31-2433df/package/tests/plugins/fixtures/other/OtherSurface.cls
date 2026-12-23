/* OtherSurface.cls -- the test plugin "other" for Cornerman v0.1-dev23 (tests only).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21. Uses echo.notes@1. */
::requires "CornermanPlugins.cls"

::class OtherSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"

::method GET protected
  v = arg(1, "A")
  a = self~toolArgs("other.get", v)
  t = self~context(v)~store("notes")~get(a["key"])
  if t == .nil then return self~failed("NOT_FOUND", "no such note")
  d = .directory~new
  d["value"] = t
  return self~ok(d, "FOUND")

::method ASK protected
  /* a declared use of echo.notes@1 */
  ctx = self~context(arg(1, "A"))
  d = .directory~new
  d["answer"] = ctx~call("echo.notes")
  return self~ok(d, "ASKED")
