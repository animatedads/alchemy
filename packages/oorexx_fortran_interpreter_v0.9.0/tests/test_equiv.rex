src = "PROGRAM T" || "0A"x || "EQUIVALENCE (A, B)" || "0A"x || "A = 5" || "0A"x || "WRITE(*,*) B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("5") > 0 then say "PASS equiv"
else say "FAIL equiv"
::requires "FtEngine.cls"
