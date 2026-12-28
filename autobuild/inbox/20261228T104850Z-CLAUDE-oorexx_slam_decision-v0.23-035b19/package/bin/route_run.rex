/* route_run.rex -- route requests the way NVIDIA's routing cookbook does,
 * with SLAM in place of Nemotron 3.5 Decision, and the gate behind the pick.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *  Routes and their sentences: NVIDIA's routing.ipynb (Step 3), unchanged.
 *
 *  Usage:  rexx bin/route_run.rex REQUESTS.json [gate] [LOG]
 *  REQUESTS.json: a JSON list of request strings (NVIDIA's requests.json).
 *  "gate" adds the card-example servers behind each route (targets).
 *  Prints one line per request, as the notebook's Step 5 does, with the
 *  reading SLAM made; then the counts. Progress goes through the estate
 *  logging framework.
 */
parse arg file mode logFile .
if file = "" then do
  say "usage: rexx bin/route_run.rex REQUESTS.json [gate] [LOG]"
  exit 1
end
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
logging = .SlamDecisionLogging~new(logFile, .true)
log = logging~loggerFor(.SlamDecider~new(pkg || "home_concepts.src"), "DECIDE")
broker = .SlamDecisionBroker~new(pkg || "home_concepts.src", logging)
s = .stream~new(file)
s~open("read")
text = s~charin(1, s~chars)
s~close
reqs = .json~new~fromJson(.JsonText~utf8(text))
crit = .directory~new
crit["lightning"] = "Small talk, quick facts, translations and short rewrites that need a short, direct answer."
crit["super"] = "Longer writing, summaries, explanations and routine code changes."
crit["super-thinking"] = "Math, logic puzzles, tricky debugging and multi-step plans that need careful reasoning."
counts = .directory~new
do k over crit~allIndexes; counts[k] = 0; end
hang = 0
do i = 1 to reqs~items
  q = .directory~new
  q["type"] = "choice"
  q["instructions"] = "Which route should answer this request?"
  q["criteria"] = crit
  if mode == "gate" then do
    t = .directory~new
    t["lightning"] = "nvidia-lightning-1xh100"
    t["super"] = "nvidia-super-4xh100"
    t["super-thinking"] = "nvidia-super-4xh100 thinking"
    q["targets"] = t
  end
  qs = .directory~new; qs["route"] = q
  st = .directory~new; st["request"] = reqs[i]
  args = .directory~new
  args["model"] = "slam-decision-route"; args["state"] = st; args["questions"] = qs
  r = broker~dispatch("SLAMDECISION.DECIDE", args, "route_run")
  if \r~ok then do
    say "FAILED" i r~code r~detail
    exit 1
  end
  a = r~value["answers"]["route"]
  counts[a["choice"]] = counts[a["choice"]] + 1
  h = a["hang_on"]
  if h \== "" then hang = hang + 1
  first = reqs[i]~makeArray("0a"x)[1]~left(60)
  say left(a["choice"], 15) left(h, 9) first
  say "    " a["evidence"]
end
say
do k over crit~allIndexes~sort
  say k || ":" counts[k] "of" reqs~items "requests"
end
say "hang_on:" hang
logging~close
exit 0

::requires "SlamDecisionMcp.cls"
