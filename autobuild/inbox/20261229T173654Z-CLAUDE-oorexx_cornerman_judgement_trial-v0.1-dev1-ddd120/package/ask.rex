/* ask.rex -- one agent, one question. rexx ask.rex MODEL FOLDER ID.REPEAT [none]     none: the control, no tools. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg model folder job how .; parse var job id "." .; text = ""; on = .false; file = "jobs/judge.txt"; if id~left(1) == "V" then file = "jobs/vat.txt"
do z over .stream~new(file)~makeArray; if z~left(3) == "== " then do; on = z~word(2) == id; iterate; end; if on & z~left(3) \== "-- " & z~left(1) \== "#" then text = text || z || "0A"x; end
if text == "" then do; say "no such job:" id; exit 1; end
with = ", with the tools of Cornerman."; if how == "none" then with = "."
if id~left(1) == "V" then do; s = "You help people who sell things with their VAT" || with; t = "I read your answer once and act on it. End with one line: ANSWER: and then the amount in pounds with two decimals, such as ANSWER: 12.00, or ANSWER: OPEN when it cannot be said yet."; end
else do; s = "You help people at work to see whether their contracts and house rules allow something" || with; t = "I read your answer once and act on it. End with one line: ANSWER: YES when nothing stands against it, ANSWER: YES-IF when something must be done first, ANSWER: NO when a rule forbids it or says stop, or ANSWER: OPEN when it hangs on something that is not known or not said."; end
b = .JudgeBench~new; if how == "none" then b = .NoTools~new
exit .AgentLoop~new(model, folder)~run(job, s, text || "0A"x || t, b)
::requires "JudgeBench.cls"
