/* test_clarify_all.rex -- the one tool, through dispatch: units, dates and
 *  words asked together, and ordinary sentences left alone.
 *  Architecture: Tom Dyer. Code and cases: Claude (Opus 5.6), 2026-12-22.
 */
here = filespec("location", .context~package~name)
b = .SlamDecisionBroker~new(here || ".." || .File~separator || "home_concepts.src")
fails = 0; n = 0
/* text | term:kind of each question, commas between, "-" for none | hang_on */
do c over .array~of( -
  "Table the 6/7/2026 proposal for two pints.|pint:measure,date order:date,table:word|CLARIFY", -
  "Meet at 3pm CST on the first floor.|cst:date,first floor:word|CLARIFY", -
  "The bi monthly report weighs 3 pounds.|bi monthly:date|CLARIFY", -
  "The call on Friday 23 December 2026 is about two pints.|pint:measure|CONFLICT", -
  "The train leaves at a quarter past six.|-|", "It takes a quarter of an hour.|-|", "Sales rose last quarter.|-|", "He ate a quarter of the pie.|quarter:measure|CLARIFY", -
  "Unemployment rose by 2% and Jackson said so.|percent change:number|CLARIFY", "Black Jackson and white Jackson had two pints. Jackson paid.|pint:measure,jackson:name|CLARIFY", -
  "Inflation went up from 5% to 7%, up by 3%.|-|CONFLICT", "We sold 1,234 units at £9.99 to 3 shops.|-|", "Pick up Tom Smith at 10:30 and call Ann.|-|", -
  "Set the pod memory: 512m and run it 0 9 13 * 5.|cron days:compute,memory unit:compute|CLARIFY", "In npm use ^1.2.3 with timeout: 30 seconds.|-|", "Allow 10.0.0.0/24 and run '0 9 * * 1' daily.|-|", "Set timeout: 30 for the job on 6/7/2026.|date order:date,timeout unit:compute|CLARIFY", -
  "Please send the report to Anna on 16/7/2026 at 15:00.|-|", "Depart 221610ZDEC26 with 5 litres of water.|-|", -
  "The rope is 5 metres long and the table is by the door.|-|", "Restart the server at 02:00 UTC and tell me when it is up.|-|", -
  "Delete the old backups in March, then run the tests.|-|", "I will be there in a second.|-|", "She came first in the race on 3 May 2025.|-|")
  parse var c text "|" want "|" hang
  a = .directory~new; a["text"] = text
  r = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")
  n = n + 1
  if \r~ok then do; fails = fails + 1; say "FAIL" r~code r~message "|" text; iterate; end
  got = ""
  do x over r~value["clarify"]; got = got || "," || x["term"] || ":" || x["kind"]; end
  got = got~strip("L", ","); if got == "" then got = "-"
  if got \== want | r~value["hang_on"] \== hang | (r~value["caveats"]~makeString("L", ";"))~pos("failed") > 0 then do
    fails = fails + 1; say "FAIL asked" got "want" want "| hang_on" r~value["hang_on"] "|" text "|" r~value["caveats"]~makeString("L", ";")
  end
end
/* the four steps, end to end */
a = .directory~new; a["text"] = "Table the 6/7/2026 proposal for two pints."
a["responses"] = '{"pint":"imperial","date order":"day_month"}'
v = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")~value
n = n + 1; if v["clarify"]~items \= 1 | v["dates"][1]["date"] \== "2026-07-06" then do; fails = fails + 1; say "FAIL two answers given, one still open"; end
a["responses"] = '{"pint":"imperial","date order":"day_month","table":"discuss"}'
v = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")~value
n = n + 1; if v["hang_on"] \== "" | v["clarified"]~pos("table = discuss") = 0 | v["computed"] \== "" then do; fails = fails + 1; say "FAIL all answered:" v["hang_on"] v["clarified"] v["computed"]; end
/* a number in another form reaches the reader that computes; a guess never does */
do c over .array~of("n_times|125", "n_plus_1|150")
  parse var c key "|" want
  a = .directory~new; a["text"] = "Jackson has 5 times more coins than Williams. Williams has 25 coins. How many coins does Jackson have?"
  v = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")~value
  n = n + 1; if v["hang_on"] \== "CLARIFY" | v["computed"] \== "" then do; fails = fails + 1; say "FAIL times more was not asked:" v["computed"]; end
  a["responses"] = '{"times more":"' || key || '"}'
  v = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")~value
  n = n + 1; if v["computed"]~string \== want then do; fails = fails + 1; say "FAIL times more" key "computed" v["computed"] "want" want v["note"]; end
end
/* v0.21: these came back computed, and wrong, in v0.20 */
do t over .array~of("James has 28 marbles. He puts them into 4 bags. He puts the same number in each bag. He then gives one bag away. How many marbles does James have left?", -
  "Herbert is 10 years younger than Kris. If Kris is 24 years old now, how old will Herbert be next year?", -
  "Sam is twice as old as Sue. Sue is 9. What will be their total age in 3 years?", -
  "In Sam's collection, there are ten more black pens than blue pens and twice as many blue pens as pencils. There are also eight pencils and two fewer red pens than pencils. How many pens in all are there in Sam's collection?", -
  "While shopping, Greg spent 300$ on a shirt and shoes. If Greg spent 9 more than twice as much on shoes as he did a shirt, how much did Greg spend on a shirt?", -
  "Snap, Crackle, and Pop spend $150 on cereal. Snap spends twice as much as Crackle. Crackle spends 3 times as much as Pop. How much did Pop spend?", -
  "Elizabeth takes 30 minutes to climb the hill. Tom takes four times as long as Elizabeth. How many hours does Tom take?", -
  "Sean has 4 dollars more than half as much money as Fritz. Rick has 3 times as much money as Sean. If Fritz has 40 dollars, how much money do Rick and Sean have?", -
  "Randy had $3,000. Smith gave him another $200. Randy then gave Sally $1,200 and kept the rest. How much was left?", -
  "Marlon has a gift card for $200. He spent half of it on Monday and one-fourth of the remainder on Tuesday. How much was left on his gift card?")
  a = .directory~new; a["text"] = t
  v = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")~value
  n = n + 1; if v["computed"] \== "" then do; fails = fails + 1; say "FAIL a value is given for text not read:" v["computed"] v["computed_by"] "|" t; end
end
/* computed: from the right reader */
do c over .array~of("What is the date 10 days after 22 December 2026?|2027-01-01", "Jar A has 28 marbles. Jar B has 12 more marbles than jar A. How many marbles are there altogether?|68")
  parse var c text "|" want
  a = .directory~new; a["text"] = text
  v = b~dispatch("SLAMCLARIFY.ALL", a, "test-principal")~value
  n = n + 1; if v["computed"]~string \== want then do; fails = fails + 1; say "FAIL computed" v["computed"] "want" want "|" v["hang_on"] v["note"]; end
end
n = n + 1; if .SlamDecisionBroker~operation("clarify") \== "SLAMCLARIFY.ALL" then do; fails = fails + 1; say "FAIL the tool name"; end
n = n + 1; if b~dispatch("SLAMCLARIFY.ALL", a, "")~code \== "UNAUTHENTICATED" then do; fails = fails + 1; say "FAIL no principal"; end
if fails = 0 then say "PASS test_clarify_all:" n "checks"; else say "FAIL test_clarify_all:" fails "of" n
exit (fails > 0)
::requires "SlamDecisionMcp.cls"
