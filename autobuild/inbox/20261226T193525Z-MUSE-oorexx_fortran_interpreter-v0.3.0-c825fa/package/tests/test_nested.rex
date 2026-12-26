src = "PROGRAM T" || "0A"x || "INTEGER I, J" || "0A"x || "DO I = 1, 2" || "0A"x || "DO J = 1, 2" || "0A"x || "WRITE(*,*) I, J" || "0A"x || "END DO" || "0A"x || "END DO" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("1 1") > 0 & r["output"]~pos("2 2") > 0 then say "PASS nested"
else say "FAIL nested"
::requires "FtEngine.cls"
