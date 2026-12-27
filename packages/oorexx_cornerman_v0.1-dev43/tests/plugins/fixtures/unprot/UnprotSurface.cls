/* UnprotSurface.cls -- PL05 fixture: its tool method is public, not PROTECTED. */
::requires "CornermanPlugins.cls"
::class UnprotSurface public subclass CmPluginSurface
::method SAY
  return self~ok(.nil)
