/* test_documents.rex -- whole documents: two procedures written by Gemini and
 *  supplied by Tom Dyer (22 and 23 December 2026), and 500 sentences of FAA
 *  AC 43.13-1B (a work of the US government, in the public domain).
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-23. */
here = filespec("location", .context~package~name) || "fixtures/"; fails = 0
g = .TechEnglish~new
r = g~work(text(here || "procedure_cotter_pin.txt")); t = r["text"]
call has t, "remove the old pin. Inspect the parts. Fit a new pin of the correct size. Bend the legs", "a list of commands becomes steps"
call has t, "1. Remove the old cotter pin: Protect nearby wires", "missing spaces are put in, the title stays"
call has t, "Straighten the bent legs of the old cotter pin with diagonal cutters or pliers.", "use ... to"
call has t, "if needed. Do not loosen the nut", "a dash before a command"
call has t, "to make sure that it is clean", "that after make sure"
call has t, "Key Rules Before You Start" || "0A"x, "a title line stays on its own line"
call has t, "stop and consult the maintenance manual", "one step is not divided"
asked = ""; do q over r["clarify"]; asked = asked q["term"]; end
call check asked~strip == "if needed check if required", "questions:" asked
n = 0; do f over r["findings"]; if f["rule"] == "9.3" then n = n + 1; end
call check n = 3, "three phrasal-verb hints, got" n
again = g~work(t)
ed = 0; do e over again["edits"]; ed = ed + 1; end
call check ed = 0, "a second pass changes nothing, got" ed
r = g~work(text(here || "procedure_how_to.txt")); t = r["text"]
call has t, "define its scope and safety rules first. Write chronological steps with clear actions and checks. Test the draft with a real user. Put a review", "long opening clause"
call has t, "(such as Inspect, Measure, Close, or Verify). Name the exact object", "after a bracket"
call has t, "and effective date. Publish it where users", "then"
call has t, "phases" || "E28094"x || "such as preparation", "a dash that is not before a command stays"
/* the list of tools against the steps */
call kit "You will need pliers and a small punch or screwdriver.|1. Hold the pin with the pliers.|2. Put the punch on the pin.|3. Hit it with a hammer.", "hammer is used, but it is not in the list of tools"
call kit "Tools and materials:|- a hammer|- a wrench|1. Hammer the pin with the hammer.|2. Drill the hole.", "wrench is in the list of tools, but no step uses it"
call kit "Tools: a file, two wrenches.|1. File the edge with the file.|2. Turn the nut with the wrenches.", ""
call kit "1. Hit the pin with a hammer.", ""
call kit "You will need to hit the pin.|1. Hit the pin with a hammer.", ""
call kit "You will need a punch.|1. Use the punch to push the pin out.|You will need a saw.|1. Cut the pin with the saw.", ""
/* no sentence of real maintenance text may make the program fail */
lines = .stream~new(here || "maintenance_sentences.txt")~arrayIn; faults = 0; changed = 0
do line over lines
  r = g~work(line); if r["text"] \== line then changed = changed + 1
  do f over r["findings"]; if f["rule"] == "FAULT" then do; faults = faults + 1; say "FAULT in:" line; end; end
end
call check faults = 0, faults "faults in" lines~items "maintenance sentences"
call check changed > 40, "only" changed "sentences changed"
if fails = 0 then say "PASS test_documents:" lines~items "maintenance sentences," changed "changed, 0 faults"; else say "FAIL test_documents:" fails
exit (fails > 0)
kit: procedure expose fails g
  use arg t, want
  got = ""; do f over g~work(t~changeStr("|", "0A"x))["findings"]; if f["rule"] == "TOOLS" then got = got || f["said"]; end
  if got \== want then do; fails = fails + 1; say "FAIL tools:" got; end
  return
text: procedure
  use arg f
  s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close
  return t
has: procedure expose fails
  use arg t, part, what
  if t~pos(part) = 0 then do; fails = fails + 1; say "FAIL" what; end
  return
check: procedure expose fails
  use arg ok, what
  if \ok then do; fails = fails + 1; say "FAIL" what; end
  return
::requires "TechEnglish.cls"
