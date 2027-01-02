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
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute name unguarded
/* LIMITS(FIXEDDEC(N1,N2)) and LIMITS(FIXEDBIN(M1,M2)): the second number is the most that can be   */
/* declared and that conversions give; the first the most that arithmetic gives, as long as no       */
/* operand has more. (15,31) and (31,63) are the defaults of Enterprise PL/I (Programming Guide).    */
::attribute maxFixedDec get unguarded      -- N2
::attribute maxFixedBin get unguarded      -- M2
::attribute calcFixedDec unguarded         -- N1
::attribute calcFixedBin unguarded         -- M1
/* one number, as LIMITS(FIXEDDEC(31)) has it, stands for both */
::attribute maxFixedDec set unguarded
  expose maxFixedDec calcFixedDec
  use arg maxFixedDec
  calcFixedDec = maxFixedDec
::attribute maxFixedBin set unguarded
  expose maxFixedBin calcFixedBin
  use arg maxFixedBin
  calcFixedBin = maxFixedBin
::method limitDec
  expose maxFixedDec calcFixedDec
  use arg calcFixedDec, maxFixedDec = (calcFixedDec)
::method limitBin
  expose maxFixedBin calcFixedBin
  use arg calcFixedBin, maxFixedBin = (calcFixedBin)
::attribute byteOrder unguarded       -- LITTLE or BIG, for FIXED BINARY in records
::attribute floatMax unguarded
::attribute ebcdicRecords unguarded   -- CHARACTER and PICTURE in records are EBCDIC bytes
::attribute char48 unguarded          -- the source is written in the 48-character set (CHAR48)
::attribute subsetG unguarded         -- the stricter rules of the General-Purpose Subset
::attribute implicitDeclare unguarded -- a name that is not declared becomes a variable
::attribute assignOverflowRaises unguarded -- a value too large for its target raises fixedoverflow
::attribute decimalAssignRaises unguarded -- DECIMAL(FOFLONASGN): FIXED DECIMAL to FIXED DECIMAL, and digits are lost
::attribute movesAlike unguarded -- between two FIXED DECIMAL or pictures with the very same attributes the bytes are moved (MVC)
::attribute shortCircuit unguarded -- IF A & B: B is not evaluated when A is false (LR, IF statement)
::attribute nullSys unguarded -- DEFAULT(NULLSYS): NULL() is zero, as SYSNULL() is
::attribute nullText unguarded -- DEFAULT(NULLSTRPTR(...)): what '' is for a pointer, NULL, SYSNULL or STRICT (an error)
::attribute nullInit unguarded -- DEFAULT(NULLINIT(...)): what NULLINIT gives a pointer, NULL or SYSNULL
::attribute hexCurrent unguarded -- USAGE(HEX(CURRENTSIZE))
::attribute roundAns unguarded -- USAGE(ROUND(ANS))
::attribute givenRaisesFor unguarded -- the built-in functions among ADD MULTIPLY DIVIDE that DECIMAL(FOFLON...) names
::attribute givenOverflowRaises unguarded -- DECIMAL(FOFLONMULT FOFLONDIV): MULTIPLY(x, y, p) and its like, and p is too small
::attribute binaryOverflowRaises unguarded -- fixedoverflow is raised for FIXED BINARY too
::attribute unspecOfAggregates unguarded -- "ALL": one string of bits; "IBM", "ANS": the suboptions of USAGE(UNSPEC()); "NONE"
::attribute laxRules unguarded -- RULES(LAXCTL LAXDCL LAXIF LAXBIF): what the compiler lets pass; the notes say what it does not
::attribute arrayPrec unguarded -- CMPAT: the binary precision of HBOUND, LBOUND and DIM; 0 is that of the others
::attribute ansDefaults unguarded -- DEFAULT(ANS): without attributes FIXED BINARY(31), and FIXED DECIMAL(10)
::attribute initAuto unguarded -- INITAUTO: what has no INITIAL begins as zero or blanks
::attribute sysParm unguarded  -- SYSPARM: the text that the preprocessor gets from SYSPARM()
::attribute enabledAtStart unguarded -- PREFIX: the conditions that are enabled where no prefix says so
::attribute notSigns unguarded -- NOT('..')
::attribute orSigns unguarded -- OR('..')
::attribute memberMargins unguarded -- (left, right) of the source, for what it includes; .nil for all columns
::attribute given unguarded -- the compiler options as they were written, for JSON and XML
::attribute spelled unguarded -- CASE(ASIS): names with the letters of their DECLARE
::attribute optionNotes unguarded -- options that would change what a program does and are not taken
::attribute shortRecordRaises unguarded    -- a record shorter than its variable raises record
::attribute faultReturnRaises unguarded     -- normal return from a zerodivide, overflow, invalidop or subscriptrange unit raises error

::method init
  expose name maxFixedDec maxFixedBin calcFixedDec calcFixedBin byteOrder floatMax ebcdicRecords char48 subsetG implicitDeclare assignOverflowRaises shortRecordRaises faultReturnRaises
  char48 = .false
  self~dateWindow = 1950
  self~respectDate = .false
  faultReturnRaises = .true
  ebcdicRecords = .false
  subsetG = .false
  implicitDeclare = .true
  assignOverflowRaises = .false
  self~decimalAssignRaises = .false
  self~givenOverflowRaises = .false
  self~binaryOverflowRaises = .false
  self~bifPrec = 31
  self~arrayPrec = 0
  self~nullSys = .false
  self~nullText = "NULL"
  self~nullInit = "NULL"
  self~shortCircuit = .true
  self~movesAlike = .false
  self~hexCurrent = .false
  self~roundAns = .false
  self~givenRaisesFor = ""
  self~ansDefaults = .false
  self~initAuto = .false
  self~sysParm = ""
  self~enabledAtStart = "CONVERSION FIXEDOVERFLOW OVERFLOW UNDERFLOW ZERODIVIDE INVALIDOP"
  self~notSigns = ""
  self~orSigns = ""
  self~optionNotes = .array~new
  self~given = ""
  self~memberMargins = .nil
  self~spelled = .directory~new
  self~laxRules = "CTL DCL IF BIF CLOSE SCALE"
  self~unspecOfAggregates = "ALL"
  shortRecordRaises = .false
  name = "workstation"
  calcFixedDec = 15
  maxFixedDec = 31
  calcFixedBin = 31
  maxFixedBin = 63
  byteOrder = "LITTLE"
  floatMax = 1.797E+308

