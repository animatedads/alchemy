/* unit_uk.rex -- UK01 to UK05. rexx tests/unit_uk.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
parse arg sets seed .; if sets == "" then sets = 1000; if seed == "" then seed = 700; fail = 0
parse source . . me; here = filespec("location", me) || ".."; p = .VatPack~new; k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-27T12:00:00Z", "vat"); z = p~into(k)
if z~hasIndex("error") then do; say .RulesSay~json(z); exit 1; end
l_ = ""; do x over .array~of("INVOICE_TRADER TOTAL_DOWN TOTAL_NEAREST LINE_TENTH_DOWN LINE_HALF LINE_PENNY UNIT_THREE UNIT_HALF UNIT_PENNY", "RETAILER TOTAL_NEAREST LINE_PENNY LINE_FOUR LINE_SIX_CUT", "RETAIL_SCHEME USE_THE_SCHEME")
  parse var x s want; got = p~ukMethods(s); if sorted(got) \== sorted(want~makeArray(" ")) then l_ = l_ s sorted(got); end
z = k~call("VatRoundingUK", '{"seller":"RETAILER","basis":"UNIT"}', "", "dev"); if z["status"] \== "GAP" then l_ = l_ .RulesSay~json(z); z = k~call("VatRoundingUK", '{"seller":"INVOICE_TRADER","basis":"LINE"}', "", "dev"); if z["because"]~items \= 3 then l_ = l_ "reasons"; do y over z["because"]; if y["source"]~string~pos("17.5.1") = 0 then l_ = l_ "source"; end; q = .VatPack~new; q~onto(.RulesDesk~new(.RulesMemoryStore~new, "2026-12-27T12:00:00Z", "vat")); do s over .VatUk~sellers~makeArray(" "); do b over "WHOLE_INVOICE LINE UNIT"~makeArray(" "); if sorted(p~ukMethods(s, b)) \== sorted(q~ukMethods(s, b)) then l_ = l_ "door" s b; end; if sorted(p~ukMethods(s)) \== sorted(q~ukMethods(s)) then l_ = l_ "door" s; end
call report "UK01", l_ == "", l_
/* 4.338 at 20% is 86.76p; 0.012 at 20% is 0.24p for one unit, here a thousand of them */
l_ = ""; if .VatMoney~to(0.8676, 0.001, "DOWN") \= 0.867 | .VatMoney~to(0.8676, 0.005) \= 0.87 | .VatMoney~to(0.8676, 0.01) \= 0.87 then l_ = "line"
do x over .array~of("THREE 2", "HALF 5", "PENNY 10"); parse var x m c; q = .json~new~fromJson('{"price":0.012,"quantity":1000,"rate":20}'); v = .VatUk~totals("UNIT_" || m, .array~of(q), "INVOICE_TRADER")[1]; if v \= c then l_ = l_ x v; end; call report "UK02", l_ == "", l_
tmp = "/tmp/uk" || SysQueryProcess("PID"); address system "python3 -I" here"/tests/judge_uk.py" sets seed ">" tmp; if rc \= 0 then do; say "the judge did not run"; exit 1; end
s = .stream~new(tmp); d1 = 0; d2 = 0; d3 = 0; cnt = 0; bad = 0; first = ""; code = .directory~new
do t over s~arrayIn; if t == "" then iterate; cnt = cnt + 1; g = .json~new~fromJson(t); a = p~invoice(g); if a["status"] \== "DONE" then do; d1 = d1 + 1; first = first t a["why"]; iterate; end
  do x over a["permitted"]; y = x["vat"]~makeString("L", " "); if y \== g["want"][x["method"]]~string then do; d1 = d1 + 1; first = first t x["method"] y; end; end; if a["permitted"]~items \= g["want"]~items then d1 = d1 + 1
  if sorted(a["methods"]) \== g["fits"]~string | (a["verdict"] == "RIGHT") \== (g["fits"]~string \== "") then do; d2 = d2 + 1; first = first t .RulesSay~json(a); end
  if a["verdict"] == "WRONG" then do; bad = bad + 1; f = a["fault"]; if \code~hasIndex(f) then code[f] = 0; code[f] = code[f] + 1; if g["name"]~string \== "" & f \== g["name"]~string then do; d3 = d3 + 1; first = first t f; end; end
end; s~close; call SysFileDelete tmp
call report "UK03", d1 = 0 & cnt = sets, d1 first~left(900); call report "UK04", d2 = 0, d2 first~left(900); call report "UK05", d3 = 0 & code~hasIndex("RETAILER_ROUNDED_DOWN") & code~hasIndex("LINE_DOWN_TO_PENNY"), d3 first~left(900)
say "  " cnt "UK invoices," bad "wrong ones:"; do f over code~allIndexes~sort; say "    " f code[f]; end
exit fail
sorted: procedure
  use arg a; b = .array~new; do x over a; b~append(x~string); end; return b~sort~makeString("L", " ")
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "VatPack.cls"
::requires "RulesCrypto.cls"
