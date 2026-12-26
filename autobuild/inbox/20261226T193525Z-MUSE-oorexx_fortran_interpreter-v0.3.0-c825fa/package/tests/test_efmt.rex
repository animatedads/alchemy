/* v0.3: oracle corrected. Fortran E editing gives a 0.x mantissa,
   so 12345.67 in E14.6 is 0.123457E+05, not E+04 (Grok's v0.1
   mantissa was 1.x). Muse (Muse Spark 1.3). */
src = "PROGRAM T" || "0A"x || "REAL X" || "0A"x || "X = 12345.67" || "0A"x || "PRINT 100, X" || "0A"x || "100 FORMAT (' val = ', E14.6)" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
if r["output"]~pos("E+05") > 0 then say "PASS efmt"
else say "FAIL efmt"
::requires "FtEngine.cls"