::method lax
  use arg w
  return self~laxRules~wordPos(w) > 0

/* the compiler options of a *PROCESS line, or of --options, that change what a program does; the others are passed by */
::method compilerOptions
  use arg text
  u = text~upper~space(0)
  if u~pos("CHAR48") > 0 | u~pos("CHARSET(48") > 0 then self~char48 = .true
  parse var u "RESPECT(" what ")"
  if what~pos("DATE") > 0 then self~respectDate = .true
  parse var u "WINDOW(" what ")"
  if what~datatype("W") then self~dateWindow = what
  if self~name == "f" | self~subsetG then return
  parse var u "BIFPREC(" what ")"
  if what == 15 | what == 31 then self~bifPrec = what
  /* DECIMAL(FOFLONASGN NOFOFLONMULT): the blanks are gone, so NO is looked for right before the word */
  if u~pos("FOFLONASGN") > 0 then self~decimalAssignRaises = (u~pos("NOFOFLONASGN") = 0)
  do pair over .array~of("FOFLONMULT MULTIPLY", "FOFLONDIV DIVIDE", "FOFLONADD ADD SUBTRACT")
    parse var pair w names
    if u~pos(w) = 0 then iterate
    do nm over names~makeArray(" ")
      self~givenRaisesFor = self~givenRaisesFor~changeStr(nm, "")~space
      if u~pos("NO"w) = 0 then self~givenRaisesFor = (self~givenRaisesFor nm)~strip
    end
  end
  parse var u "UNSPEC(" what ")"
  if what == "IBM" | what == "ANS" then self~unspecOfAggregates = what
  /* RULES(LAXDCL NOLAXIF): each word by itself, the others stay as they were */
  do w over "CTL DCL IF BIF SCALE"~makeArray(" ")
    if u~pos("LAX"w) = 0 then iterate
    self~laxRules = self~laxRules~changeStr(w, "")~space
    if u~pos("NOLAX"w) = 0 then self~laxRules = (self~laxRules w)~strip
  end
  if u~pos("MULTICLOSE") > 0 then do
    self~laxRules = self~laxRules~changeStr("CLOSE", "")~space
    if u~pos("NOMULTICLOSE") = 0 then self~laxRules = (self~laxRules "CLOSE")~strip
  end
  self~moreOptions(text, u)
  /* LIMITS(FIXEDDEC(15,31) FIXEDBIN(31,63)), as the compiler takes it */
  if u~pos("LIMITS(") = 0 then return
  parse var u "FIXEDDEC(" what ")"
  parse var what n1 "," n2
  if (n1 == 15 | n1 == 31) & (n2 == "" | n2 == 31 | n2 == n1) then self~limitDec(n1, (n2 == "")~?(n1, n2))
  parse var u "FIXEDBIN(" what ")"
  parse var what n1 "," n2
  if (n1 == 31 | n1 == 63) & (n2 == "" | n2 == 63) then self~limitBin(n1, 63)

/* CMPAT, DEFAULT, INITAUTO, PREFIX, NOT, OR; and a word for each that is not taken */
/* MARGINS: an included member has the columns of the source that includes it */
::method withinMargins
  use arg text
  m = self~memberMargins
  if m == .nil then return text
  out = .mutableBuffer~new
  do line over text~makeArray("0A"x)
    out~append(line~substr(m[1], m[2] - m[1] + 1)~strip("T"), "0A"x)
  end
  return out~string

::method moreOptions
  use arg text, u
  self~given = self~given text
  what = self~optionText(text, "JSON")~upper
  if what~pos("PARSE(V2)") > 0 then self~optionNotes~append("JSON(PARSE(V2))")
  if self~optionText(what, "ENCODING") \== "" & self~optionText(what, "ENCODING") \== "UTF8" then self~optionNotes~append("JSON(ENCODING("self~optionText(what, "ENCODING")"))")
  parse var u "CMPAT(" what ")"
  select
    when what == "" then nop
    when what == "V1" then self~arrayPrec = 15
    when what == "V3" then self~arrayPrec = 63
    otherwise self~arrayPrec = 31
  end
  what = self~optionText(text, "DEFAULT")
  if what == "" then what = self~optionText(text, "DFT")
  words = what~upper~translate("   ", "(),")
  if words~wordPos("ANS") > 0 then self~ansDefaults = .true
  if words~wordPos("IBM") > 0 then self~ansDefaults = .false
  top = self~optionNames(text)
  if top~wordPos("INITAUTO") > 0 then self~initAuto = .true
  if top~wordPos("NOINITAUTO") > 0 then self~initAuto = .false
  what = self~optionText(text, "SYSPARM")
  if what \== "" then self~sysParm = what~strip("B", "'")~changeStr("''", "'")
  what = self~optionText(text, "PREFIX")~upper~translate(" ", ",")
  do w over what~makeArray(" ")
    if w == "" then iterate
    on = .true
    c = self~conditionName(w)
    if c == "" then if w~left(2) == "NO" then do
      on = .false
      c = self~conditionName(w~substr(3))
    end
    if c == "" then do
      self~optionNotes~append("PREFIX("w")")
      iterate
    end
    now = self~enabledAtStart~space
    at = now~wordPos(c)
    if on & at = 0 then now = now c
    if \on & at > 0 then now = now~delWord(at, 1)
    self~enabledAtStart = now~space
  end
  self~notSigns = self~notSigns || self~signsOf(text, "NOT")
  self~orSigns = self~orSigns || self~signsOf(text, "OR")
  /* not taken, and a program can do something else for it */
  do w over "INITBASED INITCTL INITSTATIC"~makeArray(" ")
    if top~wordPos(w) > 0 then self~optionNotes~append(w)
  end
  if self~optionText(text, "RULES")~upper~translate("   ", "(),")~wordPos("ANS") > 0 then self~optionNotes~append("RULES(ANS)")
  if u~pos("ROUND(ANS)") > 0 then self~roundAns = .true
  if u~pos("ROUND(IBM)") > 0 then self~roundAns = .false
  if u~pos("HEX(CURRENTSIZE)") > 0 then self~hexCurrent = .true
  if u~pos("HEX(SIZE)") > 0 then self~hexCurrent = .false
  if words~wordPos("NULLSYS") > 0 then self~nullSys = .true
  if words~wordPos("NULL370") > 0 then self~nullSys = .false
  do w over .array~of("NULL", "SYSNULL", "STRICT")
    if u~pos("NULLSTRPTR("w")") > 0 then self~nullText = w
    if u~pos("NULLINIT("w")") > 0 then if w \== "STRICT" then self~nullInit = w
  end
  if u~pos("SUBSTR(LOOSE)") > 0 then self~optionNotes~append("USAGE(SUBSTR(LOOSE))")
  do w over "ASCII IEEE NONNATIVE NOEVENDEC INITFILL"~makeArray(" ")
    if words~wordPos(w) > 0 then self~optionNotes~append("DEFAULT("w")")
  end

