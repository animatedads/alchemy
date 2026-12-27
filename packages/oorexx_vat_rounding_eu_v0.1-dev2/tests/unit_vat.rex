/* unit_vat.rex -- VR01 to VR08. rexx tests/unit_vat.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
parse arg sets seed .; if sets == "" then sets = 810; if seed == "" then seed = 27; fail = 0
parse source . . me; here = filespec("location", me) || ".."; p = .VatPack~new(here); k = .RulesDesk~new(.RulesMemoryStore~new, "2026-12-27T12:00:00Z", "vat"); z = p~into(k)
if z~hasIndex("error") then do; say .RulesSay~json(z); exit 1; end
l_ = ""; n = .directory~new; do c over p~states; do u over .array~of("INVOICE", "EINVOICE", "OSS_RETURN"); a = p~ask(c, u); if a["status"] \== "DECIDED" | a["because"]~items \= 1 then do; l_ = l_ c u a["status"]; iterate; end; if a["because"][1]["source"]~string~length < 10 then l_ = l_ c u "no source"; e = u a["result"]["evidence"]; if \n~hasIndex(e) then n[e] = 0; n[e] = n[e] + 1; end; end
call report "VR01", l_ == "" & p~states~items = 27, l_; do e over n~allIndexes~sort; say "  " e n[e]; end
l_ = ""; g = 0; do c over p~states; do u over .array~of("RETURN_VAT", "CASH"); a = p~ask(c, u); if a["status"] == "GAP" then g = g + 1; else if a["status"] \== "DECIDED" then l_ = l_ c u a["status"]; end; end; do f over z["findings"]; if f["severity"] == "ERROR" then l_ = l_ .RulesSay~json(f); end; if p~ask("AT", "RETURN_VAT")["status"] \== "GAP" then l_ = l_ "AT"; call report "VR02", l_ == "" & g > 0, l_; say "   without an answer:" g "of 54 for returns and cash"
l_ = ""; do x over .array~of("CZ INVOICE 2019-03-31 GAP", "CZ INVOICE 2019-04-01 DECIDED", "BG INVOICE 2025-12-31 GAP", "BG INVOICE 2026-01-01 DECIDED", "EE CASH 2024-12-31 GAP", "EE CASH 2025-01-01 DECIDED", "LT CASH 2025-04-30 GAP", "LT CASH 2025-05-01 DECIDED"); parse var x c u day w; a = p~ask(c, u, day); if a["status"] \== w then l_ = l_ x a["status"]; end; call report "VR03", l_ == "", l_
/* the cases of the judge */
tmp = "/tmp/vat" || SysQueryProcess("PID"); address system "python3 -I" here"/tests/judge.py" sets seed here"/data >" tmp; if rc \= 0 then do; say "the judge did not run"; exit 1; end
s = .stream~new(tmp); amt = 0; ver = 0; mir = 0; cnt = 0; bad = 0; code = .directory~new; wrong_ = 0; first = ""
do t over s~arrayIn; if t == "" then iterate; g = .json~new~fromJson(t); cnt = cnt + 1; a = p~invoice(g); if a["status"] \== "DONE" then do; amt = amt + 1; first = first t .RulesSay~json(a); iterate; end; e = a["expected"]; w = g["want"]
  if e["vat"]~string \= w["vat"]~string | e["net"]~string \= w["net"]~string | e["gross"]~string \= w["gross"]~string then do; amt = amt + 1; first = first t .RulesSay~json(e); end
  ok = g["right"]~string == "1" | .RulesSay~json(g["right"]) == "true"; if ok \== (a["verdict"] == "RIGHT") then do; ver = ver + 1; first = first t .RulesSay~json(a); end
  if a["verdict"] == "WRONG" then do; bad = bad + 1; f = a["fault"]; if \code~hasIndex(f) then code[f] = 0; code[f] = code[f] + 1; end
  if e["net"]~string + e["vat"]~string \= e["gross"]~string then mir = mir + 1; h = .directory~new; do x over g~allIndexes; h[x] = g[x]; end; h~remove("stated"); h["lines"] = .array~new; do y over g["lines"]; y = y~copy; y["quantity"] = .json~new~fromJson("[" || (-y["quantity"]~string) || "]")[1]; h["lines"]~append(y); end; m = p~invoice(h)["amounts"]; if m["vat"]~string \= -e["vat"]~string | m["net"]~string \= -e["net"]~string then mir = mir + 1
end; s~close; call SysFileDelete tmp
call report "VR04", amt = 0 & cnt = sets, amt cnt first~left(900)
do 500; parts = .array~new; do random(1, 6); parts~append(random(0, 5000) / 100); end; parts~append(1); x = random(-9999, 9999) / 100; q = 0; do y over .VatMoney~share(x, parts); q = q + y; end; if q \= x then mir = mir + 1; end; call report "VR05", mir = 0, mir
call report "VR06", ver = 0 & bad > sets % 5, ver bad first~left(900); say "  " cnt "invoices," bad "wrong ones:"; do f over code~allIndexes~sort; say "    " f code[f]; end
l_ = ""; do x over .array~of("0.92 0.05 0.9 -0.02", "0.93 0.05 0.95 0.02", "0.925 0.05 0.95 0.025", "12.5 1 13 0.5", "12.49 1 12 -0.49", "1002 5 1000 -2", "1003 5 1005 2", "-0.93 0.05 -0.95 -0.02", "7.25 0.5 7.5 0.25"); parse var x a c w d; q = .VatMoney~cash(a, c); if q["pay"] \= w | q["difference"] \= d then l_ = l_ x "->" q["pay"] q["difference"]; end; call report "VR07", l_ == "", l_
l_ = ""; do x over .array~of('{}#country', '{"country":"XX","lines":[{"price":1,"rate":20}]}#country', '{"country":"PL","lines":[]}#no lines', '{"country":"PL","lines":[{"price":"a","rate":20}]}#not a number', '{"country":"PL","lines":[{"price":1}]}#no rate', '{"country":"PL","lines":[{"price":1,"rate":200}]}#percentage', '{"country":"PL","use":"CASH","lines":[{"price":1,"rate":23}]}#INVOICE or', '{"country":"PL","prices":"X","lines":[{"price":1,"rate":23}]}#NET or', '{"country":"PL","lines":[{"price":1,"rate":23}],"stated":{}}#no vat', '{"country":"PL","lines":[{"price":1,"rate":23}],"stated":{"vat":1,"rates":[1]}}#rate and vat', '{"country":"BG","day":"2020-01-01","lines":[{"price":1,"rate":20}]}#no rule holds', '{"country":"PL","lines":7}#a list', '{"country":"PL","lines":[7]}#an object', '{"country":"PL","day":"yesterday","lines":[{"price":1,"rate":23}]}#date')
  parse var x t "#" w; a = p~invoice(.json~new~fromJson(t)); if a["status"] == "DONE" | a["why"]~string~pos(w) = 0 then l_ = l_ x "->" .RulesSay~json(a); end
a = p~invoice(.json~new~fromJson('{"country":"FI","lines":[{"price":100,"rate":24}]}')); if .RulesSay~json(a["warnings"])~pos("24% was not a rate") = 0 then l_ = l_ "rate" .RulesSay~json(a); a = p~invoice(.json~new~fromJson('{"country":"AT","lines":[{"price":100,"rate":20}]}')); if .RulesSay~json(a["warnings"])~pos("No national rule") = 0 then l_ = l_ "AT"; call report "VR08", l_ == "", l_
exit fail
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "VatPack.cls"
::requires "RulesCrypto.cls"
