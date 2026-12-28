/* test_work.rex -- WC01 to WC07 of tests/work_expected.txt: the facts about the work of an answer.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. Rule: Tom Dyer, 23 December 2026, 12:33 (REQ-00014255).
 */
here = filespec("location", .context~package~name); pkg = here || "../"; fails = 0; n = 0; lf = "0a"x
row = .json~new~fromJson(linein(pkg || "tests/fixtures/dev_row.json")); js = .json~new
b = .SlamDecisionBroker~new(pkg || "home_concepts.src"); b2 = .SlamDecisionBroker~new(pkg || "home_concepts.src")
two = '"q":{"instructions":"Pick","criteria":{"a":"7","b":"8"}}'
c = .array~new        /* label, operation, arguments, work as name=value in order of name */
c~append(.array~of("json", "SLAMREPAIR.FIX", '{"format":"json","text":"{a:1,}"}', "bytes=6 edits=2 format=json operation=repair.fix outcome=DONE"))
c~append(.array~of("json refused", "SLAMREPAIR.FIX", '{"format":"xml","text":"no markup"}', "bytes=9 edits=2 format=xml operation=repair.fix outcome=REFUSED"))
c~append(.array~of("clarify", "SLAMCLARIFY.ALL", '{"text":"Buy 3 pints on 6/7/2026"}', "asked=2 bytes=23 computed=0 operation=clarify outcome=CLARIFY settled=0"))
c~append(.array~of("measure", "SLAMMEASURE.CLARIFY", '{"text":"Ann ran 3 miles on Monday and 2 miles on Tuesday. How many miles did she run?"}', "asked=0 bytes=77 computed=0 operation=measure.clarify outcome=DONE settled=0"))
c~append(.array~of("computed", "SLAMCLARIFY.ALL", '{"text":"What date is 10 days after 2026-12-28?"}', "asked=0 bytes=38 computed=1 operation=clarify outcome=DONE settled=0"))
c~append(.array~of("date", "SLAMDATE.CLARIFY", '{"text":"Meet on 6/7/2026"}', "asked=1 bytes=16 computed=0 operation=date.clarify outcome=CLARIFY settled=0"))
c~append(.array~of("nobody reads it", "SLAMDECISION.DECIDE", '{"state":{"text":"The sky is green."},"questions":{' || two || '}}', "answered=0 bytes=50 model=slam-decision operation=decision.decide options=2 outcome=OUTSIDE questions=1 sector=none"))
c~append(.array~of("wrong sector", "SLAMDECISION.DECIDE", '{"model":"slam-decision-home","state":{"text":"The sky is green."},"questions":{' || two || '}}', "answered=0 bytes=50 model=slam-decision-home operation=decision.decide options=2 outcome=OUTSIDE questions=1 sector=none"))
do x over c
  r = b~dispatch(x[2], js~fromJson(x[3]), "p"); s = "failed" r~code
  if r~ok then s = flat(r~value["work"])
  call check s == x[4], x[1] || ":" s "want" x[4]
  if r~ok then call check s == flat(b2~dispatch(x[2], js~fromJson(x[3]), "q")~value["work"]), x[1] || ": the same call, the same work"
end
/* the board's home row: object, the same object again, JSON text, JSON text with other spacing */
a = .directory~new; a["state"] = row["state"]; a["questions"] = row["questions"]; w1 = flat(b~dispatch("SLAMDECISION.DECIDE", a, "p")~value["work"])
call check w1~pos("sector=home") > 0 & w1~pos("outcome=DONE") > 0 & w1~pos("answered=" || row["questions"]~items "bytes=") > 0, "home:" w1
call check flat(b~dispatch("SLAMDECISION.DECIDE", a, "p")~value["work"]) == w1, "the same object twice"
t = .directory~new; t["state"] = js~toJson(row["state"]); t["questions"] = js~toJson(row["questions"])~changeStr('":', '"  :  '); call check flat(b~dispatch("SLAMDECISION.DECIDE", t, "p")~value["work"]) == w1, "as JSON text"
t["state"] = " " || js~toJson(row["state"])~changeStr('":', '" :') || "   "; t["questions"] = js~toJson(row["questions"]); call check flat(b~dispatch("SLAMDECISION.DECIDE", t, "p")~value["work"]) == w1, "with other spacing"
/* a question without instructions: the caller's object is not changed, and counts the same twice */
q = js~fromJson('{"state":{"question":"What is 3 plus 4?"},"questions":{"q":{"criteria":{"a":"7","b":"8"}}}}'); s = flat(b~dispatch("SLAMDECISION.DECIDE", q, "p")~value["work"])
call check \q["questions"]["q"]~hasIndex("instructions"), "the caller's object stays as it was"; call check flat(b~dispatch("SLAMDECISION.DECIDE", q, "p")~value["work"]) == s, "and counts the same again"
/* each sector names itself, and sector is not left in the answer */
do x over .array~of('shell#{"context":"Debian 12 with bash.","request":"echo hi","question":"What does it print to stdout?"}#{"a":"\u0027hi\\n\u0027","b":"\u0027ho\\n\u0027"}', 'dates#{"question":"What date is 10 days after 2026-12-28?"}#{"a":"2027-01-07","b":"2027-01-08"}', 'measures#{"question":"Jar A has 28 marbles. Jar B has 12 more marbles than jar A. Jar C has twice as many marbles as jar B. How many marbles are there altogether?"}#{"a":"148","b":"168","c":"80","d":"124"}', 'engineering#{"question":"A resistor of 0.00011 MOhm has 3500 mV across it. Find the current. If calculable, give the answer to 3 significant figures."}#{"a":"0.0318 A","b":"0.0414 A"}')
  parse var x sec "#" st "#" crit; a = js~fromJson('{"state":' || st || ',"questions":{"q":{"instructions":"Pick","criteria":' || crit || '}}}'); r = b~dispatch("SLAMDECISION.DECIDE", a, "p")
  call check r~ok, sec "answers"; if \r~ok then iterate
  w = flat(r~value["work"]); call check w~pos("answered=1 ") > 0 & w~pos("outcome=DONE") > 0 & w~pos("sector=" || sec) > 0, sec || ":" w; call check \r~value~hasIndex("sector"), sec "leaves no sector in the answer"
end
/* not carried out: no answer, so no work */
do x over .array~of('SLAMREPAIR.FIX#{"format":"cobol?","text":"x"}#p', 'SLAMDECISION.DECIDE#{"model":"nonesuch","state":{"a":"b"},"questions":{' || two || '}}#p', 'SLAMCLARIFY.ALL#{}#p', 'SLAMCLARIFY.ALL#{"text":"a pint"}#')
  parse var x op "#" j "#" who; r = b~dispatch(op, js~fromJson(j), who); call check \r~ok, "refused:" op j; v = r~value; if v~isA(.Directory) then call check \v~hasIndex("work"), "no work:" op
end
if fails = 0 then say "PASS test_work:" n "checks"; else say "FAIL test_work:" fails "of" n
exit (fails > 0)
flat: procedure
  use arg w; s = ""
  do k over w~allIndexes~sort; if \w[k]~isA(.String) then s = s k || "=NOT-FLAT"; else s = s k || "=" || w[k]; end
  return s~strip
check: procedure expose fails n
  use arg ok, what; n = n + 1; if \ok then do; fails = fails + 1; say "FAIL" what; end; return
::requires "SlamDecisionMcp.cls"
