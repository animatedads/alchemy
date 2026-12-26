src = "C fixed" || "0A"x || "      PROGRAM T" || "0A"x || "      INTEGER I" || "0A"x || "      DO 10 I = 1, 3" || "0A"x || "         WRITE(*,*) I" || "0A"x || "   10 CONTINUE" || "0A"x || "      END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("1") > 0 & r["output"]~pos("3") > 0 then say "PASS fixed"
else say "FAIL fixed"
::requires "FtEngine.cls"
