src = "PROGRAM T" || "0A"x || "CHARACTER*20 BUF" || "0A"x || "INTEGER A, B" || "0A"x || "BUF = '3 4'" || "0A"x || "READ(BUF, *) A, B" || "0A"x || "WRITE(*,*) A + B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
if r["output"]~pos("7") > 0 then say "PASS internal"
else say "FAIL internal"
::requires "FtEngine.cls"
