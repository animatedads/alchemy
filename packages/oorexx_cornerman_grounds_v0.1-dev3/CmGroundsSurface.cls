/* CmGroundsSurface.cls -- Reasoned Thought as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev44, by the Cornerman chat. The model
 *  (oorexx_reasoned_thought v0.2-dev6) and RulesText, RulesSay, RulesDigest of the rules plugin must be on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
::requires "CornermanPlugins.cls"
::requires "GroundsDoor.cls"
::class CmGroundsSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-29"
::method toolWeigh protected
  v = arg(1, "A"); return self~asked("weigh", v)
::method toolRevise protected
  v = arg(1, "A"); return self~asked("revise", v)
::method toolCompare protected
  v = arg(1, "A"); return self~asked("compare", v)
::method toolWords protected
  v = arg(1, "A"); return self~give("grounds.words", v, .GroundsDoor~words)
::method doorGrounds protected
  v = arg(1, "A"); a = self~toolArgs("grounds.door_grounds", v); c = self~context(v)
  o = .GroundsDoor~door(c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
  if .GroundsDoor~decided(o) then x = c~meter("grounds.answers", 1)
  x = self~noted(c, "door", o); return self~ok(self~bare(o), "OK")
::method asked private
  use strict arg what, v
  t = "grounds."what; a = self~toolArgs(t, v); return self~give(t, v, .GroundsDoor~ask(self~context(v)~now, what, a["request"]~string))
::method give private
  use strict arg tool, v, o
  c = self~context(v); d = o["said"]; x = self~noted(c, tool, o)
  if d~hasIndex("error") then return self~failed(d["error"], d["detail"])
  if .GroundsDoor~decided(o) then x = c~meter("grounds.answers", 1)
  return self~ok(d, "OK")
/* the log has the question and the outcome, never what was asked */
::method noted private
  use strict arg c, what, o
  t = what "answered" o["status"]; if o~hasIndex("fault") then t = t "FAULT" o["fault"]; return c~log(t)
::method bare private
  use strict arg o
  x = .directory~new; do k over .array~of("status", "body", "headers"); x[k] = o[k]; end; return x