::method conditionName
  use arg w
  short = "ZDIV ZERODIVIDE FOFL FIXEDOVERFLOW OFL OVERFLOW UFL UNDERFLOW CONV CONVERSION SUBRG SUBSCRIPTRANGE STRG STRINGRANGE STRZ STRINGSIZE"
  i = short~wordPos(w)
  if i % 2 * 2 \= i & i > 0 then return short~word(i + 1)
  if "ZERODIVIDE FIXEDOVERFLOW OVERFLOW UNDERFLOW CONVERSION SUBSCRIPTRANGE STRINGRANGE STRINGSIZE SIZE INVALIDOP"~wordPos(w) > 0 then return w
  return ""

/* the names of the options, without what stands in their parentheses or in quotes */
::method optionNames
  use arg text
  deep = 0
  quoted = .false
  out = .mutableBuffer~new
  do i = 1 to text~length
    c = text~subchar(i)
    if c == "'" then quoted = \quoted
    else if quoted then nop
    else if c == "(" then deep = deep + 1
    else if c == ")" then do
      deep = deep - 1
      out~append(" ")
    end
    else if deep = 0 then out~append((c == "," | c == ";")~?(" ", c))
  end
  return out~string~upper~space

/* what stands between the parentheses of one option, "" when it is not there */
::method optionText
  use arg text, name
  u = text~upper
  from = 1
  do forever
    at = u~pos(name, from)
    if at = 0 then return ""
    from = at + name~length
    if at > 1 then if u~subchar(at - 1)~datatype("A") then iterate
    rest = text~substr(from)
    if rest~strip("L")~left(1) \== "(" then iterate
    s = rest~pos("(")
    deep = 0
    quoted = .false
    do i = s to rest~length
      c = rest~subchar(i)
      if c == "'" then quoted = \quoted
      if quoted then iterate
      if c == "(" then deep = deep + 1
      if c == ")" then deep = deep - 1
      if deep = 0 then return rest~substr(s + 1, i - s - 1)
    end
    return ""
  end

/* NOT('~^') gives ~^ */
::method signsOf
  use arg text, name
  parse value self~optionText(text, name) with "'" signs "'"
  return signs

/* bits of storage of FIXED BINARY(p) */
/* the boundary of a CHARACTER VARYING declared ALIGNED, in bytes */
::method varyingAlignment
  return 1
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

/* the ONCODE of a condition that the system found (not one that was signalled) */
::method detectedCode
  use arg condition, code
  return code

/* "" when the flavour has the built-in function or subroutine, else why not */
/* a built-in function that runs in this flavour although the compiler may not have it */
::method doubtBuiltin
  return .false
::method checkBuiltin
  use arg name, argCount
  if "PLISHUTDN PLICOMMIT PLIROLLBACK PLIRCVMSG PLIIOFDB PLIOPNFDB"~wordPos(name) > 0 then return name "is a" (name == "PLISHUTDN")~?("function", "subroutine") "of AS/400 PL/I, and not of this flavour"
  if name == "NULLO" then return "NULLO, the null offset, belongs to PL/I (F); here it is NULL()"
  return ""

/* characters as they lie in a record, and back */
/* the EBCDIC bytes of characters, in every flavour: for '123'E */
::method toEbcdic
  use arg s
  return .PlDialectEnterpriseZos~new~toStorage(s)
/* floating point in storage: IEEE (binary) or HEX (System/360) */
::method floatForm
  return "IEEE"
/* bytes of a float type: short or long; 0 where there is no byte model (extended) */
::method floatBytes
  use arg t
  if t~base == "BIN" then do
    if t~p <= self~shortFloatBits then return 4
    if t~p <= 53 then return 8
    if self~extendedFloat then if t~p <= 109 then return 16
    return 0
  end
  if t~p <= self~shortFloatDigits then return 4
  if t~p <= 16 then return 8
  if self~extendedFloat then if t~p <= 33 then return 16
  return 0
/* the greatest precision of FLOAT: Intel 64 and 18 (LR, limits, notes 4 and 5), z/OS 109 and 33 in the */
/* hexadecimal form, AS/400 53 and 16 (figure 9-2), (F) the same from my own knowledge                    */
::method floatLimit
  use arg base
  if self~name == "f" | self~subsetG then return (base == "BIN")~?(53, 16)
  if self~extendedFloat then return (base == "BIN")~?(109, 33)
  return (base == "BIN")~?(64, 18)
/* .true: FLOAT DECIMAL(17 to 33) and FLOAT BINARY(54 to 109) are 16 bytes, the extended form of System/370 */
::method extendedFloat
  return .false
::method shortFloatBits
  return 21
::method shortFloatDigits
  return 6
/* .true: the members of a structure are put on the boundaries of the machine */
::method aligns
  return .false
/* the boundary a value of this type is put on, in bytes */
::method alignment
  use arg t
  return 1
/* .true: a decimal constant too large for the FIXED DECIMAL variable it is assigned to is refused before the run */
::method constantMustFit
  return .false
/* the first year of the hundred years that a year of two digits is taken to lie in: WINDOW(1950) is what the compilers start with */
::attribute dateWindow unguarded      -- WINDOW(n)
::attribute respectDate unguarded     -- RESPECT(DATE): the attribute DATE is honoured
/* the length a line of stream input is filled up to with blanks: 0 is none */
::method inputRecordLength
  return 0
