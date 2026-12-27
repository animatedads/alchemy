/* ThirdSurface.cls -- a test plugin for Cornerman v0.1-dev43 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-27. */
::requires "CornermanPlugins.cls"

::class ThirdSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-27"
::method WORD class
  use arg ctx, args
  x = ctx~meter("third.work", 1)
  return .WireUIResult~success("w", "THIRD")
::method SAY protected
  return self~ok("x", "SAID")
