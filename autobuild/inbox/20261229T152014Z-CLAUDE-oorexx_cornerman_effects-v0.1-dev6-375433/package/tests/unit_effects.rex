/* unit_effects.rex -- what the judge does not cover: the models asked directly, words, texts about people, precedence, audiences.
 *  EF02, EF03, EF04, EF07, EF09, EF10, EF13. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
bad = 0; now = "2026-12-28T12:00:00Z"; ex = .EffectsWords~examples; W = .EffectsWords
do k over .EffectsDoor~kinds~makeArray(" "); a = q(now, k, ex[k]); b = q(now, k, ex[k]); call ok "EF13 the example of" k "can be sent", a["status"] = 200; call ok "EF10" k "twice the same", a["body"] == b["body"]; call ok k "says what its status means", said(a)["inWords"]~length > 20; end
/* the models, asked without this package */
o1 = .BrandInteractionObservation~new("m1", "m1", "CUSTOMER_UTTERANCE", "m1"); x = o1~putAssessment("CUSTOMER_SENTIMENT", "FRUSTRATED"); x = o1~seal; o2 = .BrandInteractionObservation~new("r1", "r1", "AGENT_UTTERANCE", "r1")
do t over .array~of("SASS 84", "ABRUPTNESS 93", "DISMISSIVENESS 90", "CLOSURE_STRENGTH 95"); x = o2~putDimension(t~word(1), t~word(2)); end; x = o2~seal; o3 = .BrandInteractionObservation~new("c1", "c1", "SUBSCRIPTION_CANCELLED", "c1"); x = o3~seal
ep = .BrandInteractionEpisode~new("x"); do o over .array~of(o1, o2, o3); x = ep~addObservation(o); end; x = ep~seal; d = .BrandInteractionEngine~new~evaluate(ep)~value; h = said(q(now, "customer", ex["customer"]))
c = ""; do n over d~findings; c = c n~code n~severity; end; e = ""; do n over h["findings"]; e = e n["code"] n["severity"]~string; end; call ok "EF02 customer: the findings are those of the model", c == e & d~disposition == h["status"], c "|" e
/* every word that is offered has a meaning, and every finding a sentence */
g = W~all; n = 0; do l over g~allIndexes; do z over g[l]~allIndexes; if g[l][z]~length < 4 then n += 1; end; end; call ok "EF13 every word has a meaning", n = 0 & g~items >= 12, n g~items
/* the constants of the models: is there a finding or a status without a sentence */
miss = ""; do t over .array~of("BRAND_EXPERIENCE_TOUCHPOINT", "WORLD_CONTEXT_STALE", "GEOGRAPHICALLY_CONFLICTED"); if W~means("finding", t) W~means("status", t) == " " then miss = miss t; end; call ok "a sentence for findings", miss == "", miss
/* EF03, EF09 */
do t over .array~of('customer|{"events":[{"id":"a","kind":"AGENT_REPLY","tone":{"sarcasm":90}}]}|events[1].tone.sarcasm', 'customer|{"events":[{"id":"tom@example.com","kind":"OTHER"}]}|events[1].id', 'customer|{"events":[{"id":"a","kind":"CUSTOMER_MESSAGE","text":"I am Tom"}]}|events[1].text', 'customer|{"events":[{"id":"a","kind":"CUSTOMER_MESSAGE","mood":"annoyed"}]}|events[1].mood', 'customer|{"events":[{"id":"a","kind":"CUSTOMER_MESSAGE","sells":true}]}|events[1].sells', 'customer|{"events":[{"id":"a","kind":"OTHER"},{"id":"A","kind":"OTHER"}]}|events[2].id', 'legal|{"action":"A","sources":[{"id":"S","kind":"CONTRACT"}],"rules":[{"id":"r","source":"S","about":"A","effect":"PROHIBITED"}]}|sources[1].applies', 'legal|{"action":"A","sources":[{"id":"S","kind":"POLICY"}],"rules":[{"id":"r","source":"S","about":"A","effect":"FORBIDDEN"}]}|rules[1].effect', 'legal|{"action":"A","sources":[{"id":"S","kind":"POLICY"}],"rules":[{"id":"r","source":"S","about":"A","effect":"REVIEW","place":{"authority":"UK"}}]}|place', 'legal|{"action":"A","place":{"authority":"UK"},"sources":[{"id":"S","kind":"POLICY"}],"rules":[{"id":"r","source":"S","about":"A","effect":"REVIEW","place":{"authority":"UK","territory":"SCOTLAND"}}]}|place', 'legal|{"action":"A","facts":{"x":5},"sources":[{"id":"S","kind":"POLICY"}],"rules":[{"id":"r","source":"S","about":"A","effect":"REVIEW","when":[{"fact":"x","is":true}]}]}|rules[1].when[1].is')
  parse var t k "|" j "|" at; a = q(now, k, j); w1 = ""; if a["status"] = 422 then w1 = said(a)["invalid"][1]["field"]; call ok "EF03 refused at" at, w1 == at, a["body"]~left(200); end