/* .true: READ has OPTIONS(POSITION(...) KEYSEARCH(...)), as AS/400 PL/I has */
::method readOptions
  return .false
/* a POINTER as bytes: its length, and the bytes of the null pointer in hexadecimal. */
/* The address itself is made up by the engine: see addressOf in PlStreamIO.cls.    */
::method pointerBytes
  return 4
::method nullPointerHex
  return "00000000"
/* .true: a POINTER is on its boundary even when the structure is UNALIGNED */
::method pointerAlwaysAligned
  return .false
/* .true: subscripts stand to the right of the whole qualified name, a member */
/* of an array of structures always has them, and there are no cross-sections  */
::method subscriptsAtRight
  return .false
/* .true: an operator takes single values only, no arrays or structures */
::method scalarOperands
  return .false
/* the binary precision of what the integer built-in functions answer */
/* (HBOUND, TALLY, MAXLENGTH, ONCODE and their like)                    */
::method intBits
  return 31
/* BIFPREC: that of COUNT, INDEX, INDEXR, LENGTH, LINENO, ONCOUNT, PAGENO, SEARCH, SEARCHR, SIGN, VERIFY, VERIFYR */
::attribute bifPrec unguarded
::method bifBits
  return self~bifPrec
::method arrayBits
  if self~arrayPrec > 0 then return self~arrayPrec
  return self~intBits
::method oncodeBits
  return self~intBits
/* the digits of an exponent, without its sign: two, or three where they are needed */
::method exponentText
  use arg e
  return e~right(max(2, e~length), "0")
/* what follows the digit of a floating-point value of precision 1 in its character form */
::method floatPoint
  return ""
/* blanks in front of a floating-point value of precision 1 in its character form */
/* the field has p + 6 places; with one digit there is no point to fill them */
::method floatPad
  use arg pd
  if pd = 1 then return " "
  return ""
/* ROUND(x, n) of a fixed value: .true keeps the scale of x with one digit more, .false gives scale n */
::method roundKeepsScale
  return .false
::method toStorage
  use arg s
  return s
::method fromStorage
  use arg s
  return s
::method toRecord
  use arg s
  return s
::method fromRecord
  use arg s
  return s

/* "" when the flavour has the statement, else why it has not */
::method checkStatement
  use arg s
  return ""

/* ---------------------------------------- Enterprise PL/I for z/OS: EBCDIC */
::class PlDialectEnterpriseZos public subclass PlDialect
/* System/360 and its descendants: FIXED BINARY of up to 15 digits on a halfword, */
/* longer on a fullword; strings, pictures and packed decimal on any byte.        */
/* Members are ALIGNED unless UNALIGNED is written.                               */
/* short floating point has 6 hexadecimal digits (FLOAT DECIMAL(6), FLOAT BINARY(21)), */
/* long has 14 (FLOAT DECIMAL(16), FLOAT BINARY(53))                                    */
/* SYSIN is card images */
::method inputRecordLength
  return 80
::method extendedFloat
  return .true
::method floatForm
  return "HEX"
::method aligns
  return .true
::method varyingAlignment
  if self~name == "enterprise-zos" then return 2
  return 1
::method alignment
  use arg t
  /* a number of 7 bits or fewer is one byte, on any byte (LR, Table 39) */
  if t~kind == "FIXED" & t~base == "BIN" then return self~fixedBinBits(t~p - (t~unsigned == 1)) / 8
  if t~kind == "FLOAT" then return min(8, max(1, self~floatBytes(t)))
  if t~kind == "PTR" | t~kind == "OFFSET" then return 4
  return 1
/* NULL is X'FF000000' on System/360 and its followers (SYSNULL is zero) */
::method nullPointerHex
  if self~nullSys then return "00000000"
  return "FF000000"
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

::method init
  expose table back
  self~init:super
  self~name = "enterprise-zos"
  /* Programming Guide, the IBM-supplied defaults of z/OS: BIFPREC(15), DECIMAL(FOFLONASGN NOFOFLONMULT NOFOFLONDIV) */
  self~bifPrec = 15
  self~movesAlike = .true            -- Programming Guide, DECIMAL(NOFORCEDSIGN)
  self~decimalAssignRaises = .true
  self~unspecOfAggregates = "IBM"
  self~laxRules = ""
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

  /* the ISO 8859-1 character of each EBCDIC code: the table turned round */
  inv = .mutableBuffer~new(xrange())
  do i = 0 to 255
    inv~overlay(i~d2c, table~subchar(i + 1)~c2d + 1)
  end
  back = inv~string

/* with ebcdicRecords the characters of a record are code page 037 */
::method toRecord
  expose table
  use arg s
  if self~ebcdicRecords then return s~translate(table)
  return s
::method fromRecord
  expose back
  use arg s
  if self~ebcdicRecords then return s~translate(back)
  return s

/* storage on this machine is always EBCDIC */
::method toStorage
  expose table
  use arg s
  return s~translate(table)
  return s
::method fromStorage
  expose back
  use arg s
  return s~translate(back)
  return s

/* in EBCDIC lower case comes before upper case, and letters before digits */
/* in EBCDIC lower case comes before upper case, and letters before digits */
::method collate
  expose table
  use arg s
  return s~translate(table)

/* --------------------------- PL/I (F), the compiler of OS/360 and MVS 3.8j */
::class PlDialectF public subclass PlDialectEnterpriseZos
/* STORAGE came with the compilers after (F). Not judged by the compiler: from the language of (F) as I know it. */
::method extendedFloat
  return .false
::method constantMustFit
  return .true
