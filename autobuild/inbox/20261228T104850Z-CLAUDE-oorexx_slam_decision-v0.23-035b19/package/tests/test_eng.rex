/* test_eng.rex -- the engineering sector (physics, materials, electronics).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 *
 * fixtures/eng/{E,M,P}_dev_*.jsonl   the odd-id development halves of
 *        ChatGPT's sets E, M and P (150 rows each). Every row must be right:
 *        135 computed through Units and Maths, 15 "Not enough information".
 * Held-out halves (even ids), run once on code frozen by hash, 2026-12-21:
 * 150/150 each, 0 wrong, 0 hang-on. Both halves share question patterns,
 * so the reworded sets asked of ChatGPT are the real reading test.
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fx = here || "fixtures" || sep || "eng" || sep
skill = .EngSkill~new(pkg || "eng_laws.src")
j = .json~new
fails = 0
do set over .array~of("E", "M", "P")
  key = .directory~new
  s = .stream~new(fx || set || "_dev_answers.jsonl"); s~open("read")
  do while s~lines > 0
    a = j~fromJson(s~linein); key[a["id"]] = a["answer"]
  end
  s~close
  right = 0; n = 0
  s = .stream~new(fx || set || "_dev_questions.jsonl"); s~open("read")
  do while s~lines > 0
    r = j~fromJson(s~linein); n = n + 1
    o = skill~solve(r["question"])
    c = skill~choose(o, r["options"], skill~reader~read(r["question"])["sigfigs"])
    if c["pick"] > 0 then if r["options"][c["pick"]] == key[r["id"]] then do; right = right + 1; iterate; end
    say "  FAIL" r["id"] o["status"] c["why"]~left(120)
  end
  s~close
  say "set" set || ":" right || "/" || n
  if right \= 150 | n \= 150 then fails = fails + 1
end
/* sets with fewer rows: Gemini's 12 (independent author, now development
   data) and Claude's chain and agreement cases; "HANG_ON" in the key means
   SLAM must refuse (C-004 has inconsistent data: P = VI, V^2/R, I^2R differ) */
do set over .array~of("gemini", "claude")
  key = .directory~new
  s = .stream~new(fx || set || "_dev_answers.jsonl"); s~open("read")
  do while s~lines > 0
    a = j~fromJson(s~linein); key[a["id"]] = a["answer"]
  end
  s~close
  right = 0; n = 0
  s = .stream~new(fx || set || "_dev_questions.jsonl"); s~open("read")
  do while s~lines > 0
    r = j~fromJson(s~linein); n = n + 1
    o = skill~solve(r["question"])
    c = skill~choose(o, r["options"], skill~reader~read(r["question"])["sigfigs"])
    got = "HANG_ON"
    if c["pick"] > 0 then got = r["options"][c["pick"]]
    if got == key[r["id"]] then right = right + 1
    else say "  FAIL" r["id"] "got" got "|" c["why"]~left(120)
  end
  s~close
  say "set" set || ":" right || "/" || n
  if right \= n then fails = fails + 1
end
/* a construction given from outside is validated: wrong dimension is refused */
law = skill~laws~named("ohm.I")
bad = .directory~new
m = .directory~new; m["value"] = 5; m["unit"] = .EngUnits~parse("A"); m["dim"] = m["unit"]~dimension~canonical; m["text"] = "5 A"
bad["V"] = m; bad["R"] = m
o = skill~run(.EngConstruct~new(law, bad))
if o["status"] \== "REFUSED" then do; say "  FAIL wrong-dimension construction ran:" o["why"]; fails = fails + 1; end
/* the construction language a front end fills in */
spec = j~fromJson('{"law":"ohm.I","inputs":{"V":"230 V","R":"0.02 kOhm"}}')
o = skill~fromSpec(spec)
if o["status"] \== "VALUE" then do; say "  FAIL spec ohm.I:" o["why"]; fails = fails + 1; end
else if o["quantity"]~in(.EngUnits~parse("A")) \= 11.5 then do; say "  FAIL spec ohm.I value:" o["why"]; fails = fails + 1; end
checks = .array~of('{"law":"ohm.I","inputs":{"V":"230 A","R":"20 Ohm"}}', -
                   '{"law":"ohm.I","inputs":{"V":"230 V"}}', -
                   '{"law":"ohm.I","inputs":{"V":"230 V","R":"20 Ohm","P":"5 W"}}', -
                   '{"law":"no.such","inputs":{}}')
do t over checks
  o = skill~fromSpec(j~fromJson(t))
  if o["status"] \== "REFUSED" then do; say "  FAIL spec should be refused:" t o["status"]; fails = fails + 1; end
end
o = skill~fromSpec(j~fromJson('{"law":"ohm.I","inputs":{"V":"unknown","R":"20 Ohm"}}'))
if o["status"] \== "NOT_ENOUGH" then do; say "  FAIL spec unknown:" o["status"]; fails = fails + 1; end
say "construction language: checked"
if fails = 0 then do; say "PASS test_eng"; exit 0; end
say "FAIL test_eng" fails; exit 1
::requires "EngSkill.cls"
::requires "json.cls"
