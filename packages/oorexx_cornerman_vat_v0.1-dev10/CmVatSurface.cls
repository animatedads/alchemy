/* CmVatSurface.cls -- the VAT chain as a Cornerman plugin. Core: oorexx_cornerman v0.1-dev42, by the Cornerman chat. The rules plugin
 *  (oorexx_cornerman_rules v0.1-dev22) and the rule engine (oorexx_business_rules v0.1-dev13, by ChatGPT) must be on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
::options digits 34
::requires "CornermanPlugins.cls"
::requires "VatDoor.cls"
::class CmVatSurface public subclass CmPluginSurface
/* class methods, not constants: the core refuses a public instance method */
::method module_version class
  return "0.1-dev10"
::method module_lastChanged class
  return "2026-12-27"
::method toolSale protected
  v = arg(1, "A"); return self~asked("vat.sale", v, "sale")
::method toolDigital protected
  v = arg(1, "A"); return self~asked("vat.digital", v, "digital")
::method toolInvoice protected
  v = arg(1, "A"); return self~asked("vat.invoice", v, "invoice")
::method toolRules protected
  v = arg(1, "A"); return self~give("vat.rules", v, .VatDoor~rulesList(self~context(v)~now))
::method doorVat protected
  v = arg(1, "A"); a = self~toolArgs("vat.door_vat", v); c = self~context(v); o = .VatDoor~door(c~now, a["verb"]~string, a["path"]~string, a["query"]~string, a["body"]~string)
  if .VatDoor~decided(o) then x = c~meter("vat.answers", 1); x = c~log("door vat answered" o["status"]); o~remove("said"); return self~ok(o, "OK")
::method asked private
  use strict arg tool, v, kind
  a = self~toolArgs(tool, v); return self~give(tool, v, .VatDoor~ask(self~context(v)~now, kind, a["request"]~string))
/* the log has the tool and the outcome, never what was sold */
::method give private
  use strict arg tool, v, o
  c = self~context(v); d = o["said"]; if d~hasIndex("error") then do; x = c~log(tool "refused" d["error"]); return self~failed(d["error"], d["detail"]); end
  if .VatDoor~decided(o) then x = c~meter("vat.answers", 1); x = c~log(tool "answered" d["status"]); return self~ok(self~typed(d), "OK")
::method typed private
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.RulesNumber) then return .CmJsonNum~new(.RulesSay~json(v))
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = self~typed(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do i = 1 to v~items; a[i] = self~typed(v[i]); end; return a; end
  return v
