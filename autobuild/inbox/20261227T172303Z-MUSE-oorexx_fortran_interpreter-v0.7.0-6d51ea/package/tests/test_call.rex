src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "A = 5" || "0A"x || "CALL DOUBLE(A)" || "0A"x || "WRITE(*,*) A" || "0A"x || "END" || "0A"x || "SUBROUTINE DOUBLE(X)" || "0A"x || "X = X * 2" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
if r["output"]~pos("10") > 0 then say "PASS call"
else say "FAIL call"
::requires "FtEngine.cls"
