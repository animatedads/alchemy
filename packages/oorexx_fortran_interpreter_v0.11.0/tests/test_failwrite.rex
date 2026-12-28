src = "PROGRAM T" || "0A"x || "WRITE(*,*) 1" || "0A"x || "WRITE(*,*) 2" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say "normal:" r["outcome"]
e2 = .FtEngine~new
e2~failWrite = .true
r2 = e2~run(src)
say "injected:" r2["outcome"] r2["what"]
if r["outcome"] = "RETURN" & r2["outcome"] = "REFUSE" & r2["what"] = "WRITE_FAILURE" then say "PASS failwrite"
else say "FAIL failwrite"
::requires "FtEngine.cls"
