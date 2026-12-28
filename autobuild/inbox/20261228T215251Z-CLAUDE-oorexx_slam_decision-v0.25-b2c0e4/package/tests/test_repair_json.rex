/* test_repair_json.rex -- JSON repair on the development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Opus 5.5), 2026-12-21.
 *  Each case: the repaired text must be strict JSON, mean the same as the
 *  expected value (JsonStrict~canonical), and carry the expected hang_on.
 *  Usage: rexx tests/test_repair_json.rex [CASES.jsonl] [show]
 */
parse arg file show .
here = filespec("location", .context~package~name)
if file == "" then file = here || "fixtures/repair/json_dev.jsonl"
s = .stream~new(file); s~open("read")
n = 0; ok = 0
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  r = .JsonRepair~repair(c["in"])
  good = (r["hang_on"] == c["hang_on"])
  if c~hasIndex("check") then good = good & .JsonStrict~check(r["text"]) == ""
  else if c["expect"] == "" then good = good & r["lines"] = 1
  else do
    got = .JsonStrict~canonical(r["text"])
    want = .JsonStrict~canonical(c["expect"])
    good = good & got \== .nil & got == want
  end
  if good then ok = ok + 1
  if \good | show == "show" then do
    say c["id"] "hang_on" r["hang_on"] "(want" c["hang_on"] || ")"
    say "   in: " c["in"]~changeStr("0a"x, "\n")~left(90)
    say "   out:" r["text"]~changeStr("0a"x, "\n")~left(90)
    do e over r["edits"]
      say "     " e["code"] "line" e["line"] || ":" e["what"]
    end
  end
end
s~close
say "test_repair_json:" ok "of" n "cases right"
exit (ok \= n)

::requires "RepairJson.cls"
::requires "SlamDecisionMcp.cls"
