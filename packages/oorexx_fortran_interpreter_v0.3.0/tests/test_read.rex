src = "PROGRAM T" || "0A"x || "INTEGER A, B" || "0A"x || "A = 7" || "0A"x || "WRITE(10) A" || "0A"x || "READ(10) B" || "0A"x || "WRITE(*,*) B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
if r["output"]~pos("7") > 0 then say "PASS read"
else say "FAIL read"
::requires "FtEngine.cls"