::method checkBuiltin
  use arg name, argCount
  /* built-in functions of the later compilers, by section G of the PL/I Reference Manual for (F), C28-8201-1: */
  /* it has DIM, MOD and LINENO, and POINTER and OFFSET only as attributes.                                     */
  /* a program of (F) that declares one of these names itself still runs.                                       */
  if "PLISHUTDN PLICOMMIT PLIROLLBACK PLIRCVMSG PLIIOFDB PLIOPNFDB"~wordPos(name) > 0 then return name "is a" (name == "PLISHUTDN")~?("function", "subroutine") "of AS/400 PL/I, and not of this flavour"
  if "ACOS ASIN REM SUBTRACT PAGENO PLIRETV POINTER PTR OFFSET DIMENSION"~wordPos(name) > 0 then,
    return "PL/I (F) has no built-in function" name || (name == "DIMENSION")~?(": it is DIM there", (name == "REM")~?(": it has MOD", (name == "POINTER" | name == "PTR" | name == "OFFSET")~?(": an offset becomes a pointer, and a pointer an offset, by assignment", ": it came with the compilers after it")))
  if "HBOUNDACROSS LBOUNDACROSS BINARYVALUE BINVALUE ORDINALNAME ORDINALPRED ORDINALSUCC VALID HANDLE COLLATE INARRAY IFTHENELSE OMITTED PRESENT UNALLOCATED SQUEEZE COLLAPSE REPLACE PROCEDURENAME PROCNAME MAINNAME ONAREA AVAILABLEAREA PLIFILL PLIMOVE PLIOVER Y4DATE Y4JULIAN Y4YEAR RANK CHARVAL BYTE CURRENTSIZE CURRENTSTORAGE CSTG SIZE TIMESTAMP ONCONDCOND EDIT STORAGE STG TRIM LEFT RIGHT CENTER CENTRE CENTERLEFT CENTRELEFT CENTERRIGHT CENTRERIGHT LOWERCASE UPPERCASE MAXLENGTH REVERSE COPY DATETIME SYSNULL SEARCH SEARCHR VERIFYR DAYS DAYSTODATE DAYSTOSECS SECS SECSTODATE SECSTODAYS WEEKDAY VALIDDATE TALLY BETWEEN HEX IAND IEOR INDEXR INLIST INOT IOR MAXVAL MINVAL QUICKSORT QUICKSORTX FIXEDBIN FIXEDDEC FLOATBIN FLOATDEC SIGNED UNSIGNED BETWEENLEFTEXCLUSIVE BETWEENRIGHTEXCLUSIVE ROUNDAWAYFROMZERO ROUNDTOEVEN ISLL ISRL LOWER2 RAISE2 MAXDATE MINDATE BINSEARCH ISMAIN SQRTF SAMEKEY REPATTERN UNHEX PACKAGENAME SOURCELINE HUGE TINY EPSILON PLACES RADIX MAXEXP MINEXP"~wordPos(name) > 0 then,
    return "PL/I (F) has no built-in function" name": it came with the compilers after it"
  if "ALLCOMPARE ENDFILE NULLENTRY PICSPEC PRECVAL SCALEVAL POINTERADD PTRADD POINTERSUBTRACT PTRSUBTRACT POINTERDIFF PTRDIFF POINTERVALUE PTRVALUE ADDRDATA ALLOCATE ALLOC AUTOMATIC AUTO ALLOCSIZE LOCATION LOC BITLOCATION BITLOC COMPARE HEXIMAGE HEXDECODE MEMINDEX MEMSEARCH MEMSEARCHR MEMVERIFY MEMVERIFYR WSCOLLAPSE WSREPLACE EXPONENT SCALE RANDOM POPCNT ICLZ ISIGNED ONLINE ONPROCEDURE ONPROC ONPACKAGE ONCONDID ONSUBCODE ONOFFSET ONTEXT ONACTUAL ONEXPECTED ONOPERATOR VALIDVALUE MICROSECS MICROSECSTODATE MICROSECSTODAYS DAYSTOMICROSECS JULIANTOSMF SMFTOJULIAN UTCDATETIME UTCSECS UTCMICROSECS SCRUBOUT REPLACEBY2 PLIFREE PLIDELETE JSONPUTVALUE JSONPUTMEMBER JSONPUTARRAYSTART JSONPUTARRAYEND JSONPUTOBJECTSTART JSONPUTOBJECTEND JSONPUTCOLON JSONPUTCOMMA JSONGETVALUE JSONGETMEMBER JSONGETARRAYSTART JSONGETARRAYEND JSONGETOBJECTSTART JSONGETOBJECTEND JSONGETCOLON JSONGETCOMMA JSONVALID XMLCHAR XMLSCRUB BASE64ENCODE BASE64ENCODE8 BASE64ENCODE16 BASE64DECODE BASE64DECODE8 BASE64DECODE16 UTF8 UTF8TOCHAR UTF8STG HEX8 HEXIMAGE8 HEXDECODE8 MEMREPLACE MEMSQUEEZE MEMCOLLAPSE REGEX PLISTCK PLISTCKE PLISTCKF PLISTCKLOCAL PLISTCKELOCAL PLISTCKUTC PLISTCKEUTC STCKTODATE STCKETODATE PRED SUCC CS CDS FILEOPEN OFFSETADD OFFSETSUBTRACT OFFSETDIFF OFFSETVALUE BINSEARCHX"~wordPos(name) > 0 then,
    return "PL/I (F) has no built-in function" name": it came with the compilers after it"
  if name == "GAMMA" | name == "LOGGAMMA" then return "PL/I (F) has no built-in function" name": it came with the compilers after it"
  if (name == "INDEX" | name == "VERIFY") & argCount > 2 then return name "takes two arguments in PL/I (F): the starting place came with the compilers after it"
  if name~left(6) == "PLISRT" then return "PL/I (F) calls the sort as IHESRT"name~substr(7)"; the name" name "came with the compilers after it"
  return ""
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
/* Witnessed on PL/I (F), REQ-00016489 and REQ-00016563 (confirmed on a second machine, REQ-00016583): */
/* ONCODE, LENGTH and INDEX are FIXED BINARY(15), nine wide in PUT LIST                                */
::method intBits
  return 15
::method bifBits
  return 15
/* a float of precision 1 has no point and keeps the place of one: 1E0 prints one place further right */
::method floatPad
  use arg pd
  if pd = 1 then return " "
  return ""
/* ROUND(2.345, 2) printed 2.350 in eight places: the scale of the argument, one digit more */
::method roundKeepsScale
  return .true

::method init
  self~init:super
  self~name = "f"
  self~shortCircuit = .false
  self~movesAlike = .false
  self~laxRules = "CTL DCL IF BIF CLOSE SCALE"
  self~unspecOfAggregates = "ALL"
  self~decimalAssignRaises = .false
  self~givenOverflowRaises = .true
  self~binaryOverflowRaises = .true
  self~limitDec(15)
  self~limitBin(31)
  self~faultReturnRaises = .false

