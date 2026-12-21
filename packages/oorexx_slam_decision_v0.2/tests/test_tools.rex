/* test_tools.rex -- the Tool skill on ChatGPT's three question sets.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Question sets and answer keys: ChatGPT (fixtures/tools, as delivered,
 * with its README).
 *
 * set_1 library circulation   the set the skill was developed on
 * set_2 parcel depot          held out: 482/500 on its one run
 * set_3 conference booking    held out: 481/500 on its one run
 * The held-out runs failed only "filter selection" (the place reader knew
 * "branch" and "location", not "depot" and "venue"); the reader now takes
 * the place's name, not its kind, and v0.2 gets every row of all three sets
 * right. Sets 2 and 3 are therefore regression rows now, not held out.
 *
 * Each set is converted afresh with bin/td_rows.rex, run, and scored; one
 * row also goes through the broker. Prints FAIL lines and one PASS or FAIL
 * summary; exit 0 only if every check passes.
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fx = pkg || "tests" || sep || "fixtures" || sep || "tools" || sep
fails = 0
logging = .SlamDecisionLogging~new("", .false)
run = .SlamDecisionRun~new(pkg || "home_concepts.src", logging)
do n = 1 to 3
  rows = pkg || "tests" || sep || "out_tools" || n || "_rows.jsonl"
  out = pkg || "tests" || sep || "out_tools" || n || ".jsonl"
  call (pkg || "bin" || sep || "td_rows.rex") fx || "set_" || n || "_questions.jsonl" fx || "set_" || n || "_answers.jsonl" rows
  s = run~run(rows, out)
  call check s \== .nil, "set" n "ran"
  if s == .nil then iterate
  say "set" n || ":" s["cases_right"] || "/" || s["rows"] "right," s["hang_on"] "with hang_on," format(s["ms_per_decision"],, 3) "ms per decision"
  call check s["rows"] = 500, "set" n "has 500 rows"
  call check s["cases_right"] = s["rows"], "set" n "every row right"
  call check s["hang_on"] = 0, "set" n "no hang_on"
  call SysFileDelete out
  if n = 2 then keep = rows
  else call SysFileDelete rows
end

/* one row through the broker: the decision and its evidence */
if keep~isA(.String) then do
  row = .json~new~fromJson(linein(keep))
  call stream keep, "c", "close"
  b = .SlamDecisionBroker~new(pkg || "home_concepts.src")
  args = .directory~new
  args["state"] = row["state"]; args["questions"] = row["questions"]
  r = b~dispatch("SLAMDECISION.DECIDE", args, "test-principal")
  call check r~ok, "broker decides a tool row"
  if r~ok then do
    call check r~value["answers"]["q1"]["choice"] = row["expected"]["q1"], "broker picks the expected option"
    call check r~value["evidence"][1]~pos("tool decision:") = 1, "evidence names the tool decision"
  end
  call SysFileDelete keep
end

/* a request the skill cannot read: no option says the decision, OUTSIDE */
st = .directory~new
st["context"] = "Available tools: thing.lookup(thing ID)."
st["request"] = "Sing me a song."
q = .directory~new; c = .directory~new
c["A"] = "Call thing.lookup(T101)"; c["B"] = "Ask for the ID"
q["criteria"] = c; q["instructions"] = "What is the best next decision?"; q["type"] = "choice"
qs = .directory~new; qs["q1"] = q
res = .SlamDecider~new(pkg || "home_concepts.src")~decide(st, qs)
call check res["hang_on"] = "OUTSIDE", "an unread request says OUTSIDE"

if fails = 0 then say "PASS test_tools"
else say "FAIL test_tools:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "SlamDecisionRun.cls"
::requires "SlamDecisionMcp.cls"
