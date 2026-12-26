src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "A = 42" || "0A"x || "WRITE(*, '(I5)') A" || "0A"x || "WRITE(*, '(A)') 'HI'" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
if r["output"]~pos("42") > 0 & r["output"]~pos("HI") > 0 then say "PASS fmt"
else say "FAIL fmt"
::requires "FtEngine.cls"
