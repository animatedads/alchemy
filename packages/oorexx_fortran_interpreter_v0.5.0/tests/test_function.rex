src = "PROGRAM T" || "0A"x || "A = 2" || "0A"x || "B = 3" || "0A"x || "C = ADD(A, B)" || "0A"x || "WRITE(*,*) C" || "0A"x || "END" || "0A"x || "FUNCTION ADD(X, Y)" || "0A"x || "ADD = X + Y" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("5") > 0 then say "PASS function"
else say "FAIL function"
::requires "FtEngine.cls"
