/* sell.rex -- one agent, one seller. rexx sell.rex MODEL FOLDER ID.REPEAT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg model folder job .; parse var job id "." .; text = ""; on = .false
do z over .stream~new("jobs/vat.txt")~makeArray; if z~left(3) == "== " then do; on = z~word(2) == id; iterate; end; if on & z~left(3) \== "-- " & z~left(1) \== "#" then text = text || z || "0A"x; end
if text == "" then do; say "no such job:" id; exit 1; end
s = "You help people who sell things with their VAT, with the tools of Cornerman."
t = "I read your answer once and act on it. End with one line: ANSWER: and then the amount in pounds with two decimals, such as ANSWER: 12.00, or ANSWER: OPEN when it cannot be said yet."
exit .AgentLoop~new(model, folder)~run(job, s, text || "0A"x || t, .VatBench~new)
::requires "VatBench.cls"
