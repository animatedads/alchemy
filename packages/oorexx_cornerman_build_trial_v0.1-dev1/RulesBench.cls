/* RulesBench.cls -- the rules plugin with a library of its own in memory, called as its tools are. No core. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::options digits 34
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::requires "RulesService.cls"
::class RulesBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant now "2026-12-29T10:00:00Z"
::method init
  expose store
  store = .RulesMemoryStore~new
::method tools
  return .AgentLoop~toolsOf(value("RULES_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method desk
  expose store
  use strict arg who = "owner"
  return .RulesDesk~new(store, self~now, who)
::method do
  expose store
  use strict arg tool, a
  parse value tool with "rules_" n; who = "owner"; if a["agent"] \== .nil then who = who || ", through" a["agent"]~string; k = self~desk(who); if a["agent"] \== .nil then k~agent = a["agent"]~string; v = .RulesService~new(store, self~now~left(10))
  g = .RulesArgs~new(a)
  select case n
    when "words" then do; f = value("RULES_PLUGIN", , "ENVIRONMENT")"/RulesWords.cls"; w = .nil; if SysFileExists(f) then w = .context~package~loadPackage(f)~findClass("RulesWords"); if w == .nil then return .array~of(.false, '{"error":"NOT_HERE","detail":"there is no such tool"}'); r = w~all; end
    when "languages" then r = v~languages; when "check" then r = v~check(g~t("declaration"), g~t("as_of")); when "publish" then r = v~publish(g~t("declaration"), g~y("accept_gaps")); when "list" then r = v~list
    when "select" then r = v~select(g~t("endpoint"), g~t("version"), g~t("facts"), g~t("as_of"), g~t("declaration")); when "decide" then r = v~decide(g~t("endpoint"), g~t("version"), g~t("facts"), g~t("as_of"), g~t("declaration"))
    when "call" then do; p = g~t("parameters"); if p == "" then p = "{}"; r = k~forAgent(k~call(g~t("endpoint"), p, g~t("answers"), g~t("stage"), g~t("release"), g~t("branch"), g~t("as_of"), g~y("detail"))); end
    when "describe" then r = k~describe(g~t("endpoint"), g~t("of")); when "endpoints" then r = k~stagesOf(g~t("endpoint")); when "groups" then r = k~group(g~t("group"), g~t("branch")); when "history" then r = k~history(g~t("group"), g~t("rule"))
    when "compare" then r = k~compare(g~t("group"), g~t("from"), g~t("into")); when "impact" then r = k~impact(g~t("endpoint"), g~t("from"), g~t("to")); when "coverage" then r = k~coverage(g~t("endpoint"), g~t("of"), g~t("as_of"), g~y("html"))
    when "endpoint_get" then r = k~definitionOf(g~t("endpoint")); when "rule_put" then r = k~putRule(g~t("group"), g~t("branch"), g~t("rule"), g~t("reason")); when "rule_remove" then r = k~takeRule(g~t("group"), g~t("branch"), g~t("rule"), g~t("reason"))
    when "branch" then r = k~branch(g~t("group"), g~t("name"), g~t("from"), g~t("reason")); when "merge" then r = k~merge(g~t("group"), g~t("from"), g~t("into"), g~t("keep"), g~t("reason")); when "endpoint_put" then r = k~putEndpoint(g~t("definition"), g~t("reason"))
    when "release" then r = k~release(g~t("endpoint"), g~t("branch"), g~t("reason"), g~y("try")); when "promote" then r = k~promote(g~t("endpoint"), g~t("to"), g~y("accept_gaps"), g~t("reason"), g~y("accept_breaks")); when "rollback" then r = k~rollback(g~t("endpoint"), g~t("stage"), g~t("release"), g~t("reason"))
    when "note" then r = k~note(g~t("lookup"), g~t("of"), g~t("says"), g~t("reason")); when "case_put" then r = k~putCase(g~t("endpoint"), g~t("case"), g~t("parameters"), g~t("result"), g~t("as_of"), g~t("answers"), g~t("reason")); when "case_remove" then r = k~takeCase(g~t("endpoint"), g~t("case"), g~t("reason"))
    when "examples" then r = k~examples(g~t("endpoint"), g~t("of"), g~t("most"), g~t("as_of"), g~t("language")); when "cases" then r = k~casesOf(g~t("endpoint"), g~t("of"), g~y("history")); when "holes" then r = k~holes(g~t("endpoint"), g~t("skip")); when "hole_fill" then r = k~fillHole(g~t("endpoint"), g~t("hole"), g~t("choice"), g~t("value"), g~t("reason"))
    when "data" then r = k~dataOf(g~t("endpoint"), g~t("stage")); when "snippet" then r = k~snippet(g~t("endpoint"), g~t("language"), g~t("site"), g~t("stage"))
    otherwise return .array~of(.false, '{"error":"NOT_HERE","detail":"this tool is switched off for this account"}'); end
  if r~hasIndex("error") then do; d = r["detail"]; if r~hasIndex("findings") then do i = 1 to min(5, r["findings"]~items); d = d "|" strip(r["findings"][i]["rule"] r["findings"][i]["code"]) || ":" r["findings"][i]["message"]; end; return .array~of(.false, '{"error":'.AgentLoop~str(r["error"])',"detail":'.AgentLoop~str(d)'}'); end
  return .array~of(.true, .RulesSay~json(r))
/* the arguments of a tool: text, and yes or no */
::class RulesArgs
::method init
  expose a
  use strict arg a
::method t
  expose a
  use strict arg n
  if a[n] == .nil then return ""; if a[n]~isA(.Directory) | a[n]~isA(.Array) then return .json~new~toJson(a[n]); return a[n]~string
::method y
  expose a
  use strict arg n
  return self~t(n) == "1" | self~t(n) == "true"
