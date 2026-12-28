d = .FtDialect~new
h1 = c2x(d~packReal(1.0, 4))
h2 = c2x(d~packReal(2.0, 4))
hm = c2x(d~packReal(-1.0, 4))
say "1.0:" h1 "2.0:" h2 "-1:" hm
/* little-endian IEEE: 1.0=0000803F, 2.0=00000040, -1.0=000080BF */
if h1 = "0000803F" & h2 = "00000040" & hm = "000080BF" then say "PASS real"
else say "FAIL real"
::requires "FtDialect.cls"
