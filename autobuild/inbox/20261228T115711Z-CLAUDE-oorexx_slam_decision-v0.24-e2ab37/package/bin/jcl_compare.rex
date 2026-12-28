/* jcl_compare.rex -- SLAM's JCL verdicts beside a real JES2's.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *  Usage:  rexx bin/jcl_compare.rex KEYFILE [all]
 *  KEYFILE is written by bin/jcl_oracle.rex.
 */
parse arg keyFile show .
s = .stream~new(keyFile)
if s~open("read") \= "READY:" then do; say "cannot read" keyFile; exit 2; end
t = .directory~new
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  d = .json~new~fromJson(.JsonText~utf8(line))
  p = .JclRepair~repair(d["in"])
  slam = "wrong"
  if p["valid"] = 1 then slam = "right"
  key = d["kind"] "JES" d["verdict"]~left(7) "SLAM" slam
  if d["kind"] == "F" then key = key d["id"]~makeArray(".")[2]
  if t~hasIndex(key) then t[key] = t[key] + 1; else t[key] = 1
  m = ""
  do x over d["messages"]
    m = m x || ";"
  end
  c = ""
  do e over p["edits"]
    w = e["code"]
    if w == "NO_FIX" then w = "NO_FIX" e["what"]~left(70)
    c = c w || ";"
  end
  do e over p["warnings"]
    c = c "(warn" e["code"] || ")"
  end
  agree = (d["verdict"] == "ACCEPT") = (slam == "right")
  if d["kind"] == "V" & (\agree | show == "all") then say d["id"] d["verdict"]~left(6) slam "|" d["what"]~left(64)~strip "| JES" m "| SLAM" c
  if d["kind"] == "R" & \agree then say "R" d["id"] d["verdict"] slam m c
  if d~hasIndex("repair_verdict") then if d["repair_verdict"] \== "ACCEPT" then do
    say "REPAIR" d["id"] d["repair_verdict"] "|" d["what"]~left(60)~strip
    do x over d["repair_messages"]
      say "        " x
    end
  end
end
do k over t~allIndexes~sort
  say k":" t[k]
end
::requires "RepairJcl.cls"
::requires "SlamDecisionRun.cls"