::method fixedBinBits
  use arg p
  if p <= 15 then return 16
  return 32

::method checkStatement
  use arg s
  k = s~kind
  /* witnessed: IEM0124I, INVALID ATTRIBUTE, for DCL OVERDRAWN CONDITION (REQ-00016563) */
  if k == "DCL" then do d over s~decls
    if d~cond == 1 then return "PL/I (F) has no CONDITION attribute: leave the declaration of" d~name "out. ON CONDITION(name) and SIGNAL CONDITION(name) need none"
  end
  if k == "EXEC" then return "EXEC SQL and EXEC CICS came with the compilers after PL/I (F)"
  if k == "REINIT" | k == "RESIGNAL" | k == "FLUSH" then return "PL/I (F) has no" k "statement; it came with the later compilers"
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

/* ------------------------------------------- AS/400 PL/I (5728-PL1), 1988 */
/* Written from "AS/400 Languages: PL/I User's Guide and Reference",         */
/* SC09-1156-00, June 1988. The page of the manual stands beside each rule.  */
/* AS/400 PL/I is the General-Purpose Subset (ANSI X3.74-1981) with          */
/* restrictions and extensions (Appendix B).                                  */
::class PlDialectAs400 public subclass PlDialectEnterpriseZos
/* "The operands of an operation must be scalar expressions" (manual p. 9-4): */
/* no array or structure expressions. Whole arrays and structures are assigned */
/* (p. 13-2), with BY NAME too.                                                 */
/* Data mapping, manual p. 5-9 to 5-13 and figure 5-1: BINARY FIXED of 1 to 15 */
/* digits is two bytes on a halfword boundary, of 16 to 31 four bytes on a word */
/* boundary, unless UNALIGNED; CHARACTER, PICTURE and DECIMAL FIXED on a byte.  */
/* The rule for combining two units (p. 5-13) is the one mapUnit carries out:   */
/* pad = mod(d2 - (d1 + l1), min(a1, a2)). The fields of a record format from   */
/* DDS are declared UNALIGNED (p. 8-77), so such records have no padding.       */
/* figure 5-1: FLOAT of 1 to 7 decimal (1 to 24 binary) digits is 4 bytes, of 8 to 16 (25 to 53) is 8; IEEE form */
/* p. 11-36: the exponent takes three places, nnb or nnn; p. 5-32: E(p+7,p-1) is the character form, */
/* and of precision 1 the exponent is zero                                                                         */
::method exponentText
  use arg e
  return e~right(max(2, e~length), "0")~left(3)
::method floatPoint
  return "."
::method floatPad
  return ""
::method inputRecordLength
  return 0
::method extendedFloat
  return .false
::method floatForm
  return "IEEE"
::method shortFloatBits
  return 24
::method shortFloatDigits
  return 7
::method aligns
  return .true
::method alignment
  use arg t
  if t~kind == "FIXED" & t~base == "BIN" then do
    if t~p <= 15 then return 2
    return 4
  end
  if t~kind == "FLOAT" then return max(1, self~floatBytes(t))
  if t~kind == "PTR" | t~kind == "OFFSET" then return 16
  return 1
/* manual figure 5-1, p. 5-10: POINTER is 16 bytes on a boundary of 16 bytes, */
/* and UNALIGNED is "not applicable" to it                                    */
::method readOptions
  return .true
::method pointerBytes
  return 16
::method nullPointerHex
  return "00"~copies(32)
::method pointerAlwaysAligned
  return .true
::method scalarOperands
  return .true
/* manual p. 5-5 and 5-6: A.B.C(1,1,2) is valid, A(1,1).B(2).C is not; */
/* a reference to an array with inherited dimensions must be subscripted */
::method subscriptsAtRight
  return .true
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* INDEX, LENGTH, VERIFY, HBOUND, LBOUND, DIMENSION, LINENO, SIGN, ONCODE and PLIRETV */
/* answer FIXED BINARY(15): manual p. 15-9 to 15-25                                    */
::method intBits
  return 15
::method bifBits
  return 15
::method init
  self~init:super
  self~name = "as400"
  self~shortCircuit = .false
  self~laxRules = "CTL DCL IF BIF CLOSE SCALE"
  self~unspecOfAggregates = "NONE"   -- p. 15-25: x is a reference to a scalar variable
  self~givenOverflowRaises = .true
  self~binaryOverflowRaises = .true
  self~limitDec(15)
  self~limitBin(31)
  self~byteOrder = "BIG"
  self~floatMax = 1.797E+308        -- p. 12-14: long format, about 10**308
  self~ebcdicRecords = .true        -- records of the system are EBCDIC
  self~subsetG = .true
  self~implicitDeclare = .false     -- p. 4-13: explicit or contextual declaration only
  self~assignOverflowRaises = .true -- p. D-4, p. 12-12: lost high-order digits raise fixedoverflow
  self~shortRecordRaises = .true    -- p. D-13: record condition, code 22

/* p. 12-13: 15 or fewer digits a halfword, up to 31 a fullword */
::method fixedBinBits
  use arg p
  if p <= 15 then return 16
  return 32

/* p. D-7, D-15: the codes when the system finds the condition */
::method detectedCode
  use arg condition, code
  if condition == "ENDFILE" then return 71
  if condition == "ENDPAGE" then return 91
  if condition == "UNDEFINEDFILE" & code = 82 then return 84
  return code

/* Appendix B, p. B-6 to B-8 */
::method checkBuiltin
  use arg name, argCount
  has = "ABS ACOS ADDR ASIN ATAN ATAND ATANH BINARY BIN BIT CHARACTER CHAR COPY COS COSD COSH DATE DECIMAL DEC DIMENSION DIM DIVIDE EXP",
        "FIXED FLOAT HBOUND INDEX LBOUND LENGTH LINENO LOG LOG2 LOG10 MAX MIN MOD NULL ONCODE ONFILE ONKEY PLIRETV ROUND SIGN SIN SIND SINH",
        "SQRT STG STORAGE SUBSTR TAN TAND TANH TIME TRANSLATE TRUNC UNSPEC VERIFY PLIRETC PLIDUMP PLICOMMIT PLIROLLBACK PLIRCVMSG PLIIOFDB PLIOPNFDB PLISHUTDN"
  if has~wordPos(name) = 0 then return "AS/400 PL/I has no built-in function or subroutine" name "(manual SC09-1156, Appendix B)"
  if (name == "MAX" | name == "MIN") & argCount \= 2 then return name "takes exactly two arguments in AS/400 PL/I (manual p. 15-13)"
  return ""

