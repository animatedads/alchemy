/* OwnSurface.cls -- a dev23 test fixture plugin "own" (tests only). */
::requires "CornermanPlugins.cls"
::class OwnSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
::method SAY protected
  return self~ok(self~toolArgs("own.say", arg(1, "A")), "SAID")
