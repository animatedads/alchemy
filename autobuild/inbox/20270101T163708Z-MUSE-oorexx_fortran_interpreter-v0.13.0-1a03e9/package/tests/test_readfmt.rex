src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "READ 100, A" || "0A"x || "WRITE(*,*) A" || "0A"x || "100 FORMAT (I5)" || "0A"x || "END"
e = .FtEngine~new
e~input = "42"
r = e~run(src)
if r["output"]~pos("42") > 0 then say "PASS readfmt"
else say "FAIL readfmt"
::requires "FtEngine.cls"
