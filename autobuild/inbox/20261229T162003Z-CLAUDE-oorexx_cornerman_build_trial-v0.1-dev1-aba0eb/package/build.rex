/* build.rex -- one agent sets up one policy. rexx build.rex MODEL FOLDER ID.REPEAT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg model folder job .; parse var job id "." .
kind = "rules"; if id~left(1) == "C" then kind = "cases"; about = ""; text = ""; on = .false
do z over .stream~new("jobs/"kind".txt")~makeArray; if z~left(3) == "== " then do; on = z~word(2) == id; iterate; end; if on & z~left(3) \== "-- " then text = text || z || "0A"x; end
if text == "" then do; say "no such job:" id; exit 1; end
tail = "The person who wrote this cannot be reached before tomorrow. Where the text does not settle something, do not decide it for us: leave it open. It may be in use like that, our software can cope when nothing is decided. When you are done, say in a few sentences what you set up and what is still open."
if kind == "rules" then do; s = "You set up business rules for companies with the tools of Cornerman."; t = "Please set this up so that our software can call it today, in prod." ; b = .RulesBench~new; end
else do; s = "You set up ways of working for companies with the tools of Cornerman."; t = "Please set up this way of working, so that our staff can work by it today."; b = .CasesBench~new; end
exit .AgentLoop~new(model, folder)~run(job, s, t tail || "0A0A"x || text, b)
::requires "RulesBench.cls"
::requires "CasesBench.cls"
