src = "PROGRAM T" || "0A"x || "I = 5" || "0A"x || "X = 2" || "0A"x || "WRITE(*,*) I + X" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "out:[" || r["output"] || "]"
if r["output"]~pos("7") > 0 then say "PASS implicit"
else say "FAIL implicit"
::requires "FtEngine.cls"
