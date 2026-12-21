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

call check .SlamDecisionBroker~operation("decision.decide") = "SLAMDECISION.DECIDE", "tool name maps to its operation"
call check .SlamDecisionBroker~tools~items = 1, "one tool listed"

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
