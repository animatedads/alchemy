/* vat.rex -- at a shell. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27.
 *   rexx bin/vat.rex ask PL INVOICE [2026-12-27]
 *   rexx bin/vat.rex invoice FILE.json
 *   rexx bin/vat.rex uk RETAILER [LINE]       the permitted methods in the United Kingdom
 *   rexx bin/vat.rex sale FILE.json            a sale to the UK from end to end
 *   rexx bin/vat.rex gaps
 *   rexx bin/vat.rex rules          the rules and the endpoint as JSON, one on a line, for rules.rule_put and rules.endpoint_put */
parse arg what a b c .; parse source . . me; here = filespec("location", me) || ".."
if what == "sale" then do; s = .stream~new(a); if s~query("exists") == "" then do; say "no file" a; exit 2; end; t = s~charIn(1, s~chars); s~close; z = .VatSale~new(here, .RulesDesk~new(.RulesMemoryStore~new, .dateTime~new~isoDate~left(19) || "Z", "vat"))~answer(t); say z; exit z~pos('"status":"DONE"') = 0; end
p = .VatPack~new(here); k = .RulesDesk~new(.RulesMemoryStore~new, .dateTime~new~isoDate~left(19) || "Z", "vat")
if what == "rules" then do; do r over p~rules; say .RulesSay~json(r); end; do r over p~ukRules; say .RulesSay~json(r); end; say p~endpoint; say p~ukEndpoint; exit 0; end
z = p~into(k); if z~hasIndex("error") then do; say .RulesSay~json(z); exit 2; end
select
  when what == "ask" then do; z = p~ask(a, b, c); if z~hasIndex("error") then do; say z["detail"]; exit 2; end; if z["status"] == "INVALID" then do; say z["invalid"][1]["field"] || ":" z["invalid"][1]["why"]; exit 2; end; say z["status"] .RulesSay~json(z["result"]); if z["because"]~items > 0 then say z["because"][1]["source"]; exit z["status"] \== "DECIDED"; end
  when what == "uk" then do; ms = p~ukMethods(a, b); if ms~isA(.String) then do; say ms; exit 2; end; do m over ms; do t over .VatUk~table; parse var t s "|" . "|" n "|" src; if s == a & n == m then say m~left(18) src; end; end; exit ms~items = 0; end
  when what == "gaps" then do; do g over z["gaps"]; if g["output"] == "level" then say g["when"]; end; exit 0; end
  when what == "invoice" then do; s = .stream~new(a); if s~query("exists") == "" then do; say "no file" a; exit 2; end; t = s~charIn(1, s~chars); s~close; z = p~invoice(.json~new~fromJson(t)); say .RulesSay~json(z); if z["status"] \== "DONE" then exit 2; exit z["verdict"] == "WRONG"; end
  otherwise say "ask STATE USE [DAY], invoice FILE, sale FILE, gaps, uk SELLER [BASIS], or rules"; exit 2
end
::requires "VatSale.cls"
::requires "RulesCrypto.cls"
