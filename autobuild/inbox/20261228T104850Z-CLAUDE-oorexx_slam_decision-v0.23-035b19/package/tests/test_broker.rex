/* test_broker.rex -- the decision broker on the dispatch contract.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Runs the first dev row through dispatch, as an object and as JSON text,
 * and checks refusals. Prints FAIL lines and one PASS or FAIL summary;
 * exit 0 only if every check passes.
 */
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
fails = 0
b = .SlamDecisionBroker~new(pkg || "home_concepts.src")
rowLine = linein(pkg || "tests/fixtures/dev_row.json")
row = .json~new~fromJson(rowLine)

args = .directory~new
args["state"] = row["state"]; args["questions"] = row["questions"]
r = b~dispatch("SLAMDECISION.DECIDE", args, "test-principal")
call check r~ok, "decide with objects"
if r~ok then do
  right = 0
  do q over row["questions"]~allIndexes
    a = r~value["answers"][q]
    if a["choice"] = row["expected"][q] then right = right + 1
    total = 0
    do k over a["probabilities"]~allIndexes
      total = total + a["probabilities"][k]
    end
    call check abs(total - 1) < 0.000001, "probabilities sum to 1 for" q
    call check a["probabilities"]~items = row["questions"][q]["criteria"]~items, "a probability for every option of" q
  end
  call check right = row["questions"]~items, "every question right (" || right || "/" || row["questions"]~items || ")"
end

args2 = .directory~new
args2["state"] = .json~new~toJson(row["state"]); args2["questions"] = .json~new~toJson(row["questions"])
r2 = b~dispatch("SLAMDECISION.DECIDE", args2, "test-principal")
call check r2~ok, "decide with JSON text"

call check \b~dispatch("SLAMDECISION.DECIDE", args, "")~ok, "no principal is refused"
call check b~dispatch("SLAMDECISION.DECIDE", args, "")~code = "UNAUTHENTICATED", "no principal gets UNAUTHENTICATED"
call check b~dispatch("SLAMDECISION.NOPE", args, "p")~code = "UNKNOWN_OPERATION", "unknown operation"
bad = .directory~new; bad["state"] = "{not json"; bad["questions"] = row["questions"]
call check b~dispatch("SLAMDECISION.DECIDE", bad, "p")~code = "INVALID_ARGUMENT", "bad JSON is refused"
miss = .directory~new; miss["state"] = row["state"]
call check b~dispatch("SLAMDECISION.DECIDE", miss, "p")~code = "INVALID_ARGUMENT", "missing questions is refused"

/* a state no skill reads: every answer is an even spread with hang_on OUTSIDE */
other = .directory~new; other["state"] = .json~new~fromJson('{"text":"The sky is green."}'); other["questions"] = row["questions"]
r3 = b~dispatch("SLAMDECISION.DECIDE", other, "p")
call check r3~ok, "a state no skill reads still answers"
if r3~ok then call check r3~value["hang_on"] = "OUTSIDE", "a state no skill reads says OUTSIDE"

/* sector dispatch: the model name picks the sector */
mk = .directory~new; mk["state"] = row["state"]; mk["questions"] = row["questions"]
mk["model"] = "slam-decision-nonesuch"
call check b~dispatch("SLAMDECISION.DECIDE", mk, "p")~code = "INVALID_ARGUMENT", "an unknown model is refused"
mk["model"] = "slam-decision-cpp"
call check b~dispatch("SLAMDECISION.DECIDE", mk, "p")~code = "UNAVAILABLE", "a planned sector is UNAVAILABLE"
mk["model"] = "slam-decision-home"
r4 = b~dispatch("SLAMDECISION.DECIDE", mk, "p")
if r4~ok then do
  right = 0
  do q over row["questions"]~allIndexes
    if r4~value["answers"][q]["choice"] = row["expected"][q] then right = right + 1
  end
  call check right = row["questions"]~items, "home sector answers the home row"
end
else call check .false, "home sector answers the home row"
mk["model"] = "slam-decision-python"
r5 = b~dispatch("SLAMDECISION.DECIDE", mk, "p")
call check r5~ok, "python sector answers a home row"
if r5~ok then do
  call check r5~value["hang_on"] = "OUTSIDE", "python sector says OUTSIDE to a home row"
  call check r5~value["evidence"][1]~pos("this is a home appliance question") > 0, "and names the home sector"