/* EF04 */
call ok "EF04 nothing to judge", said(q(now, "customer", '{"events":[{"id":"a","kind":"AGENT_REPLY"},{"id":"b","kind":"ORDER_CANCELLED"}]}'))["status"] == "NOT_ASSESSED"
R = '{"action":"%","sources":[{"id":"S","kind":"POLICY"},{"id":"L","kind":"LEGISLATION"}],"rules":[{"id":"no","source":"L","about":"A","effect":"PROHIBITED","settles":"K"},{"id":"yes","source":"S","about":"A","effect":"PERMITTED","settles":"K"}]&}'
a = said(q(now, "legal", R~changeStr("%", "B")~changeStr("&", ""))); call ok "EF04 no rule is no permission", a["status"] == "NO_RULE" & a["modelStatus"] == "ADMISSIBLE" & a~hasIndex("changedBecause")
a = said(q(now, "legal", R~changeStr("%", "A")~changeStr("&", ""))); call ok "rules that contradict are for a person", a["status"] == "REVIEW_REQUIRED" & a["contradict"][1] == "no and yes", a["status"]
a = said(q(now, "legal", R~changeStr("%", "A")~changeStr("&", ',"prevails":[{"source":"L","over":"S"}]'))); call ok "the law prevails over the policy", a["status"] == "BLOCKED" & a["rules"][2]["result"] == "OVERRULED", a["status"]
a = said(q(now, "legal", R~changeStr("%", "A")~changeStr("&", ',"prevails":[{"source":"S","over":"L"}]'))); call ok "the other way round", a["status"] == "ADMISSIBLE" & a["rules"][1]["result"] == "OVERRULED", a["status"]
call ok "EF07 whose rules, and no advice", a["advice"]~pos("rules that you sent") > 0 & a["advice"]~pos("no legal advice") > 0
/* a bad rule about a territory of the same authority */
P = '{"action":"A","place":{"authority":"UK","territory":"SCOTLAND"},"sources":[{"id":"S","kind":"POLICY"}],"rules":[{"id":"r","source":"S","about":"A","effect":"PROHIBITED","place":{"authority":"UK"%}}]}'
call ok "a rule for the UK holds in Scotland", said(q(now, "legal", P~changeStr("%", "")))["status"] == "BLOCKED"; call ok "a rule for Wales does not", said(q(now, "legal", P~changeStr("%", ',"territory":"WALES"')))["status"] == "ADMISSIBLE"
/* audiences, and what met nothing */
E = '{"action":{"actor":"US","regions":["GB"],"audiences":["%"],"themes":["DOOR","DOORS"]},"context":{"refreshed":"2026-12-28T11:00:00Z","covers":["GB"],"events":[{"id":"v","happened":"2026-12-28T08:00:00Z","severity":90,"harm":"SERIOUS","themes":["DOOR"],"where":[{"region":"GB","audience":"FLYERS","attention":95}]}]}}'
a = said(q(now, "reputation", E~changeStr("%", "FLYERS"))); b = said(q(now, "reputation", E~changeStr("%", "FLIERS"))); call ok "an audience that is meant", a["status"] == "HOLD" & a["worst"] == "HOLD" & a["matchedNothing"]~makeString("L", ",") == "action.themes DOORS", a["status"] a["matchedNothing"]~makeString("L", ",")
call ok "EF04 a misspelt audience is named", b["status"] == "CLEAR" & b["matchedNothing"]~makeString("L", ",") == "action.themes DOORS,action.audiences FLIERS", b["status"] b["matchedNothing"]~makeString("L", ",")
/* security: EF14 to EF20 */
a = said(q(now, "security", ex["security"])); call ok "EF14 one suspicion does not close everything", a["actions"][1]["status"] == "HOLD" & a["actions"][3]["status"] == "ALLOW" & a["strictest"] == "buy", a["status"]; call ok "EF17 a device that is not known is no yes", a["actions"][2]["status"] == "REVIEW_REQUIRED" & a["actions"][2]["open"][1]["wouldSay"] == "HOLD" & a["actions"][2]["modelStatus"] == "ALLOW"
call ok "EF19 what met nothing is named", a["findingsNotUsed"][1] == "login" & a["findingsNotGiven"][1] == "TRAVEL_CONFIRMED" & a["detailsNotUsed"][1] == "PAID_WITH"
do t over .array~of("subject", "customer", "name", "person", "score"); b = q(now, "security", '{"'t'":"X",'ex["security"]~substr(2)); call ok "EF15 no field for" t, b["status"] = 422 & said(b)["invalid"][1]["field"] == t; end
call ok "EF15 no text about somebody", q(now, "security", ex["security"]~changeStr('"NEW_DEVICE","state"', '"he sounded odd","state"'))["status"] = 422
S = '{"actions":[{"does":"BUY"%}],"findings":[{"what":"JUMP","state":"#"&}],"rules":[{"id":"r","about":"BUY","then":"HOLD","findings":[{"what":"JUMP"!}]$}]}'
call ok "EF16 what speaks for him holds nothing back", sec("SUPPORT") == "ALLOW"; call ok "a concern holds", sec("CONCERN") == "HOLD"; call ok "EF16 unless a rule asks for it", sec("SUPPORT", , , ',"state":"SUPPORT"') == "HOLD"; call ok "EF17 not known", sec("UNKNOWN") == "REVIEW_REQUIRED"
call ok "EF17 no confidence given", sec("CONCERN", , , ',"atLeast":70') == "REVIEW_REQUIRED"; call ok "too weak", sec("CONCERN", , ',"confidence":69', ',"atLeast":70') == "ALLOW"; call ok "strong enough", sec("CONCERN", , ',"confidence":70', ',"atLeast":70') == "HOLD"
D = ',"details":[{"name":"AMOUNT","moreThan":1234567890.12}]'; call ok "EF17 the amount was not said", sec("CONCERN", , , , D) == "REVIEW_REQUIRED"; call ok "to the penny", sec("CONCERN", ',"details":{"AMOUNT":1234567890.13}', , , D) == "HOLD" & sec("CONCERN", ',"details":{"AMOUNT":1234567890.12}', , , D) == "ALLOW"; call ok "an amount that is no number", sec("CONCERN", ',"details":{"AMOUNT":"MUCH"}', , , D) == "422"
call ok "EF18 no rule about it", said(q(now, "security", ex["security"]~changeStr('"does":"READ_BOOKING"', '"does":"SELL"')))["actions"][3]["status"] == "NO_RULE"
o = .EffectsDoor~ask(now, "security", ex["security"]); o2 = .EffectsDoor~ask(now, "security", ex["security"]~changeStr('"UNKNOWN"', '"CONCERN"')); call ok "EF21 counts only when all is decided", \.EffectsDoor~decided(o) & .EffectsDoor~decided(o2)
/* EF24 every field that the code takes is described, and no other */
do k over .EffectsDoor~kinds~makeArray(" ")
  names = .set~new; s_ = .stream~new("Effects"k~left(1)~upper || k~substr(2)".cls"); t = s_~charIn(1, s_~chars); s_~close; if k == "security" then t = t~changeStr('"name" self~compares)', '"name is")')
  do while t~pos("f~names(") > 0; parse var t "f~names(" one ") then" t; p = one~lastPos('"'); if one~right(1) \== '"' then iterate; q_ = one~left(p - 1); do w over q_~substr(q_~lastPos('"') + 1)~makeArray(" "); names~put(w); end; end
  if k == "customer" then do w over .EffectsWords~list("tone")~makeArray(" "); names~remove(w); end
  told = .set~new; do p over .EffectsWords~fields(k)[k]~allIndexes; p = p~changeStr("[]", ""); told~put(p~substr(p~lastPos(".") + 1)); end
  call ok "EF24 the fields of" k names~items, names~items > 3 & names~difference(told)~items = 0 & told~difference(names)~items = 0, names~difference(told)~allItems~makeString("L", " ") "/" told~difference(names)~allItems~makeString("L", " "); end
