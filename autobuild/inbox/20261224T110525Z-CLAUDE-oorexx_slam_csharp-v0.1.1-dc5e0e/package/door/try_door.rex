/* try_door.rex: format csharp through the door */
t = 'Public class A { int x = (int) "42"; }'
r = .RepairSectors~repair("csharp", t)
say r["text"] "|" r["hang_on"] "|" r["edits"]~items "edits"
if r~hasindex("warnings") then do e over r["warnings"]; say "  W" e["code"] e["what"]; end
say "check:" .RepairSectors~check("csharp", t)
say "json still:" .RepairSectors~repair("json", "{'a':1,}")["text"]
::requires "RepairSectors.cls"
