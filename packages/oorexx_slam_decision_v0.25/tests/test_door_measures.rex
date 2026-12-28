/* test_door_measures.rex -- Question, Clarify, Response, Answer at the door.
 *  Architecture: Tom Dyer (22 December 2026: questions with units that are
 *  not proper SI values are served only in those four steps; units stated
 *  with the first call are not asked about again).
 *  Code and cases: Claude (Fable 5.2), 2026-12-22.
 *  Both doors are driven as a caller drives them, through dispatch:
 *    decision.decide with model slam-decision-measures (options given), and
 *    measure.clarify (no options: for a model that only needs to ask).
 */
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
fails = 0; n = 0
b = .SlamDecisionBroker~new(pkg || "home_concepts.src")
who = "test-principal"

/* ---- decision.decide ---- */
q = "I had a pint in the pub and then another 2 pints at home. How many pints did I drink?"
r = decide(b, q, .nil, "a=1 b=2 c=3 d=4")
call check r~ok, "decide answers"
v = r~value
call check v["hang_on"] == "CLARIFY", "1 Question: hang_on is CLARIFY, nothing answered"
call check v["clarify"]~items = 1 & v["clarify"][1]["term"] == "pint", "2 Clarify: the pint is asked about"
call check v["clarify"][1]["choices"]~items = 6, "2 Clarify: six pints to choose from"
call check v["answers"]["q1"]["hang_on"] == "CLARIFY", "the answer itself carries CLARIFY"
tot = 0
do k over v["answers"]["q1"]["probabilities"]~allIndexes; tot = tot + v["answers"]["q1"]["probabilities"][k]; end
call check abs(tot - 1) < 0.000001, "probabilities still sum to 1"
resp = .directory~new; resp["pint"] = "imperial"
r = decide(b, "A jug holds 3 pints and a pan holds 2 pints. How many pints is that?", resp, "a=11 b=5 c=7 d=9")
v = r~value
call check v["hang_on"] \== "CLARIFY" & v["answers"]["q1"]["choice"] == "b", "3 Response, 4 Answer: with the pint given, 5"
/* a response that is not one of the choices: asked again */
resp = .directory~new; resp["pint"] = "roman"
r = decide(b, "A jug holds 3 pints and a pan holds 2 pints. How many pints is that?", resp, "a=11 b=5 c=7 d=9")
call check r~value["hang_on"] == "CLARIFY", "a response outside the choices is asked again"
/* stated in the wording: no question */
r = decide(b, "A jug holds 3 imperial pints and a pan holds 2 imperial pints. How many pints is that?", .nil, "a=11 b=5 c=7 d=9")
call check r~value["hang_on"] \== "CLARIFY" & r~value["answers"]["q1"]["choice"] == "b", "units stated in the question: answered at once"
/* computed by relations: SURE; and a computed value that is not offered: CONFLICT */
rel = "Jar A has 28 marbles. Jar B has 12 more marbles than jar A. Jar C has twice as many marbles as jar B. How many marbles are there altogether?"
r = decide(b, rel, .nil, "a=148 b=168 c=80 d=124")
a = r~value["answers"]["q1"]
call check a["choice"] == "a" & a["probabilities"]["a"] > 0.9 & r~value["hang_on"] == "", "relations: computed, given as sure"
r = decide(b, rel, .nil, "a=147 b=168 c=80 d=124")
call check r~value["hang_on"] == "CONFLICT" & r~value["answers"]["q1"]["evidence"]~pos("148") > 0, "the computed value is not among the options: CONFLICT, and it says 148"
/* an exchange rate is asked for, never supplied; the answer carries the caveat */
fx = "Sam has " || "C2A3"x || "3 and $2. How many dollars does he have?"
r = decide(b, fx, .nil, "a=5 b=5.9 c=6 d=9")
call check r~value["hang_on"] == "CLARIFY" & r~value["clarify"][1]["term"] == "gbp_usd", "two currencies: the rate is asked for"
resp = .directory~new; resp["gbp_usd"] = "1.3"; resp["gbp_usd_source"] = "test rate"; resp["gbp_usd_date"] = "2026-12-22"
r = decide(b, fx, resp, "a=5 b=5.9 c=6 d=9")
ev = r~value["evidence"]~makeString("L", " | ")
call check r~value["answers"]["q1"]["choice"] == "b" & ev~pos("rate from test rate on 2026-12-22") > 0, "with the rate: 5.9, and the caveat names the source and the day"
/* another sector does not read it */
r = decideModel(b, rel, "slam-decision-python", "a=148 b=168 c=80 d=124")
call check r~value["hang_on"] == "OUTSIDE", "the Python sector answers OUTSIDE for a word problem"

