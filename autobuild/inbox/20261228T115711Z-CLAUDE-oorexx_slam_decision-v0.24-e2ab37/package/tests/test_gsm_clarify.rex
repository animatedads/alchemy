/* test_gsm_clarify.rex -- Question, Clarify, Response, Answer.
 *  Architecture: Tom Dyer (22 December 2026: questions with units that are
 *  not proper SI values are served only in those four steps).
 *  Code and cases: Claude (Fable 5.2), 2026-12-22.
 */
fails = 0; n = 0
g = .GsmTyped~new
opts = .array~of("5", "7", "3", "10.5")
/* 1. Question -> Clarify: nothing is picked, the question and choices come back */
d = g~decide("Ann ran 3 miles on Monday and 2 miles on Tuesday. How many miles did she run?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "miles on land: the statute mile, answered at once"
q = "A ship sailed 3 miles on Monday and 2 miles on Tuesday. How many miles did it sail?"
d = g~decide(q, opts)
call check d["pick"] = 0 & d["hang_on"] == "CLARIFY", "miles at sea: no answer before the clarification"
call check d["clarify"][1]["term"] == "mile" & d["clarify"][1]["choices"]~items = 2, "miles at sea: statute or nautical"
d = g~decide("A plane flew 3 miles and then 2 miles. How many miles did it fly?", opts)
call check d["hang_on"] == "CLARIFY", "miles in flight: asked"
d = g~decide("A ship sailed 3 nm on Monday and 2 nm on Tuesday. How many nm did it sail?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "nm: no clarification"
/* 2. Response -> Answer */
r = .directory~new; r["mile"] = "statute"
d = g~decide(q, opts, r)
call check d["pick"] = 1 & d["clarified"]~pos("mile = statute") > 0, "miles: answered after the response, and says what was settled"
/* a response that is not one of the choices is asked again */
r["mile"] = "roman"
d = g~decide(q, opts, r)
call check d["pick"] = 0 & d["hang_on"] == "CLARIFY", "miles: a response outside the choices is asked again"
/* two things to clarify come back together */
q2 = "A recipe needs 2 cups of milk and 3 pints of stock for 4 people. How many cups of milk for 8 people?"
d = g~decide(q2, opts)
call check d["clarify"]~items = 2, "cups and pints: both questions at once"
/* foot, inch, yard, chain are defined: no clarification */
q3 = "A rope is 12 feet long. Sam cuts off 5 feet. How many feet are left?"
d = g~decide(q3, opts)
call check d["pick"] = 2 & d["hang_on"] == "", "feet: defined, answered at once"
d = g~decide("A field is 3 chains long and another is 2 chains long. How many chains is that?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "chain: defined, answered at once"
/* ... unless the word may be part of a name: then that is what is asked */
q5 = "Tim went to 3 yard sales on Saturday and 2 yard sales on Sunday. How many yard sales did he go to?"
d = g~decide(q5, opts)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["choices"][1]["key"] == "unit", "yard sales: asks whether yard is a unit of measurement"
r = .directory~new; r["yard"] = "thing"
d = g~decide(q5, opts, r)
call check d["hang_on"] == "" & d["clarified"]~pos("yard = thing") > 0, "yard sales: settled as a thing, no further question"
/* cup: the whole lot of options, and fl oz apart from oz */
d = g~decide("A recipe needs 2 cups of flour and 1 cup of sugar. How many cups is that?", opts)
call check d["clarify"][1]["choices"]~items = 7, "cup: seven choices"
d = g~decide("A bottle holds 3 fl oz and a jar holds 2 fl oz. How many fl oz is that?", opts)
call check d["clarify"][1]["term"] == "fl oz" & d["clarify"][1]["choices"]~items = 2, "fl oz: US or imperial"
/* an unknown concept: the response is a number */
q4 = "A witch sold half a devil's dozen of rolls in the morning and 4 rolls in the afternoon. How many rolls did she sell?"
d = g~decide(q4, opts)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["term"] == "devil dozen", "devil's dozen: asks how many"
r = .directory~new; r["devil dozen"] = 13
d = .GsmTyped~new~decide(q4, opts, r)
call check d["pick"] = 4, "devil's dozen: 13 given, 10.5 answered"
/* quarter: a fourth, a coin, or a quarter-hundredweight (US or imperial) */
qq = "Ann had 12 eggs and used a quarter of them. How many eggs did she use?"
d = g~decide(qq, opts)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["choices"]~items = 9, "quarter: nine choices"
r = .directory~new; r["quarter"] = "fourth"
d = g~decide(qq, opts, r)
call check d["pick"] = 3, "quarter as a fourth: 3 eggs"
qc = "Ben has 5 quarters and 1 dollar. How many dollars does he have?"
r = .directory~new; r["quarter"] = "coin"
d = g~decide(qc, .array~of("6", "2.25", "5", "9"), r)
call check d["pick"] = 2, "quarter as a coin: 2.25 dollars"
qw = "A sack weighs 2 quarters and a box weighs 10 pounds. How many pounds do they weigh together?"
r = .directory~new; r["quarter"] = "cwt_uk"; r["pound"] = "weight"
d = g~decide(qw, .array~of("60", "66", "12", "20"), r)
call check d["pick"] = 2, "quarter as an imperial quarter-hundredweight: 66 pounds"
r["quarter"] = "cwt_us"
d = g~decide(qw, .array~of("60", "66", "12", "20"), r)
call check d["pick"] = 1, "quarter as a US quarter-hundredweight: 60 pounds"
/* pound: weight or currency; ounce: asked only where a metal is named */
ql = "Tom had 90" || "C2A3"x || " of LLM, he had it work on 1.6 million lines of code. How much of it is worth its weight in gold?"
d = g~decide(ql, opts)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["term"] == "pound" & d["clarify"][1]["choices"]~items = 3, "90 pound-sign of LLM: weight, currency, or (gold is named) troy"
r = .directory~new; r["pound"] = "currency"
d = g~decide(ql, opts, r)
call check d["pick"] = 0 & d["hang_on"] == "", "90 pound-sign of LLM: once settled, still no sound calculation, so no answer"
qo = "A bag holds 3 ounces of flour and a jar holds 2 ounces of flour. How many ounces is that?"
d = g~decide(qo, .array~of("5", "7", "9", "11"))
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["choices"]~items = 3, "ounces: weight, US fluid or imperial fluid"
r = .directory~new; r["ounce"] = "fluid_imperial"
d = g~decide(qo, .array~of("5", "7", "9", "11"), r)
call check d["pick"] = 1 & d["clarified"]~pos("fluid_imperial") > 0, "ounces: answered once settled"
d = g~decide("A ring has 3 ounces of gold and a chain has 2 ounces of gold. How many ounces is that?", .array~of("5", "7", "9", "11"))
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["choices"]~items = 4, "ounces of gold: troy is offered as well"
d = g~decide("Sam paid " || "C2A3"x || "3 for a book and " || "C2A3"x || "2 for a bag. How much did he pay?", .array~of("5", "7", "9", "11"))
call check d["pick"] = 1 & d["hang_on"] == "", "pound sign before a number: money, answered at once"
/* two currencies: the rate is asked for, in a stated direction, never supplied */
q2c = "Sam has " || "C2A3"x || "3 and $2. How many dollars does he have?"
d = g~decide(q2c, .array~of("5", "5.9", "9", "11"))
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["term"] == "gbp_usd" & d["clarify"][1]["question"]~pos("1 GBP = how many USD") > 0, "two currencies: asks 1 GBP = how many USD"
r = .directory~new; r["gbp_usd"] = "1.3"
d = g~decide(q2c, .array~of("5", "5.9", "9", "11"), r)
call check d["pick"] = 2, "two currencies: 3 x 1.3 + 2 = 5.9 dollars at the rate given"
/* Tom Dyer's sentence, 22 December 2026, and its readings */
junk = "I had 90 pounds and a quarter of junk. The yard paid " || "E282AC"x || "1 per kg. How much did I have?"
jo = .array~of("53.52", "52.16", "118.4", "12.70")
d = g~decide(junk, jo)
call check d["clarify"]~items = 2, "junk: first the units (pound, quarter), and nothing else yet"
r = .directory~new; r["pound"] = "weight"; r["quarter"] = "cwt_uk"
d = g~decide(junk, jo, r)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["term"] == "how much", "junk: then how much of what"
r["how much"] = "money_eur"
d = g~decide(junk, jo, r)
call check d["pick"] = 1 & d["hang_on"] == "", "junk as weight, imperial quarter, paid in euros: 53.52, and no rate asked"
r["quarter"] = "cwt_us"
d = g~decide(junk, jo, r)
call check d["pick"] = 2, "junk as weight, US quarter: 52.16"
/* pounds as money, the quarter as junk: a rate is needed, and only then asked */
r = .directory~new; r["pound"] = "currency"; r["quarter"] = "cwt_uk"; r["how much"] = "money_gbp"
d = g~decide(junk, .array~of("100", "101.4317", "12.7", "90"), r)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["term"] == "eur_gbp", "junk, pounds as money: asks 1 EUR = how many GBP"
r["eur_gbp"] = "0.9"
d = g~decide(junk, .array~of("100", "101.43", "12.7", "90"), r)
call check d["pick"] = 2, "junk, pounds as money: 90 + 12.7005864 x 0.9 = 101.43 pounds"
call check d["caveats"]~items = 1 & d["caveats"][1]~pos("no source or date stated") > 0, "a rate with no source: the answer says so"
r["eur_gbp_source"] = "Bank of England"; r["eur_gbp_date"] = "2026-12-21"
d = g~decide(junk, .array~of("100", "101.43", "12.7", "90"), r)
call check d["pick"] = 2 & d["caveats"][1]~pos("rate from Bank of England on 2026-12-21") > 0, "a rate with source and date: the answer carries the caveat"
/* the junk valued in money, its weight asked: two rates, both asked together */
r = .directory~new; r["pound"] = "currency"; r["quarter"] = "coin"; r["how much"] = "weight"
d = g~decide(junk, .array~of("105.53", "90.25", "12.70", "53.52"), r)
call check d["clarify"]~items = 2, "junk valued in pounds and a coin: two rates asked"
r["gbp_eur"] = "1.17"; r["usd_eur"] = "0.92"
d = g~decide(junk, .array~of("105.53", "90.25", "12.70", "53.52"), r)
call check d["pick"] = 1 & d["caveats"]~items = 2, "(90 x 1.17 + 0.25 x 0.92) / 1 = 105.53 kg, two caveats"
/* clarified on first submission: only what is left open is asked */
d = g~decide("A jug holds 3 imperial pints and a pan holds 2 imperial pints. How many pints is that?", opts)
call check d["pick"] = 1 & d["hang_on"] == "" & d["clarified"]~pos("pint = imperial (as written)") > 0, "imperial pints: said in the question, answered at once"
d = g~decide("A jug holds 3 US pints and a pan holds 2 US pints. How many pints is that?", opts)
call check d["hang_on"] == "CLARIFY" & d["clarify"][1]["choices"]~items = 2, "US pints: only liquid or dry is left to ask"
d = g~decide("A ring has 3 troy ounces of gold and a chain has 2 troy ounces of gold. How many ounces is that?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "troy ounces: said, answered at once"
d = g~decide("A dog weighs 3 pounds and a cat weighs 2 pounds. How many pounds is that?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "weighs 3 pounds: a weight, answered at once"
d = g~decide("A ship sailed 3 nautical miles and then 2 nautical miles. How many nautical miles did it sail?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "nautical miles: said, answered at once"
r = .directory~new; r["cup"] = "metric"
d = g~decide("A recipe needs 2 cups of milk and 3 pints of stock for 4 people. How many cups of milk for 8 people?", opts, r)
call check d["hang_on"] == "CLARIFY" & d["clarify"]~items = 1 & d["clarify"][1]["term"] == "pint", "cup given with the question: only the pint is asked"
/* one word, three measures: each place the word stands is read by itself */
d = g~decide("I had a pint in London, a pint in Adelaide, and a pint in New York. How much did I drink?", .array~of("1.47", "1.70", "1.42", "3"))
call check d["pick"] = 1 & d["hang_on"] == "", "three pints: 0.568 + 0.425 + 0.473 = 1.47 litres, nothing asked"
d = g~decide("I had a pint in London, a pint in Adelaide, and a pint in Lagos. How much did I drink?", .array~of("1.47", "1.70", "1.42", "3"))
call check d["hang_on"] == "CLARIFY" & d["clarify"]~items = 1 & d["clarify"][1]["term"] == "pint", "a pint in a place not known: that one is asked"
d = g~decide("I had a pint in Sydney and a pint in Adelaide. How much did I drink?", .array~of("0.995", "0.85", "1.14", "3"))
call check d["pick"] = 1, "Sydney 570 ml and Adelaide 425 ml: 0.995 litres"
d = g~decide("Mum used 2 Australian tablespoons of rum and 1 Australian tablespoon of brandy. How many ml is that?", .array~of("60", "45", "44.4", "3"))
call check d["pick"] = 1 & d["hang_on"] == "", "Australian tablespoons: 20 ml each, 60 ml, nothing asked"
/* ChatGPT's riddle, 22 December 2026: three units to settle, then subtraction */
rum = "Mum is Australian, Dad is British, and the Christmas pudding is in America. Mum says to pour half a tablespoon of rum into each of three puddings, then says she has poured a dram already. The bottle originally held one pint. How much rum remains?"
ro = .array~of("0.44730", "0.53471", "0.54221", "0.43948")
d = g~decide(rum, ro)
call check d["clarify"]~items = 3, "rum: tablespoon, dram and pint are asked"
r = .directory~new; r["tablespoon"] = "us"; r["dram"] = "fluid_us"; r["pint"] = "us_liquid"
d = g~decide(rum, ro, r)
call check d["pick"] = 1, "rum, all American: 447.30 ml remains"
r = .directory~new; r["tablespoon"] = "australian"; r["dram"] = "fluid_imperial"; r["pint"] = "imperial"
d = g~decide(rum, ro, r)
call check d["pick"] = 2, "rum, British bottle, Australian spoon, imperial dram: 534.71 ml remains"
r = .directory~new; r["tablespoon"] = "australian"; r["dram"] = "fluid_us"; r["pint"] = "us_liquid"
d = g~decide(rum, ro, r)
call check d["pick"] = 4, "rum, American bottle, Australian spoon: 439.48 ml remains"
/* Tom Dyer's crash, 22 December 2026: m beside mph is asked; m alone is the metre */
crash = "I was exhausted. I travelled 200m at 30mph before the crash happened. It left a 3 inch gash on my bumper. How long was I driving?"
co = .array~of("6.67", "0.0041", "3.33", "200")
d = g~decide(crash, co)
call check d["hang_on"] == "CLARIFY" & d["clarify"]~items = 1 & d["clarify"][1]["term"] == "m" & d["clarify"][1]["choices"]~items = 3, "200m at 30mph: metres, miles or minutes is asked, and nothing else"
r = .directory~new; r["m"] = "mile"
d = g~decide(crash, co, r)
call check d["pick"] = 1, "200 miles at 30 mph: 6.67 hours"
r["m"] = "metre"
d = g~decide(crash, .array~of("6.67", "0.0041", "3.33", "200"), r)
call check d["pick"] = 2, "200 metres at 30 mph: 0.0041 hours (14.9 seconds)"
r["m"] = "minute"
d = g~decide("I travelled 200m at 30mph before the crash happened. How far did I travel?", .array~of("100", "6000", "6.67", "230"), r)
call check d["pick"] = 1, "200 minutes at 30 mph: 100 miles"
d = g~decide("A pool is 25m long and Sam swims 4 lengths. How many m does he swim?", .array~of("100", "29", "21", "6.25"))
call check d["pick"] = 1 & d["hang_on"] == "", "25m in an SI problem: the metre, nothing asked"
/* SI and plain counts need no clarification */
d = g~decide("Ann ran 3 kilometers on Monday and 2 kilometers on Tuesday. How many kilometers did she run?", opts)
call check d["pick"] = 1 & d["hang_on"] == "", "kilometres: answered at once"
if fails = 0 then say "PASS test_gsm_clarify:" n "checks"
else say "FAIL test_gsm_clarify:" fails "of" n
exit (fails > 0)

check: procedure expose fails n
  use arg ok, what
  n = n + 1
  if \ok then do; fails = fails + 1; say "FAIL" what; end
  return

::requires "GsmTyped.cls"