::method checkStatement
  use arg s
  k = s~kind
  if k == "EXEC" then if s~lang == "CICS" then return "AS/400 PL/I has no EXEC CICS, as far as it is known here: CICS for that machine was there for COBOL and C"
  if s~prefix \== .nil then return "AS/400 PL/I has no condition prefixes"
  /* labels: one to a statement, none with a subscript (manual p. B-4) */
  if s~labels \== .nil then do
    if s~labels~items > 1 & k \== "PROC" then return "AS/400 PL/I allows one label on a statement (manual p. B-4);" s~labels~items "are written"
    do l over s~labels
      if l~pos("(") > 0 then return "AS/400 PL/I has no labels with a subscript (manual p. B-4):" l
    end
  end
  if k == "DCL" & s~labels \== .nil then if s~labels~items > 0 then return "a DECLARE has no label in AS/400 PL/I (manual p. 12-1):" s~labels[1]
  if k == "PROC" then do
    most = 32
    if s~returns \== .nil then most = 31
    if s~params~items > most then return s~names[1] "has" s~params~items "parameters;" most "is the most for a" (most = 32)~?("subroutine", "function") "in AS/400 PL/I (manual p. 13-21)"
  end
  select
    /* the statements of the language are listed on p. B-2 and B-3; these are not among them */
    when k == "REINIT" | k == "RESIGNAL" | k == "FLUSH" then return "AS/400 PL/I has no" k "statement (manual p. B-2: the list of statements)"
    when k == "ENTRYPT" then return "AS/400 PL/I has no ENTRY statement (manual p. B-2: the list of statements)"
    when k == "LOCATE" then return "AS/400 PL/I has no LOCATE statement (manual p. B-2: the list of statements); READ with SET is there"
    when k == "FORMAT" then return "AS/400 PL/I has no FORMAT statement (manual p. B-2)"
    when k == "OPEN" then do o over s~files
      if o~attrs \== .nil then do w over o~attrs~makeArray(" ")
        if "DIRECT KEYED PRINT RECORD SEQUENTIAL STREAM"~wordPos(w) > 0 then,
          return w "cannot be written on OPEN in AS/400 PL/I (manual p. B-3): give it in the DECLARE of the file"
      end
    end
    when k == "ASSIGN" then if s~targets~items > 1 then return "an assignment has one target in AS/400 PL/I (manual p. 13-1)"
    when k == "LOOP" then if s~specs \== .nil then if s~specs~items > 1 then return "DO with a list of specifications is not in AS/400 PL/I (manual p. 13-6)"
    when k == "REVERT" then return "AS/400 PL/I has no REVERT statement (manual p. B-3)"
    when k == "DISPLAY" then return "AS/400 PL/I has no DISPLAY statement"
    when k == "ON" | k == "SIGNAL" then do
      list = s~conds
      if k == "SIGNAL" then list = .array~of(s~cond)
      do c over list
        if k == "ON" then if s~body \== .nil then if "GROUP LOOP IF ITERATE LEAVE RETURN SELECT"~wordPos(s~body~kind) > 0 then,
          return "an ON-unit is a BEGIN block or one simple statement in AS/400 PL/I:" s~body~kind~changeStr("GROUP", "DO")~changeStr("LOOP", "DO") "cannot be one (manual, ON statement)"
        if "ENDFILE ENDPAGE ERROR KEY TRANSMIT UNDEFINEDFILE"~wordPos(c~name) = 0 then,
          return c~name "cannot be written in an ON or SIGNAL statement in AS/400 PL/I: only ENDFILE, ENDPAGE, ERROR, KEY, TRANSMIT and UNDEFINEDFILE can (manual p. D-1). The fault raises ERROR; write ON ERROR and ask ONCODE"
      end
    end
    when k == "PUT" | k == "GET" then do
      if s~mode == "LIST" | s~mode == "DATA" then return "only edit-directed stream transmission is allowed in AS/400 PL/I:" k s~mode "is not there (manual p. 11-22). Write" k "EDIT"
      if s~stringE \== .nil then return k "STRING is not in AS/400 PL/I (manual p. B-2, B-3)"
      do sp over s~specs
        if sp~fmt \== .nil then do
          why = self~checkFormats(sp~fmt)
          if why \== "" then return why
        end
      end
    end
    when k == "DCL" then do d over s~decls
      why = self~checkDecl(d)
      if why \== "" then return why
    end
    otherwise nop
  end
  return ""

::method checkFormats
  use arg list
  do it over list
    if it~f == "GROUP" then do
      if it~n~kind \== "NUM" then return "the iteration factor of a format item is an integer constant in AS/400 PL/I (manual p. 11-29)"
      why = self~checkFormats(it~list)
      if why \== "" then return why
    end
    else if it~f == "L" | it~f == "V" | it~f == "C" | it~f == "R" then return "the format item" it~f "is not in AS/400 PL/I (manual p. 11-31)"
    else if it~s \== .nil then return "the" it~f "format item has a width and decimals in AS/400 PL/I and no third number (manual p. 11-35, 11-37)"
    else if self~notNumber(it~w) | self~notNumber(it~d) then return "the numbers of a format item are integer constants in AS/400 PL/I (manual p. 11-31 to 11-40)"
    else if it~f == "P" then return "the P format item is not in AS/400 PL/I (manual p. B-2, B-3); print a picture variable with the A format item (p. 12-21)"
  end
  return ""

::method notNumber
  use arg node
  if node == .nil then return .false
  return node~kind \== "NUM"

/* p. 5-2, 12-15, B-9, B-10 */
::method hasInit
  use arg d
  if d~initList \== .nil then return .true
  if d~kids \== .nil then do k over d~kids
    if self~hasInit(k) then return .true
  end
  return .false
/* EXTERNAL variables are STATIC by default */
::method notStatic
  use arg d
  if d~stg == .nil then return \(d~external == 1 | d~ext == 1)
  return d~stg \== "STATIC"

