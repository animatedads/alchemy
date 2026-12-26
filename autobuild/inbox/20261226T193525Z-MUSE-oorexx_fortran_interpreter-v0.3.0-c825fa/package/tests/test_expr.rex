src = "PROGRAM T" || "0A"x || "F = 212" || "0A"x || "C = (F-32)*5./9." || "0A"x || "WRITE(*,*) C" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
/* 212 F = 100 C */
if r["output"]~pos("100") > 0 then say "PASS expr"
else say "FAIL expr"
::requires "FtEngine.cls"
