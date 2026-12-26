src = "PROGRAM T" || "0A"x || "REAL X" || "0A"x || "X = 3.14159" || "0A"x || "PRINT 100, X" || "0A"x || "100 FORMAT (' pi = ', F8.3)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
if r["output"]~pos("3.142") > 0 then say "PASS ffmt"
else say "FAIL ffmt"
::requires "FtEngine.cls"
