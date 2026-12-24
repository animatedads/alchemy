/* SecondSurface.cls -- a test plugin for Cornerman v0.1-dev34 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-23. */
::requires "CornermanPlugins.cls"

::class SecondSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-23"
::method doorOpen protected
  d = .directory~new
  d["status"] = 200
  d["body"] = "{}"
  return self~ok(d, "ANSWERED")
::method SAY protected
  return self~ok("said", "SAID")
