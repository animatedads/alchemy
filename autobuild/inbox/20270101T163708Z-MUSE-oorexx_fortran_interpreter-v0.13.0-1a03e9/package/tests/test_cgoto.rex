src = "PROGRAM T" || "0A"x || "I = 2" || "0A"x || "GOTO (10, 20, 30), I" || "0A"x || "10 WRITE(*,*) 1" || "0A"x || "GOTO 99" || "0A"x || "20 WRITE(*,*) 2" || "0A"x || "GOTO 99" || "0A"x || "30 WRITE(*,*) 3" || "0A"x || "99 CONTINUE" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("2") > 0 & r["output"]~pos("1") = 0 then say "PASS cgoto"
else say "FAIL cgoto"
::requires "FtEngine.cls"
