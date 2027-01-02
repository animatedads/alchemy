/* PlJson.cls - text in a buffer: the JSON, XML, base 64, UTF-8 built-in         */
/* functions of Enterprise PL/I, and the few that call a procedure of the program */
/* to compare. They take addresses and lengths, and give how many bytes they read */
/* or wrote.                                                                      */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                               */
/*                                                                                */
/* From IBM's Language Reference 5.3: the functions, their examples, JSONNAME,    */
/* JSONOMIT and the XML attributes. From IBM's list of condition codes (Messages  */
/* and Codes 5.3): ONCODE 5050 to 5080. From the Programming Guide, option JSON:  */
/* CASE, GET, TRIMR and PARSE(V1), which is what runs here. From a page of Micro  */
/* Focus: true and false go with BIT. Where none of them says what happens, the   */
/* program is stopped with words, or a note says what was done.                   */
::options digits 80 novalue error
::requires "PlRuntime.cls"

::class PlJson public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* the built-in functions of this file */
::method textNames
  return "JSONPUTVALUE JSONPUTMEMBER JSONPUTARRAYSTART JSONPUTARRAYEND JSONPUTOBJECTSTART JSONPUTOBJECTEND JSONPUTCOLON JSONPUTCOMMA",
         "JSONGETVALUE JSONGETMEMBER JSONGETARRAYSTART JSONGETARRAYEND JSONGETOBJECTSTART JSONGETOBJECTEND JSONGETCOLON JSONGETCOMMA JSONVALID",
         "XMLCHAR XMLSCRUB BASE64ENCODE BASE64ENCODE8 BASE64ENCODE16 BASE64DECODE BASE64DECODE8 BASE64DECODE16",
         "UTF8 UTF8TOCHAR UTF8STG HEX8 HEXIMAGE8 HEXDECODE8 MEMREPLACE MEMSQUEEZE MEMCOLLAPSE REGEX PLISTCK PLISTCKE PLISTCKF PLISTCKLOCAL PLISTCKELOCAL PLISTCKUTC PLISTCKEUTC STCKTODATE STCKETODATE PRED SUCC CS CDS FILEOPEN OFFSETADD OFFSETSUBTRACT OFFSETDIFF OFFSETVALUE BINSEARCHX"

::method textBuiltin
  use arg name, argNodes, f, node
  int31 = .PlType~fixed("BIN", 31, 0)
  select
    when name~left(7) == "JSONPUT" then r = self~jsonPut(name, argNodes, f)
    when name~left(7) == "JSONGET" then r = self~jsonGet(name, argNodes, f)
    when name == "JSONVALID" then do
      self~needArgs(name, argNodes, 2, 2)
      bytes = self~bufferRead(name, argNodes[1], argNodes[2], f)
      rd = .PlJsonReader~new(bytes)
      rd~whole
      r = 0
      if rd~problem \== .nil then do
        r = rd~problem[3]
        if r > bytes~length then self~note("JSON_ENDS", "JSONVALID: the text ends too early; the number given here is that of the byte behind the last one, and the manual does not say which it is")
      end
    end
    when name == "XMLCHAR" then r = self~xmlChar(argNodes, f)
    when name == "XMLSCRUB" then do
      self~needArgs(name, argNodes, 4, 4)
      raw = self~bufferRead(name, argNodes[3], argNodes[4], f)
      r = self~bufferWrite(name, argNodes, f, self~dialect~toStorage(self~xmlScrub(raw)))
    end
    when name~left(12) == "BASE64ENCODE" then do
      self~needArgs(name, argNodes, 4, 4)
      raw = self~bufferRead(name, argNodes[3], argNodes[4], f)
      r = self~bufferWrite(name, argNodes, f, self~inCode(raw~encodeBase64, name~substr(13)))
    end
    when name~left(12) == "BASE64DECODE" then do
      self~needArgs(name, argNodes, 4, 4)
      raw = self~bufferRead(name, argNodes[3], argNodes[4], f)
      text = self~ofCode(raw, name~substr(13), name)
      digits = xrange("A", "Z") || xrange("a", "z") || "0123456789+/"
      body = text~strip("T", "=")
      if text~length // 4 > 0 | text~length - body~length > 2 | body~verify(digits) > 0 then,
        self~refuse("ARGUMENTS", name": the source is no base 64 as BASE64ENCODE writes it, groups of four of its 64 digits with = at the end: the results are unpredictable (LR)")
      r = self~bufferWrite(name, argNodes, f, (text == "")~?("", text~decodeBase64))
    end
    when name == "UTF8" | name == "UTF8TOCHAR" | name == "UTF8STG" then return self~utf8Call(name, argNodes, f)
    when name == "HEX8" | name == "HEXIMAGE8" then do
      /* as HEX and HEXIMAGE give it, in the codes of UTF-8 */
      v = self~builtin(name~left(name~length - 1), argNodes, f, node)~v
      s = .mutableBuffer~new(v)
      do i = 1 to v~length
        if argNodes~items = 2 + (name == "HEXIMAGE8") & i // 9 = 0 then iterate
        s~overlay(self~dialect~fromStorage(v~subchar(i)), i)
      end
      return .PlVal~new(s~string, .PlType~char(s~length))
    end
    when name == "HEXDECODE8" then do
      self~needArgs(name, argNodes, 4, 4)
      raw = self~bufferRead(name, argNodes[3], argNodes[4], f)
      if raw~length // 2 = 1 | raw~verify("0123456789ABCDEFabcdef") > 0 then self~raiseError(9, name": the source is no string of pairs of hexadecimal digits in UTF-8")
      r = self~bufferWrite(name, argNodes, f, raw~x2c)
    end
    when name~left(3) == "MEM" then r = self~memEdit(name, argNodes, f)
    when name == "REGEX" then r = self~regexCall(argNodes, f)
    when name~pos("STCK") > 0 then return self~clockCall(name, argNodes, f, node)
    when name == "PRED" | name == "SUCC" then,
      self~refuse("UNSUPPORTED", name": the neighbour of a FLOAT value differs in the last bit. Values are kept here with 7, 16 or 33 decimal digits, and storing it would give the same value again")
    when name == "CS" | name == "CDS" then r = self~swapCall(name, argNodes, f)
    when name == "FILEOPEN" then do
      self~needArgs(name, argNodes, 1, 1)
      x = self~scalar(self~ev(argNodes[1], f))
      if x~t~kind \== "FILE" then self~refuse("ARGUMENTS", "FILEOPEN takes a file")
      return .PlVal~new((x~v~isOpen = 1)~?(1, 0), .PlType~bit(1))
    end
    when name~left(6) == "OFFSET" then return self~offsetCall(name, argNodes, f)
    when name == "BINSEARCHX" then r = self~searchX(argNodes, f)
  end
  return .PlVal~new(r, int31)

/* ------------------------------------------------------------- buffers */
/* the n bytes at p, both given as expressions */
::method bufferRead
  use arg name, pNode, nNode, f
  n = self~intOf(self~ev(nNode, f))
  if n = 0 then return ""
  return self~readRange(name, self~rangeAt(name, pNode, f, n), n)

/* (p, m, ...): bytes into a buffer of m at p. 0 as the address asks how many they would be, -1 says that they do not fit */
::method bufferWrite
  use arg name, argNodes, f, bytes
  target = self~scalar(self~ev(argNodes[1], f))
  if target~v~isA(.String) then return bytes~length
  if bytes~length > self~intOf(self~ev(argNodes[2], f)) then return -1
  if bytes \== "" then self~writeRange(name, self~rangeAt(name, argNodes[1], f, bytes~length, .true), bytes)
  return bytes~length

/* plain characters in the code of the machine (""), in UTF-8 ("8") or in UTF-16 ("16"), and back */
::method inCode
  use arg text, which
  if which == "" then return self~dialect~toStorage(text)
  if which == "8" then return text
  out = .mutableBuffer~new
  little = (self~dialect~byteOrder == "LITTLE")
  do i = 1 to text~length
    if little then out~append(text~subchar(i), "00"x)
    else out~append("00"x, text~subchar(i))
  end
  return out~string

