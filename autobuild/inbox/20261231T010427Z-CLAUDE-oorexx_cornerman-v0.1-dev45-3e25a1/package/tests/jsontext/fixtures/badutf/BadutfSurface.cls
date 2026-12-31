/* BadutfSurface.cls -- the test plugin "badutf" for Cornerman v0.1-dev26 (tests only): echoes text, and gives
 * one answer that is UTF-8 and one that is not (JT01-JT07).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-22. */
::requires "CornermanPlugins.cls"

::class BadutfSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-22"
::method calls class
  expose n
  if \var("n") then n = 0
  return n
::method bump class
  expose n
  if \var("n") then n = 0
  n = n + 1
  return n

::method SHOW protected
  x = self~class~bump
  return self~ok(self~toolArgs("badutf.show", arg(1, "A")), "SHOWN")

::method GIVE protected
  a = self~toolArgs("badutf.give", arg(1, "A"))
  d = .directory~new
  if a["what"] == "good" then d["text"] = "e" || "C3A9"x || "q" || "E28099"x || "s" || "F09F9880"x
  else d["text"] = "caf" || "E9"x
  return self~ok(d)
