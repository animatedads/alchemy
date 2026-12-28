src = "PROGRAM T" || "0A"x || "PARAMETER (N = 12)" || "0A"x || "WRITE(*,*) N" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("12") > 0 then say "PASS param"
else say "FAIL param"
::requires "FtEngine.cls"
