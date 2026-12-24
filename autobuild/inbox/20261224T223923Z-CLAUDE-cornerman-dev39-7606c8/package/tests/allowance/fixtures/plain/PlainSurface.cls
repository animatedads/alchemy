/* PlainSurface.cls -- a test plugin for Cornerman v0.1-dev33 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-23. */
::requires "CornermanPlugins.cls"

::class PlainSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-23"
::method SAY protected
  x = self~context(arg(1, "A"))~meter("plain.says", 1)
  return self~ok("said", "SAID")