end
eq = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "Pick the value", "criteria": {"a": "0.0223 A", "b": "0.0318 A", "c": "0.0414 A", "d": "0.0541 A"}}}')
es = .json~new~fromJson('{"question": "A resistor of 0.00011 MOhm has 3500 mV across it. Find the current. If calculable, give the answer to 3 significant figures."}')
hq = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "Pick the value", "criteria": {"a": "18000 J", "b": "24500 J", "c": "18000000 J", "d": "32700 J"}}}')
hs = .json~new~fromJson('{"question": "A copper block of mass 850 g warms from 20 C to 75 C; its specific heat is 385 J/(kg K). Work out the absorbed heat. If calculable, give the answer to 3 significant figures."}')
cases = .array~of(.array~of("slam-decision", es, eq, "b", ""), -
                  .array~of("slam-decision-engineering", es, eq, "b", ""), -
                  .array~of("slam-decision-electronics", es, eq, "b", ""), -
                  .array~of("slam-decision-physics", es, eq, "", "this is an electronics question"), -
                  .array~of("slam-decision-home", es, eq, "", "this is an electronics question"), -
                  .array~of("slam-decision-materials", hs, hq, "a", ""), -
                  .array~of("slam-decision-physics", hs, hq, "a", ""), -
                  .array~of("slam-decision-electronics", hs, hq, "", "this is a materials question"))
do c over cases
  a = .directory~new; a["model"] = c[1]; a["state"] = c[2]; a["questions"] = c[3]
  r6 = b~dispatch("SLAMDECISION.DECIDE", a, "p")
  label = c[1] "on" c[2]["question"]~word(3)
  if \r6~ok then do; call check .false, label "answers"; iterate; end
  if c[4] \== "" then call check r6~value["answers"]["q1"]["choice"] = c[4] & r6~value["hang_on"] = "", label "picks" c[4]
  else call check r6~value["hang_on"] = "OUTSIDE" & r6~value["evidence"][1]~pos(c[5]) > 0, label "says:" c[5]
end

/* the shell sectors */
sq = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "What is the best next decision?", "criteria": {"a": "zypper lr", "b": "zypper rm example-tool", "c": "dpkg -s example-tool"}}}')
ss = .json~new~fromJson('{"question": "What is the best next decision?", "request": "On the Leap host: List configured repositories.", "context": "openSUSE Leap 15.6, Bash and GNU utilities. Shell is Bash, LC_ALL=C. Working directory is /srv/vault1. Package names are known; perform only the requested operation."}')
bq = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "What exit status does this return?", "criteria": {"a": "1", "b": "127", "c": "0"}}}')
bs = .json~new~fromJson('{"question": "What exit status does this return?", "request": "In this Bash session: test 1 -gt 2", "context": "Linux, Bash 5.2, GNU coreutils 9. Shell is Bash, LC_ALL=C. Working directory is /srv/batch1."}')
shellCases = .array~of(.array~of("slam-decision-suse", ss, sq, "a", ""), -
                       .array~of("slam-decision-bash", ss, sq, "a", ""), -
                       .array~of("slam-decision-debian", ss, sq, "", "this is a SUSE question"), -
                       .array~of("slam-decision", ss, sq, "a", ""), -
                       .array~of("slam-decision-bash", bs, bq, "a", ""), -
                       .array~of("slam-decision-suse", bs, bq, "", "this is a Linux shell question"), -
                       .array~of("slam-decision-python", bs, bq, "", "this is a Linux shell question"))
do c over shellCases
  a = .directory~new; a["model"] = c[1]; a["state"] = c[2]; a["questions"] = c[3]
  r7 = b~dispatch("SLAMDECISION.DECIDE", a, "p")
  label = c[1] "on" c[2]["request"]~left(30)
  if \r7~ok then do; call check .false, label "answers"; iterate; end
  if c[4] \== "" then call check r7~value["answers"]["q1"]["choice"] = c[4] & r7~value["hang_on"] = "", label "picks" c[4]
  else call check r7~value["hang_on"] = "OUTSIDE" & r7~value["evidence"][1]~pos(c[5]) > 0, label "says:" c[5]
end

/* the routing sector, in the exact shape NVIDIA's routing notebook sends to
   /v1/systemone; targets (the servers behind the routes) is SLAM's addition */
rq = .json~new~fromJson('{"route": {"type": "choice", "instructions": "Which route should answer this request?", "criteria": {"lightning": "Small talk, quick facts, translations and short rewrites that need a short, direct answer.", "super": "Longer writing, summaries, explanations and routine code changes.", "super-thinking": "Math, logic puzzles, tricky debugging and multi-step plans that need careful reasoning."}}}')
rs = .json~new~fromJson('{"request": "Find all real x such that sqrt(x + 3) + sqrt(x - 2) = 5."}')
routeCases = .array~of(.array~of("slam-decision-route", rs, rq, "super-thinking", ""), -
                       .array~of("slam-decision", rs, rq, "super-thinking", ""), -
                       .array~of("slam-decision-bash", rs, rq, "", "this is a request-routing question"), -
                       .array~of("slam-decision-route", ss, sq, "", "this is a SUSE question"))
