src = "PROGRAM T" || "0A"x || "INTEGER A, B" || "0A"x || "A = 1" || "0A"x || "B = 2" || "0A"x || "WRITE(10) A, B" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
h = c2x(e~unitBytes(10))
say "hex:" h
/* marker(8) + 1 + 2 + marker(8) */
if h = "08000000010000000200000008000000" then say "PASS multi"
else say "FAIL multi"
::requires "FtEngine.cls"
