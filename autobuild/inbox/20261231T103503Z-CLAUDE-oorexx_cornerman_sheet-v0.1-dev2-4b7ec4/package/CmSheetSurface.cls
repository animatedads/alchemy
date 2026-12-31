/* CmSheetSurface.cls -- the matter sheet as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev44, by the Cornerman chat, used unchanged.
 *  RulesText and RulesSay of the rules plugin must be on REXX_PATH. The pattern is CmGroundsSurface.cls of oorexx_cornerman_grounds.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
::requires "CornermanPlugins.cls"
::requires "SheetDoor.cls"
::class CmSheetSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-31"
::method toolKeep protected
  v = arg(1, "A"); return self~kept("keep", v)
::method toolSet protected
  v = arg(1, "A"); return self~kept("set", v)
::method toolRead protected
  v = arg(1, "A"); return self~kept("read", v)
::method toolSheets protected
  v = arg(1, "A"); return self~kept("sheets", v)
::method toolForget protected
  v = arg(1, "A"); return self~kept("forget", v)
::method toolPolicy protected
  v = arg(1, "A"); return self~kept("policy", v)
::method toolPolicyPut protected
  v = arg(1, "A"); return self~kept("policy_put", v)
::method toolWords protected
  v = arg(1, "A"); return self~give("sheet.words", v, .SheetDoor~words)
::method doorSheet protected
  v = arg(1, "A"); a = self~toolArgs("sheet.door_sheet", v); c = self~context(v)
  o = .SheetDoor~door(c~store("sheets"), c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
  x = self~noted(c, "door", o); return self~ok(self~bare(o), "OK")
::method doorWork protected
  v = arg(1, "A"); a = self~toolArgs("sheet.door_work", v); c = self~context(v)
  o = .SheetDoor~work(c~store("sheets"), c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
  if .SheetDoor~decided(o) then x = c~meter("sheet.answers", 1)
  x = self~noted(c, "work", o); return self~ok(self~bare(o), "OK")
::method kept private
  use strict arg what, v
  t = "sheet."what; a = self~toolArgs(t, v); c = self~context(v); body = ""; if a["request"] \== .nil then body = a["request"]~string
  return self~give(t, v, .SheetDoor~ask(c~store("sheets"), c~now, what, body))
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
::method give private
  use strict arg tool, v, o
  c = self~context(v); d = o["said"]; x = self~noted(c, tool, o)
  if d~hasIndex("error") then return self~failed(d["error"], d["detail"])
  if .SheetDoor~decided(o) then x = c~meter("sheet.answers", 1)
  return self~ok(self~typed(d), "OK")
/* the log has the question and the outcome, never what was asked */
::method noted private
  use strict arg c, what, o
  t = what "answered" o["status"]; if o~hasIndex("fault") then t = t "FAULT" o["fault"]; return c~log(t)
::method bare private
  use strict arg o
  x = .directory~new; do k over .array~of("status", "body", "headers"); x[k] = o[k]; end; return x
