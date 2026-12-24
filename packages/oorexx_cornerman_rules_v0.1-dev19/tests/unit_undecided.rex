/* unit_undecided.rex -- ND01 to ND07 of tests/expected.txt: a receipt when nothing was decided. MARK stands wherever a
 *  caller, a model or a target can write. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); L = .Says~new; k~answerer = L; k~carrier = L; DATA = '"data":{"about":"PEOPLE","effect":"SIGNIFICANT","law":["UK"],"basis":"CONTRACT","contact":"a at example.org","purpose":"p"}'
do r over .array~of('{"id":"a","rule":"if fraud then ok -> no"}', '{"id":"b","rule":"if not fraud and age < 18 then ok -> no"}', '{"id":"c","rule":"if not fraud and age > 18 and age < 60 then ok -> yes"}', '{"id":"d","rule":"if not fraud and age > 50 and age < 60 then ok -> no"}'); call must k~putRule("g", "", r, ""); end
D = '{"endpoint":"e","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120},{"name":"text","type":"STRING"},{"name":"tags","type":"STRING","list":true}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Fraud?","sends":["text"],"callerMayAnswer":true,"from":{"kind":"LLM"}}],"groups":["g"],"returns":[{"name":"ok","type":"STRING","values":["no","yes"],"combine":"ANY"}],"gateway":{"read":{"age":"body.age","text":"body.text"},"do":{"*":{"action":"ANSWER"}}},' || DATA || '}'
call must k~putEndpoint(D, ""); call must k~release("e", "", ""); no = '{"answer":false,"why":"MARK"}'; l_ = ""; m_ = ""; s_ = ""; n = 0; keep = .nil
do x over .array~of('CLARIFY#{"text":"MARK"}#' || no || "#not given: age", 'QUESTIONS#{"age":30,"text":"MARK"}#MARK is what I say#no usable answer to: fraud', 'QUESTIONS#{"age":30,"text":"MARK"}#{"answer":"MARK"}#fraud', 'INVALID#{"age":"MARK","text":"MARK"}#' || no || "#not allowed: age", 'INVALID#{"age":30,"tags has MARK":true,"tags":"MARK"}#' || no || "#tags", 'GAP#{"age":18,"text":"MARK"}#' || no || "#no rule covers ok", 'CONFLICT#{"age":55,"text":"MARK"}#' || no || "#do not agree on ok")
  parse var x st "#" g "#" t "#" w; L~text = t; a = k~call("e", g, "", "dev"); if a["status"] \== st then do; l_ = l_ st "was" a["status"]; iterate; end; r = a["receipt"]; if r == .nil then do; l_ = l_ st "none"; iterate; end; n = n + 1; if keep == .nil then keep = r
  t = j(r); if t~pos("MARK") > 0 | t~pos("30") > 0 & g~pos("30") > 0 & t~changeStr(r["digest"], "")~changeStr(r["seal"], "")~changeStr(r["nonce"], "")~pos("30") > 0 | a["notice"] \== .nil then m_ = m_ t
  do f over .array~of("endpoint", "stage", "release", "digest", "asOf", "at", "status", "says", "seal", "nonce"); if r[f] == .nil then l_ = l_ st "no" f; end; if r["status"] \== st | r["stage"] \== "dev" | r["release"]~string \== "1" then l_ = l_ t
  if r["says"]~pos("Nothing was decided. The reason:") \= 1 | r["says"]~pos(w) = 0 | r["result"] \== .nil | r["parameters"] \== .nil then s_ = s_ r["says"]
  c = k~checkReceipt(t); if c~hasIndex("error") then l_ = l_ j(c); else if c["status"] \== st | \isT(c["unchanged"]) | c["same"] \== .nil | c["decisions"]~items > 0 then l_ = l_ "check" j(c)
end
a = k~call("e", '{"age":30}', '{"MARK":1}', "dev"); if j(a["receipt"])~pos("MARK") > 0 | a["receipt"]["says"]~pos("a name that is not known") = 0 then m_ = m_ j(a["receipt"])
/* chains */
P = '{"process":"p","parameters":[{"name":"who","type":"STRING"},{"name":"n","type":"NUMBER"}],"targets":{"t":{"url":"https://t.example.org/{who}"}},"steps":[{"id":"look","get":"t","with":{"who":"input.who"},"take":{"age":{"type":"NUMBER"}}},{"id":"rate","ask":"e","with":{"age":"look.age"},"go":["yes"]}],' || DATA || '}'
call must k~putProcess(P, ""); L~text = '{"age":"MARK"}'; a = k~runProcess("p", '{"who":"MARK"}', "dev"); b_ = k~runProcess("p", '{"n":"MARK","MARK":1}', "dev")
if a["status"] \== "COULD_NOT_CHECK" | b_["status"] \== "INVALID" then l_ = l_ "chain" a["status"] b_["status"]; else do x over .array~of(a, b_); if x["receipt"] == .nil then do; l_ = l_ "chain has none"; iterate; end; if j(x["receipt"])~pos("MARK") > 0 then m_ = m_ j(x["receipt"]); if x["receipt"]["process"] \== "p" | k~checkReceipt(j(x["receipt"]))~hasIndex("error") then l_ = l_ j(x["receipt"]); end
t_ = k~runProcess("p", '{"who":"x"}', "dev", "", .true); if t_["receipt"] \== .nil then l_ = l_ "a try has one"
L~text = '{"age":18}'; call must k~putRule("one", "", '{"id":"z","rule":"if age < 99 then ok -> no"}', ""); call must k~putEndpoint('{"endpoint":"z","parameters":[{"name":"age","type":"NUMBER"}],"groups":["one"],"returns":[{"name":"ok","type":"STRING","values":["no","yes"]}],' || DATA || '}', ""); call must k~release("z", "", ""); call must k~putProcess(P~changeStr('"process":"p"', '"process":"s"')~changeStr('"ask":"e"', '"ask":"z"'), "")
do x over .array~of(.true, .false); t_ = k~runProcess("s", '{"who":"x"}', "dev", "", x); if t_["status"] \== "STOPPED" | (t_["receipt"] == .nil) \= x then l_ = l_ "a chain that was stopped, try" x j(t_)~left(300); end
call report "ND01", l_ == "" & n = 7, n l_~left(900); call report "ND02", m_ == "", m_~left(900); call report "ND03", s_ == "", s_
/* ND04, ND05 */
L~asked = 0; t = j(keep); y = k~checkReceipt(t~changeStr('"CLARIFY"', '"DECIDED"')); z = k~checkReceipt(t~changeStr('"no-decision"', '"endpoint"')); call report "ND04", y~hasIndex("error") & z~hasIndex("error") & k~checkReceipt(t)["note"]~pos("nothing to decide again") > 0 & L~asked = 0, j(y) j(z)
v = k~openReview(t); w = k~openReview(t); u = k~closeReview("1", "CHANGED", "looked at the papers and decided by hand"); q = k~reviews; call report "ND05", v["about"] == "NO_DECISION" & v["what"] == "e" & v["next"]~pos("Nothing had been decided: The reason: not given: age.") > 0 & w~hasIndex("error") & \u~hasIndex("error") & q["reviews"]~items = 1 & q["totals"][1]["changed"]~string == "0", j(q) j(v) j(w) j(u)
/* ND06 */
l_ = ""; L~text = no; z = k~bodyFor("POST", "/api/decide/e", '{"parameters":{"text":"MARK"},"stage":"dev"}'); if z[2]~pos('"receipt":"no-decision"') = 0 then l_ = l_ z[2]
h = .array~of(.array~of("decision-stage", "dev")); a = .RulesDoor~gateway(k, "POST", "/api/gateway/e", "", j(h), '{"text":"MARK"}', .array~of("decision-stage")); if j(a)~pos("no-decision") = 0 then l_ = l_ "gateway" j(a)~left(500)
do e over k~book~storeOf~entries; if e["value"]~pos(keep["nonce"]) > 0 then l_ = l_ "kept in" e["key"]; end; call report "ND06", l_ == "", l_
/* ND07 */
l_ = ""; do x over .array~of(k~call("e", '{"text":"x"}', "", "", "1"), k~call("e", '{"text":"x"}', "", "", "", "")); if x["receipt"] \== .nil then l_ = l_ "release or prod" j(x); end; if \k~call("e", "{", "", "dev")~hasIndex("error") then l_ = l_ "bad JSON"
w = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); call must w~putRule("g", "", '{"id":"a","rule":"if age < 18 then ok -> no"}', ""); call must w~putEndpoint('{"endpoint":"e","parameters":[{"name":"age","type":"NUMBER"}],"groups":["g"],"returns":[{"name":"ok","type":"STRING"}]}', ""); call must w~release("e", "", ""); do x over .array~of('{"age":20}', "{}", '{"age":"x"}'); if w~call("e", x, "", "dev")["receipt"] \== .nil then l_ = l_ "not about people" x; end
L~wait = .true; a = k~call("e", '{"age":30,"text":"x"}', "", "dev"); if a["status"] \== "WAITING" | a["receipt"] \== .nil then l_ = l_ "waiting" j(a)~left(300); call report "ND07", l_ == "", l_~left(900)
exit fail
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; if v == .nil then return ""; return .RulesSay~json(v)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::class Says
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-24"
::attribute text
::attribute asked
::attribute wait
::method init; expose asked wait; asked = 0; wait = .false
::method waiting; expose wait; return wait
::method together; return .false
::method answer; expose text asked; use strict arg p; asked = asked + 1; d = .directory~new; d["by"] = "m-1"; d["text"] = text; return d
::method carry; expose text; use strict arg p; d = .directory~new; d["status"] = 200; d["body"] = text; return d
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::requires "RulesDoor.cls"
