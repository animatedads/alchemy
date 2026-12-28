/* test_repair_xml.rex -- XML repair on the development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Opus 5.5), 2026-12-21.
 *  Each case: the repaired text equals the expected text (layout is kept),
 *  passes XmlStrict, and carries the expected hang_on. When the estate's
 *  XML parser (ChatGPT, structured_relation_plugin v0.9) is found under
 *  ALCHEMY_REPO_ROOT, every repaired text must also parse there.
 *  Usage: rexx tests/test_repair_xml.rex [CASES.jsonl] [show]
 */
parse arg file show .
here = filespec("location", .context~package~name)
if file == "" then file = here || "fixtures/repair/xml_dev.jsonl"
other = .nil
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
if root \== "" then do
  f = root || "/packages/structured_relation_plugin_v0.9/src/XmlNativeSource.cls"
  if SysFileExists(f) then other = .context~package~loadPackage(f)~findClass("XMLDOCUMENTCONTEXT")
end
s = .stream~new(file); s~open("read")
n = 0; ok = 0; crossed = 0
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  r = .XmlRepair~repair(c["in"])
  good = r["hang_on"] == c["hang_on"] & r["text"] == c["expect"] & .XmlStrict~check(r["text"]) == ""
  if good & other \== .nil then do
    if parses(other, r["text"]) then crossed = crossed + 1
    else do
      good = .false
      say c["id"] "the estate parser refuses the repaired text"
    end
  end
  if good then ok = ok + 1
  if \good | show == "show" then do
    say c["id"] "hang_on" r["hang_on"] "(want" c["hang_on"] || ")"
    say "   in:  " c["in"]~changeStr("0a"x, "\n")
    say "   out: " r["text"]~changeStr("0a"x, "\n")
    say "   want:" c["expect"]~changeStr("0a"x, "\n")
    do e over r["edits"]
      say "     " e["code"] "line" e["line"] || ":" e["what"]
    end
  end
end
s~close
if other == .nil then say "SKIP the estate parser cross-check: ALCHEMY_REPO_ROOT not set"
else say "estate XML parser accepted" crossed "repaired texts"
say "test_repair_xml:" ok "of" n "cases right"
exit (ok \= n)

::routine parses
  use arg cls, text
  signal on syntax name bad
  d = cls~fromText(text)
  return .true
bad:
  return .false

::requires "RepairXml.cls"
::requires "SlamDecisionMcp.cls"
