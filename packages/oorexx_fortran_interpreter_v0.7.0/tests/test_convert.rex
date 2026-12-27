src = "PROGRAM T" || "0A"x || "INTEGER A" || "0A"x || "A = 42" || "0A"x || "OPEN(10, CONVERT='LITTLE_ENDIAN')" || "0A"x || "WRITE(10) A" || "0A"x || "END"
opts = .directory~new
opts["BYTEORDER"] = "big"
e = .FtEngine~new
e~dialect = .FtDialect~new(opts)
r = e~run(src)
hex = c2x(e~unitBytes(10))
say "hex:" hex
if hex = "040000002A00000004000000" then say "PASS convert"
else say "FAIL convert"
::requires "FtEngine.cls"
