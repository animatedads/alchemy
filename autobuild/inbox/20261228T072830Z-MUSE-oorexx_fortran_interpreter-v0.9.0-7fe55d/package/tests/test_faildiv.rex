src = "PROGRAM T" || "0A"x || "A = 1" || "0A"x || "B = 0" || "0A"x || "C = A / B" || "0A"x || "END"
e = .FtEngine~new
e~failDiv = .true
r = e~run(src)
if r["outcome"] = "REFUSE" & r["what"] = "DIV_ZERO" then say "PASS faildiv"
else say "FAIL faildiv"
::requires "FtEngine.cls"
