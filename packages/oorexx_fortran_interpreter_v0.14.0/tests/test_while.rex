src = "PROGRAM T" || "0A"x || "INTEGER I" || "0A"x || "I = 1" || "0A"x || "DO WHILE (I .LT. 4)" || "0A"x || "WRITE(*,*) I" || "0A"x || "I = I + 1" || "0A"x || "END DO" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("1") > 0 & r["output"]~pos("3") > 0 & r["output"]~pos("4") = 0 then say "PASS while"
else say "FAIL while"
::requires "FtEngine.cls"