::method bitsOnBytes
  use arg d
  if \d~isA(.Directory) then return
  if d~str == "BIT" then d~aligned = 1
  if d~kids \== .nil then do k over d~kids
    self~bitsOnBytes(k)
  end

/* a constant, with a sign or a factor, or NULL() */
::method plainInitial
  use arg it
  if it~star == 1 then return .true
  if it~sub \== .nil then do
    do s over it~sub
      if \self~plainInitial(s) then return .false
    end
    return .true
  end
  e = it~expr
  if e == .nil then return .true
  if e~kind == "UN" | e~kind == "PAREN" then e = e~rhs
  if e == .nil then return .true
  if "NUM STR BIT BITC"~wordPos(e~kind) > 0 then return .true
  if e~kind == "REF" then return (e~parts[1]~name == "NULL")
  return .false

::method checkDecl
  use arg d, inside = .false
  name = d~name
  if d~pic \== .nil then do
    x = d~pic~upper~space(0)~changeStr("CR", "")~changeStr("DB", "")
    at = x~verify("9VZ*,./B+-S$R()0123456789")
    if at > 0 then return name": the picture character" x~subchar(at) "is not in AS/400 PL/I (manual p. 12-20: 9 V Z * , . / B + - S $ CR DB R)"
  end
  if d~stg == "CTL" then return name": CONTROLLED storage is not in AS/400 PL/I"
  if d~defRef \== .nil then return name": DEFINED is not in AS/400 PL/I (manual p. B-9)"
  /* every bit variable, each element of an array too, begins on a byte (manual p. 12-16) */
  if d~str == "BIT" then do
    if d~unaligned == 1 then return name": a bit string is ALIGNED in AS/400 PL/I (manual p. 12-16)"
    d~aligned = 1
  end
  if d~descs \== .nil then if d~descs~isA(.Array) then do e over d~descs
    self~bitsOnBytes(e)
  end
  if self~hasInit(d) then if d~stg \== "STATIC" & \inside then if self~notStatic(d) then,
    return name": INITIAL goes with STATIC only in AS/400 PL/I (manual p. 5-17, 12-42). Write STATIC, or assign the value"
  if d~initList \== .nil then do
    if d~lbl == 1 | d~isEntry == 1 then return name": only arithmetic, string, picture and pointer variables have INITIAL in AS/400 PL/I (manual p. 12-43)"
    if d~initList~isA(.Array) then if d~dims == .nil then if d~initList~items > 1 then return name "is one value and INITIAL gives" d~initList~items "(manual p. 12-43)"
    if d~initList~isA(.Array) then do it over d~initList
      if \self~plainInitial(it) then return name": INITIAL takes constants and NULL() only in AS/400 PL/I (manual p. 5-17)"
    end
  end
  if d~str == "CHAR" | d~str == "BIT" then if d~lenE \== .nil then if d~lenE~kind == "NUM" then if d~lenE~val~datatype("W") then do
    most = 32767
    if d~varying == 1 then most = 32765
    if d~lenE~val > most then return name": the length" d~lenE~val "is more than" most", the most in AS/400 PL/I (manual p. 12-16)"
  end
  if d~str == "BIT" & d~varying == 1 then return name": VARYING cannot be given for bit strings in AS/400 PL/I (manual p. 12-15)"
  if d~file == 1 & d~variable == 1 then return name": file variables are not in AS/400 PL/I (manual p. B-10)"
  if d~file == 1 & d~fileAttrs \== .nil then do w over d~fileAttrs~makeArray(" ")
    if "BUFFERED BUF UNBUFFERED UNBUF BACKWARDS EXCLUSIVE EXCL"~wordPos(w) > 0 then return name": the file attribute" w "is not in AS/400 PL/I (manual p. 12-6)"
    if (w == "STREAM" | w == "PRINT") & d~env \== .nil then return name": ENVIRONMENT goes with RECORD only, and not with" w", in AS/400 PL/I (manual p. 12-7)"
  end
  if d~level \== .nil then if d~level > 255 then return name": level" d~level "is more than 255, the highest in AS/400 PL/I (manual p. 12-1)"
  if name~length > 31 then return name": a name has at most 31 characters in AS/400 PL/I"
  if d~unaligned == 1 & d~scale == "FIXED" & d~base \== "BIN" then return name": UNALIGNED cannot be given to FIXED DECIMAL in AS/400 PL/I (manual, table of attributes, note 2)"
  if d~aligned == 1 & d~str == "CHAR" & d~varying \== 1 then return name": ALIGNED goes with CHARACTER only where VARYING stands too, in AS/400 PL/I (manual, table of attributes, note 4)"
  if d~stg == "BASED" & d~initList \== .nil then return name": BASED storage has no INITIAL in AS/400 PL/I (manual, BASED attribute)"
  if d~dims \== .nil then if d~dims~items > 15 then return name "has" d~dims~items "dimensions; 15 is the most in AS/400 PL/I (manual, Dimension attribute)"
  if d~kids \== .nil & inside then if d~aligned == 1 | d~unaligned == 1 then return name "is a minor structure and has an attribute: only the fields can, in AS/400 PL/I (manual, table of attributes)"
  if d~dims \== .nil then do b over d~dims
    if b~lo \== .nil then do
      one = .false
      if b~lo~kind == "NUM" then one = (b~lo~val = 1)
      if \one then return name": the only lower bound in AS/400 PL/I is 1 (manual p. 5-2)"
    end
    if b~hi \== .nil then if b~hi~kind == "NUM" then if b~hi~val~datatype("W") then if b~hi~val > 32767 then,
      return name": the bound" b~hi~val "is more than 32767, the greatest extent of an array in AS/400 PL/I (manual p. A-20)"
    if b~hi \== .nil then if b~hi~kind \== "NUM" & b~hi~kind \== "REF" then return name": a bound is a constant or a single variable in AS/400 PL/I, not an expression (manual p. B-9)"
  end
  if d~lenE \== .nil then if d~lenE~kind \== "NUM" & d~lenE~kind \== "REF" then return name": a length is a constant or a single variable in AS/400 PL/I, not an expression (manual p. 12-15)"
  if d~kids \== .nil then do k over d~kids
    why = self~checkDecl(k, .true)
    if why \== "" then return why
  end
  return ""
