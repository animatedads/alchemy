src = "PROGRAM T" || "0A"x || "INTEGER A, B" || "0A"x || "A = 3" || "0A"x || "B = 7" || "0A"x || "WRITE(*,*) MIN(A, B, 1)" || "0A"x || "WRITE(*,*) MAX(A, B, 10)" || "0A"x || "WRITE(*,*) SIGN(5, -1)" || "0A"x || "WRITE(*,*) SQRT(4)" || "0A"x || "WRITE(*,*) IAND(15, 7)" || "0A"x || "WRITE(*,*) IOR(8, 3)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("1") > 0 & r["output"]~pos("10") > 0 & r["output"]~pos("-5") > 0 & r["output"]~pos("2") > 0 & r["output"]~pos("7") > 0 & r["output"]~pos("11") > 0 then say "PASS more-intr"
else say "FAIL more-intr"
::requires "FtEngine.cls"
