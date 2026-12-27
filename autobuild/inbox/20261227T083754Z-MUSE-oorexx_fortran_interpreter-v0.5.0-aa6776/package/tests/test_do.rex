src = "PROGRAM T" || "0A"x || "INTEGER I" || "0A"x || "DO I = 1, 3" || "0A"x || "WRITE(*,*) I" || "0A"x || "END DO" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("1") > 0 & r["output"]~pos("3") > 0 then say "PASS free-do"
else say "FAIL free-do"
::requires "FtEngine.cls"
