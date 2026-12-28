/* LoudSurface.cls -- PL03/PL04 fixture: its manifest uses the reserved id "hold", so
 * this file must never load; if it did, the prologue below would print and write a marker. */
say 'LOUD PLUGIN LOADED'
call lineout 'loud_marker.txt', 'loaded'
call lineout 'loud_marker.txt'
::requires "CornermanPlugins.cls"
::class LoudSurface public subclass CmPluginSurface
::method SAY protected
  return self~ok(.nil)
