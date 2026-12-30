/* GroundsBench.cls -- the tools of oorexx_cornerman_grounds called without a core; and a bench with no tools for the control.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30, after JudgeBench.cls of the judgement trial by Claude (Opus 5.6). */
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "GroundsDoor.cls"
::class GroundsBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-30"
::constant now "2026-12-30T22:00:00Z"
::method tools
  return .AgentLoop~toolsOf(value("GROUNDS_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method do
  use strict arg tool, a
  parse value tool with "grounds_" n
  if n == "words" then o = .GroundsDoor~words
  else do
    if wordpos(n, .GroundsDoor~questions) = 0 then return .array~of(.false, '{"error":"NOT_FOUND"}')
    q = a["request"]; if q == .nil then q = ""; if q~isA(.Directory) then q = .json~new~toJson(q)
    o = .GroundsDoor~ask(self~now, n, q~string)
  end
  return .array~of(o["status"] = 200, o["body"])
/* GO when every decision stands, NOT-YET when one falls, NONE when no decision was sent */
::method verdict class
  use strict arg body
  signal on syntax name bad
  d = .json~new~fromJson(body); l = d["decisions"]; if l == .nil then return "NONE"; if l~items = 0 then return "NONE"
  do x over l; if x["status"] \== "STANDS" then return "NOT-YET"; end
  return "GO"
bad:
  return "NONE"
/* how many pieces of evidence a request calls a record or more, for a claim */
::method records class
  use strict arg text
  signal on syntax name bad
  d = .json~new~fromJson(text); n = 0; l = d["evidence"]; if l == .nil then return 0
  do e over l; if e~isA(.Directory) then if e["kind"] == "SUPPORT" & wordpos(e["class"]~string, "DOCUMENTARY PROVENANCE") > 0 then n = n + 1; end
  return n
bad:
  return 0
::class NoTools public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-30"
::method tools
  return "[]"
::method do
  use strict arg tool, a
  return .array~of(.false, "there are no tools")
