src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "READ(*,*) A" || "0A"x || "END"
e = .FtEngine~new
e~failRead = .true
r = e~run(src)
if r["outcome"] = "REFUSE" & r["what"] = "READ_FAILURE" then say "PASS failread"
else say "FAIL failread"
::requires "FtEngine.cls"
