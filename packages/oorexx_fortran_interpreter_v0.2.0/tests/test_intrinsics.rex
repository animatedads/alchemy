src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "A = -5" || "0A"x || "WRITE(*,*) ABS(A)" || "0A"x || "WRITE(*,*) MOD(17, 5)" || "0A"x || "WRITE(*,*) HUGE(A)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("5") > 0 & r["output"]~pos("2") > 0 & r["output"]~pos("2147483647") > 0 then say "PASS intrinsics"
else say "FAIL intrinsics"
::requires "FtEngine.cls"
