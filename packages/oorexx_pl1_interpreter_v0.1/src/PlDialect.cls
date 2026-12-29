/* PlDialect.cls - flavours of PL/I as modules that are plugged in.            */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/*                                                                            */
/* A flavour is an object of a class made from PlDialect. It says what its    */
/* compiler and machine do where the language leaves it open: the greatest    */
/* precisions, the bytes of FIXED BINARY, the order of characters, and which  */
/* statements it has at all.                                                  */
/*   e = .PlEngine~new; e~dialect = .PlDialectEnterpriseZos~new               */
/* The flavour where nothing is given is Enterprise PL/I rules on a           */
/* workstation: ASCII, least byte first.                                      */
::options digits 80 novalue error

::class PlDialect public
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-28"
::attribute name unguarded
::attribute maxFixedDec unguarded     -- LIMITS(FIXEDDEC(15)); 31 may be set
::attribute maxFixedBin unguarded     -- LIMITS(FIXEDBIN(31))
::attribute byteOrder unguarded       -- LITTLE or BIG, for FIXED BINARY in records
::attribute floatMax unguarded

::method init
  expose name maxFixedDec maxFixedBin byteOrder floatMax
  name = "workstation"
  maxFixedDec = 15
  maxFixedBin = 31
  byteOrder = "LITTLE"
  floatMax = 1.797E+308

/* bits of storage of FIXED BINARY(p) */
::method fixedBinBits
  use arg p
  if p <= 7 then return 8
  if p <= 15 then return 16
  if p <= 31 then return 32
  return 64

/* a string as it is to be compared: the order of the character set */
::method collate
  use arg s
  return s

/* "" when the flavour has the statement, else why it has not */
::method checkStatement
  use arg s
  return ""

/* ---------------------------------------- Enterprise PL/I for z/OS: EBCDIC */
::class PlDialectEnterpriseZos public subclass PlDialect
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-28"

::method init
  expose table
  self~init:super
  self~name = "enterprise-zos"
  self~byteOrder = "BIG"
  self~floatMax = 7.2E+75
  /* code page 037: the EBCDIC code of each ISO 8859-1 character */
  table = ("00010203372D2E2F1605250B0C0D0E0F101112133C3D322618193F271C1D1E1F" ||,
           "405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F" ||,
           "7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D" ||,
           "79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A107" ||,
           "202122232415061728292A2B2C090A1B30311A333435360838393A3B04143EFF" ||,
           "41AA4AB19FB26AB5BDB49A8A5FCAAFBC908FEAFABEA0B6B39DDA9B8BB7B8B9AB" ||,
           "6465626663679E687471727378757677AC69EDEEEBEFECBF80FDFEFBFCADAE59" ||,
           "4445424643479C4854515253585556578C49CDCECBCFCCE170DDDEDBDC8D8EDF")~x2c

/* in EBCDIC lower case comes before upper case, and letters before digits */
::method collate
  expose table
  use arg s
  return s~translate(table)

/* --------------------------- PL/I (F), the compiler of OS/360 and MVS 3.8j */
::class PlDialectF public subclass PlDialectEnterpriseZos
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-28"

::method init
  self~init:super
  self~name = "f"

::method fixedBinBits
  use arg p
  if p <= 15 then return 16
  return 32

::method checkStatement
  use arg s
  k = s~kind
  if k == "SELECT" then return "PL/I (F) has no SELECT group; it came with the later compilers. Write IF ... THEN ... ELSE IF"
  if k == "LEAVE" | k == "ITERATE" then return "PL/I (F) has no" k "statement; write GO TO a label"
  if k == "LOOP" then do
    if s~untilE \== .nil then return "PL/I (F) has no UNTIL option of DO"
    if s~forever == 1 then return "PL/I (F) has no DO FOREVER; write DO WHILE('1'B)"
    if s~specs \== .nil then do sp over s~specs
      if sp~untilE \== .nil then return "PL/I (F) has no UNTIL option of DO"
      if sp~repeatE \== .nil then return "PL/I (F) has no REPEAT option of DO"
    end
  end
  if k == "PROC" then do pn over s~names
    if pn~length > 31 then return "PL/I (F) allows names of 31 characters;" pn "is longer"
  end
  return ""
