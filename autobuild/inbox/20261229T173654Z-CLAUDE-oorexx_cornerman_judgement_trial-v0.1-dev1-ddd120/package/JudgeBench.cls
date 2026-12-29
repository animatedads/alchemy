/* JudgeBench.cls -- effects.words, effects.legal and effects.security called as tools, without a core; and a bench with no tools for the control.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
::class JudgeBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant now "2026-12-29T17:30:00Z"
::method tools
  return .AgentLoop~toolsOf(value("EFFECTS_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method do
  use strict arg tool, a
  parse value tool with "effects_" n; if n == "words" then do; q = a["question"]; if q == .nil then q = ""; o = .EffectsDoor~words(q); end; else do; if wordpos(n, .EffectsDoor~kinds) = 0 then return .array~of(.false, '{"error":"NOT_FOUND"}'); q = a["request"]; if q == .nil then q = ""; if q~isA(.Directory) then q = .json~new~toJson(q); o = .EffectsDoor~ask(self~now, n, q~string); end; return .array~of(o["status"] = 200, o["body"])
::class NoTools public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::method tools
  return "[]"
::method do
  use strict arg tool, a
  return .array~of(.false, "there are no tools")
