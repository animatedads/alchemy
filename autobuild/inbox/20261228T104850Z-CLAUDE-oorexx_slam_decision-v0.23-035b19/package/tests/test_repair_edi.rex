/* test_repair_edi.rex -- X12 and EDIFACT repair on the development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Opus 5.5), 2026-12-21.
 *  Fixtures from ChatGPT's structured_relation_plugin v0.9, reused.
 *  Each case: hang_on and valid as expected; the repaired text passes
 *  EdiRepair~check; where given, equals the expected text; and, when the
 *  estate's envelope validators (ChatGPT) are found under ALCHEMY_REPO_ROOT,
 *  they report the repaired text VALID.
 *  Usage: rexx tests/test_repair_edi.rex [CASES.jsonl] [show]
 */
parse arg file show .
here = filespec("location", .context~package~name)
if file == "" then file = here || "fixtures/repair/edi_dev.jsonl"
x12 = .nil; edf = .nil
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
if root \== "" then do
  src = root || "/packages/structured_relation_plugin_v0.9/src/"
  if SysFileExists(src || "X12NativeSource.cls") then do
    x12 = .context~package~loadPackage(src || "X12NativeSource.cls")~findClass("X12DOCUMENTCONTEXT")
    edf = .context~package~loadPackage(src || "EdiFactNativeSource.cls")~findClass("EDIFACTDOCUMENTCONTEXT")
  end
end
s = .stream~new(file); s~open("read")
n = 0; ok = 0; judged = 0
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  r = .EdiRepair~repair(c["in"])
  good = r["hang_on"] == c["hang_on"] & r["valid"] = c["valid"]
  if c["hang_on"] \== "REFUSED" then good = good & .EdiRepair~check(r["text"]) == ""
  if good & c["expect"] \== .nil then good = r["text"] == c["expect"]
  if good & c["hang_on"] \== "REFUSED" & x12 \== .nil then do
    st = status(x12, edf, r["standard"], r["text"])
    judged = judged + 1
    if st \== "VALID" then do
      good = .false
      say c["id"] "the estate validator says" st
    end
  end
  if good then ok = ok + 1
  if \good | show == "show" then do
    say c["id"] "hang_on" r["hang_on"] "(want" c["hang_on"] || ") valid" r["valid"]
    say "   out:" r["text"]~changeStr("0a"x, " | ")~left(200)
    do e over r["edits"]
      say "     " e["code"] "line" e["line"] || ":" e["what"]
    end
  end
end
s~close
if x12 == .nil then say "SKIP the estate EDI validators: ALCHEMY_REPO_ROOT not set"
else say "estate envelope validators: VALID on" judged "repaired texts"
say "test_repair_edi:" ok "of" n "cases right"
exit (ok \= n)

::routine status
  use arg x12, edf, std, text
  signal on syntax name bad
  if std == "X12" then d = x12~fromText(text, "memory:repair.x12")
  else d = edf~fromText(text, "memory:repair.edi")
  return d~validateEnvelope~status
bad:
  return "PARSE FAILED:" condition("O")~message

::requires "RepairEdi.cls"
::requires "SlamDecisionMcp.cls"
