/* test_repair_code.rex -- code-block repair on the development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Opus 5.5), 2026-12-21.
 *  Each case: the repaired text equals the expected text and carries the
 *  expected hang_on. (The Python cases' expected outputs were checked with
 *  Python itself when the cases were written: they compile, and keep the
 *  input's syntax tree where the input parses.)
 *  Usage: rexx tests/test_repair_code.rex [CASES.jsonl] [show]
 */
parse arg file show .
here = filespec("location", .context~package~name)
if file == "" then file = here || "fixtures/repair/code_dev.jsonl"
s = .stream~new(file); s~open("read")
n = 0; ok = 0
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  r = .CodeRepair~repair(c["in"], c["lang"])
  good = r["hang_on"] == c["hang_on"] & r["text"] == c["expect"]
  if good & c["hang_on"] == "AMBIGUOUS" & c~hasIndex("note") then good = r~hasIndex("question")
  if good then ok = ok + 1
  if \good | show == "show" then do
    say c["id"] "hang_on" r["hang_on"] "(want" c["hang_on"] || ")"
    say "   out: " r["text"]~changeStr("0a"x, "\n")~changeStr("09"x, "\t")
    say "   want:" c["expect"]~changeStr("0a"x, "\n")~changeStr("09"x, "\t")
    do e over r["edits"]
      say "     " e["code"] "line" e["line"] || ":" e["what"]
    end
  end
end
s~close
say "test_repair_code:" ok "of" n "cases right"
exit (ok \= n)

::requires "RepairCode.cls"
::requires "SlamDecisionMcp.cls"
