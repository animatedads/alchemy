/* CmRulesSurface.cls -- decision endpoints as a Cornerman plugin: a customer
 *  declares business rules in any supported language, and asks for decisions.
 *  Core: oorexx_cornerman v0.1-dev29, by the Cornerman chat. Rule engine:
 *  oorexx_business_rules v0.1-dev13, by ChatGPT; it must be on REXX_PATH.
 *  Lists and objects travel as JSON text arguments: the core's tool schema
 *  carries text, numbers and true or false.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "CornermanPlugins.cls"
::requires "RulesService.cls"

::class CmRulesSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-23"

::method toolLanguages protected
  v = arg(1, "A"); return self~give("rules.languages", v, self~service(v)~languages)
::method toolCheck protected
  v = arg(1, "A"); a = self~toolArgs("rules.check", v)
  return self~give("rules.check", v, self~service(v)~check(self~text(a, "declaration"), self~text(a, "as_of")))
::method toolPublish protected
  v = arg(1, "A"); a = self~toolArgs("rules.publish", v); gaps = .false
  if a~hasIndex("accept_gaps") then gaps = a["accept_gaps"]~string == 1 | a["accept_gaps"]~string == "true"
  r = self~service(v)~publish(self~text(a, "declaration"), gaps)
  if r~hasIndex("published") then if r["published"]~value & \r["already"]~value then x = self~context(v)~record("rules.published", r["digest"])
  return self~give("rules.publish", v, r)
::method toolList protected
  v = arg(1, "A"); return self~give("rules.list", v, self~service(v)~list)
::method toolSelect protected
  v = arg(1, "A"); a = self~toolArgs("rules.select", v)
  return self~give("rules.select", v, self~service(v)~select(self~text(a, "endpoint"), self~text(a, "version"), self~text(a, "facts"), self~text(a, "as_of"), self~text(a, "declaration")))
::method toolDecide protected
  v = arg(1, "A"); a = self~toolArgs("rules.decide", v)
  r = self~service(v)~decide(self~text(a, "endpoint"), self~text(a, "version"), self~text(a, "facts"), self~text(a, "as_of"), self~text(a, "declaration"))
  if r~hasIndex("status") then x = self~context(v)~meter("rules.decisions", 1)
  return self~give("rules.decide", v, r)
::method toolConvert protected
  v = arg(1, "A"); a = self~toolArgs("rules.convert_dmn", v)
  return self~give("rules.convert_dmn", v, self~service(v)~convert(self~text(a, "model"), self~text(a, "endpoint"), self~text(a, "version")))

::method service private
  use strict arg v
  c = self~context(v)
  return .RulesService~new(c~store("library"), c~now~left(10))
::method text private
  use strict arg a, name
  if \a~hasIndex(name) then return ""
  return a[name]~string
/* the answer; the log has the tool and the outcome, never a fact or a rule */
::method give private
  use strict arg tool, v, r
  if r~hasIndex("error") then do
    x = self~context(v)~log(tool "refused" r["error"]); d = r["detail"]
    if r~hasIndex("findings") then do i = 1 to min(5, r["findings"]~items); d = d "|" strip(r["findings"][i]["rule"] r["findings"][i]["code"]) || ":" r["findings"][i]["message"]; end
    return self~failed(r["error"], d)
  end
  word = "OK"; if r~hasIndex("status") then word = r["status"]
  x = self~context(v)~log(tool "answered" word)
  return self~ok(self~typed(r), "OK")
/* our numbers as the core's numbers; text stays text */
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
