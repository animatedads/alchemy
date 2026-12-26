/* Self-contained: source embedded, no /tmp file (v0.2 fix). */
src = "PROGRAM T" || "0A"x || "REAL X" || "0A"x || -
  "X = 3.0 / 2.0" || "0A"x || "WRITE(*,*) X" || "0A"x || -
  "X = X / 2.0" || "0A"x || "WRITE(*,*) X" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
say r["output"]
if r["output"]~pos("1.5") > 0 & r["output"]~pos("0.75") > 0 then say "PASS ch0602"
else say "FAIL ch0602"
::requires "FtEngine.cls"
