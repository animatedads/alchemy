/* CmGroundsSurface.cls -- Reasoned Thought as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev44, by the Cornerman chat. The model
 *  (oorexx_reasoned_thought v0.2-dev7) and RulesText, RulesSay, RulesDigest of the rules plugin must be on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
::requires "CornermanPlugins.cls"
::requires "GroundsDoor.cls"
::requires "GroundsJournal.cls"
::class CmGroundsSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev12"
::method module_lastChanged class
  return "2026-12-29"
::method toolWeigh protected
  v = arg(1, "A"); return self~asked("weigh", v)
::method toolRevise protected
  v = arg(1, "A"); return self~asked("revise", v)
::method toolCompare protected
  v = arg(1, "A"); return self~asked("compare", v)
::method toolKeep protected
  v = arg(1, "A"); return self~kept("keep", v)
::method toolAdd protected
  v = arg(1, "A"); return self~kept("add", v)
::method toolForget protected
  v = arg(1, "A"); return self~kept("forget", v)
::method toolMatter protected
  v = arg(1, "A"); return self~kept("matter", v)
::method toolPolicy protected
  v = arg(1, "A"); return self~kept("policy", v)
::method toolPolicyPut protected
  v = arg(1, "A"); return self~kept("policy_put", v)
::method toolMatters protected
  v = arg(1, "A"); return self~kept("matters", v)
::method doorWork protected
  v = arg(1, "A"); a = self~toolArgs("grounds.door_work", v); c = self~context(v)
  o = .GroundsJournal~work(c~store("matters"), c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
  if .GroundsDoor~decided(o) then x = c~meter("grounds.answers", 1)
  x = self~noted(c, "work", o); return self~ok(self~bare(o), "OK")
::method kept private
  use strict arg what, v
  t = "grounds."what; a = self~toolArgs(t, v); c = self~context(v); body = ""; if a["request"] \== .nil then body = a["request"]~string
  return self~give(t, v, .GroundsJournal~ask(c~store("matters"), c~now, what, body))
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
::method toolWords protected
  v = arg(1, "A"); return self~give("grounds.words", v, .GroundsDoor~words)
::method doorGrounds protected
  v = arg(1, "A"); a = self~toolArgs("grounds.door_grounds", v); c = self~context(v)
  o = .GroundsJournal~door(c~store("matters"), c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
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
  return self~ok(self~typed(d), "OK")
/* the log has the question and the outcome, never what was asked */
::method noted private
  use strict arg c, what, o
  t = what "answered" o["status"]; if o~hasIndex("fault") then t = t "FAULT" o["fault"]; return c~log(t)
::method bare private
  use strict arg o
  x = .directory~new; do k over .array~of("status", "body", "headers"); x[k] = o[k]; end; return x