o = .EffectsDoor~words("customer"); call ok "EF24 one question alone", o["said"]["fields"]~items = 1 & o["said"]["examples"]~items = 1 & o["said"]["words"]~items = 4, o["body"]~length; call ok "EF24 an unknown question", .EffectsDoor~words("weather")["status"] = 422
/* EF25 a reply that sells, and nothing said about how */
a = said(q(now, "customer", '{"events":[{"id":"r1","kind":"AGENT_REPLY","tone":{"sass":0,"abruptness":0,"dismissiveness":0,"closure":0},"sells":true}]}')); call ok "EF25 told that three things were not said", a["notSaid"]~items = 3, .RulesSay~json(a)
/* EF23 the mark */
a = said(q(now, "customer", ex["customer"]))["mark"]; b = said(q(now, "customer", ex["customer"]))["mark"]; c = said(q(now, "customer", ex["customer"]~changeStr("84", "85")))["mark"]; call ok "EF23 the same question, the same mark; another, another", a == b & a \== c & a~length = 26 & a~left(2) == "E-", a b c
/* a fault in the log: the place, never the value */
f = .EffectsDoor~faultOf(broken("ZZSECRET")); call ok "EF09 a fault is logged without the value", f~pos("ZZSECRET") = 0 & f~word(1) = 41.1 & f~pos("unit_effects.rex:") > 0, f
say "UNIT" bad "FAIL"; exit bad > 0
sec: procedure expose S now; use arg state, act = "", find = "", rule = "", more = ""; a = .EffectsDoor~ask(now, "security", S~changeStr("%", act)~changeStr("#", state)~changeStr("&", find)~changeStr("!", rule)~changeStr("$", more)); if a["status"] \= 200 then return a["status"]; return a["said"]["status"]
broken: procedure; use arg v; signal on syntax; x = v + 1; return .nil
syntax: return condition("O")
q: procedure; use arg now, k, j; return .EffectsDoor~ask(now, k, j)
said: procedure; use arg a; return .json~new~fromJson(a["body"])
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad += 1; end; return
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
