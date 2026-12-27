/* NeedySurface.cls -- a dev23 test fixture plugin "needy" (tests only). */
::requires "CornermanPlugins.cls"
::class NeedySurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
::method SAY protected
  return self~ok(self~toolArgs("needy.say", arg(1, "A")), "SAID")
