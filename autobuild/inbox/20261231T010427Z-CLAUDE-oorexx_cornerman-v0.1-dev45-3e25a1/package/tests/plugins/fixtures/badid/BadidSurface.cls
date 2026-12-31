/* BadidSurface.cls -- a dev23 test fixture plugin "badid" (tests only). */
::requires "CornermanPlugins.cls"
::class BadidSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"
::method SAY protected
  return self~ok(self~toolArgs("badid.say", arg(1, "A")), "SAID")
