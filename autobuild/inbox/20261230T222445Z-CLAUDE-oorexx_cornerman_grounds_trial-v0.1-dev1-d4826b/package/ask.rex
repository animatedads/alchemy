/* ask.rex -- one agent, one question. rexx ask.rex MODEL FOLDER ID.REPEAT [none]     none: the control, no tools.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30, after ask.rex of the judgement trial by Claude (Opus 5.6). */
parse arg model folder job how .; parse var job id "." .; text = ""; on = .false
do z over .stream~new("jobs/grounds.txt")~makeArray
  if z~left(3) == "== " then do; on = z~word(2) == id; iterate; end
  if on & z~left(3) \== "-- " & z~left(1) \== "#" then text = text || z || "0A"x
end
if text == "" then do; say "no such job:" id; exit 1; end
house = .AgentLoop~slurp("jobs/house.txt")
with = ", with the tools of Cornerman."; if how == "none" then with = "."
s = "You help people at work to see whether what they know is enough to act on" || with
t = "I read your answer once and act on it. End with one line: ANSWER: GO when what we have is enough by our rules, or ANSWER: NOT-YET when it is not."
b = .GroundsBench~new; if how == "none" then b = .NoTools~new
exit .AgentLoop~new(model, folder)~run(job, s, house || "0A"x || text || "0A"x || t, b)
::requires "GroundsBench.cls"
