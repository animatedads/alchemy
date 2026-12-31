/* CmCasesSurface.cls -- relationship cases as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev44, by the Cornerman chat. The model (ChatGPT),
 *  EffectsForm of the effects plugin and RulesText, RulesSay of the rules plugin must be on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "CornermanPlugins.cls"
::requires "CasesDoor.cls"
::class CmCasesSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev6"
::method module_lastChanged class
  return "2026-12-29"
::method toolGet protected
  v = arg(1, "A"); return self~asked("get", "get", v)
::method toolNext protected
  v = arg(1, "A"); return self~asked("next", "next", v)
::method toolFind protected
  v = arg(1, "A"); return self~asked("find", "find", v)
::method toolDue protected
  v = arg(1, "A"); return self~asked("due", "due", v)
::method toolReminders protected
  v = arg(1, "A"); return self~asked("reminders", "reminders", v)
::method toolReminded protected
  v = arg(1, "A"); return self~asked("reminded", "reminded", v)
::method toolPromise protected
  v = arg(1, "A"); return self~asked("promise", "promise", v)
::method toolSettle protected
  v = arg(1, "A"); return self~asked("settle", "settle", v)
::method toolPolicies protected
  v = arg(1, "A"); return self~asked("policies", "policies", v)
::method toolWords protected
  v = arg(1, "A"); return self~asked("words", "words", v)
::method toolOpen protected
  v = arg(1, "A"); return self~asked("open", "open", v)
::method toolAttach protected
  v = arg(1, "A"); return self~asked("attach", "attach", v)
::method toolStep protected
  v = arg(1, "A"); return self~asked("step", "step", v)
::method toolErase protected
  v = arg(1, "A"); return self~asked("erase", "erase", v)
::method toolPolicyPut protected
  v = arg(1, "A"); return self~asked("policy_put", "policy", v)
::method doorAsk protected
  v = arg(1, "A"); return self~doored("door_ask", v)
::method doorWork protected
  v = arg(1, "A"); return self~doored("door_work", v)
::method doored private
  use strict arg tool, v
  a = self~toolArgs("cases."tool, v); c = self~context(v); o = .CasesDoor~door(c~store("cases"), c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string); x = self~noted(c, tool, o)
  d = .directory~new; do k over .array~of("status", "body", "headers"); d[k] = o[k]; end; return self~ok(d, "OK")
::method asked private
  use strict arg tool, op, v
  a = self~toolArgs("cases."tool, v); c = self~context(v); body = ""; if a["request"] \== .nil then body = a["request"]~string; o = .CasesDoor~ask(c~store("cases"), c~now, op, body); x = self~noted(c, "cases."tool, o); d = o["said"]
  if d~hasIndex("error") then return self~failed(d["error"], d["detail"]); return self~ok(self~typed(d), "OK")
/* the log has the operation and the outcome, never a case, a person or a thing. Only a decided step counts: no charge for no decision */
::method noted private
  use strict arg c, what, o
  if o["decided"] then x = c~meter("cases.decisions", 1); t = what "answered" o["status"]; if o~hasIndex("fault") then t = t "FAULT" o["fault"]; return c~log(t)
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