do c over routeCases
  a = .directory~new; a["model"] = c[1]; a["state"] = c[2]; a["questions"] = c[3]
  r8 = b~dispatch("SLAMDECISION.DECIDE", a, "p")
  label = c[1] "routing case"
  if \r8~ok then do; call check .false, label "answers"; iterate; end
  qk = c[3]~allIndexes[1]
  if c[4] \== "" then call check r8~value["answers"][qk]["choice"] = c[4] & r8~value["hang_on"] = "", label "picks" c[4]
  else call check r8~value["hang_on"] = "OUTSIDE" & r8~value["evidence"][1]~pos(c[5]) > 0, label "says:" c[5]
end
gq = .json~new~fromJson('{"route": {"type": "choice", "instructions": "Which route should answer this request?", "criteria": {"lightning": "Small talk, quick facts, translations and short rewrites that need a short, direct answer.", "super": "Longer writing, summaries, explanations and routine code changes."}, "targets": {"lightning": "nvidia-lightning-1xh100", "super": "nvidia-super-4xh100"}}}')
gs = .json~new~fromJson('{"messages": [{"role": "user", "content": [{"type": "text", "text": "What is the capital city on this map?"}, {"type": "image_url", "image_url": {"url": "data:,"}}]}]}')
a = .directory~new; a["model"] = "slam-decision-route"; a["state"] = gs; a["questions"] = gq
r9 = b~dispatch("SLAMDECISION.DECIDE", a, "p")
call check r9~ok, "routing with targets answers"
if r9~ok then do
  call check r9~value["answers"]["route"]["choice"] = "super", "an image goes past text-only lightning to super"
  call check r9~value["answers"]["route"]["gate"]["lightning"]["state"] = "UNSUPPORTED_CAPABILITY", "and the answer carries the gate state"
  call check r9~value["answers"]["route"]["work_spec"]["OPERATION"] = "VISION", "and Cornerman's work specification (VISION)"
end

call check .SlamDecisionBroker~operation("decision.decide") = "SLAMDECISION.DECIDE", "tool name maps to its operation"
call check .SlamDecisionBroker~tools~items = 5, "five tools listed (decision.decide, repair.fix, clarify, measure.clarify, date.clarify)"
call check .SlamDecisionBroker~operation("repair.fix") = "SLAMREPAIR.FIX", "repair tool maps to its operation"
/* repair.fix */
ra = .directory~new; ra["format"] = "json"; ra["text"] = "{'a': 1, 'b': True,}"
rr = b~dispatch("SLAMREPAIR.FIX", ra, "p")
call check rr~ok, "repair.fix answers"
if rr~ok then do
  call check .JsonStrict~canonical(rr~value["text"]) == '{"a":1,"b":true}', "repair.fix fixes the JSON"
  call check rr~value["edits"]~items >= 3 & rr~value["hang_on"] == "", "repair.fix lists its edits"
end
ra["format"] = "yaml"
call check b~dispatch("SLAMREPAIR.FIX", ra, "p")~code = "INVALID_ARGUMENT", "an unknown repair format is refused"
/* the repair decision sector */
rq = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "Which option is the corrected JSON?", "criteria": {"a": "{\"a\": 1}", "b": "{\"b\": 2, \"a\": 1}", "c": "{\"a\": \"1\", \"b\": 2}"}}}')
rs2 = .json~new~fromJson('{"format": "json", "text": "{a: 1, b: 2,}"}')
a = .directory~new; a["model"] = "slam-decision-repair"; a["state"] = rs2; a["questions"] = rq
r10 = b~dispatch("SLAMDECISION.DECIDE", a, "p")
call check r10~ok, "repair sector answers"
if r10~ok then call check r10~value["answers"]["q1"]["choice"] = "b", "the option equal in meaning is picked (key order ignored)"
vq = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "Is the text valid JSON?", "criteria": {"y": "Yes", "n": "No"}}}')
a["questions"] = vq; a["model"] = "slam-decision"
r11 = b~dispatch("SLAMDECISION.DECIDE", a, "p")
if r11~ok then call check r11~value["answers"]["q1"]["choice"] = "n", "invalid JSON is answered No (routed by the state's shape)"
else call check .false, "validity question answers"

if fails = 0 then say "PASS test_broker"
else say "FAIL test_broker:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "SlamDecisionMcp.cls"
::requires "json.cls"
