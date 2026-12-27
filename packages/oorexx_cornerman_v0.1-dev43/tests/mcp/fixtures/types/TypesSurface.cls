/* TypesSurface.cls -- the test plugin "types" for Cornerman v0.1-dev24 (tests only): one tool
 * that answers the arguments it was given, so MA09 can see how each JSON type arrives.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21. */
::requires "CornermanPlugins.cls"

::class TypesSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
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
  return self~ok(self~toolArgs("types.show", arg(1, "A")), "SHOWN")
