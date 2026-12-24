/* ProSurface.cls -- PL03 fixture: a sound manifest, but this file has an executable
 * prologue; the core refuses it before it is loaded, so nothing prints. */
say 'PRO PLUGIN LOADED'
::requires "CornermanPlugins.cls"
::class ProSurface public subclass CmPluginSurface
::method SAY protected
  return self~ok(.nil)
