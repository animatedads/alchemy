/* VatBench.cls -- the VAT plugin called as its tools are, without a core. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "VatDoor.cls"
::class VatBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant now "2027-01-28T10:00:00Z"
::method tools
  return .AgentLoop~toolsOf(value("VAT_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method do
  use strict arg tool, a
  parse value tool with "vat_" n; if n == "rules" then o = .VatDoor~rulesList(self~now); else do; if wordpos(n, "sale digital invoice") = 0 then return .array~of(.false, '{"error":"NOT_FOUND"}'); q = a["request"]; if q == .nil then q = ""; if q~isA(.Directory) then q = .json~new~toJson(q); o = .VatDoor~ask(self~now, n, q~string); end; return .array~of(o["status"] = 200, o["body"])
