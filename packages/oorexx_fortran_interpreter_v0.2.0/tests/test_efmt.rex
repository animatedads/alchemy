src = "PROGRAM T" || "0A"x || "REAL X" || "0A"x || "X = 12345.67" || "0A"x || "PRINT 100, X" || "0A"x || "100 FORMAT (' val = ', E14.6)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("E+04") > 0 then say "PASS efmt"
else say "FAIL efmt"
::requires "FtEngine.cls"
