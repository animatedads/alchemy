/* HouseSurface.cls -- a test plugin for Cornerman v0.1-dev43 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-27. */
::requires "CornermanPlugins.cls"

::class HouseSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-27"
::method FAR class
  use arg ctx, args
  r = ctx~call("third.word")
  return .WireUIResult~success(r~code, "FAR")
::method NOTE class
  return .WireUIResult~success("x", "X")
::method BOOM class
  return .WireUIResult~success("x", "X")
::method ROUND class
  return .WireUIResult~success("x", "X")
::method GETIT protected
  return self~ok("x", "GOT")
