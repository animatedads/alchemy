src = "PROGRAM T" || "0A"x || "DATA A, B / 3, 7 /" || "0A"x || "WRITE(*,*) A, B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("3") > 0 & r["output"]~pos("7") > 0 then say "PASS data"
else say "FAIL data"
::requires "FtEngine.cls"
