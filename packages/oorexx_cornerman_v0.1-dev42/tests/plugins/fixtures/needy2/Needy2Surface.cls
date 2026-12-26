/* Needy2Surface.cls -- a dev23 test fixture plugin "needy2" (tests only). */
::requires "CornermanPlugins.cls"
::class Needy2Surface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
::method SAY protected
  return self~ok(self~toolArgs("needy2.say", arg(1, "A")), "SAID")
