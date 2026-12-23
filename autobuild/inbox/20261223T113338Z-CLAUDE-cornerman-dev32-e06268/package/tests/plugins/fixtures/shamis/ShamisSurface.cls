/* ShamisSurface.cls -- a dev23 test fixture plugin "shamis" (tests only). */
::requires "CornermanPlugins.cls"
::class ShamisSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
::method SAY protected
  return self~ok(self~toolArgs("shamis.say", arg(1, "A")), "SAID")
