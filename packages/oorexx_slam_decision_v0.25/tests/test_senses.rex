/* test_senses.rex -- words that tell two readers two different things, each
 *  beside a use that must not ask. text | what is asked, "-" for nothing |
 *  what must be settled, if anything.
 *  Architecture: Tom Dyer. Code and cases: Claude (Opus 5.6), 2026-12-22.
 */
g = .SenseReader~new
fails = 0; n = 0
do c over .array~of( -
  "Table the proposal at the meeting.|table|", "We are tabling the proposal at the meeting.|table|", "The motion was tabled.|table|", -
  "Put the proposal on the table.|-|", "Book a table for six.|-|", "The report has a table of results.|-|", "The proposal is in the table below.|-|", -
  "In the House of Lords the amendment was tabled.|-|table = discuss", "The US Senate tabled the bill.|-|table = postpone", "Let us table the motion.|table|", -
  "The UK and US teams tabled the motion.|table|", -
  "It is a moot point.|moot|", "The board will sanction the deal.|sanction|", "They imposed sanctions on the firm.|-|sanction = penalise", -
  "This was an oversight.|-|oversight = mistake", "The board has oversight of the project.|-|oversight = supervision", "It happened through oversight.|oversight|", -
  "Wednesday's meeting has been moved forward two days.|move forward|", "The army moved forward.|-|", "The meeting was brought forward.|-|", -
  "The server room is on the first floor.|first floor|", "In the London office it is on the first floor of the UK building.|-|first floor = above_ground", -
  "The service will be down momentarily.|momentarily|")
  parse var c text "|" want "|" settled
  d = g~clarify(text); got = ""
  do x over d["clarify"]; got = got || "," || x["term"]; end
  got = got~strip("L", ","); if got == "" then got = "-"
  n = n + 1
  do x over d["clarify"]
    if x["choices"]~items < 2 then do; fails = fails + 1; say "FAIL" x["term"] "is asked with" x["choices"]~items "choice(s)"; end
  end
  if got \== want | (settled \== "" & d["clarified"]~pos(settled) = 0) then do; fails = fails + 1; say "FAIL asked" got "want" want "| settled" d["clarified"] "|" text; end
end
r = .directory~new; r["table"] = "postpone"
d = g~clarify("Table the proposal at the meeting.", r)
n = n + 1; if d["hang_on"] \== "" | d["clarified"]~pos("table = postpone") = 0 then do; fails = fails + 1; say "FAIL a response was not taken"; end
if fails = 0 then say "PASS test_senses:" n "checks"; else say "FAIL test_senses:" fails "of" n
exit (fails > 0)
::requires "SenseReader.cls"
