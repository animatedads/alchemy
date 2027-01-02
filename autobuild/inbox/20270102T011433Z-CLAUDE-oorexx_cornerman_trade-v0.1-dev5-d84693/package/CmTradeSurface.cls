/* CmTradeSurface.cls -- commodity codes, duties and controls as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev44 or later, by the Cornerman chat,
 *  used unchanged. On REXX_PATH: RulesText and RulesSay of the rules plugin, and oorexx_trade_tariff with what it needs.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01; the pattern is CmSheetSurface.cls by Claude (Fable 5.2). */
::requires "CornermanPlugins.cls"
::requires "TradeDoor.cls"
::class CmTradeSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2027-01-01"
::method toolFind protected
  v = arg(1, "A"); return self~asked("find", v)
::method toolBelow protected
  v = arg(1, "A"); return self~asked("below", v)
::method toolDetails protected
  v = arg(1, "A"); return self~asked("details", v)
::method toolNote protected
  v = arg(1, "A"); return self~asked("note", v)
::method toolOrigin protected
  v = arg(1, "A"); return self~asked("origin", v)
::method toolWords protected
  v = arg(1, "A"); return self~give("trade.words", v, .TradeDoor~words)
::method doorTrade protected
  v = arg(1, "A"); a = self~toolArgs("trade.door_trade", v); c = self~context(v)
  o = .TradeDoor~door(c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
  if .TradeDoor~decided(o) then x = c~meter("trade.answers", 1)
  x = self~noted(c, "door", o); return self~ok(self~bare(o), "OK")
::method asked private
  use strict arg what, v
  t = "trade."what; a = self~toolArgs(t, v); c = self~context(v)
  return self~give(t, v, .TradeDoor~ask(c~now, what, a))
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
::method give private
  use strict arg tool, v, o
  c = self~context(v); d = o["said"]; x = self~noted(c, tool, o)
  if d~hasIndex("error") then return self~failed(d["error"], d["detail"])
  if .TradeDoor~decided(o) then x = c~meter("trade.answers", 1)
  return self~ok(self~typed(d), "OK")
/* the log has the question and the outcome, never what was asked */
::method noted private
  use strict arg c, what, o
  t = what "answered" o["status"]; if o~hasIndex("fault") then t = t "FAULT" o["fault"]; return c~log(t)
::method bare private
  use strict arg o
  x = .directory~new; do k over .array~of("status", "body", "headers"); x[k] = o[k]; end; return x
