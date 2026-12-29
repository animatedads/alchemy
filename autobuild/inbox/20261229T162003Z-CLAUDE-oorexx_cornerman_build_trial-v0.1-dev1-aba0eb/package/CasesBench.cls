/* CasesBench.cls -- the cases plugin with a store of its own in memory, called as its tools are. No core. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "CasesDoor.cls"
::requires "MemoryStore.cls"
::class CasesBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant now "2026-12-29T10:00:00Z"
::method init
  expose store
  store = .MemoryStore~new
::method tools
  return .AgentLoop~toolsOf(value("CASES_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method ask
  expose store
  use strict arg op, body
  return .CasesDoor~ask(store, self~now, op, body)
::method do
  use strict arg tool, a
  parse value tool with "cases_" n; if n == "policy_put" then n = "policy"; q = a["request"]; if q == .nil then q = ""; if q~isA(.Directory) then q = .json~new~toJson(q); o = self~ask(n, q~string); return .array~of(o["status"] = 200, o["body"])
