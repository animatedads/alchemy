/* TicketSurface.cls -- PL12 fixture: its manifest declares a tool with ticket: true. */
::requires "CornermanPlugins.cls"
::class TicketSurface public subclass CmPluginSurface
::method PAY protected
  return self~ok(.nil)
