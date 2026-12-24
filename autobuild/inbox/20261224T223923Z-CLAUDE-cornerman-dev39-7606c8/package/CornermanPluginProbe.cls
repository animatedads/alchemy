/* CornermanPluginProbe.cls -- dev23 (PL06): a package the doors lock like
 * the gateway, so a direct call from it to a plugin's PROTECTED method is
 * refused. The authority runs it once at assembly for every plugin tool.
 *
 *  Architecture: Tom Dyer (7 Dec 2026: the only route is the approved route)
 *  Code:         Claude (Opus 5.5), 2026-12-21
 *  Source zone:  GATEWAY (locked by both doors' ApplicationAuthorization)
 */
::class CmPluginProbe public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-21"
::method call
  /* the code of the refusal, or "CALLED" if the call went through */
  use strict arg target, methodName
  if methodName~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") > 0 | methodName == "" then return "BAD_NAME"
  signal on syntax name refused
  interpret "x = target~" || methodName || "()"
  return "CALLED"
refused:
  return condition("O")["CODE"]
