/* CmRulesSurface.cls -- decision endpoints as a Cornerman plugin: a customer
 *  declares business rules in any supported language, and asks for decisions.
 *  Core: oorexx_cornerman v0.1-dev29, by the Cornerman chat. Rule engine:
 *  oorexx_business_rules v0.1-dev13, by ChatGPT; it must be on REXX_PATH.
 *  Lists and objects travel as JSON text arguments: the core's tool schema
 *  carries text, numbers and true or false.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "CornermanPlugins.cls"
::requires "RulesDesk.cls"

::class CmRulesSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev3"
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
  if r~hasIndex("rules") then self~meter(v, r["status"] == "DECIDED", r["rules"]~items, 0)
  return self~give("rules.decide", v, r)
::method toolConvert protected
  v = arg(1, "A"); a = self~toolArgs("rules.convert_dmn", v)
  return self~give("rules.convert_dmn", v, self~service(v)~convert(self~text(a, "model"), self~text(a, "endpoint"), self~text(a, "version")))

/* ---- endpoints, groups, releases, calls (RulesDesk) ----
   Two kinds of user reach these through MCP. An agent that requests has a
   read-only account: it calls and describes. An agent that configures for a
   user works in the user's account and names itself in agent; every change
   records both. */
::method toolCall protected
  v = arg(1, "A"); a = self~toolArgs("rules.call", v); p = self~text(a, "parameters"); if p == "" then p = "{}"
  k = self~desk(v, a); r = k~call(self~text(a, "endpoint"), p, self~text(a, "answers"), self~text(a, "stage"), self~text(a, "release"), self~text(a, "branch"), self~text(a, "as_of"), self~yes(a, "detail"))
  self~meter(v, k~work["decisions"], k~work["evaluated"], 0)
  return self~give("rules.call", v, r)
::method toolDescribe protected
  v = arg(1, "A"); a = self~toolArgs("rules.describe", v); return self~give("rules.describe", v, self~desk(v, a)~describe(self~text(a, "endpoint"), self~text(a, "of")))
::method toolStages protected
  v = arg(1, "A"); a = self~toolArgs("rules.endpoints", v); return self~give("rules.endpoints", v, self~desk(v, a)~stagesOf(self~text(a, "endpoint")))
::method toolGroup protected
  v = arg(1, "A"); a = self~toolArgs("rules.groups", v); return self~give("rules.groups", v, self~desk(v, a)~group(self~text(a, "group"), self~text(a, "branch")))
::method toolHistory protected
  v = arg(1, "A"); a = self~toolArgs("rules.history", v); return self~give("rules.history", v, self~desk(v, a)~history(self~text(a, "group"), self~text(a, "rule")))
::method toolCompare protected
  v = arg(1, "A"); a = self~toolArgs("rules.compare", v); return self~give("rules.compare", v, self~desk(v, a)~compare(self~text(a, "group"), self~text(a, "from"), self~text(a, "into")))
::method toolImpact protected
  v = arg(1, "A"); a = self~toolArgs("rules.impact", v); return self~give("rules.impact", v, self~desk(v, a)~impact(self~text(a, "endpoint"), self~text(a, "from"), self~text(a, "to")))
::method toolCoverage protected
  v = arg(1, "A"); a = self~toolArgs("rules.coverage", v); return self~give("rules.coverage", v, self~desk(v, a)~coverage(self~text(a, "endpoint"), self~text(a, "of"), self~text(a, "as_of"), self~yes(a, "html")))
::method toolTasks protected
  v = arg(1, "A"); a = self~toolArgs("rules.tasks", v); return self~give("rules.tasks", v, self~desk(v, a)~tasks(self~yes(a, "due")))

::method toolGatewayTry protected
  v = arg(1, "A"); a = self~toolArgs("rules.gateway_try", v); c = .directory~new; c["headers"] = .array~new
  h = self~text(a, "headers"); if h \== "" then do; x = .RulesSay~read(h); if \x~isA(.Directory) then return self~failed("INVALID_ARGUMENT", "headers is not a JSON object"); do n over x~allIndexes; if x[n] \== .nil then c["headers"]~append(.array~of(n, x[n]~string)); end; end
  c["verb"] = self~text(a, "method")~upper; if c["verb"] == "" then c["verb"] = "GET"
  parse value self~text(a, "path") with p "?" q; if p~left(1) \== "/" then p = "/"p; if p == "/" then p = ""
  c["path"] = "/api/gateway/" || self~text(a, "endpoint") || p; c["query"] = q; c["body"] = self~text(a, "body")
  k = self~desk(v, a); r = k~gateway(c, .true, self~text(a, "stage")); self~meter(v, 0, k~work["evaluated"], 0)
  return self~give("rules.gateway_try", v, r)
