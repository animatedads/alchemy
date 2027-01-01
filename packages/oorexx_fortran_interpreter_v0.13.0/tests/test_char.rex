src = "PROGRAM T" || "0A"x || "CHARACTER*8 NAME" || "0A"x || "NAME = 'HELLO'" || "0A"x || "PRINT 100, NAME" || "0A"x || "100 FORMAT (' name = ', A)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("HELLO") > 0 then say "PASS char"
else say "FAIL char"
::requires "FtEngine.cls"
