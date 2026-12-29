/* CmEffectsSurface.cls -- the effect models as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev44, by the Cornerman chat. The models (ChatGPT)
 *  and RulesText, RulesSay of the rules plugin must be on REXX_PATH. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
::requires "CornermanPlugins.cls"
::requires "EffectsDoor.cls"
::class CmEffectsSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-28"
::method toolCustomer protected
  v = arg(1, "A"); return self~asked("customer", v)
::method toolReputation protected
  v = arg(1, "A"); return self~asked("reputation", v)
::method toolLegal protected
  v = arg(1, "A"); return self~asked("legal", v)
::method toolIntervention protected
  v = arg(1, "A"); return self~asked("intervention", v)
::method toolSecurity protected
  v = arg(1, "A"); return self~asked("security", v)
::method toolWords protected
  v = arg(1, "A"); a = self~toolArgs("effects.words", v); q = a["question"]; if q == .nil then q = ""; return self~give("effects.words", v, .EffectsDoor~words(q~string), .false)
::method doorEffects protected
  v = arg(1, "A"); a = self~toolArgs("effects.door_effects", v); c = self~context(v); p = a["path"]~string; o = .EffectsDoor~door(c~now, a["verb"]~string, p, a["query"]~string, a["body"]~string)
  if .EffectsDoor~decided(o) then x = c~meter("effects.answers", 1); x = self~noted(c, "door", o); return self~ok(self~bare(o), "OK")
::method asked private
  use strict arg kind, v
  t = "effects."kind; a = self~toolArgs(t, v); return self~give(t, v, .EffectsDoor~ask(self~context(v)~now, kind, a["request"]~string), .true)
::method give private
  use strict arg tool, v, o, counts
  c = self~context(v); d = o["said"]; x = self~noted(c, tool, o); if d~hasIndex("error") then return self~failed(d["error"], d["detail"])
  if counts then if .EffectsDoor~decided(o) then x = c~meter("effects.answers", 1); return self~ok(self~typed(d), "OK")
/* the log has the question and the outcome, never what was asked */
::method noted private
  use strict arg c, what, o
  t = what "answered" o["status"]; if o~hasIndex("fault") then t = t "FAULT" o["fault"]; return c~log(t)
::method bare private
  use strict arg o
  x = .directory~new; do k over .array~of("status", "body", "headers"); x[k] = o[k]; end; return x
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
