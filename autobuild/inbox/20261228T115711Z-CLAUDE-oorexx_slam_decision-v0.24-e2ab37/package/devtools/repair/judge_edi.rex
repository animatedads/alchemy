/* dev judge: repaired EDI must be VALID to ChatGPT's validators and keep every data segment */
parse arg file
src = "/home/claude/animatedads/alchemy/packages/structured_relation_plugin_v0.9/src/"
x12 = .context~package~loadPackage(src || "X12NativeSource.cls")~findClass("X12DOCUMENTCONTEXT")
edf = .context~package~loadPackage(src || "EdiFactNativeSource.cls")~findClass("EDIFACTDOCUMENTCONTEXT")
s = .stream~new(file); s~open("read")
n = 0; ok = 0; wrong = 0; refused = 0
do while s~lines > 0
  c = .json~new~fromJson(.JsonText~utf8(s~linein))
  n = n + 1
  r = .EdiRepair~repair(c["in"])
  if r["hang_on"] == "REFUSED" then do
    refused = refused + 1
    say c["id"] "REFUSED" c["kinds"]~makeString("L", " ")
    iterate
  end
  st = status(x12, edf, c["standard"], r["text"])
  got = data(r["text"], c["standard"])
  want = data(c["expect"], c["standard"])
  if c~hasIndex("prefix") then do
    same = got~items <= want~items
    do k = 1 to got~items while same
      same = got[k] == want[k]
    end
    good = same & st == "VALID" & r["hang_on"] == "INCOMPLETE"
  end
  else good = st == "VALID" & got~makeString("L", "|") == want~makeString("L", "|") & r["hang_on"] == ""
  if good then ok = ok + 1
  else do
    wrong = wrong + 1
    say c["id"] st r["hang_on"] c["kinds"]~makeString("L", " ")
  end
end
say "right" ok "of" n "| refused" refused "| wrong" wrong
exit 0
::routine status
  use arg x12, edf, std, text
  signal on syntax name bad
  if std == "X12" then d = x12~fromText(text, "memory:r.x12")
  else d = edf~fromText(text, "memory:r.edi")
  return d~validateEnvelope~status
bad:
  return "PARSE FAILED"
/* the data segments: everything but the envelope */
::routine data
  use arg text, std
  t = text~changeStr("0a"x, "")~changeStr("0d"x, "")
  if std == "X12" then list = t~makeArray("~")
  else do
    if t~left(3) == "UNA" then t = t~substr(10)
    list = t~changeStr("?'", "01"x)~makeArray("'")
  end
  out = .array~new
  do sg over list
    id = sg~left(3)
    if wordpos(id, "ISA IEA UNB UNZ UNH UNT UNA") > 0 then iterate
    if sg~left(3) == "GS*" | sg~left(3) == "GE*" | sg~left(3) == "ST*" | sg~left(3) == "SE*" then iterate
    if sg == "" then iterate
    out~append(sg)
  end
  return out
::requires "RepairEdi.cls"
::requires "SlamDecisionMcp.cls"
