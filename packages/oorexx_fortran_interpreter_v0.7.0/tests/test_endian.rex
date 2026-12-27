src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "A = 42" || "0A"x || "WRITE(10) A" || "0A"x || "END"
e = .FtEngine~new
r = e~run(src)
little = c2x(e~unitBytes(10))
opts = .directory~new
opts["BYTEORDER"] = "big"
e2 = .FtEngine~new
e2~dialect = .FtDialect~new(opts)
e2~run(src)
big = c2x(e2~unitBytes(10))
say "little:" little
say "big:" big
/* markers + payload: little 04000000 2A000000 04000000 ; big 00000004 0000002A 00000004 */
if little = "040000002A00000004000000" & big = "000000040000002A00000004" then say "PASS endian"
else say "FAIL endian"
::requires "FtEngine.cls"
