src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "A = 15" || "0A"x || "WRITE(*,*) NOT(A)" || "0A"x || "WRITE(*,*) ISHFT(A, 2)" || "0A"x || "WRITE(*,*) IEOR(15, 7)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("60") > 0 & r["output"]~pos("8") > 0 then say "PASS bits"
else say "FAIL bits"
::requires "FtEngine.cls"