::method ofCode
  use arg raw, which, name
  if which == "" then return self~dialect~fromStorage(raw)
  if which == "8" then return raw
  out = .mutableBuffer~new
  at = (self~dialect~byteOrder == "LITTLE")~?(1, 2)
  if raw~length // 2 = 1 then self~refuse("ARGUMENTS", name": the source has" raw~length "bytes, and UTF-16 has two for each character")
  do i = 1 to raw~length by 2
    if raw~subchar(i + 2 - at) \== "00"x then self~refuse("ARGUMENTS", name": the source is no base 64 in UTF-16")
    out~append(raw~subchar(i + at - 1))
  end
  return out~string

/* ISO 8859-1, as characters are kept here, to UTF-8 */
::method toUtf8
  use arg text
  if text~verify(xrange("00"x, "7F"x)) = 0 then return text
  out = .mutableBuffer~new
  do i = 1 to text~length
    c = text~subchar(i)
    n = c~c2d
    if n < 128 then out~append(c)
    else out~append((192 + n % 64)~d2c, (128 + n // 64)~d2c)
  end
  return out~string

::method utf8Call
  use arg name, argNodes, f
  self~needArgs(name, argNodes, 1, (name == "UTF8STG")~?(1, 2))
  if argNodes~items = 2 then do
    page = self~intOf(self~ev(argNodes[2], f))
    mine = (self~dialect~byteOrder == "LITTLE")~?(819, 37)
    if page \= mine then self~refuse("UNSUPPORTED", name "with code page" page": the characters of this flavour are code page" mine", and no other table is here")
  end
  x = self~scalar(self~ev(argNodes[1], f))
  if name == "UTF8" then do
    if "FIXED FLOAT PIC BIT CHAR"~wordPos(x~t~kind) = 0 then self~refuse("ARGUMENTS", "UTF8 takes FIXED, FLOAT, PICTURE, BIT or CHARACTER, and is given" x~t~text)
    s = self~dialect~fromStorage(self~toUtf8(self~toChar(x)))
    return .PlVal~new(s, .PlType~char(s~length))
  end
  if x~t~kind \== "CHAR" then self~refuse("ARGUMENTS", name "takes CHARACTER, and is given" x~t~text)
  raw = self~dialect~toStorage(self~toChar(x))
  if name == "UTF8STG" then do
    if raw~length \= 1 then self~refuse("ARGUMENTS", "UTF8STG takes CHARACTER(1)")
    return .PlVal~new(.PlJsonReader~leads(raw), .PlType~fixed("BIN", 31, 0))
  end
  s = .PlJsonReader~fromUtf8(raw)
  if s == .nil then self~raiseError(5053, "UTF8TOCHAR: the argument is not valid UTF-8, or has a character that the code page has not")
  return .PlVal~new(s, .PlType~char(s~length))

/* ---------------------------------------------------- writing JSON */
::method jsonPut
  use arg name, argNodes, f
  what = name~substr(8)
  place = wordPos(what, "ARRAYSTART ARRAYEND OBJECTSTART OBJECTEND COLON COMMA")
  if place > 0 then do
    self~needArgs(name, argNodes, 2, 2)
    text = "[]{}:,"~subchar(place)
  end
  else do
    self~needArgs(name, argNodes, 3, 4)
    how = self~jsonCase
    if argNodes~items = 4 then do
      if argNodes[4]~kind \== "STR" then self~refuse("ARGUMENTS", name": the fourth argument is a character constant, LOWER, UPPER or ASIS")
      how = argNodes[4]~val~upper
      if wordPos(how, "LOWER UPPER ASIS") = 0 then self~refuse("ARGUMENTS", name": the fourth argument is LOWER, UPPER or ASIS, and '"argNodes[4]~val"' is given")
    end
    d = self~jsonDecl(name, argNodes[3], f)
    st = self~resolveRef(argNodes[3], f)
    text = ""
    if what == "MEMBER" then text = self~jsonString(self~jsonKey(d, how, name))":"
    text = self~toUtf8(text || self~jsonText(d, st, how, name))
  end
  n = self~intOf(self~ev(argNodes[2], f))
  if n < 0 then self~refuse("ARGUMENTS", name": a buffer of" n "bytes")
  if n = 0 then return text~length
  if n < text~length then self~refuse("UNSUPPORTED", name "writes" text~length "bytes and the buffer has" n "left: what the function does then is not in the manual. A length of 0 asks how many bytes are needed")
  self~writeRange(name, self~rangeAt(name, argNodes[1], f, text~length, .true), text)
  return text~length

/* the declaration of the variable that is written or read, and may it be */
::method jsonDecl
  use arg name, ref, f
  if \self~isVarRef(ref, f) then self~refuse("ARGUMENTS", name "takes a variable, and is given an expression")
  d = self~declOf(ref, f)
  if d == .nil then self~refuse("ARGUMENTS", name "takes a variable that is declared")
  return d

::method jsonCase
  how = self~optionWord("JSON", "CASE", "UPPER LOWER ASIS")
  return (how == "")~?("UPPER", how)

/* the word of a list that the suboption has in the compiler option, or "" */
::method optionWord
  use arg option, sub, words
  text = self~dialect~optionText(self~dialect~given, option)~upper
  if sub \== "" then text = self~dialect~optionText(text, sub)
  do w over text~translate("   ", "(),")~makeArray(" ")
    if words~wordPos(w) > 0 then return w
  end
  return ""

/* the name of d as it stands in JSON or XML text */
::method jsonKey
  use arg d, how, name, attr = "JSONNAME"
  if d~name~left(1) == "*" then self~refuse("ARGUMENTS", name": an element without a name has no place in the text (LR)")
  given = d[attr]
  if given \== .nil then return given
  select
    when how == "LOWER" then return d~name~lower
    when how == "UPPER" then return d~name
    otherwise return self~asWritten(d)
  end

/* CASE(ASIS): the name with the letters of its DECLARE */
::method asWritten
  use arg d
  book = self~dialect~spelled
  w = book[d~line d~name]
  if w == .nil then w = book[d~name]
  return (w == .nil)~?(d~name, w)

::method jsonText
  use arg d, st, how, name
  if st~isA(.PlArray) then return self~jsonRow(d, st, 1, 1, how, name)[1]
  if st~isA(.PlStruct) then do
    if st~isUnion then self~refuse("ARGUMENTS", name":" d~name "is a UNION, and the variable has none in it (LR)")
    out = .mutableBuffer~new
    i = 0
    do k over d~kids
      i = i + 1
      key = self~jsonKey(k, how, name)
      c = st~kids[st~names[i]]
      if k["JSONOMIT"] == 1 then do
        if \c~isA(.PlVar) then self~refuse("UNSUPPORTED", name": JSONOMIT on" k~name", which is no single value: the manual says for a structure that it is invalid, and for an array nothing")
        if self~noValue(c) then iterate
      end
      if out~length > 0 then out~append(",")
      out~append(self~jsonString(key), ":", self~jsonText(k, c, how, name))
    end
    return "{"out~string"}"
  end
  return self~jsonScalar(d, st, name)

/* one dimension of an array, from a cell on: (text, the cell behind it) */
::method jsonRow
  use arg d, st, dim, cell, how, name
  out = .mutableBuffer~new("[")
  b = st~dims[dim]
  do i = b[1] to b[2]
    if i > b[1] then out~append(",")
    if dim < st~dims~items then do
      r = self~jsonRow(d, st, dim + 1, cell, how, name)
      out~append(r[1])
      cell = r[2]
    end
    else do
      out~append(self~jsonText(d, st~cells[cell], how, name))
      cell = cell + 1
    end
  end
  out~append("]")
  return .array~of(out~string, cell)

/* the null string, all blanks too, or the number 0 */
::method noValue
  use arg c
  v = self~load(c)
  if v~t~kind == "CHAR" then return v~v~strip == ""
  if v~t~kind == "BIT" then return v~v == ""
  if v~t~kind == "PIC" then if \v~t~pic~numeric then return v~v~strip == ""
  return v~v = 0

::method jsonKind
  use arg d, t, name
  if "FIXED FLOAT CHAR BIT PIC"~wordPos(t~kind) = 0 then,
    self~refuse("ARGUMENTS", name":" d~name "is" t~text", and the variable has only numbers and strings in it (LR)")
  if t~kind == "FIXED" then if t~q < 0 | t~q > t~p then self~refuse("ARGUMENTS", name":" d~name "is" t~text": a scale below 0 or above the precision is not allowed here (LR)")

::method jsonScalar
  use arg d, st, name
  if \st~isA(.PlVar) then self~refuse("ARGUMENTS", name "takes numbers and strings")
  self~jsonKind(d, st~t, name)
  v = self~load(st)
  k = v~t~kind
  select
    when k == "FIXED" then return self~toChar(v)~strip
    when k == "FLOAT" then do
      self~note("JSON_FLOAT", name":" d~name "is FLOAT, and is written as PL/I turns it into characters; the manual does not show the form")
      return self~toChar(v)~strip
    end
    when k == "PIC" then do
      if \v~t~pic~numeric then return self~jsonString(self~toChar(v)~strip("T"))
      self~note("JSON_PICTURE", name":" d~name "is a numeric picture, and its value is written as a number; the manual does not say so")
      s = v~v~string
      if s~left(1) == "." then s = "0"s
      if s~left(2) == "-." then s = "-0"s~substr(2)
      return s
    end
    when k == "BIT" then do
      if st~t~varying = 1 | st~t~len \= 1 then self~refuse("UNSUPPORTED", name":" d~name "is" st~t~text": true and false stand for BIT(1), and how longer bit strings are written is not in the manual")
      return (v~v == "1")~?("true", "false")
    end
    otherwise
      s = self~toChar(v)
      if s~right(1) == " " then if self~optionWord("JSON", "", "TRIMR NOTRIMR") \== "NOTRIMR" then do
        s = s~strip("T")
        self~note("JSON_TRIMMED", name": the blanks at the end of" d~name "are left out. That is JSON(TRIMR), the default in the Programming Guide of release 6.1; the one of 5.3 does not have the option")
      end
      return self~jsonString(s)
  end

/* characters as a string of JSON */
::method jsonString
  use arg s
  if s~verify('"\' || xrange("00"x, "1F"x), "M") = 0 then return '"'s'"'
  out = .mutableBuffer~new('"')
  do i = 1 to s~length
    c = s~subchar(i)
    at = pos(c, '"\' || "080C0A0D09"x)
    if at > 0 then out~append("\", '"\bfnrt'~subchar(at))
    else if c << " " then out~append("\u00", c~c2x)
    else out~append(c)
  end
  out~append('"')
  return out~string

/* ---------------------------------------------------- reading JSON */
::method jsonGet
  use arg name, argNodes, f
  what = name~substr(8)
  place = wordPos(what, "ARRAYSTART ARRAYEND OBJECTSTART OBJECTEND COLON COMMA")
  self~needArgs(name, argNodes, 2, (place > 0)~?(2, 3))
  bytes = self~bufferRead(name, argNodes[1], argNodes[2], f)
  rd = .PlJsonReader~new(bytes)
  if place > 0 then do
    rd~space
    if rd~next \== "[]{}:,"~subchar(place) then return 0
    return rd~at
  end
  d = .nil
  if argNodes~items = 3 then do
    d = self~jsonDecl(name, argNodes[3], f)
    st = self~resolveRef(argNodes[3], f)
  end
  tree = rd~read(what == "MEMBER")
  if rd~problem \== .nil then self~jsonError(name, rd~problem)
  if d \== .nil then do
    how = self~jsonCase
    if what == "MEMBER" then do
      self~jsonMatch(d, how, name, tree)
      tree = tree~value
    end
    self~jsonInto(d, st, tree, how, name)
  end
  return rd~at - 1

::method jsonError
  use arg name, why
  x = .directory~new
  x["ONSUBCODE"] = why[3]
  self~raiseCond("ERROR", why[1], name":" why[2]", at byte" why[3], x)
  /* an ON-unit that comes back ends the program: see ERROR */
  self~refuse("UNSUPPORTED", name": the program goes on after an error in the JSON text")

::method jsonMatch
  use arg d, how, name, member
  key = self~jsonKey(d, how, name)
  same = (key == member~name)
  if self~optionWord("JSON", "GET", "HEEDCASE IGNORECASE") == "IGNORECASE" then same = (key~upper == member~name~upper)
  if \same then self~jsonError(name, .array~of(5065, "the name" '"'member~name'"' "stands in the text and the variable has" '"'key'"', member~spot))

::method jsonInto
  use arg d, st, tree, how, name
  select
    when st~isA(.PlArray) then do
      if tree~kind == "null" then self~refuse("UNSUPPORTED", name": the array" d~name "is given null: what release 5.3 does with it is not in the manual")
      if tree~kind \== "[" then self~jsonError(name, .array~of(5069, "an opening bracket should stand here, for the array" d~name, tree~spot))
      self~jsonCells(d, st, 1, 1, tree, how, name)
    end
    when st~isA(.PlStruct) then do
      if st~isUnion then self~refuse("ARGUMENTS", name":" d~name "is a UNION, and the variable has none in it (LR)")
      /* ONCODE 5084: from a case that a customer reported to IBM */
      if tree~kind == "null" then self~jsonError(name, .array~of(5084, "the structure" d~name "is given null", tree~spot))
      if tree~kind \== "{" then self~jsonError(name, .array~of(5071, "an opening brace should stand here, for the structure" d~name, tree~spot))
      /* not every name needs to be there, but they come in the order of the structure (LR) */
      heed = (self~optionWord("JSON", "GET", "HEEDCASE IGNORECASE") \== "IGNORECASE")
      i = 0
      last = d~kids~items
      do m over tree~parts
        do forever
          i = i + 1
          if i > last then self~jsonError(name, .array~of(5065, "the name" '"'m~name'"' "is no member of" d~name "that comes after the one before it", m~spot))
          key = self~jsonKey(d~kids[i], how, name)
          if key == m~name then leave
          if \heed then if key~upper == m~name~upper then leave
        end
        self~jsonInto(d~kids[i], st~kids[st~names[i]], m~value, how, name)
      end
    end
    otherwise self~jsonOne(d, st, tree, name)
  end

::method jsonCells
  use arg d, st, dim, cell, tree, how, name
  b = st~dims[dim]
  step = 1
  do j = dim + 1 to st~dims~items
    step = step * (st~dims[j][2] - st~dims[j][1] + 1)
  end
  n = 0
  do x over tree~parts
    n = n + 1
    if n > b[2] - b[1] + 1 then self~jsonError(name, .array~of(5070, "a closing bracket should stand here: the array" d~name "has no more elements", tree~ends[n - 1]))
    if dim < st~dims~items then do
      if x~kind \== "[" then self~jsonError(name, .array~of(5069, "an opening bracket should stand here, for the next dimension of" d~name, x~spot))
      self~jsonCells(d, st, dim + 1, cell, x, how, name)
    end
    else self~jsonInto(d, st~cells[cell], x, how, name)
    cell = cell + step
  end

::method jsonOne
  use arg d, st, tree, name
  if \st~isA(.PlVar) then self~refuse("ARGUMENTS", name "takes numbers and strings")
  t = st~t
  self~jsonKind(d, t, name)
  numeric = (t~kind == "FIXED" | t~kind == "FLOAT")
  if t~kind == "PIC" then numeric = t~pic~numeric
  k = tree~kind
  select
    when k == "null" then self~refuse("UNSUPPORTED", name":" d~name "is given null, at byte" tree~spot": what release 5.3 does with it is not in the manual; the product of Micro Focus leaves the variable as it is")
    when k == "true" | k == "false" then do
      if t~kind \== "BIT" | t~varying = 1 then self~jsonError(name, .array~of(5066, "true and false go into BIT that is not VARYING, and" d~name "is" t~text, tree~spot))
      self~store(st, .PlVal~new((k == "true")~?("1", "0"), .PlType~bit(1)))
    end
    when k == "number" then do
      if \numeric then self~jsonError(name, .array~of(5052, "a number stands here, and" d~name "is" t~text, tree~spot))
      parse value tree~text~strip("L", "-")~upper with digits "E" .
      whole = digits~changeStr(".", "")~strip("L", "0")
      p = max(1, whole~length)
      if tree~text~upper~pos("E") > 0 then do
        most = self~dialect~floatLimit("DEC")
        if p > most then self~jsonError(name, .array~of(5050, "the number has" p "digits, and FLOAT takes" most, tree~spot))
        val = .PlVal~new(tree~text * 1, .PlType~float("DEC", p))
      end
      else do
        q = 0
        if digits~pos(".") > 0 then q = digits~length - digits~pos(".")
        p = max(p, q)
        if p > 31 then self~jsonError(name, .array~of(5051, "the number has" p "digits, and FIXED takes 31", tree~spot))
        val = .PlVal~new(tree~text * 1, .PlType~fixed("DEC", p, q))
      end
      self~store(st, val)
    end
    when k == "string" then do
      if numeric then self~jsonError(name, .array~of(5052, "a string stands here, and" d~name "is" t~text, tree~spot))
      s = .PlJsonReader~fromUtf8(tree~text)
      if s == .nil then self~jsonError(name, .array~of(5053, "the string has a character that the code page of the program has not", tree~spot))
      if t~kind == "BIT" then do
        if s~verify("01") > 0 then self~jsonError(name, .array~of(5054, "the string is no row of 0 and 1, and" d~name "is" t~text, tree~spot))
        self~store(st, .PlVal~new(s, .PlType~bit(s~length)))
      end
      else self~store(st, .PlVal~new(s, .PlType~char(s~length)))
    end
    otherwise self~jsonError(name, .array~of(5052, "an" (k == "[")~?("array", "object") "stands here, and" d~name "is" t~text, tree~spot))
  end

/* ---------------------------------------------------------------- XML */
::method xmlChar
  use arg argNodes, f
  name = "XMLCHAR"
  self~needArgs(name, argNodes, 3, 3)
  d = self~jsonDecl(name, argNodes[1], f)
  st = self~resolveRef(argNodes[1], f)
  if st~isA(.PlArray) then self~refuse("ARGUMENTS", "XMLCHAR takes a structure, and" d~name "is an array: give it all its subscripts (LR)")
  if \st~isA(.PlStruct) then self~refuse("ARGUMENTS", "XMLCHAR takes a structure")
  how = self~optionWord("XML", "CASE", "UPPER ASIS")
  if how == "" then how = "UPPER"
  text = self~dialect~toStorage(self~xmlText(d, st, how))
  n = self~intOf(self~ev(argNodes[3], f))
  if n < 0 then self~refuse("ARGUMENTS", "XMLCHAR: a buffer of" n "bytes")
  if n < text~length then self~note("XML_CUT", "XMLCHAR: the buffer has" n "bytes and the text" text~length": it is cut, and the function gives the length it would need")
  part = text~left(min(n, text~length))
  if part \== "" then self~writeRange(name, self~rangeAt(name, argNodes[2], f, part~length, .true), part)
  return text~length

::method xmlText
  use arg d, st, how
  tag = self~jsonKey(d, how, "XMLCHAR", "XMLNAME")
  if st~isA(.PlArray) then do
    out = .mutableBuffer~new
    do c over st~cells
      out~append(self~xmlText(d, c, how))
    end
    return out~string
  end
  if \st~isA(.PlStruct) then return "<"tag">"self~xmlValue(d, st)"</"tag">"
  if st~isUnion then self~refuse("UNSUPPORTED", "XMLCHAR of a structure with the UNION" d~name": the manual does not say which member is written")
  head = .mutableBuffer~new("<"tag)
  body = .mutableBuffer~new
  i = 0
  do k over d~kids
    i = i + 1
    c = st~kids[st~names[i]]
    /* an element without a name is not written */
    if k~name~left(1) == "*" then do
      if c~isA(.PlStruct) | k~kids \== .nil then self~refuse("ARGUMENTS", "XMLCHAR: a structure inside" d~name "has no name (LR)")
      iterate
    end
    single = c~isA(.PlVar)
    if \single & (k["XMLATTR"] == 1 | (k["XMLOMIT"] == 1 & k~kids \== .nil)) then self~refuse("ARGUMENTS", "XMLCHAR:" k~name "has" (k["XMLATTR"] == 1)~?("XMLATTR", "XMLOMIT") "and is no single value (LR)")
    if k["XMLOMIT"] == 1 then do
      if \single then self~refuse("UNSUPPORTED", "XMLCHAR: XMLOMIT on the array" k~name": the manual does not say what is left out")
      if self~noValue(c) then iterate
    end
    if k["XMLATTR"] == 1 then do
      if body~length > 0 then self~refuse("ARGUMENTS", "XMLCHAR:" k~name "has XMLATTR and comes after a member without it (LR)")
      head~append(" ", self~jsonKey(k, how, "XMLCHAR", "XMLNAME"), "=", self~xmlQuote, self~xmlValue(k, c), self~xmlQuote)
    end
    else if k["XMLCONTENT"] == 1 then do
      if \single then self~refuse("UNSUPPORTED", "XMLCHAR: XMLCONTENT on" k~name", which is no single value")
      body~append(self~xmlValue(k, c))
    end
    else body~append(self~xmlText(k, c, how))
  end
  return head~string">"body~string"</"tag">"

::method xmlQuote
  return (self~optionWord("XML", "XMLATTR", "APOSTROPHE QUOTE") == "QUOTE")~?('"', "'")

::method xmlValue
  use arg d, st
  if "FIXED FLOAT CHAR BIT PIC"~wordPos(st~t~kind) = 0 then self~refuse("ARGUMENTS", "XMLCHAR:" d~name "is" st~t~text", and the structure has only numbers and strings in it (LR)")
  s = self~toChar(self~load(st))~strip
  if s~verify("<>&'""", "M") > 0 then self~refuse("UNSUPPORTED", "XMLCHAR:" d~name "holds one of the characters < > & ' and "": the manual does not say that they are replaced, and XMLSCRUB does it")
  return s

/* what XMLSCRUB makes of the bytes, as characters */
::method xmlScrub
  use arg raw
  blank = self~dialect~toStorage(" ")
  keep = self~dialect~toStorage("090A0D"x)
  out = .mutableBuffer~new
  do i = 1 to raw~length
    c = raw~subchar(i)
    if c << blank & keep~pos(c) = 0 then do
      out~append(" ")
      iterate
    end
    c = self~dialect~fromStorage(c)
    select
      when c == "0D"x then out~append("&#xD;")
      when c == '"' then out~append("&quot;")
      when c == "'" then out~append("&apos;")
      when c == "&" then out~append("&amp;")
      when c == "<" then out~append("&lt;")
      when c == ">" then out~append("&gt;")
      otherwise out~append(c)
    end
  end
  return out~string

/* ----------------------------------------------------- the others */
/* CS(old, current, new), CDS the same with eight bytes */
::method swapCall
  use arg name, argNodes, f
  self~needArgs(name, argNodes, 3, 3)
  n = (name == "CS")~?(4, 8)
  old = self~rangeAt(name, argNodes[1], f, n, .true)
  now = self~rangeAt(name, argNodes[2], f, n, .true)
  new = self~convert(self~scalar(self~ev(argNodes[3], f)), .PlType~fixed("BIN", (n = 4)~?(31, 63), 0))~d2c(n)
  if self~dialect~byteOrder == "LITTLE" then new = new~reverse
  has = self~readRange(name, now, n)
  if has == self~readRange(name, old, n) then do
    self~writeRange(name, now, new)
    return 0
  end
  self~writeRange(name, old, has)
  return 1

::method offsetCall
  use arg name, argNodes, f
  int31 = .PlType~fixed("BIN", 31, 0)
  if name == "OFFSETVALUE" then do
    self~needArgs(name, argNodes, 1, 1)
    return .PlVal~new(self~intOf(self~ev(argNodes[1], f)), .PlType~other("OFFSET"))
  end
  self~needArgs(name, argNodes, 2, 2)
  x = self~scalar(self~ev(argNodes[1], f))
  y = self~scalar(self~ev(argNodes[2], f))
  if x~t~kind \== "OFFSET" then self~refuse("ARGUMENTS", name "takes an OFFSET, and is given" x~t~text)
  if name == "OFFSETDIFF" then if y~t~kind \== "OFFSET" then self~refuse("ARGUMENTS", "OFFSETDIFF takes two OFFSETs, and is given" y~t~text)
  do z over x, y
    if z~v == "NULL" then self~refuse("NULL_POINTER", name "is given an offset that is null")
  end
  if name == "OFFSETDIFF" then return .PlVal~new(x~v - y~v, int31)
  n = self~intOf(y)
  return .PlVal~new((name == "OFFSETADD")~?(x~v + n, x~v - n), x~t)

/* what the procedure of the program says of two addresses: -1, 0 or 1 */
::method askCompare
  use arg name, entry, a, b, f
  nodes = .array~new
  do v over a, b
    n = .directory~new
    n~kind = "NUM"
    n~val = v
    n~pv = v
    n~line = f~line
    nodes~append(n)
  end
  r = self~intOf(self~callFunction(entry, nodes, f))
  if r \= -1 & r \= 0 & r \= 1 then self~refuse("ARGUMENTS", name":" entry~name "gave" r", and the function has to give -1, 0 or 1 (LR)")
  return r

::method lineOfAny
  use arg name, node, f
  st = self~ev(node, f)
  if \st~isA(.PlArray) then self~refuse("ARGUMENTS", name "takes an array")
  if st~dims~items \= 1 then self~refuse("ARGUMENTS", name "takes an array of one dimension")
  self~addressTaken = .true
  return st

::method searchX
  use arg argNodes, f
  name = "BINSEARCHX"
  self~needArgs(name, argNodes, 3, 5)
  st = self~lineOfAny(name, argNodes[1], f)
  key = self~scalar(self~ev(argNodes[2], f))
  if key~t~kind \== "PTR" then self~refuse("ARGUMENTS", "BINSEARCHX takes the address of the key, and is given" key~t~text)
  entry = self~entryArg(argNodes[3], f, name)
  low = st~dims[1][1]
  from = low
  if argNodes~items > 3 then from = self~intOf(self~ev(argNodes[4], f))
  many = st~cells~items + low - from
  if argNodes~items > 4 then many = self~intOf(self~ev(argNodes[5], f))
  if from < low | many < 0 | from - low + many > st~cells~items then,
    self~refuse("ARGUMENTS", "BINSEARCHX of" many "elements from" from "on goes outside the array")
  ptr = .PlType~other("PTR")
  lo = from - low + 1
  hi = lo + many - 1
  do while lo <= hi
    m = (lo + hi) % 2
    r = self~askCompare(name, entry, .PlVal~new(st~cells[m], ptr), key, f)
    if r = 0 then return m
    if r < 0 then lo = m + 1
    else hi = m - 1
  end
  return 0

/* CALL QUICKSORTX(x, f). The elements stay where they are until their order is known: */
/* how often the real one calls the function, and with which pairs, is its own affair    */
::method sortX
  use arg argNodes, f
  name = "QUICKSORTX"
  self~needArgs(name, argNodes, 2, 2)
  st = self~lineOfAny(name, argNodes[1], f)
  entry = self~entryArg(argNodes[2], f, name)
  n = st~cells~items
  ptr = .PlType~other("PTR")
  order = .array~new
  do i = 1 to n
    order~append(i)
  end
  /* merging of ever longer rows */
  width = 1
  do while width < n
    next = .array~new
    do from = 1 to n by 2 * width
      a = from
      b = from + width
      aEnd = min(from + width - 1, n)
      bEnd = min(from + 2 * width - 1, n)
      do while a <= aEnd | b <= bEnd
        if b > bEnd then left = .true
        else if a > aEnd then left = .false
        else left = (self~askCompare(name, entry, .PlVal~new(st~cells[order[a]], ptr), .PlVal~new(st~cells[order[b]], ptr), f) <= 0)
        if left then do
          next~append(order[a])
          a = a + 1
        end
        else do
          next~append(order[b])
          b = b + 1
        end
      end
    end
    order = next
    width = 2 * width
  end
  if n < 2 then return
  first = self~placeOf(st~cells[1])
  size = self~recordSize(st~cells[1])
  step = self~placeOf(st~cells[2])[2] - first[2]
  bm = self~topBytes(first[1], name)
  from = first[2] + 1
  bytes = .mutableBuffer~new(bm[1]~substr(from, (n - 1) * step + size))
  mask = .mutableBuffer~new(bm[2]~substr(from, (n - 1) * step + size))
  do i = 1 to n
    was = from + (order[i] - 1) * step
    bytes~overlay(bm[1]~substr(was, size), (i - 1) * step + 1)
    mask~overlay(bm[2]~substr(was, size), (i - 1) * step + 1)
  end
  self~writeRange(name, first, bytes~string, mask~string)

/* TYPE(h): the structure that a handle shows, to take from and to store into */
::method typeBehind
  use arg n, f
  a = n~parts[1]~args
  if n~parts~items > 1 then self~refuse("ARGUMENTS", "TYPE(h) is the whole structure; a member of it is h=>name")
  if a~items \= 1 then self~refuse("ARGUMENTS", "TYPE takes one handle")
  v = self~scalar(self~ev(a[1], f))
  if v~t~kind \== "PTR" then self~refuse("ARGUMENTS", "TYPE takes a HANDLE, and is given" v~t~text)
  if v~t~handleOf == .nil then self~refuse("ARGUMENTS", "TYPE takes a HANDLE, and is given a POINTER")
  if v~v~isA(.String) then self~refuse("NULL_POINTER", "TYPE is given a handle that is NULL")
  if v~v~freed = 1 then self~refuse("USE_AFTER_FREE", "TYPE is given a handle to storage that has been freed")
  if \v~v~isA(.PlStruct) then self~refuse("UNSUPPORTED", "TYPE of a handle that shows no structure made as one")
  return v~v

/* MEMREPLACE(p,m, q,n, f,x, t,y, s, i), MEMSQUEEZE and MEMCOLLAPSE(p,m, q,n, z, i) */
::method memEdit
  use arg name, argNodes, f
  many = (name == "MEMREPLACE")
  self~needArgs(name, argNodes, (many)~?(8, 5), (many)~?(10, 6))
  raw = self~bufferRead(name, argNodes[3], argNodes[4], f)
  if many then do
    what = self~bufferRead(name, argNodes[5], argNodes[6], f)
    by = self~bufferRead(name, argNodes[7], argNodes[8], f)
    from = self~givenInt(argNodes, 9, 1, f)
    most = self~givenInt(argNodes, 10, 1, f)
    if most < 0 then self~refuse("ARGUMENTS", "MEMREPLACE: the last argument is the number of replacements, 0 for all of them")
    if from < 1 | from > raw~length + 1 then return 0
    if what == "" then self~refuse("UNSUPPORTED", "MEMREPLACE of a text of length 0: the manual does not say what that finds")
    out = .mutableBuffer~new(raw~left(from - 1))
    done = 0
    do while most = 0 | done < most
      k = raw~pos(what, from)
      if k = 0 then leave
      out~append(raw~substr(from, k - from), by)
      from = k + what~length
      done = done + 1
    end
    out~append(raw~substr(from))
    return self~bufferWrite(name, argNodes, f, out~string)
  end
  z = self~scalar(self~ev(argNodes[5], f))
  if z~t~kind \== "CHAR" | z~t~varying = 1 | z~t~len \= 1 then self~refuse("ARGUMENTS", name "takes CHARACTER(1) that is not VARYING for the character, and is given" z~t~text)
  z = self~dialect~toStorage(z~v)
  from = max(1, self~givenInt(argNodes, 6, 1, f))
  head = raw~left(min(from - 1, raw~length))
  tail = raw~substr(head~length + 1)
  out = .mutableBuffer~new
  do while tail \== ""
    k = tail~verify(z)
    if k = 0 then k = tail~length + 1
    if k > 1 then out~append(z)
    tail = tail~substr(k)
    k = tail~pos(z)
    if k = 0 then k = tail~length + 1
    out~append(tail~left(k - 1))
    tail = tail~substr(k)
  end
  body = out~string
  if name == "MEMCOLLAPSE" then body = body~strip("B", z)
  return self~bufferWrite(name, argNodes, f, head || body)

/* the whole number at place i of a list of arguments, or what it is without */
::method givenInt
  use arg argNodes, i, else, f
  if argNodes~items < i then return else
  if argNodes[i] == .nil then return else
  if argNodes[i]~kind == "STAR" then return else
  return self~intOf(self~ev(argNodes[i], f))

/* The clock of the machine: microseconds since 1900 in the first 52 bits. What runs here is the */
/* clock of the engine, which stands still, and has neither leap seconds nor a zone.             */
::method clockCall
  use arg name, argNodes, f, node
  if name~left(3) == "PLI" then do
    self~needArgs(name, argNodes, 1, 1)
    if \self~isVarRef(argNodes[1], f) then self~refuse("ARGUMENTS", name "takes a variable to set")
    st = self~resolveRef(argNodes[1], f)
    /* the microseconds of the engine are since 15 October 1582, and 1 January 1900 is 115861 days on */
    u = (self~builtin("SECS", .array~new, f, node)~v * 1000000)~format(, 0) - 115861 * 86400 * 1000000
    if name~pos("STCKE") > 0 then do
      if \st~isA(.PlVar) then self~refuse("ARGUMENTS", name "takes CHARACTER(16)")
      if st~t~kind \== "CHAR" | st~t~varying = 1 | st~t~len \= 16 then self~refuse("ARGUMENTS", name "takes CHARACTER(16), and is given" st~t~text)
      self~store(st, .PlVal~new(self~dialect~fromStorage("00"x || (u * 4096)~d2c(8) || "00"x~copies(7)), .PlType~char(16)))
    end
    else do
      ok = st~isA(.PlVar)
      if ok then ok = (st~t~kind == "FIXED" & st~t~base == "BIN" & st~t~unsigned = 1 & st~t~p = 64)
      if \ok then self~refuse("ARGUMENTS", name "takes UNSIGNED FIXED BINARY(64)")
      self~store(st, .PlVal~new(u * 4096, st~t))
    end
    self~note("CLOCK_STORED", name "gives the clock of this run, which stands still: each call stores the same value")
    return .PlVal~new(0, .PlType~fixed("BIN", 31, 0))
  end
  self~needArgs(name, argNodes, 1, 2)
  x = self~scalar(self~ev(argNodes[1], f))
  if name == "STCKETODATE" then do
    ok = (x~t~kind == "CHAR")
    if ok then ok = (x~v~length = 16)
    if \ok then self~refuse("ARGUMENTS", "STCKETODATE takes CHARACTER(16), and is given" x~t~text)
    u = self~dialect~toStorage(x~v)~left(9)~c2d % 4096
  end
  else do
    if x~t~kind \== "FIXED" then self~refuse("ARGUMENTS", "STCKTODATE takes UNSIGNED FIXED BINARY(64), and is given" x~t~text)
    u = x~v % 4096
  end
  pattern = "YYYY-MM-DD-HH.MI.SS.999999"
  if argNodes~items = 2 then pattern = self~toChar(self~scalar(self~ev(argNodes[2], f)))
  secs = u / 1000000
  s = self~writeDate(115861 + secs % 86400, pattern, secs - secs % 86400 * 86400)
  return .PlVal~new(s, .PlType~char(s~length))

/* the patterns of this engine, made ready once */
::method regexes
  expose regexes
  if \var("regexes") then regexes = .directory~new
  return regexes

/* REGEX(i, j, p, x, n, c): POSIX extended; 0 found, 1 not found, more than 1 no regular expression */
::method regexCall
  use arg argNodes, f
  name = "REGEX"
  self~needArgs(name, argNodes, 4, 6)
  place = .array~new
  do k = 1 to 2
    if \self~isVarRef(argNodes[k], f) then self~refuse("ARGUMENTS", "REGEX: the first two arguments are variables to set")
    st = self~resolveRef(argNodes[k], f)
    ok = st~isA(.PlVar)
    if ok then ok = (st~t~kind == "FIXED" & st~t~base == "BIN" & st~t~q = 0)
    if \ok then self~refuse("ARGUMENTS", "REGEX: the first two arguments are FIXED BINARY without a scale")
    place~append(st)
  end
  text = .array~new
  do k = 3 to 4
    v = self~scalar(self~ev(argNodes[k], f))
    if v~t~kind \== "CHAR" then self~refuse("ARGUMENTS", "REGEX: the pattern and the string are CHARACTER, and" v~t~text "is given")
    text~append(self~toChar(v))
  end
  from = self~givenInt(argNodes, 5, 1, f)
  if argNodes~items = 6 then do
    page = self~givenInt(argNodes, 6, 0, f)
    mine = (self~dialect~byteOrder == "LITTLE")~?(819, 37)
    if page \= mine then self~refuse("UNSUPPORTED", "REGEX with code page" page": the characters of this flavour are code page" mine", and no other table is here")
  end
  if from < 1 | from > text[2]~length + 1 then do
    if self~isEnabled("STRINGRANGE") then self~raiseCond("STRINGRANGE", 350, "REGEX begins at" from "in a string of" text[2]~length)
    return 1
  end
  re = self~regexes[text[1]]
  if re == .nil then do
    re = .PlRegex~new(text[1], self~dialect)
    self~regexes[text[1]] = re
  end
  if re~problem \== "" then do
    self~note("REGEX_BAD", "REGEX: '"text[1]"' is no regular expression:" re~problem". The function gives a number above 1, here 2; which one the real function gives depends on the fault")
    return 2
  end
  if re~unclear \== "" then self~refuse("UNSUPPORTED", "REGEX: '"text[1]"':" re~unclear)
  if re~anchored & from > 1 then self~refuse("UNSUPPORTED", "REGEX with ^ in the pattern and a start behind the first character: whether ^ means that place or the first one is not in the manual")
  hit = re~find(text[2], from)
  int31 = .PlType~fixed("BIN", 31, 0)
  if hit == .nil then hit = .array~of(0, 0, 1)
  else hit~append(0)
  self~store(place[1], .PlVal~new(hit[1], int31))
  self~store(place[2], .PlVal~new(hit[2], int31))
  return hit[3]

/* ------------------------------------------- a POSIX extended regular expression */
/* As a machine with states: all ways through the text are followed at once, so the */
/* longest of the matches that begin leftmost is found, as POSIX wants it, and no   */
/* pattern makes it slow.                                                           */
::class PlRegex public
::attribute problem
::attribute unclear
::attribute anchored
::method init
  expose p at problem unclear anchored kind set next other start dialect count
  use arg p, dialect
  problem = ""
  unclear = ""
  anchored = .false
  at = 1
  count = 0
  kind = .array~new                    -- SET (one character of set), SPLIT, BOL, EOL, END
  set = .array~new
  next = .array~new
  other = .array~new
  signal on syntax name badTrap
  piece = self~choice(0)
  if unclear == "" & at <= p~length then self~bad("a ) without its (")
  signal off syntax
  last = self~state("END")
  start = self~wire(piece, last)
  return
badTrap:
  if problem == "" then raise propagate

::method bad
  expose problem
  use arg what
  problem = what
  raise syntax 98.900 array("PLREGEX")

::method state
  expose kind set next other count
  use arg k, s = "", a = 0, b = 0
  count = count + 1
  if count > 20000 then self~bad("it is too large")
  kind[count] = k
  set[count] = s
  next[count] = a
  other[count] = b
  return count

/* the parts are trees first, (what, ...), and become states from the end to the beginning */
::method wire
  use arg t, to
  select
    when t[1] == "NONE" then return to
    when t[1] == "SET" then return self~state("SET", t[2], to)
    when t[1] == "BOL" | t[1] == "EOL" then return self~state(t[1], "", to)
    when t[1] == "SEQ" then do
      do i = t[2]~items to 1 by -1
        to = self~wire(t[2][i], to)
      end
      return to
    end
    when t[1] == "OR" then return self~state("SPLIT", "", self~wire(t[2], to), self~wire(t[3], to))
    otherwise
      /* REP, what, least, most; most .nil: no end */
      if t[4] == .nil then do
        loop = self~state("SPLIT", "", 0, to)
        self~into(loop, self~wire(t[2], loop))
        to = loop
      end
      else do i = 1 to t[4] - t[3]
        to = self~state("SPLIT", "", self~wire(t[2], to), to)
      end
      do i = 1 to t[3]
        to = self~wire(t[2], to)
      end
      return to
  end

::method into
  expose next
  use arg s, a
  next[s] = a

::method choice
  expose p at
  use arg deep
  left = self~row(deep)
  do while p~substr(at, 1) == "|" & at <= p~length
    at = at + 1
    left = .array~of("OR", left, self~row(deep))
  end
  return left

::method row
  expose p at unclear anchored dialect
  use arg deep
  parts = .array~new
  do while at <= p~length
    c = p~subchar(at)
    if c == "|" then leave
    if c == ")" then do
      if deep > 0 then leave
      self~bad("a ) without its (")
    end
    at = at + 1
    select
      when c == "(" then do
        one = self~choice(deep + 1)
        if p~substr(at, 1) \== ")" then self~bad("a ( without its )")
        at = at + 1
      end
      when c == "." then one = .array~of("SET", xrange("01"x, "FF"x))
      when c == "[" then one = .array~of("SET", self~bracket)
      when c == "^" then do
        anchored = .true
        one = .array~of("BOL")
      end
      when c == "$" then one = .array~of("EOL")
      when c == "\" then do
        if at > p~length then self~bad("a \ at the end")
        c = p~subchar(at)
        at = at + 1
        if c~datatype("A") | c == "<" | c == ">" then unclear = "\"c "is not laid down by POSIX for extended expressions"
        one = .array~of("SET", c)
      end
      when "*+?"~pos(c) > 0 then self~bad(c "with nothing before it")
      when c == "{" then unclear = unclear || (unclear == "")~?("{ with nothing before it is not laid down by POSIX", "")
      otherwise one = .array~of("SET", c)
    end
    if c == "{" & \var("one") then return .array~of("NONE")
    do while at <= p~length
      c = p~subchar(at)
      if "*+?{"~pos(c) = 0 then leave
      if one[1] == "BOL" then self~bad(c "behind ^")
      at = at + 1
      select
        when c == "*" then one = .array~of("REP", one, 0, .nil)
        when c == "+" then one = .array~of("REP", one, 1, .nil)
        when c == "?" then one = .array~of("REP", one, 0, 1)
        otherwise
          e = p~pos("}", at)
          if e = 0 then self~bad("a { without its }")
          body = p~substr(at, e - at)
          at = e + 1
          parse var body least "," most
          if least == "" | least~verify("0123456789") > 0 | most~verify("0123456789") > 0 then self~bad("{"body"} is no number of times")
          if body~pos(",") = 0 then most = least
          if most == "" then top = .nil
          else do
            top = most
            if top < least | top > 255 then self~bad("{"body"} is no number of times")
          end
          if least > 255 then self~bad("{"body"} is no number of times")
          one = .array~of("REP", one, least / 1, top)
      end
    end
    parts~append(one)
    drop one
  end
  return .array~of("SEQ", parts)

/* [abc], [^a-z], [[:digit:]_], []x]: the characters that it stands for */
::method bracket
  expose p at unclear dialect
  not = (p~substr(at, 1) == "^")
  if not then at = at + 1
  chars = ""
  first = .true
  do forever
    if at > p~length then self~bad("a [ without its ]")
    c = p~subchar(at)
    if c == "]" & \first then leave
    first = .false
    if c == "[" & ":.="~pos(p~substr(at + 1, 1)) > 0 & at < p~length then do
      how = p~subchar(at + 1)
      e = p~pos(how"]", at + 2)
      if e = 0 then self~bad("[" || how "without its" how"]")
      w = p~substr(at + 2, e - at - 2)
      at = e + 2
      if how == ":" then do
        more = self~named(w)
        if more == "" then self~bad("[:"w":] is no class of characters")
        chars = chars || more
        iterate
      end
      if w~length \= 1 then self~bad("["how || w || how"] is no single character")
      c = w
    end
    else at = at + 1
    if p~substr(at, 1) == "-" & p~substr(at + 1, 1) \== "]" & at < p~length then do
      z = p~subchar(at + 1)
      if z == "[" then self~bad("a range that ends in [")
      at = at + 2
      /* in the order of the code page */
      a = dialect~toStorage(c)
      b = dialect~toStorage(z)
      if a >> b then self~bad("the range" c"-"z "goes backwards")
      chars = chars || dialect~fromStorage(xrange(a, b))
    end
    else chars = chars || c
  end
  at = at + 1
  if \not then return chars
  return xrange("01"x, "FF"x)~translate(, chars, "00"x)~changeStr("00"x, "")

::method named
  use arg w
  up = xrange("UPPER")
  low = xrange("LOWER")
  digit = "0123456789"
  punct = '!"#$%&''()*+,-./:;<=>?@[\]^_`{|}~'
  select
    when w == "alpha" then return up || low
    when w == "upper" then return up
    when w == "lower" then return low
    when w == "digit" then return digit
    when w == "alnum" then return up || low || digit
    when w == "xdigit" then return digit || "ABCDEFabcdef"
    when w == "space" then return " " || "090A0B0C0D"x
    when w == "blank" then return " " || "09"x
    when w == "punct" then return punct
    when w == "graph" then return up || low || digit || punct
    when w == "print" then return up || low || digit || punct || " "
    when w == "cntrl" then return xrange("00"x, "1F"x) || "7F"x
    otherwise return ""
  end

/* (place, length) of the match that begins leftmost, the longest of those; .nil for none */
::method find
  expose kind set next start
  use arg x, from
  do i = from to x~length + 1
    now = .array~new
    end = self~reach(start, now, .directory~new, i, x~length)
    best = (end)~?(i, 0)
    k = i
    do while now~items > 0 & k <= x~length
      c = x~subchar(k)
      then_ = .array~new
      seen = .directory~new
      end = .false
      k = k + 1
      do s over now
        if set[s]~pos(c) > 0 then if self~reach(next[s], then_, seen, k, x~length) then end = .true
      end
      if end then best = k
      now = then_
    end
    if best > 0 then return .array~of(i, best - i)
  end
  return .nil

/* the states that wait for a character, from s on without reading one; .true when the end is among them */
::method reach
  expose kind next other
  use arg s, list, seen, k, len
  todo = .array~of(s)
  end = .false
  do while todo~items > 0
    s = todo~lastItem
    todo~delete(todo~last)
    if seen~hasIndex(s) then iterate
    seen[s] = 1
    select
      when kind[s] == "SET" then list~append(s)
      when kind[s] == "SPLIT" then do
        todo~append(other[s])
        todo~append(next[s])
      end
      when kind[s] == "BOL" then if k = 1 then todo~append(next[s])
                                 else nop
      when kind[s] == "EOL" then if k = len + 1 then todo~append(next[s])
                                 else nop
      otherwise end = .true
    end
  end
  return end

/* ------------------------------------------------- the text of JSON, read */
/* read(.false) one value, read(.true) one name with its value: a node with     */
/* kind ("{", "[", string, number, true, false, null), spot (its first byte),     */
/* text, parts. problem is .nil or (ONCODE, words, byte).                       */
::class PlJsonReader public
::attribute problem
::attribute at
::method init
  expose s at problem deep
  use arg s
  at = 1
  deep = 0
  problem = .nil

::method next
  expose s at
  if at > s~length then return ""
  return s~subchar(at)

::method space
  expose s at
  k = s~verify("20090A0D"x, "N", at)
  at = (k = 0)~?(max(at, s~length + 1), k)

::method fail
  expose problem at
  use arg code, what, where = (at)
  if problem == .nil then problem = .array~of(code, what, where)
  raise syntax 98.900 array("PLJSON")

::method read
  expose problem
  use arg member
  signal on syntax name readTrap
  if member then return self~member
  return self~value
readTrap:
  if problem \== .nil then return .nil
  raise propagate

/* the whole text is one value, with nothing but white space behind it */
::method whole
  expose problem at s
  self~read(.false)
  if problem \== .nil then return
  self~space
  if at <= s~length then problem = .array~of(5052, "something follows the value", at)

::method want
  expose at s
  use arg c, code, what
  self~space
  if at > s~length then self~fail(5063, "the text ends too early")
  if self~next \== c then self~fail(code, what "should stand here")

::method member
  expose at
  m = .directory~new
  self~want('"', 5074, "a double quote")
  m~spot = at
  m~name = self~string
  self~want(":", 5075, "a colon")
  at = at + 1
  m~value = self~value
  return m

::method value
  expose s at deep
  self~space
  if at > s~length then self~fail(5063, "the text ends too early")
  n = .directory~new
  n~spot = at
  c = self~next
  select
    when c == '"' then do
      n~kind = "string"
      n~text = self~string
    end
    when "tfn"~pos(c) > 0 then do
      i = "tfn"~pos(c)
      w = word("true false null", i)
      do j = 1 to w~length
        if at > s~length then self~fail(5063, "the text ends too early")
        if s~subchar(at) \== w~subchar(j) then self~fail(5059 + i, "a value that begins with" c "is" w)
        at = at + 1
      end
      n~kind = w
    end
    when "-0123456789"~pos(c) > 0 then do
      n~kind = "number"
      n~text = self~number
    end
    when c == "[" | c == "{" then do
      n~kind = c
      n~parts = .array~new
      n~ends = .array~new
      deep = deep + 1
      /* the real limit is not in the manual; here the stack of Rexx would be next */
      if deep > 500 then self~fail(5068, "objects and arrays are nested more than 500 deep")
      close = (c == "[")~?("]", "}")
      at = at + 1
      self~space
      if self~next == close then at = at + 1
      else do forever
        self~space
        if at > s~length then self~fail(5063, "the text ends too early")
        if c == "[" then do
          if n~parts~items = 0 then if '"-0123456789tfn[{'~pos(self~next) = 0 then self~fail(5077, "a closing bracket or a value should stand here")
          n~parts~append(self~value)
        end
        else do
          if n~parts~items = 0 then if self~next \== '"' then self~fail(5078, "a double quote or a closing brace should stand here")
          n~parts~append(self~member)
        end
        self~space
        n~ends~append(at)
        if at > s~length then self~fail(5063, "the text ends too early")
        if self~next == close then do
          at = at + 1
          leave
        end
        if self~next \== "," then self~fail((c == "[")~?(5079, 5080), "a comma or a closing" (c == "[")~?("bracket", "brace") "should stand here")
        at = at + 1
      end
      deep = deep - 1
    end
    otherwise self~fail(5076, "a value should begin here")
  end
  return n

/* a string, as the UTF-8 bytes it stands for */
::method string
  expose s at
  out = .mutableBuffer~new
  at = at + 1
  do forever
    if at > s~length then self~fail(5063, "the text ends too early")
    c = s~subchar(at)
    select
      when c == '"' then do
        at = at + 1
        return out~string
      end
      when c == "\" then do
        if at = s~length then self~fail(5063, "the text ends too early", at + 1)
        e = s~subchar(at + 1)
        k = '"\/bfnrt'~pos(e)
        if k > 0 then do
          out~append(('"\/' || "080C0A0D09"x)~subchar(k))
          at = at + 2
        end
        else if e == "u" then do
          u = self~hexFour(at + 2)
          start = at
          at = at + 6
          if u >= 56320 & u <= 57343 then self~fail(5058, "the second half of a surrogate pair stands alone", start)
          if u >= 55296 & u <= 56319 then do
            if s~substr(at, 2) \== "\u" then self~fail(5058, "the first half of a surrogate pair stands alone", start)
            low = self~hexFour(at + 2)
            if low < 56320 | low > 57343 then self~fail(5058, "the two halves are no surrogate pair", start)
            at = at + 6
            u = 65536 + (u - 55296) * 1024 + low - 56320
          end
          out~append(.PlJsonReader~encode(u))
        end
        else self~fail(5059, "\"e "is no escape of JSON", at + 1)
      end
      when c << " " then self~fail(5067, "a control character stands in a string")
      when c << "80"x then do
        /* as far as nothing special comes */
        k = s~verify(xrange(" ", "!") || xrange("#", "[") || xrange("]", "7F"x), "N", at)
        if k = 0 then k = s~length + 1
        out~append(s~substr(at, k - at))
        at = k
      end
      otherwise
        n = .PlJsonReader~leads(c)
        if n = 0 then self~fail(5067, "this byte is no UTF-8")
        if at + n - 1 > s~length then self~fail(5063, "the text ends too early", s~length + 1)
        one = s~substr(at, n)
        if .PlJsonReader~codePoint(one) < 0 then self~fail(5067, "these bytes are no UTF-8")
        out~append(one)
        at = at + n
    end
  end

::method hexFour
  expose s
  use arg from
  if from + 3 > s~length then self~fail(5063, "the text ends too early", s~length + 1)
  h = s~substr(from, 4)
  k = h~verify("0123456789ABCDEFabcdef")
  if k > 0 then self~fail(5057, "four hexadecimal digits come after \u", from + k - 1)
  return h~x2d

::method number
  expose s at
  from = at
  if self~next == "-" then at = at + 1
  if self~next == "0" then at = at + 1
  else self~digits
  if self~next == "." then do
    at = at + 1
    self~digits
  end
  if self~next~upper == "E" then do
    at = at + 1
    if "+-"~pos(self~next) > 0 & self~next \== "" then at = at + 1
    self~digits
  end
  /* 01 and 1.2.3: no number goes on like that */
  if "0123456789."~pos(self~next) > 0 & self~next \== "" then self~fail(5064, "the number breaks the rules of JSON")
  return s~substr(from, at - from)

::method digits
  expose s at
  if at > s~length then self~fail(5063, "the text ends too early")
  k = s~verify("0123456789", "N", at)
  if k = at then self~fail(5064, "a digit should stand here")
  at = (k = 0)~?(s~length + 1, k)

/* how many bytes the character has that begins with this byte; 0 when none does */
::method leads class
  use arg c
  n = c~c2d
  if n < 128 then return 1
  if n >= 194 & n <= 223 then return 2
  if n >= 224 & n <= 239 then return 3
  if n >= 240 & n <= 244 then return 4
  return 0

/* the number of one UTF-8 character, -1 when the bytes are none */
::method codePoint class
  use arg one
  n = one~length
  if n = 1 then return one~c2d
  u = one~subchar(1)~c2d // word("32 16 8", n - 1)
  do i = 2 to n
    b = one~subchar(i)~c2d
    if b < 128 | b > 191 then return -1
    u = u * 64 + b - 128
  end
  if u < word("128 2048 65536", n - 1) | u > 1114111 | (u >= 55296 & u <= 57343) then return -1
  return u

::method encode class
  use arg u
  select
    when u < 128 then return u~d2c
    when u < 2048 then return (192 + u % 64)~d2c || (128 + u // 64)~d2c
    when u < 65536 then return (224 + u % 4096)~d2c || (128 + u % 64 // 64)~d2c || (128 + u // 64)~d2c
    otherwise return (240 + u % 262144)~d2c || (128 + u % 4096 // 64)~d2c || (128 + u % 64 // 64)~d2c || (128 + u // 64)~d2c
  end

/* UTF-8 to ISO 8859-1; .nil when it is no UTF-8 or has a character that is not there */
::method fromUtf8 class
  use arg raw
  if raw~verify(xrange("00"x, "7F"x)) = 0 then return raw
  out = .mutableBuffer~new
  i = 1
  do while i <= raw~length
    n = self~leads(raw~subchar(i))
    if n = 0 | i + n - 1 > raw~length then return .nil
    u = self~codePoint(raw~substr(i, n))
    if u < 0 | u > 255 then return .nil
    out~append(u~d2c)
    i = i + n
  end
  return out~string
