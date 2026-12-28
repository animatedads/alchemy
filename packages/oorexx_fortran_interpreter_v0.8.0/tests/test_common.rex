src = "PROGRAM T" || "0A"x || "COMMON /DATA/ A, B" || "0A"x || "A = 5" || "0A"x || "B = 7" || "0A"x || "WRITE(*,*) A, B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("5") > 0 & r["output"]~pos("7") > 0 then say "PASS common"
else say "FAIL common"
::requires "FtEngine.cls"