/* ---- measure.clarify ---- */
args = .directory~new
args["text"] = "Mum said to give the kid a tablespoon of rum for the pudding."
r = b~dispatch("SLAMMEASURE.CLARIFY", args, who)
call check r~ok & r~value["hang_on"] == "CLARIFY" & r~value["clarify"][1]["term"] == "tablespoon", "measure.clarify: asks which tablespoon though nothing is to be calculated"
args["text"] = "I travelled 200m at 30mph before the crash happened."
r = b~dispatch("SLAMMEASURE.CLARIFY", args, who)
call check r~value["clarify"]~items = 1 & r~value["clarify"][1]["choices"]~items = 3, "measure.clarify: 200m at 30mph, metres, miles or minutes"
args["text"] = "The rope is 5 metres long and weighs 2 kilograms."
r = b~dispatch("SLAMMEASURE.CLARIFY", args, who)
call check r~value["hang_on"] == "" & r~value["clarify"]~items = 0, "measure.clarify: SI units, nothing to ask"
args["text"] = rel
r = b~dispatch("SLAMMEASURE.CLARIFY", args, who)
call check r~value["computed"] = 148, "measure.clarify: a value that can be computed is given, with no options"
args["text"] = "I had 90 pounds and a quarter of junk."
args["responses"] = '{"pound":"weight"}'
r = b~dispatch("SLAMMEASURE.CLARIFY", args, who)
call check r~value["clarify"]~items = 1 & r~value["clarify"][1]["term"] == "quarter", "measure.clarify: responses as JSON text; only the quarter is still asked"
call check \b~dispatch("SLAMMEASURE.CLARIFY", .directory~new, who)~ok, "measure.clarify: no text is refused"
call check b~dispatch("SLAMMEASURE.CLARIFY", args, "")~code == "UNAUTHENTICATED", "measure.clarify: no principal is refused"
call check .SlamDecisionBroker~operation("measure.clarify") == "SLAMMEASURE.CLARIFY", "the tool name maps to its operation"

/* ---- the dates sector and date.clarify (Claude (Opus 5.6)) ---- */
dq = "What day of the week is 6/7/2026?"
r = decideModel(b, dq, "slam-decision-dates", "a=Monday b=Sunday c=Friday")
call check r~value["hang_on"] == "CLARIFY" & r~value["clarify"][1]["term"] == "date order", "dates: 6/7/2026 is asked about"
resp = .directory~new; resp["date order"] = "day_month"
r = decideModel(b, dq, "slam-decision-dates", "a=Monday b=Sunday c=Friday", resp)
call check r~value["answers"]["q1"]["choice"] == "a" & r~value["hang_on"] == "", "dates: day first, 6 July 2026 is a Monday"
r = decideModel(b, dq, "slam-decision", "a=Monday b=Sunday c=Friday", resp)
call check r~value["answers"]["q1"]["choice"] == "a", "dates: the plain model name routes a date question here"
r = decideModel(b, "What is the date 10 days after 2026-12-22?", "slam-decision-dates", "a=2027-01-02 b=2026-12-31")
call check r~value["hang_on"] == "CONFLICT" & r~value["answers"]["q1"]["evidence"]~pos("2027-01-01") > 0, "dates: the computed date is not offered: CONFLICT, and it is named"
r = decide(b, "What day of the week is 6 July 2026?", .nil, "a=Monday b=Sunday")
call check r~value["hang_on"] == "OUTSIDE", "dates: the measures sector says OUTSIDE"
args = .directory~new; args["text"] = "The call is on Friday 23 December 2026."
r = b~dispatch("SLAMDATE.CLARIFY", args, who)
call check r~value["hang_on"] == "CONFLICT" & r~value["note"]~pos("Wednesday") > 0, "date.clarify: a wrong weekday is a CONFLICT and the right one is named"
args["text"] = "Today is 23 December 2026. Let us meet next Friday at 3pm CST."
r = b~dispatch("SLAMDATE.CLARIFY", args, who)
call check r~value["clarify"]~items = 2 & r~value["clarify"][1]["term"] == "cst" & r~value["clarify"][2]["term"] == "next friday", "date.clarify: the zone and which Friday are asked together"
args["responses"] = '{"cst":"china"}'
r = b~dispatch("SLAMDATE.CLARIFY", args, who)
call check r~value["clarify"]~items = 1 & r~value["clarify"][1]["term"] == "next friday", "date.clarify: with the zone given, only the Friday is still asked"
args["responses"] = '{"cst":"china","next friday":"week_after"}'
r = b~dispatch("SLAMDATE.CLARIFY", args, who)
call check r~value["hang_on"] == "" & r~value["dates"][2]["date"] == "2027-01-01", "date.clarify: settled, and the date is given as ISO"
call check .SlamDecisionBroker~operation("date_clarify") == "SLAMDATE.CLARIFY", "the tool name maps to its operation"

if fails = 0 then say "PASS test_door_measures:" n "checks"
else say "FAIL test_door_measures:" fails "of" n
exit (fails > 0)

decide: procedure
  use arg b, text, resp, optText
  return decideModel(b, text, "slam-decision-measures", optText, resp)

decideModel: procedure
  use arg b, text, model, optText, resp = .nil
  state = .directory~new; state["question"] = text
  if resp \== .nil then state["responses"] = resp
  crit = .directory~new
  do o over optText~makeArray(" ")
    parse var o k "=" v
    crit[k] = v
  end
  q = .directory~new; q["instructions"] = "Pick the answer."; q["criteria"] = crit
  qs = .directory~new; qs["q1"] = q
  args = .directory~new; args["state"] = state; args["questions"] = qs; args["model"] = model
  return b~dispatch("SLAMDECISION.DECIDE", args, "test-principal")

check: procedure expose fails n
  use arg ok, label
  n = n + 1
  if \ok then do; fails = fails + 1; say "FAIL" label; end
  return

::requires "SlamDecisionMcp.cls"
::requires "json.cls"
