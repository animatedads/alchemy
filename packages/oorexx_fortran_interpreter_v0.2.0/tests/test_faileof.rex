src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "READ(*,*) A" || "0A"x || "END"
e = .FtEngine~new
e~failEOF = .true
r = e~run(src)
if r["outcome"] = "REFUSE" & r["what"] = "EOF" then say "PASS faileof"
else say "FAIL faileof"
::requires "FtEngine.cls"