::method toolEndpointGet protected
  v = arg(1, "A"); a = self~toolArgs("rules.endpoint_get", v); return self~give("rules.endpoint_get", v, self~desk(v, a)~definitionOf(self~text(a, "endpoint")))
::method toolRulePut protected
  v = arg(1, "A"); a = self~toolArgs("rules.rule_put", v); return self~changed("rules.rule_put", v, self~desk(v, a)~putRule(self~text(a, "group"), self~text(a, "branch"), self~text(a, "rule"), self~text(a, "reason")))
::method toolRuleTake protected
  v = arg(1, "A"); a = self~toolArgs("rules.rule_remove", v); return self~changed("rules.rule_remove", v, self~desk(v, a)~takeRule(self~text(a, "group"), self~text(a, "branch"), self~text(a, "rule"), self~text(a, "reason")))
::method toolBranch protected
  v = arg(1, "A"); a = self~toolArgs("rules.branch", v); return self~changed("rules.branch", v, self~desk(v, a)~branch(self~text(a, "group"), self~text(a, "name"), self~text(a, "from"), self~text(a, "reason")))
::method toolMerge protected
  v = arg(1, "A"); a = self~toolArgs("rules.merge", v); return self~changed("rules.merge", v, self~desk(v, a)~merge(self~text(a, "group"), self~text(a, "from"), self~text(a, "into"), self~text(a, "keep"), self~text(a, "reason")))
::method toolEndpointPut protected
  v = arg(1, "A"); a = self~toolArgs("rules.endpoint_put", v); return self~changed("rules.endpoint_put", v, self~desk(v, a)~putEndpoint(self~text(a, "definition"), self~text(a, "reason")))
::method toolRelease protected
  v = arg(1, "A"); a = self~toolArgs("rules.release", v); return self~changed("rules.release", v, self~desk(v, a)~release(self~text(a, "endpoint"), self~text(a, "branch"), self~text(a, "reason"), self~yes(a, "try")))
::method toolPromote protected
  v = arg(1, "A"); a = self~toolArgs("rules.promote", v); return self~changed("rules.promote", v, self~desk(v, a)~promote(self~text(a, "endpoint"), self~text(a, "to"), self~yes(a, "accept_gaps"), self~text(a, "reason")))
::method toolRollback protected
  v = arg(1, "A"); a = self~toolArgs("rules.rollback", v); return self~changed("rules.rollback", v, self~desk(v, a)~rollback(self~text(a, "endpoint"), self~text(a, "stage"), self~text(a, "release"), self~text(a, "reason")))
::method toolNote protected
  v = arg(1, "A"); a = self~toolArgs("rules.note", v); return self~changed("rules.note", v, self~desk(v, a)~note(self~text(a, "lookup"), self~text(a, "of"), self~text(a, "says"), self~text(a, "reason")))
::method toolTaskPut protected
  v = arg(1, "A"); a = self~toolArgs("rules.task_put", v); return self~changed("rules.task_put", v, self~desk(v, a)~putTask(self~text(a, "task")))
::method toolTaskReport protected
  v = arg(1, "A"); a = self~toolArgs("rules.task_report", v); return self~changed("rules.task_report", v, self~desk(v, a)~reportTask(self~text(a, "task"), self~text(a, "outcome"), self~text(a, "evidence")))

/* the work that one check may do here, in rules heard: the core does all its work on one
   activity, so a check that would take longer answers SAMPLED */
::method quick class
  return 9000
/* facts for the meters, never a price: Tom's rule of 23 December 2026, 12:33.
   The core makes WLU of them, checks the allowance and settles */
::method meter private
  use strict arg v, decisions, evaluated, carried
  c = self~context(v)
  if decisions > 0 then x = c~meter("rules.decisions", 1)
  if evaluated > 0 then x = c~meter("rules.evaluated", evaluated)
  if carried > 0 then x = c~meter("rules.carried", 1)
::method desk private
  use strict arg v, a
  c = self~context(v); who = c~account; if a~hasIndex("agent") then who = who || ", through" a["agent"]~string
  d = .RulesDesk~new(c~store("library"), c~now, who); d~effort = .CmRulesSurface~quick
  return d
::method yes private
  use strict arg a, name
  if \a~hasIndex(name) then return .false
  return a[name]~string == 1 | a[name]~string == "true"
/* a change goes into the core's own journal too, as a digest */
::method changed private
  use strict arg tool, v, r
  if \r~hasIndex("error") then do; d = tool; if r~hasIndex("digest") then d = r["digest"]; x = self~context(v)~record("rules.changed", d); end
  return self~give(tool, v, r)

::method service private
  use strict arg v
  c = self~context(v)
  x = .RulesService~new(c~store("library"), c~now~left(10)); x~effort = .CmRulesSurface~quick
  return x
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
