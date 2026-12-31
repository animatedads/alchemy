/* PluginSheetBench.cls -- the tools of the plugin oorexx_cornerman_sheet, called without a core, with a store that outlives one agent.
 *  The agent gets the tools as the manifest of the plugin describes them: one argument, request, with JSON text.
 *  Round 5 of the long trial. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
::requires "AgentLoop.cls"
::requires "RulesCrypto.cls"
::requires "SheetDoor.cls"
::requires "DiskStore.cls"
::class PluginSheetBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method init
  expose store now
  use strict arg dir, now
  store = .DiskStore~new(dir)
  /* the company has set its policy before the first agent comes */
  if store~get("P") == .nil then x = .SheetDoor~ask(store, "2027-01-04T09:00:00Z", "policy_put", '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
::method tools
  return .AgentLoop~toolsOf(value("SHEET_PLUGIN", , "ENVIRONMENT")"/cornerman.plugin.json")
::method do
  expose store now
  use strict arg tool, a
  parse value tool with "sheet_" n
  q = a["request"]; if q == .nil then q = ""; if q~isA(.Directory) then q = .json~new~toJson(q)
  if n == "words" then o = .SheetDoor~words
  else if wordpos(n, .SheetDoor~operations) > 0 then o = .SheetDoor~ask(store, now, n, q~string)
  else return .array~of(.false, '{"error":"NOT_FOUND"}')
  return .array~of(o["status"] = 200, o["body"])
