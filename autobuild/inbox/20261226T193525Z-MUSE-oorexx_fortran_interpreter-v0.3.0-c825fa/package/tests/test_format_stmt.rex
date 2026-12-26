src = "PROGRAM T" || "0A"x || "INTEGER I" || "0A"x || "DO 10 I = 1, 3" || "0A"x || "PRINT 100, I, I*2" || "0A"x || "100 FORMAT (' ',I2,' * 2 = ',I2)" || "0A"x || "10 CONTINUE" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("* 2 =") > 0 & r["output"]~pos("6") > 0 then say "PASS format-stmt"
else say "FAIL format-stmt"
::requires "FtEngine.cls"
