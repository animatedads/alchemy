src = "PROGRAM T" || "0A"x || "INTEGER A(10)" || "0A"x || "A(0) = 1" || "0A"x || "END"
e = .FtEngine~new
e~failBounds = .true
r = e~run(src)
if r["outcome"] = "REFUSE" & r["what"] = "BOUNDS" then say "PASS failbounds"
else say "FAIL failbounds"
::requires "FtEngine.cls"
