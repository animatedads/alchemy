d = .FtDialect~new
h1 = c2x(d~packReal(1.0, 8))
h2 = c2x(d~packReal(2.0, 8))
hm = c2x(d~packReal(-1.0, 8))
say "1.0:" h1
say "2.0:" h2
say "-1:" hm
/* little IEEE double: 1.0=000000000000F03F, 2.0=0000000000000040, -1=000000000000F0BF */
if h1 = "000000000000F03F" & h2 = "0000000000000040" & hm = "000000000000F0BF" then say "PASS double"
else say "FAIL double"
::requires "FtDialect.cls"
