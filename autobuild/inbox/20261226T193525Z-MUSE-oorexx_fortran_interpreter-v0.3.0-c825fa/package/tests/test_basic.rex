src = "PROGRAM T" || "0A"x || "INTEGER A, B" || "0A"x || "A = 2" || "0A"x || "B = 3" || "0A"x || "WRITE(*,*) A+B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "outcome:" r["outcome"]
say "output:[" || r["output"] || "]"
say "steps:" r["steps"]
if r["outcome"] = "RETURN" & r["output"]~pos("5") > 0 then say "PASS"
else say "FAIL"
::requires "FtEngine.cls"
