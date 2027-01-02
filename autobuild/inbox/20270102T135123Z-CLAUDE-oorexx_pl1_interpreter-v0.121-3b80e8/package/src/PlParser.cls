/* PlParser.cls - lexer and parser of the Rexxmas PL/I interpreter.            */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/* PL/I has no reserved words: a statement is an assignment when it has the   */
/* shape of one, and only then is its first word looked at as a keyword.      */
::options digits 80 novalue error

::requires "PlRuntime.cls"
::requires "PlSql.cls"
::requires "PlCics.cls"
::requires "PlDli.cls"
::requires "PlDds.cls"

/* ------------------------------------------------------------------ lexer */
::class PlLexer public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute kinds
::attribute texts
::attribute lines
::attribute problem
::attribute cics        -- EXEC CICS was met
::attribute dli         -- EXEC DLI was met

::method init
  expose kinds texts lines problem dialect
  use arg src, dialect = .nil
  self~cics = .false
  self~dli = .false
  kinds = .array~new
  texts = .array~new
  lines = .array~new
  problem = ""
  /* the mark that ended a text file on a PC stays behind when the file is sent: X'1A' and no more */
  if src~right(3)~pos("1A"x) > 0 then src = src~strip("T", "1A"x)~strip("T", "0A"x)~strip("T", "0D"x)~strip("T", "1A"x)
  if dialect \== .nil then if dialect~char48 then src = self~from48(src)
  self~scan(src)

/* The 48-character set of the old card punches (C28-8201, section B): GT for >, CAT for ||, */
/* ,. for ; and so on. Every sign takes the columns it had, so lines and columns stay.        */
::method from48
  use arg src
  words = .directory~new
  signs = "GT > LT < GE >= LE <= NE ^= NG ^> NL ^< CAT || PT -> NOT ^ AND & OR |"~makeArray(" ")
  do w = 1 to signs~items by 2
    words[signs[w]] = signs[w + 1]
  end
  idChars = xrange("UPPER") || xrange("LOWER") || xrange("DIGIT") || "_#@$"
  watched = idChars || "'/,."
  out = .mutableBuffer~new(src)
  len = src~length
  pos = 1
  do forever
    pos = src~verify(watched, "M", pos)
    if pos = 0 then leave
    c = src~subchar(pos)
    two = src~substr(pos, 2)
    select
      when c == "'" then do
        pos = src~pos("'", pos + 1) + 1
        if pos = 1 then leave
      end
      when two == "/*" then do
        pos = src~pos("*/", pos + 2) + 2
        if pos = 2 then leave
      end
      when two == "//" then do
        out~overlay("% ", pos)
        pos = pos + 2
      end
      when two == ",." & \src~substr(pos + 2, 1)~datatype("W") then do
        out~overlay("; ", pos)
        pos = pos + 2
      end
      when two == ".." then do
        out~overlay(": ", pos)
        pos = pos + 2
      end
      when idChars~pos(c) > 0 then do
        e = src~verify(idChars, "N", pos)
        if e = 0 then e = len + 1
        sign = words[src~substr(pos, e - pos)~upper]
        if sign \== .nil then out~overlay(sign~left(e - pos), pos)
        pos = e
      end
      otherwise pos = pos + 1
    end
    if pos > len then leave
  end
  return out~string

::method add
  expose kinds texts lines
  use arg k, t, l
  kinds~append(k)
  texts~append(t)
  lines~append(l)

::method scan
  expose problem dialect
  use arg src
  idStart = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_#@$"
  idChars = idStart || "0123456789"
  digs = "0123456789"
  later = .true
  if dialect \== .nil then later = (dialect~name \== "f" & \dialect~subsetG)
  signs = .false
  asIs = .false
  if dialect \== .nil then asIs = (src~caselessPos("ASIS") > 0 | dialect~given~caselessPos("ASIS") > 0)
  if dialect \== .nil then signs = (dialect~notSigns || dialect~orSigns \== "")
  len = src~length
  pos = 1
  line = 1
  .local~plLongString = .nil
  do while pos <= len
    c = src~subchar(pos)
    select
      when c == "0A"x then do
        line = line + 1
        pos = pos + 1
      end
      when c == " " | c == "09"x | c == "0D"x then pos = pos + 1
      when c == "/" & src~subchar(pos + 1) == "*" then do
        e = src~pos("*/", pos + 2)
        if e = 0 then do
          problem = line": a comment is opened and never closed"
          return
        end
        line = line + src~substr(pos, e - pos)~countStr("0A"x)
        pos = e + 2
      end
      /* // and the rest of the line (LR, Delimiters and operators) */
      when later & c == "/" & src~subchar(pos + 1) == "/" then do
        pos = src~pos("0A"x, pos)
        if pos = 0 then pos = len + 1
      end
      when c == "'" | c == '"' then do
        val = ""
        p = pos + 1
        do forever
          e = src~pos(c, p)
          if e = 0 then do
            problem = line": a string constant is opened and never closed"
            if .local~plLongString \== .nil then problem = problem || ". One that begins in line" .local~plLongString "goes on over the end of the line: a quote may be missing there"
            return
          end
          val = val || src~substr(p, e - p)
          if src~subchar(e + 1) == c then do
            val = val || c
            p = e + 2
          end
          else do
            p = e + 1
            leave
          end
        end
        startLine = line
        line = line + val~countStr("0A"x)
        if line > startLine then if .local~plLongString == .nil then .local~plLongString = startLine
        sfx = src~substr(p, 2)~upper
        kind = "STR"
        /* the break character in bit and hexadecimal constants: '1100_0011'B */
        if later then if val~pos("_") > 0 then if "BX"~pos(sfx~left(1)) > 0 & sfx \== "" then val = val~changeStr("_", "")
        select
          when later & (sfx == "XN" | sfx == "XU") & idChars~pos(src~subchar(p + 2)) = 0 then do
            if \val~datatype("X") | val~pos(" ") > 0 | val~length > 16 | val == "" then do
              problem = startLine": '"val"'"sfx "is not 1 to 16 hexadecimal digits"
              return
            end
            val = "'"val"'"sfx
            kind = "NUM"
            p = p + 2
          end
          when (sfx == "BX" | sfx == "B4") & idChars~pos(src~subchar(p + 2)) = 0 then do
            if \val~datatype("X") | val~pos(" ") > 0 then do
              problem = startLine": '"val"'BX is not a string of hexadecimal digits"
              return
            end
            val = val~x2b
            kind = "BIT"
            p = p + 2
          end
          when sfx == "B3" & idChars~pos(src~subchar(p + 2)) = 0 then do
            if val~verify("01234567") > 0 then do
              problem = startLine": '"val"'B3 is not a string of octal digits"
              return
            end
            bits = ""
            do ch over val~makeArray("")
              bits = bits || ch~d2x~x2b~right(3)
            end
            val = bits
            kind = "BIT"
            p = p + 2
          end
          when sfx~left(1) == "B" & idChars~pos(src~subchar(p + 1)) = 0 then do
            if val~verify("01") > 0 then do
              problem = startLine": '"val"'B is not a string of the digits 0 and 1"
              return
            end
            kind = "BIT"
            p = p + 1
          end
          /* '123'A and '123'E: the bytes of the characters in ASCII and in EBCDIC, on every machine */
          when later & (sfx~left(1) == "A" | sfx~left(1) == "E") & idChars~pos(src~subchar(p + 1)) = 0 then do
            if sfx~left(1) == "E" then val = dialect~toEbcdic(val)
            val = dialect~fromStorage(val)
            p = p + 1
          end
          when sfx~left(1) == "X" & idChars~pos(src~subchar(p + 1)) = 0 then do
            if \val~datatype("X") | val~pos(" ") > 0 | val~length // 2 = 1 then do
              problem = startLine": '"val"'X is not pairs of hexadecimal digits"
              return
            end
            val = val~x2c
            /* the bytes are those of the machine: F1 is the digit 1 where characters are EBCDIC */
            if dialect \== .nil then val = dialect~fromStorage(val)
            p = p + 1
          end
          otherwise nop
        end
        self~add(kind, val, startLine)
        pos = p
      end
      when digs~pos(c) > 0 | (c == "." & digs~pos(src~subchar(pos + 1)) > 0) then do
        /* 1_200_300: the break character between digits, in the compilers after PL/I (F) (LR, chapter 2) */
        nums = digs
        letters = "E"
        if later then do
          nums = digs"_"
          letters = "ESDQ"
        end
        e = src~verify(nums, "N", pos)
        if e = 0 then e = len + 1
        if src~subchar(e) == "." then do
          c2 = src~subchar(e + 1)
          if digs~pos(c2) > 0 then do
            e = src~verify(nums, "N", e + 1)
            if e = 0 then e = len + 1
          end
          else if idStart~pos(c2) = 0 then e = e + 1
          else do
            /* 11.E+1, 110.B, 5.I: the point ends the digits, and the letter belongs to the constant */
            c2 = c2~upper
            x = e + 2
            if c2 == "B" & src~subchar(x)~upper == "I" then x = x + 1
            if c2 == "B" | c2 == "I" then do
              if idChars~pos(src~subchar(x)) = 0 then e = e + 1
            end
            else if letters~pos(c2) > 0 then do
              if "+-"~pos(src~subchar(x)) > 0 then x = x + 1
              if digs~pos(src~subchar(x)) > 0 then e = e + 1
            end
          end
        end
        c2 = src~subchar(e)~upper
        if c2 \== "" & letters~pos(c2) > 0 then do
          x = e + 1
          if "+-"~pos(src~subchar(x)) > 0 then x = x + 1
          if digs~pos(src~subchar(x)) > 0 then do
            x = src~verify(digs, "N", x)
            if x = 0 then x = len + 1
            /* 1SUB is no number, and 1S0X none either */
            if letters == "E" | idChars~pos(src~subchar(x)) = 0 | "BI"~pos(src~subchar(x)~upper) > 0 | c2 == "E" then e = x
          end
        end
        txt = src~substr(pos, e - pos)~upper~changeStr("_", "")
        parse var txt mant "E" .
        if letters \== "E" then mant = mant~translate(" ", "SDQ")~word(1)
        bin = (mant~verify("01.") = 0)
        if src~subchar(e)~upper == "B" & idChars~pos(src~subchar(e + 1)) = 0 & bin then do
          txt = txt"B"
          e = e + 1
        end
        else if src~substr(e, 2)~upper == "BI" & idChars~pos(src~subchar(e + 2)) = 0 & bin then do
          txt = txt"BI"
          e = e + 2
        end
        else if src~subchar(e)~upper == "I" & idChars~pos(src~subchar(e + 1)) = 0 then do
          txt = txt"I"
          e = e + 1
        end
        self~add("NUM", txt, line)
        pos = e
      end
      when idStart~pos(c) > 0 then do
        e = src~verify(idChars, "N", pos)
        if e = 0 then e = len + 1
        w = src~substr(pos, e - pos)~upper
        if w == "EXEC" then do
          k = src~verify(" "||"0A0D09"x, "N", e)
          sub = ""
          if k > e then sub = src~substr(k, 5)~upper
          lang = sub
          if sub~verify(idChars) > 0 then lang = sub~left(sub~verify(idChars) - 1)
          if "SQL CICS DLI"~wordPos(lang) > 0 then do
            /* another language up to the semicolon: kept as text */
            got = self~exec(src, k + lang~length, line, lang)
            if got == .nil then return
            pos = got[1]
            line = got[2]
            iterate
          end
        end
        self~add("ID", w, line)
        if asIs then do
          /* JSON(CASE(ASIS)) and XML(CASE(ASIS)): names with the letters of their DECLARE */
          dialect~spelled[line w] = src~substr(pos, e - pos)
          if \dialect~spelled~hasIndex(w) then dialect~spelled[w] = src~substr(pos, e - pos)
        end
        pos = e
      end
      otherwise
        w = 1
        c1 = c
        if c == "C2"x & src~subchar(pos + 1) == "AC"x then do
          c1 = "^"
          w = 2
        end
        else if c == "~" | c == "AC"x then c1 = "^"
        else if c == "!" then c1 = "|"
        if signs then if c \== "'" then do
          if dialect~notSigns~pos(c) > 0 then c1 = "^"
          else if dialect~orSigns~pos(c) > 0 then c1 = "|"
        end
        n = src~subchar(pos + w)
        if n == "!" then n = "|"
        else if signs then if dialect~orSigns~pos(n) > 0 & n \== " " & n \== "" then n = "|"
        two = c1 || n
        select
          when (two == "**" | two == "||") & src~substr(pos + w + 1, 1) == "=" then do
            self~add("OP", two"=", line)
            pos = pos + w + 2
          end
          when "+= -= *= /= &= |="~wordPos(two) > 0 then do
            self~add("OP", two, line)
            pos = pos + w + 1
          end
          when two == "**" | two == "||" | two == "->" | two == "=>" | two == "<=" | two == ">=" | two == "^=" | two == "^<" | two == "^>" then do
            self~add("OP", two, line)
            pos = pos + w + 1
          end
          when two == "<>" then do
            self~add("OP", "^=", line)
            pos = pos + w + 1
          end
          /* A%;B: the null statement of the preprocessor with no blank on either side joins the two */
          when c == "%" & n == ";" & pos > 1 & idChars~pos(src~subchar(max(pos - 1, 1))) > 0 & idChars~pos(src~subchar(min(pos + 2, len))) > 0 & pos + 2 <= len then do
            self~add("JOIN", "%;", line)
            pos = pos + 2
          end
          when "+-*/=<>&|^(),;:.%"~pos(c1) > 0 then do
            self~add("OP", c1, line)
            pos = pos + w
          end
          otherwise
            problem = line": the character '"c"' (hex" c~c2x") is not part of PL/I"
            return
        end
    end
  end
  self~add("EOF", "", line)
  if self~cics then self~eibAdded
  if self~dli then self~eibAdded("DLI")
  if src~upper~pos("DFHRESP") > 0 then self~respNumbers

/* A CICS translator declares the EIB behind the first PROCEDURE statement. So does this, and a command */
/* that no program can write, $EIB, fills it when the procedure begins.                                  */
::method eibAdded
  expose kinds texts lines dialect
  use arg lang = "CICS"
  /* a program that is translated already has it */
  do i = 2 to texts~items
    if texts[i] == (lang == "DLI")~?("DLZDIB", "DFHEIBLK") & texts[i - 1] == "1" & kinds[i - 1] == "NUM" then return
  end
  at = 0
  first = 0
  do i = 2 to texts~items
    if kinds[i] \== "ID" then iterate
    if texts[i] \== "PROC" & texts[i] \== "PROCEDURE" then iterate
    if kinds[i - 1] \== "OP" | texts[i - 1] \== ":" then iterate
    e = i
    main = .false
    do while e < texts~items & \(kinds[e] == "OP" & texts[e] == ";")
      if kinds[e] == "ID" & texts[e] == "MAIN" then main = .true
      e = e + 1
    end
    if first = 0 then first = e
    if main then do
      at = e
      leave
    end
  end
  if at = 0 then at = first
  if at = 0 then return
  /* the DIB as IBM's EXEC DLI Commands describes it: names, types and order; the name of the whole is not said there */
  if lang == "DLI" then sub = self~class~new("DCL 1 DLZDIB STATIC UNALIGNED, 2 DIBVER CHAR(2) INIT(''), 2 DIBSTAT CHAR(2) INIT(''), 2 DIBSEGM CHAR(8) INIT(''), 2 DIBFIL01 CHAR(1) INIT(''), 2 DIBFIL02 CHAR(1) INIT(''),",
    "2 DIBSEGLV CHAR(2) INIT(''), 2 DIBKFBL FIXED BIN(15) INIT(0), 2 DIBDBDNM CHAR(8) INIT(''), 2 DIBDBORG CHAR(8) INIT(''), 2 DIBFIL03 CHAR(6) INIT('');", dialect)
  else sub = self~class~new("DCL 1 DFHEIBLK STATIC UNALIGNED, 2 EIBTIME FIXED DEC(7), 2 EIBDATE FIXED DEC(7), 2 EIBTRNID CHAR(4), 2 EIBTASKN FIXED DEC(7), 2 EIBTRMID CHAR(4), 2 EIBFIL01 FIXED BIN(15) INIT(0), 2 EIBCPOSN FIXED BIN(15), 2 EIBCALEN FIXED BIN(15),",
    "2 EIBAID CHAR(1), 2 EIBFN CHAR(2), 2 EIBRCODE CHAR(6), 2 EIBDS CHAR(8), 2 EIBREQID CHAR(8), 2 EIBRSRCE CHAR(8), 2 EIBSYNC CHAR(1) INIT('00'X), 2 EIBFREE CHAR(1) INIT('00'X), 2 EIBRECV CHAR(1) INIT('00'X), 2 EIBFIL02 CHAR(1) INIT('00'X),",
    "2 EIBATT CHAR(1) INIT('00'X), 2 EIBEOC CHAR(1) INIT('00'X), 2 EIBFMH CHAR(1) INIT('00'X), 2 EIBCOMPL CHAR(1) INIT('00'X), 2 EIBSIG CHAR(1) INIT('00'X), 2 EIBCONF CHAR(1) INIT('00'X), 2 EIBERR CHAR(1) INIT('00'X), 2 EIBERRCD CHAR(4) INIT('00000000'X),",
    "2 EIBSYNRB CHAR(1) INIT('00'X), 2 EIBNODAT CHAR(1) INIT('00'X), 2 EIBRESP FIXED BIN(31), 2 EIBRESP2 FIXED BIN(31), 2 EIBRLDBK CHAR(1) INIT('00'X);", dialect)
  ln = lines[at]
  k2 = kinds~section(1, at)
  t2 = texts~section(1, at)
  l2 = lines~section(1, at)
  do i = 1 to sub~kinds~items - 1
    k2~append(sub~kinds[i])
    t2~append(sub~texts[i])
    l2~append(ln)
  end
  if lang == "CICS" then do x over .array~of("ID EXEC", "ID CICS", "STR $EIB", "OP ;")
    k2~append(x~word(1))
    t2~append(x~word(2))
    l2~append(ln)
  end
  k2~appendAll(kinds~section(at + 1))
  t2~appendAll(texts~section(at + 1))
  l2~appendAll(lines~section(at + 1))
  kinds = k2
  texts = t2
  lines = l2

/* DFHRESP(NOTFND) is a number to the translator */
::method respNumbers
  expose kinds texts lines problem
  region = .PlCicsRegion~new
  i = 1
  do while i < texts~items - 2
    if kinds[i] == "ID" & texts[i] == "DFHRESP" & kinds[i + 1] == "OP" & texts[i + 1] == "(" & kinds[i + 2] == "ID" then do
      n = region~condCode(texts[i + 2])
      if n < 0 then do
        problem = lines[i]": DFHRESP("texts[i + 2]"): that condition is not known here"
        return
      end
      kinds[i] = "NUM"
      texts[i] = n
      do 3
        kinds~delete(i + 1)
        texts~delete(i + 1)
        lines~delete(i + 1)
      end
    end
    i = i + 1
  end

/* EXEC SQL, EXEC CICS or EXEC DLI, from behind that word: (place after the semicolon, its line) or .nil */
::method exec
  expose problem dialect
  use arg src, k, line, lang
  isSql = (lang == "SQL")
  start = line
  out = ""
  do forever
    c = src~subchar(k)
    select
      when c == "" then do
        problem = start": EXEC" lang "is not ended by a semicolon"
        return .nil
      end
      when c == ";" then leave
      when c == "'" | c == '"' then do
        e = src~pos(c, k + 1)
        if e = 0 then do
          problem = line": a string in EXEC" lang "is opened and never closed"
          return .nil
        end
        out = out || src~substr(k, e - k + 1)
        line = line + src~substr(k, e - k)~countStr("0A"x)
        k = e + 1
      end
      when c == "/" & src~subchar(k + 1) == "*" then do
        e = src~pos("*/", k + 2)
        if e = 0 then do
          problem = line": a comment is opened and never closed"
          return .nil
        end
        line = line + src~substr(k, e - k)~countStr("0A"x)
        out = out || " "
        k = e + 2
      end
      when isSql & c == "-" & src~subchar(k + 1) == "-" then do
        e = src~pos("0A"x, k)
        if e = 0 then e = src~length + 1
        k = e
      end
      when c == "0A"x | c == "0D"x | c == "09"x then do
        if c == "0A"x then line = line + 1
        out = out || " "
        k = k + 1
      end
      otherwise
        out = out || c
        k = k + 1
    end
  end
  words = out~space(1)~upper
  if words~wordPos("EXEC SQL") > 0 | words~wordPos("EXEC CICS") > 0 | words~wordPos("EXEC DLI") > 0 then do
    problem = start": EXEC" lang "runs into another EXEC: is its semicolon missing?"
    return .nil
  end
  if isSql & words~word(1) == "INCLUDE" then do
    if words~words \= 2 then do
      problem = start": EXEC SQL INCLUDE is followed by one name"
      return .nil
    end
    nm = words~word(2)
    if nm == "SQLCA" then do
      /* as the DB2 manuals show it for PL/I */
      sub = self~class~new("DCL 1 SQLCA, 2 SQLCAID CHAR(8) INIT('SQLCA'), 2 SQLCABC FIXED BIN(31) INIT(136), 2 SQLCODE FIXED BIN(31) INIT(0), 2 SQLERRM CHAR(70) VARYING INIT(''), 2 SQLERRP CHAR(8) INIT(''), 2 SQLERRD(6) FIXED BIN(31) INIT((6) 0),",
        "2 SQLWARN, 3 SQLWARN0 CHAR(1) INIT(''), 3 SQLWARN1 CHAR(1) INIT(''), 3 SQLWARN2 CHAR(1) INIT(''), 3 SQLWARN3 CHAR(1) INIT(''), 3 SQLWARN4 CHAR(1) INIT(''), 3 SQLWARN5 CHAR(1) INIT(''), 3 SQLWARN6 CHAR(1) INIT(''), 3 SQLWARN7 CHAR(1) INIT(''),",
        "2 SQLEXT, 3 SQLWARN8 CHAR(1) INIT(''), 3 SQLWARN9 CHAR(1) INIT(''), 3 SQLWARNA CHAR(1) INIT(''), 3 SQLSTATE CHAR(5) INIT('00000');", dialect)
      do i = 1 to sub~kinds~items - 1
        self~add(sub~kinds[i], sub~texts[i], start)
      end
      return .array~of(k + 1, line)
    end
    self~add("OP", "%", start)
    self~add("ID", "INCLUDE", start)
    self~add("ID", nm, start)
    self~add("OP", ";", start)
    return .array~of(k + 1, line)
  end
  self~add("ID", "EXEC", start)
  self~add("ID", lang, start)
  if lang == "CICS" then self~cics = .true
  if lang == "DLI" then self~dli = .true
  self~add("STR", out, start)
  self~add("OP", ";", line)
  return .array~of(k + 1, line)

/* ----------------------------------------------------------------- parser */
::class PlParser public inherit PlSqlReader PlCicsReader PlDliReader
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute groups unguarded          -- the DO groups around the statement in hand
::attribute preDeclared unguarded     -- names of the preprocessor: the line that declares each
::attribute groupDepth unguarded      -- 1 inside a DO group or a BEGIN block
::attribute refusal
::attribute endLabel
::attribute closing
::attribute members unguarded
::attribute dialect unguarded
::attribute isubOk unguarded     -- .true inside the reference of DEFINED
::attribute isubSeen unguarded

::attribute includeDepth
::attribute contexts   -- names used as a pointer or as an area
::attribute formats    -- label to format list, of the FORMAT statements
::attribute inDefault      -- reading the attributes of a DEFAULT statement
::attribute yearNotes private -- comparisons of DATE, until it is known whose DATE it is
::attribute preNotes       -- what %NOTE says: (line, text)
::attribute defaultRules   -- the DEFAULT statements of the program: (leading letters or *, attributes)
::attribute allScopes      -- of each block: its DEFAULT rules, its declarations, its parameters, the block around it
::attribute openScopes     -- those of the blocks being parsed, the innermost last
::attribute lastScope      -- that of the block parsed last
::attribute typeScopes   -- the names that DEFINE made, one directory for each open block
::attribute typeCount
::attribute fetchNames   -- the names that FETCH and RELEASE statements give
::method init
  expose kinds texts lines p refusal endLabel closing members dialect
  use arg src, members = .nil, dialect = .nil
  self~fetchNames = .array~new
  self~sqlStart
  self~groupDepth = 0
  self~preDeclared = .directory~new
  self~groups = .array~new
  self~typeScopes = .array~of(.directory~new)
  self~typeCount = 0
  self~formats = .directory~new
  self~contexts = .directory~new
  self~includeDepth = 0
  self~defaultRules = .array~new
  self~allScopes = .array~new
  self~openScopes = .array~new
  self~lastScope = .nil
  self~inDefault = .false
  refusal = .nil
  endLabel = ""
  closing = ""
  p = 1
  self~isubOk = .false
  self~isubSeen = .false
  lx = .PlLexer~new(src, dialect)
  kinds = lx~kinds
  texts = lx~texts
  lines = lx~lines
  if lx~problem \== "" then do
    parse value lx~problem with ln ": " what
    self~failAt(ln, what)
  end
  self~percent

::method failAt
  expose refusal
  use arg ln, what
  refusal = .directory~new
  refusal~code = "SYNTAX"
  refusal~line = ln
  refusal~what = what
  raise syntax 98.900 array("PLREFUSE", "SYNTAX", ln, what)

::method fail
  expose lines p kinds texts
  use arg what
  hint = ""
  /* a quote that is missing turns the program inside out from there on */
  if .local~plLongString \== .nil then if .local~plLongString <= lines[p] then,
    hint = ". A string constant that begins in line" .local~plLongString "goes on over the end of the line: is a quote missing there?"
  if hint == "" & kinds[p] \== "EOF" then do k = p to max(p - 1, 2) by -1
    /* the first word of a line, and the line before it has no end */
    if lines[k] > lines[k - 1] then do
      if \(kinds[k - 1] == "OP" & ("; ,"~wordPos(texts[k - 1]) > 0 | texts[k - 1] == ":")) & "THEN ELSE OTHERWISE OTHER"~wordPos(texts[k - 1]) = 0 then,
        hint = ". Is a ; missing at the end of line" lines[k - 1] || "?"
      leave
    end
  end
  self~failAt(lines[p], what || hint)

/* ------------------------------------------------------ the preprocessor */
/* It works on the tokens. %INCLUDE is spliced in. %DECLARE makes a          */
/* preprocessor variable (FIXED or CHARACTER) and makes it active: from then */
/* on its name in the program text is replaced by its value. %name = expr;   */
/* gives it a value. %IF expr %THEN clause %ELSE clause; a clause is one     */
/* statement or %DO; ... %END;. %DO I = a TO b BY c; ... %END; repeats its   */
/* text. %ACTIVATE, %DEACTIVATE, %REPLACE name BY value;. Listing controls   */
/* are dropped. %name: is a label and %GOTO goes to it, out of groups but not  */
/* into one. %name: PROCEDURE ... %END is a preprocessor procedure: its own     */
/* statements have no %, and it is used by its name once that is activated.     */
::method percent
  expose kinds texts lines pk pt pl pvars ptype pact pdepth pprocs pcalls pjumps pvalue prePos preEnd preLine pset pname panswer pcounter pincluded parrs
  pset = .directory~new
  pname = ""
  panswer = ""
  pcounter = 0
  pincluded = .directory~new
  self~preNotes = .array~new
  self~yearNotes = .array~new
  pprocs = .directory~new
  pcalls = 0
  pjumps = 0
  pvalue = ""
  prePos = 0
  preEnd = 0
  preLine = 0
  self~preShape
  pk = .array~new
  pt = .array~new
  pl = .array~new
  pvars = .directory~new
  parrs = .directory~new
  ptype = .directory~new
  pact = .directory~new
  pdepth = 0
  sig = self~preRun(1, kinds~items + 1)
  if sig \== "" then do
    parse var sig what ":" lab ":" ln
    if what \== "G" then self~failAt(ln, "%" || (what == "L")~?("LEAVE", "ITERATE") lab "stands outside the %DO group it means")
    self~failAt(ln, "%GOTO" lab": there is no label of that name that it can reach; a jump into a %DO group is not supported")
  end
  kinds = pk
  texts = pt
  lines = pl

/* %INCLUDE file(format, element, prefix, COMMA): declarations out of the DDS of a */
/* file, which the host gave as the member of that name (AS/400 manual p. 8-73)     */
::method layoutText
  expose texts lines
  use arg file, source, members, i, e
  if source == .nil then self~failAt(lines[i], "%INCLUDE" file"(...): the DDS of the file is needed, and no member" file "was given to the interpreter")
  given = ""
  do j = i + 4 to e - 2
    given = given || texts[j]
  end
  parse var given fmt "," element "," prefix "," comma
  if comma \== "" & comma \== "COMMA" then self~failAt(lines[i], "%INCLUDE" file"(...): the last of the four places is COMMA or nothing, and '"comma"' stands there (manual p. 8-74)")
  d = .PlDds~new(source, members)
  if d~problem \== "" then self~failAt(lines[i], "%INCLUDE" file":" d~problem)
  a = d~declare(fmt, element, prefix, (comma == "")~?(";", ","))
  if a[2] \== "" then self~failAt(lines[i], "%INCLUDE" file":" a[2])
  return a[1]

/* before the statements are run: procedures are taken out of the text and */
/* kept, and a statement that follows a label is given its %.              */
::method preShape
  expose kinds texts lines pprocs
  i = 1
  do while i < kinds~items
    if \(kinds[i] == "OP" & texts[i] == "%" & kinds[i + 1] == "ID" & kinds[i + 2] == "OP" & texts[i + 2] == ":") then do
      i = i + 1
      iterate
    end
    /* %G: H: PROCEDURE: more names for the same one */
    more = .array~new
    q = i + 3
    do while kinds[q] == "ID" & kinds[q + 1] == "OP" & texts[q + 1] == ":"
      more~append(texts[q])
      q = q + 2
    end
    if more~items > 0 then if kinds[q] == "ID" & "PROCEDURE PROC"~wordPos(texts[q]) > 0 then do
      name = texts[i + 1]
      do more~items * 2
        kinds~delete(i + 3)
        texts~delete(i + 3)
        lines~delete(i + 3)
      end
      self~preProcedure(i)
      do nm over more
        if pprocs[nm] \== .nil then self~failAt(lines[i], "the preprocessor procedure" nm "is written twice")
        pprocs[nm] = pprocs[name]
      end
      iterate
    end
    if kinds[i + 3] == "ID" & "PROCEDURE PROC"~wordPos(texts[i + 3]) > 0 then do
      self~preProcedure(i)
      iterate
    end
    if \(kinds[i + 3] == "OP" & "% ;"~wordPos(texts[i + 3]) > 0) then do
      kinds~insert("OP", i + 2)
      texts~insert("%", i + 2)
      lines~insert(lines[i], i + 2)
    end
    i = i + 3
  end

::method preToken
  use arg bk, bt, bl, line, kind, text
  bk~append(kind)
  bt~append(text)
  bl~append(line)

/* %name: PROCEDURE (p, q) RETURNS (type); statements %END; */
::method preProcedure
  expose kinds texts lines pprocs
  use arg at
  name = texts[at + 1]
  if pprocs[name] \== .nil then self~failAt(lines[at], "the preprocessor procedure" name "is written twice")
  pr = .directory~new
  pr~params = .array~new
  pr~types = .directory~new
  pr~returns = .nil
  j = at + 4
  if kinds[j] == "OP" & texts[j] == "(" then do
    j = j + 1
    do while \(kinds[j] == "OP" & texts[j] == ")")
      if kinds[j] == "ID" then pr~params~append(texts[j])
      else if texts[j] \== "," then self~failAt(lines[at], "the parameters of" name "are not a list of names")
      j = j + 1
    end
    j = j + 1
  end
  e = self~semiAt(j)
  pr~statement = .false
  do k = j to e - 1
    if texts[k] == "STATEMENT" | texts[k] == "STMT" then do
      self~preLater("the STATEMENT option", lines[at])
      pr~statement = .true
    end
    if texts[k] == "FIXED" then pr~returns = "F"
    if texts[k] == "CHARACTER" | texts[k] == "CHAR" then pr~returns = "C"
  end
  /* without RETURNS it gives its text by ANSWER statements */
  if pr~returns == .nil then pr~returns = "A"
  fin = e + 1
  do while \self~isPct(fin, "END")
    if kinds[fin] == "EOF" | fin >= kinds~items then self~failAt(lines[at], "the preprocessor procedure" name "has no %END")
    if kinds[fin] == "OP" & texts[fin] == "%" then self~failAt(lines[fin], "inside the preprocessor procedure" name "a statement is written without %")
    fin = fin + 1
  end
  /* the body: DECLAREs are kept apart, every statement is given its % */
  bk = .array~new
  bt = .array~new
  bl = .array~new
  start = .true
  whenEnd = 0
  k = e + 1
  do while k < fin
    t = texts[k]
    isWord = (kinds[k] == "ID")
    if start & isWord & (t == "DECLARE" | t == "DCL") then do
      z = self~semiAt(k)
      waiting = .array~new
      spans = .directory~new
      do m = k + 1 to z - 1
        if kinds[m] \== "ID" then iterate
        if kinds[m + 1] == "OP" & texts[m + 1] == "(" & "FIXED CHARACTER CHAR"~wordPos(texts[m]) = 0 then do
          /* an array: declared by a %DECLARE when the procedure runs, for its bounds may be expressions */
          zz = self~matchParen(m + 1)
          spans[texts[m]] = .array~of(m, zz)
          waiting~append(texts[m])
          m = zz
          iterate
        end
        if "INTERNAL INT EXTERNAL EXT SCAN RESCAN NORESCAN"~wordPos(texts[m]) > 0 then iterate
        if "INITIAL INIT NOSCAN"~wordPos(texts[m]) > 0 then self~failAt(lines[k], "in" name":" texts[m] "in the DECLARE of a preprocessor procedure is not supported")
        if texts[m] == "BUILTIN" then do
          waiting = .array~new
          iterate
        end
        if "FIXED CHARACTER CHAR"~wordPos(texts[m]) > 0 then do
          do nm over waiting
            pr~types[nm] = texts[m]~left(1)
            if spans~hasIndex(nm) then do
              if pr~params~hasItem(nm) then self~failAt(lines[k], "in" name": an array as a parameter of a preprocessor procedure is not supported")
              self~preToken(bk, bt, bl, lines[k], "OP", "%")
              self~preToken(bk, bt, bl, lines[k], "ID", "DECLARE")
              do q = spans[nm][1] to spans[nm][2]
                self~preToken(bk, bt, bl, lines[k], kinds[q], texts[q])
              end
              self~preToken(bk, bt, bl, lines[k], "ID", texts[m])
              self~preToken(bk, bt, bl, lines[k], "OP", ";")
            end
          end
          waiting = .array~new
        end
        else waiting~append(texts[m])
      end
      if waiting~items > 0 then self~failAt(lines[k], "in" name":" waiting[1] "is declared without FIXED or CHARACTER")
      k = z + 1
      iterate
    end
    then = (isWord & (t == "THEN" | t == "ELSE" | (start & (t == "OTHERWISE" | t == "OTHER"))))
    if start & isWord & t == "WHEN" then if kinds[k + 1] == "OP" & texts[k + 1] == "(" then whenEnd = self~matchParen(k + 1)
    label = (kinds[k] == "ID" & kinds[k + 1] == "OP" & texts[k + 1] == ":")
    if (start | then) & \(kinds[k] == "OP" & t == ";") then do
      bk~append("OP")
      bt~append("%")
      bl~append(lines[k])
    end
    bk~append(kinds[k])
    bt~append(t)
    bl~append(lines[k])
    start = then
    if kinds[k] == "OP" & (t == ";" | t == ":") then start = .true
    if k = whenEnd then start = .true
    k = k + 1
  end
  do p over pr~params
    if pr~types[p] == .nil then self~failAt(lines[at], name": the parameter" p "needs a DECLARE with FIXED or CHARACTER")
  end
  bk~append("EOF")
  bt~append("")
  bl~append(lines[fin])
  pr~kinds = bk
  pr~texts = bt
  pr~lines = bl
  pprocs[name] = pr
  z = self~semiAt(fin)
  do m = z to at by -1
    kinds~delete(m)
    texts~delete(m)
    lines~delete(m)
  end

/* run the procedure with its arguments, typed values or .nil for those that */
/* are not given; the answer is a typed value: what RETURN gives, or the      */
/* text of its ANSWER statements                                              */
::method preCall
  expose kinds texts lines pk pt pl pvars ptype pact pprocs pcalls pvalue parrs prePos preEnd preLine pset pname panswer
  use arg name, args, ln
  pr = pprocs[name]
  if pr == .nil then self~failAt(ln, name "is declared ENTRY and there is no preprocessor procedure of that name")
  pcalls = pcalls + 1
  if pcalls > 20 then self~failAt(ln, "preprocessor procedures call one another 20 deep")
  hold = .array~of(kinds, texts, lines, pk, pt, pl, prePos, preEnd, preLine, pset, pname, panswer)
  saved = .array~new
  do nm over pr~types~allIndexes
    saved~append(.array~of(nm, pvars[nm], ptype[nm], pact[nm], parrs[nm]))
    parrs~remove(nm)
    ptype[nm] = pr~types[nm]
    if pr~types[nm] == "F" then pvars[nm] = 0
    else pvars[nm] = ""
    pact[nm] = 1
  end
  pset = .directory~new
  pname = name
  panswer = ""
  /* arguments beyond the parameters are ignored; a parameter with none is 0 or '' */
  do n = 1 to min(args~items, pr~params~items)
    if args[n] == .nil then iterate
    p = pr~params[n]
    pset[p] = 1
    if pr~types[p] == "F" then pvars[p] = self~preNum(args[n], ln, name":" p)
    else pvars[p] = self~preChr(args[n])
  end
  kinds = pr~kinds~copy
  texts = pr~texts~copy
  lines = pr~lines~copy
  pk = .array~new
  pt = .array~new
  pl = .array~new
  sig = self~preRun(1, kinds~items + 1)
  if sig \== "" & sig \== "R" then self~failAt(ln, "in the preprocessor procedure" name "the label" sig~substr(3)~left(sig~substr(3)~pos(":") - 1) "is not there to go to, or LEAVE or ITERATE stands outside a loop")
  if sig \== "R" & pr~returns \== "A" then self~failAt(ln, "the preprocessor procedure" name "comes to its end without RETURN")
  answer = pvalue
  if pr~returns == "A" then answer = "C" || panswer
  do s over saved
    if s[2] == .nil then pvars~remove(s[1])
    else pvars[s[1]] = s[2]
    if s[3] == .nil then ptype~remove(s[1])
    else ptype[s[1]] = s[3]
    if s[4] == .nil then pact~remove(s[1])
    else pact[s[1]] = s[4]
    if s[5] == .nil then parrs~remove(s[1])
    else parrs[s[1]] = s[5]
  end
  kinds = hold[1]
  texts = hold[2]
  lines = hold[3]
  pk = hold[4]
  pt = hold[5]
  pl = hold[6]
  prePos = hold[7]
  preEnd = hold[8]
  preLine = hold[9]
  pset = hold[10]
  pname = hold[11]
  panswer = hold[12]
  pcalls = pcalls - 1
  if pr~returns == "F" then return "F" || self~preNum(answer, ln, name "RETURNS(FIXED)")
  if pr~returns == "C" then return "C" || self~preChr(answer)
  return answer

/* the text of the tokens from a to one before b, with active names replaced */
::method preArgText
  expose kinds texts pk pt pl
  use arg a, b
  hold = .array~of(pk, pt, pl)
  pk = .array~new
  pt = .array~new
  pl = .array~new
  j = a
  do while j < b
    j = self~preEmit(j)
  end
  out = ""
  last = ""
  do n = 1 to pk~items
    piece = pt[n]
    if pk[n] == "STR" then piece = "'" || piece~changeStr("'", "''") || "'"
    else if pk[n] == "BIT" then piece = "'" || piece || "'B"
    if (last == "ID" | last == "NUM") & (pk[n] == "ID" | pk[n] == "NUM") then out = out" "
    out = out || piece
    last = pk[n]
  end
  pk = hold[1]
  pt = hold[2]
  pl = hold[3]
  return out

/* where the label stands, at the level of the statements from a to one before b */
::method preFind
  expose kinds texts
  use arg lab, a, b
  depth = 0
  do j = a to min(b, kinds~items) - 1
    if \self~isPct(j) then iterate
    if kinds[j + 1] \== "ID" then iterate
    if texts[j + 1] == "DO" | texts[j + 1] == "SELECT" then depth = depth + 1
    else if texts[j + 1] == "END" then depth = depth - 1
    else if depth = 0 & texts[j + 1] == lab & kinds[j + 2] == "OP" & texts[j + 2] == ":" then return j
  end
  return 0

::method isPct
  expose kinds texts
  use arg i, word
  if kinds[i] \== "OP" then return .false
  if texts[i] \== "%" then return .false
  if arg(2, "O") then return .true
  return kinds[i + 1] == "ID" & texts[i + 1] == word

/* the index of the ; that ends the statement beginning at i */
::method semiAt
  expose kinds texts lines
  use arg i
  e = i
  do while \(kinds[e] == "OP" & texts[e] == ";")
    if kinds[e] == "EOF" | e > kinds~items then self~failAt(lines[i], "a preprocessor statement has no ; to end it")
    e = e + 1
  end
  return e

/* a clause after %THEN or %ELSE, beginning at j: (first token of its text, one past its last, where to go on) */
::method preClause
  expose kinds texts lines
  use arg j
  if self~isPct(j, "DO") then if kinds[j + 2] == "OP" & texts[j + 2] == ";" then do
    k = self~matchEnd(j + 3, j)
    return .array~of(j + 3, k, self~semiAt(k) + 1)
  end
  if self~isPct(j) then do
    e = self~preExtent(j)
    return .array~of(j, e, e)
  end
  e = self~semiAt(j) + 1
  return .array~of(j, e, e)

/* the % of the %END that closes a %DO whose text begins at i */
::method matchEnd
  expose kinds texts lines
  use arg i, at
  depth = 1
  do while kinds[i] \== "EOF" & i <= kinds~items
    if self~isPct(i, "DO") | self~isPct(i, "SELECT") then depth = depth + 1
    else if self~isPct(i, "END") then do
      depth = depth - 1
      if depth = 0 then return i
    end
    i = i + 1
  end
  self~failAt(lines[at], "a %"texts[at + 1] "has no %END")

/* one past the last token of the preprocessor statement that begins at i */
/* the bounds of an array of the preprocessor: i is its ( */
::method preBounds
  expose kinds texts
  use arg i, name, ln
  self~preLater("an array", ln)
  out = .array~new
  do v over self~preArgSpans(i + 1, self~matchParen(i))
    low = 1
    from = v[1]
    do j = v[1] to v[2] - 1
      if kinds[j] == "OP" & texts[j] == "*" & v[2] = v[1] + 1 then self~failAt(ln, name"(*): an array as a parameter of a preprocessor procedure is not supported")
      if kinds[j] == "OP" & texts[j] == ":" then do
        low = self~preNum(self~preExpr(from, j, ln), ln, name)
        from = j + 1
      end
    end
    high = self~preNum(self~preExpr(from, v[2], ln), ln, name)
    if high < low then self~failAt(ln, name": the upper bound" high "is below the lower" low)
    out~append(.array~of(low, high))
  end
  return out

/* the place of an element, each subscript within its bounds */
::method preElement
  expose parrs pcalls
  use arg name, subs, ln
  if pcalls = 0 then self~failAt(ln, name": an element of a preprocessor array is used only inside a preprocessor procedure (LR, %DECLARE)")
  b = parrs[name]~bounds
  if subs~items \= b~items then self~failAt(ln, name "has" b~items "dimension(s) and is given" subs~items "subscript(s)")
  key = ""
  do n = 1 to b~items
    k = self~preNum(subs[n], ln, name)
    if k < b[n][1] | k > b[n][2] then self~failAt(ln, name": the subscript" k "lies outside" b[n][1] || ":" || b[n][2])
    key = key k
  end
  return key

::method preArgSpans
  expose kinds texts
  use arg a, b
  list = .array~new
  depth = 0
  from = a
  do j = a to b - 1
    if kinds[j] \== "OP" then iterate
    if texts[j] == "(" then depth = depth + 1
    else if texts[j] == ")" then depth = depth - 1
    else if texts[j] == "," & depth = 0 then do
      list~append(.array~of(from, j))
      from = j + 1
    end
  end
  list~append(.array~of(from, b))
  return list

::method preExtent
  expose kinds texts lines
  use arg i
  if self~isPct(i, "IF") then do
    j = i + 2
    do while \self~isPct(j, "THEN")
      if kinds[j] == "EOF" | j > kinds~items then self~failAt(lines[i], "%IF has no %THEN")
      j = j + 1
    end
    c = self~preClause(j + 2)
    e = c[3]
    if self~isPct(e, "ELSE") then e = self~preClause(e + 2)[3]
    return e
  end
  if self~isPct(i, "DO") | self~isPct(i, "SELECT") then do
    k = self~matchEnd(self~semiAt(i) + 1, i)
    return self~semiAt(k) + 1
  end
  return self~semiAt(i) + 1

/* FIELD%;N: what N gives goes out next to FIELD without a blank (LR, Execution of input text) */
::method preGlue
  expose kinds texts lines pk pt pl ptype pact
  use arg i
  at = pk~items
  t = texts[i + 1]
  if at > 0 then if pact~hasIndex(t) then if ptype[t] == "F" then,
    self~preNotes~append(.array~of(lines[i], "%; joins" pt[at] "and" t", and" t "is FIXED: the blanks before its digits are left out, as the samples of the Zowe PL/I language support have it; the manual does not say so. TRIM("t") in a CHARACTER variable is sure", "JOINED_FIXED"))
  j = self~preEmit(i + 1)
  if at = 0 | pk~items = at then return j
  if "ID NUM"~wordPos(pk[at]) = 0 | "ID NUM"~wordPos(pk[at + 1]) = 0 then return j
  one = .PlLexer~new(pt[at] || pt[at + 1], self~dialect)
  if one~problem \== "" | one~kinds~items \= 2 then self~failAt(lines[i], "%; joins" pt[at] "and" pt[at + 1]", which is no name and no number")
  pk[at] = one~kinds[1]
  pt[at] = one~texts[1]
  pk~delete(at + 1)
  pt~delete(at + 1)
  pl~delete(at + 1)
  return j

::method preRun
  expose kinds texts lines pk pt pl pvars ptype pact pdepth members pprocs pcalls pjumps pvalue pname panswer pincluded parrs
  use arg i, stop
  from = i
  sig = ""
  labels = ""
  do while i < stop
    if kinds[i] == "EOF" then do
      if stop > kinds~items then self~preEmit(i)
      return ""
    end
    if kinds[i] == "JOIN" then do
      i = self~preGlue(i)
      iterate
    end
    if \self~isPct(i) then do
      i = self~preEmit(i)
      iterate
    end
    w = texts[i + 1]
    if kinds[i + 1] == "OP" & w == ";" then do
      i = i + 2
      iterate
    end
    if labels \== "" & w \== "DO" & \(kinds[i + 2] == "OP" & texts[i + 2] == ":") then labels = ""
    if kinds[i + 1] \== "ID" then self~failAt(lines[i], "% is followed by '"w"', which is no preprocessor statement")
    select
      when kinds[i + 2] == "OP" & texts[i + 2] == ":" then do
        /* a label: the statement follows it */
        labels = labels w
        i = i + 3
        if kinds[i] == "OP" & texts[i] == ";" then i = i + 1
      end
      when w == "GOTO" | w == "GO" then do
        e = self~semiAt(i)
        pjumps = pjumps + 1
        if pjumps > 10000 then self~failAt(lines[i], "%GOTO has been carried out 10000 times")
        sig = "G:"texts[e - 1]":"lines[i]
        i = e + 1
      end
      when w == "RETURN" then do
        if pcalls = 0 then self~failAt(lines[i], "%RETURN stands outside a preprocessor procedure")
        e = self~semiAt(i)
        if pprocs[pname]~returns == "A" then do
          if e \= i + 2 then self~failAt(lines[i], pname "has no RETURNS: its RETURN gives no value, ANSWER gives its text")
          return "R"
        end
        if \(kinds[i + 2] == "OP" & texts[i + 2] == "(") then self~failAt(lines[i], "RETURN in a preprocessor procedure needs (value)")
        pvalue = self~preExpr(i + 2, e, lines[i])
        return "R"
      end
      when (w == "ANSWER" | w == "ANS") & kinds[i + 2] == "OP" & texts[i + 2] == "(" then do
        self~preLater("ANSWER", lines[i])
        if pcalls = 0 then self~failAt(lines[i], "ANSWER stands outside a preprocessor procedure")
        if pprocs[pname]~returns \== "A" then self~failAt(lines[i], pname "has RETURNS: it gives its value by RETURN, not by ANSWER")
        e = self~semiAt(i)
        z = self~matchParen(i + 2)
        said = self~preChr(self~preExpr(i + 3, z, lines[i]))
        scan = .true
        before = ""
        do j = z + 1 to e - 1
          if kinds[j] \== "ID" then iterate
          select
            when texts[j] == "SKIP" | texts[j] == "PAGE" then before = "0A"x
            when wordPos(texts[j], "COLUMN COL MARGINS MAR SCAN RESCAN") > 0 then nop
            when texts[j] == "NOSCAN" then scan = .false
            otherwise self~failAt(lines[i], "'"texts[j]"' is no option of ANSWER")
          end
        end
        if scan then said = self~preScanText(said, lines[i])
        if panswer \== "" & before == "" then before = " "
        panswer = panswer || before || said
        i = e + 1
      end
      when w == "CALL" then do
        e = self~semiAt(i)
        nm = texts[i + 2]
        if pprocs[nm] == .nil then self~failAt(lines[i], "%CALL" nm": there is no preprocessor procedure of that name")
        if pprocs[nm]~returns \== "A" | pprocs[nm]~statement then self~failAt(lines[i], "%CALL" nm": a procedure that is called has neither RETURNS nor STATEMENT")
        list = .array~new
        if e > i + 3 then list = self~preArgValues(i + 4, e - 1, lines[i])
        said = self~preCall(nm, list, lines[i])~substr(2)
        if pcalls > 0 then panswer = panswer || (panswer == "")~?("", " ") || said
        else self~prePlain(said, nm, lines[i])
        i = e + 1
      end
      when w == "INCLUDE" | w == "XINCLUDE" then do
        e = self~semiAt(i)
        if w == "XINCLUDE" then self~preLater("%XINCLUDE", lines[i])
        /* The text of each member is put behind the statement, carried out there and taken away */
        /* again: the statement may stand in a %DO and come once more                             */
        j = i + 2
        if j >= e then self~failAt(lines[i], "%"w "names no member")
        do while j < e & sig == ""
          /* one member: NAME, (NAME), FILE(NAME), or FILE(format, element, ...) for AS/400 */
          z = j
          deep = 0
          do while z < e
            if kinds[z] == "OP" then do
              if texts[z] == "(" then deep = deep + 1
              else if texts[z] == ")" then deep = deep - 1
              else if texts[z] == "," & deep = 0 then leave
            end
            z = z + 1
          end
          mem = texts[j]
          layout = .false
          if kinds[j + 1] == "OP" & texts[j + 1] == "(" then do
            layout = (kinds[j + 3] == "OP" & texts[j + 3] == ",")
            if \layout then mem = texts[j + 2]
          end
          else if kinds[j] == "OP" & texts[j] == "(" then mem = texts[j + 1]
          /* XINCLUDE: only when the member has not been included before */
          if w == "XINCLUDE" & pincluded~hasIndex(mem) then do
            j = z + 1
            iterate
          end
          pincluded[mem] = 1
          txt = .nil
          if members \== .nil then txt = members[mem]
          /* %INCLUDE 'graphics.inc': a file by its name, and a member by what stands before the point */
          if txt == .nil & members \== .nil then do
            short = mem~upper~translate("/", "\")
            short = short~substr(short~lastPos("/") + 1)
            txt = members[short]
            if txt == .nil then if short~pos(".") > 1 then txt = members[short~left(short~lastPos(".") - 1)]
          end
          /* DFHAID and DFHBMSCA; and a map set given as its BMS macros becomes the declarations of its maps */
          own = txt
          txt = .PlCicsRegion~member(mem, txt)
          if txt \== .nil then if txt~isA(.String) & txt == own then txt = self~dialect~withinMargins(txt)
          if txt~isA(.Array) then self~failAt(lines[i], "%INCLUDE" mem", a map set of BMS:" txt[1])
          if layout & self~dialect~readOptions then txt = self~layoutText(mem, txt, members, j - 2, z)
          if txt == .nil then self~failAt(lines[i], "%INCLUDE" mem": no member of that name was given to the interpreter")
          sub = .PlLexer~new(txt, self~dialect)
          if sub~problem \== "" then self~failAt(lines[i], "in %INCLUDE" mem "line" sub~problem)
          hold = .array~of(kinds, texts, lines)
          kinds = sub~kinds
          texts = sub~texts
          lines = sub~lines
          self~preShape
          kinds = hold[1]
          texts = hold[2]
          lines = hold[3]
          /* with the end mark of the member: nothing in it reaches into the text that follows */
          n = sub~kinds~items
          at = lines[i]
          do q = n to 1 by -1
            kinds~insert(sub~kinds[q], e)
            texts~insert(sub~texts[q], e)
            lines~insert(at, e)
          end
          before = kinds~items
          self~includeDepth = self~includeDepth + 1
          if self~includeDepth > 50 then self~failAt(lines[i], "%INCLUDE" mem": fifty members are included in one another; it comes back to a member that is still open, without end")
          sig = self~preRun(e + 1, e + n + 1)
          self~includeDepth = self~includeDepth - 1
          n = n + kinds~items - before
          do q = e + n to e + 1 by -1
            kinds~delete(q)
            texts~delete(q)
            lines~delete(q)
          end
          if sig~left(2) == "G:" then self~failAt(lines[i], "%GOTO in %INCLUDE" mem "goes to" sig~substr(3)~left(sig~substr(3)~pos(":") - 1)", which is no label of that text: control cannot leave an included text that way (LR, %INCLUDE statement)")
          j = z + 1
        end
        i = e + 1
      end
      when "PAGE SKIP PRINT NOPRINT CONTROL NOCONTROL PUSH POP"~wordPos(w) > 0 then i = self~semiAt(i) + 1
      when w == "NOTE" then do
        self~preLater("%NOTE", lines[i])
        e = self~semiAt(i)
        if \(kinds[i + 2] == "OP" & texts[i + 2] == "(") then self~failAt(lines[i], "%NOTE needs (message, code)")
        list = self~preArgValues(i + 3, e - 1, lines[i])
        code = 0
        if list~items > 1 then code = self~preNum(list[2], lines[i], "the code of %NOTE")
        msg = self~preChr(list[1])
        /* 0 information, 4 warning, 8 error, 12 severe, 16 unrecoverable: from 12 on there is no program to run */
        if code >= 12 then self~failAt(lines[i], "%NOTE with the code" code "ends the compilation:" msg)
        self~preNotes~append(.array~of(lines[i], "the preprocessor says, code" code":" msg))
        i = e + 1
      end
      when w == "DECLARE" | w == "DCL" then do
        e = self~semiAt(i)
        j = i + 2
        do while j < e
          names = .array~new
          arrs = .directory~new
          if kinds[j] == "OP" & texts[j] == "(" then do
            z = self~matchParen(j)
            do m = j + 1 to z - 1
              if kinds[m] == "ID" then do
                names~append(texts[m])
                if kinds[m + 1] == "OP" & texts[m + 1] == "(" then do
                  arrs[texts[m]] = self~preBounds(m + 1, texts[m], lines[i])
                  m = self~matchParen(m + 1)
                end
              end
              else if texts[m] \== "," then self~failAt(lines[i], "%DECLARE: a list of names is expected in the parentheses")
            end
            j = z + 1
          end
          else do
            if kinds[j] \== "ID" then self~failAt(lines[i], "%DECLARE: a name is expected, but '"texts[j]"' is found")
            names~append(texts[j])
            j = j + 1
            if kinds[j] == "OP" & texts[j] == "(" then do
              arrs[names[1]] = self~preBounds(j, names[1], lines[i])
              j = self~matchParen(j) + 1
            end
          end
          type = "C"
          scan = 1
          first = .nil
          do while j < e & \(kinds[j] == "OP" & texts[j] == ",")
            t = texts[j]
            j = j + 1
            select
              when t == "FIXED" then type = "F"
              when t == "CHARACTER" | t == "CHAR" then type = "C"
              when t == "ENTRY" | t == "RETURNS" then do
                /* the types are those of the %PROCEDURE itself; the list is read and not compared */
                type = "P"
                if kinds[j] == "OP" & texts[j] == "(" then j = self~matchParen(j) + 1
              end
              when t == "BUILTIN" then type = "Y"
              when wordPos(t, "INTERNAL INT EXTERNAL EXT RESCAN") > 0 then nop
              when t == "SCAN" | t == "NORESCAN" then scan = 2
              when t == "NOSCAN" then scan = 0
              when t == "INITIAL" | t == "INIT" then do
                self~preLater("INITIAL", lines[i])
                z = self~matchParen(j)
                first = self~preExpr(j + 1, z, lines[i])
                j = z + 1
              end
              otherwise self~failAt(lines[i], "'"t"' is no attribute of a preprocessor name")
            end
          end
          j = j + 1
          do nm over names
            /* the same statement may be carried out again, in a %DO or an include; another one may not say it again */
            if self~preDeclared[pname"."nm] \== .nil then if self~preDeclared[pname"."nm] \= lines[i] then self~failAt(lines[i], "%DECLARE" nm": the name is declared in line" self~preDeclared[pname"."nm] "already")
            self~preDeclared[pname"."nm] = lines[i]
            ptype[nm] = type
            if arrs~hasIndex(nm) then do
              if type \== "F" & type \== "C" then self~failAt(lines[i], "%DECLARE" nm": only FIXED and CHARACTER have dimensions")
              if first \== .nil then self~failAt(lines[i], "%DECLARE" nm": INITIAL of an array is not supported in the preprocessor")
              ptype[nm] = "A"
              pvars~remove(nm)
              pact~remove(nm)
              one = .directory~new
              one~type = type
              one~bounds = arrs[nm]
              one~held = .directory~new
              parrs[nm] = one
              iterate
            end
            select
              when type == "F" then do
                pvars[nm] = 0
                if first \== .nil then pvars[nm] = self~preNum(first, lines[i], nm)
              end
              when type == "C" then do
                pvars[nm] = ""
                if first \== .nil then pvars[nm] = self~preChr(first)
              end
              when type == "Y" then do
                if \self~preIsBuiltin(nm) then self~failAt(lines[i], nm "is no built-in function of the preprocessor that this interpreter knows")
                pvars~remove(nm)
              end
              otherwise pvars~remove(nm)
            end
            if scan = 0 then pact~remove(nm)
            else pact[nm] = scan
          end
        end
        i = e + 1
      end
      when "ACTIVATE ACT DEACTIVATE DEACT"~wordPos(w) > 0 then do
        e = self~semiAt(i)
        do j = i + 2 to e - 1
          if kinds[j] \== "ID" | wordPos(texts[j], "RESCAN SCAN NORESCAN") > 0 then iterate
          if ptype[texts[j]] == .nil & pprocs[texts[j]] \== .nil then ptype[texts[j]] = "P"
          if ptype[texts[j]] == .nil & self~preIsBuiltin(texts[j]) then ptype[texts[j]] = "Y"
          if ptype[texts[j]] == .nil then self~failAt(lines[i], "%"w texts[j]": it is not declared with %DECLARE")
          if w~left(1) == "A" then do
            pact[texts[j]] = 1
            if kinds[j + 1] == "ID" then if wordPos(texts[j + 1], "SCAN NORESCAN") > 0 then pact[texts[j]] = 2
          end
          else pact~remove(texts[j])
        end
        i = e + 1
      end
      when w == "REPLACE" then do
        e = self~semiAt(i)
        nm = texts[i + 2]
        if kinds[i + 3] \== "ID" | texts[i + 3] \== "BY" then self~failAt(lines[i], "%REPLACE" nm "needs BY and a value")
        toks = .array~new
        do j = i + 4 to e - 1
          toks~append(.array~of(kinds[j], texts[j]))
        end
        if self~preDeclared[pname"."nm] \== .nil then if self~preDeclared[pname"."nm] \= lines[i] then self~failAt(lines[i], "%REPLACE" nm": the name has a value or a declaration in line" self~preDeclared[pname"."nm] "already")
        self~preDeclared[pname"."nm] = lines[i]
        ptype[nm] = "R"
        pvars[nm] = toks
        pact[nm] = 1
        i = e + 1
      end
      when w == "IF" then do
        j = i + 2
        do while \self~isPct(j, "THEN")
          if kinds[j] == "EOF" | j > kinds~items then self~failAt(lines[i], "%IF has no %THEN")
          j = j + 1
        end
        yes = self~preTruth(self~preExpr(i + 2, j, lines[i]))
        c = self~preClause(j + 2)
        after = c[3]
        d = .nil
        if self~isPct(after, "ELSE") then do
          d = self~preClause(after + 2)
          after = d[3]
        end
        before = kinds~items
        if yes then sig = self~preRun(c[1], c[2])
        else if d \== .nil then sig = self~preRun(d[1], d[2])
        grown = kinds~items - before
        i = after + grown
        stop = stop + grown
      end
      when w == "SELECT" then do
        self~preLater("%SELECT", lines[i])
        e = self~semiAt(i)
        k = self~matchEnd(e + 1, i)
        after = self~semiAt(k) + 1
        before = kinds~items
        tested = (e > i + 2)
        if tested then what = self~preExpr(i + 2, e, lines[i])
        /* the clauses stand one behind the other; the units of those not taken are only passed over */
        take = .nil
        other = .nil
        j = e + 1
        do while j < k
          if self~isPct(j, "OTHERWISE") | self~isPct(j, "OTHER") then do
            other = self~preClause(j + 2)
            if other[3] \= k then self~failAt(lines[j], "%OTHERWISE is the last clause of a %SELECT")
            leave
          end
          if \self~isPct(j, "WHEN") then self~failAt(lines[j], "in a %SELECT only %WHEN and %OTHERWISE may stand, and '"texts[j]"' is found")
          if \(kinds[j + 2] == "OP" & texts[j + 2] == "(") then self~failAt(lines[j], "%WHEN needs an expression in parentheses")
          z = self~matchParen(j + 2)
          if take == .nil then do v over self~preArgSpans(j + 3, z)
            if take \== .nil then leave
            if \tested then hit = self~preTruth(self~preExpr(v[1], v[2], lines[j]))
            else hit = self~preSame(what, self~preExpr(v[1], v[2], lines[j]), lines[j])
            if hit then take = self~preClause(z + 1)
          end
          j = self~preClause(z + 1)[3]
        end
        if take == .nil then take = other
        if take == .nil then self~failAt(lines[i], "no %WHEN of the %SELECT is true and there is no %OTHERWISE: the manual does not say what the compiler does then")
        sig = self~preRun(take[1], take[2])
        grown = kinds~items - before
        i = after + grown
        stop = stop + grown
      end
      when w == "DO" then do
        e = self~semiAt(i)
        k = self~matchEnd(e + 1, i)
        after = self~semiAt(k) + 1
        before = kinds~items
        mine = labels
        labels = ""
        if e = i + 2 then do
          sig = self~preRun(e + 1, k)
          if sig~left(2) == "L:" then do
            parse var sig . ":" lab ":" .
            if lab \== "" & wordPos(lab, mine) > 0 then sig = ""
          end
        end
        else if e = i + 3 & texts[i + 2] == "SKIP" then self~preLater("%DO SKIP", lines[i])
        else do
          /* the clauses: var = first, TO, BY, REPEAT, WHILE, UNTIL; each ends where the next begins */
          var = ""
          part = .directory~new
          j = i + 2
          if kinds[i + 3] == "OP" & texts[i + 3] == "=" then do
            var = texts[j]
            if ptype[var] \== "F" then self~failAt(lines[i], "%DO" var": the control variable must be declared %DECLARE" var "FIXED")
            part["FIRST"] = .array~of(j + 2, e)
            j = j + 2
          end
          open = "FIRST"
          depth = 0
          do m = j to e - 1
            if kinds[m] == "OP" & texts[m] == "(" then depth = depth + 1
            if kinds[m] == "OP" & texts[m] == ")" then depth = depth - 1
            if depth = 0 & kinds[m] == "OP" & texts[m] == "," then self~failAt(lines[i], "%DO" var": several specifications are not allowed in the preprocessor")
            if depth = 0 & kinds[m] == "ID" then if wordPos(texts[m], "TO BY REPEAT WHILE UNTIL") > 0 then do
              if part~hasIndex(open) then part[open][2] = m
              open = texts[m]
              part[open] = .array~of(m + 1, e)
            end
            else if m = i + 2 then if texts[m] == "FOREVER" | texts[m] == "LOOP" then part["FOREVER"] = .array~of(m + 1, m + 1)
          end
          if part~hasIndex("WHILE") | part~hasIndex("UNTIL") | part~hasIndex("REPEAT") | part~hasIndex("FOREVER") then self~preLater("this form of %DO", lines[i])
          if part~items = 0 then self~failAt(lines[i], "this form of %DO is not known: %DO var = first TO last BY step, WHILE(...), UNTIL(...), FOREVER")
          if var == "" then if part~hasIndex("TO") | part~hasIndex("BY") | part~hasIndex("REPEAT") then self~failAt(lines[i], "%DO: TO, BY and REPEAT need a control variable")
          last = .nil
          step = 1
          if var \== "" then do
            /* first, last and step are worked out once, before the first turn */
            v = self~preNum(self~preExpr(part["FIRST"][1], part["FIRST"][2], lines[i]), lines[i], var)
            if part~hasIndex("TO") then last = self~preNum(self~preExpr(part["TO"][1], part["TO"][2], lines[i]), lines[i], "TO")
            if part~hasIndex("BY") then step = self~preNum(self~preExpr(part["BY"][1], part["BY"][2], lines[i]), lines[i], "BY")
            pvars[var] = v
            if \part~hasIndex("TO") & \part~hasIndex("BY") & \part~hasIndex("REPEAT") then part["ONCE"] = 1
          end
          turns = 0
          do forever
            if last \== .nil then if (step >= 0 & pvars[var] > last) | (step < 0 & pvars[var] < last) then leave
            if part~hasIndex("WHILE") then if \self~preTruth(self~preExpr(part["WHILE"][1], part["WHILE"][2], lines[i])) then leave
            turns = turns + 1
            if turns > 10000 then self~failAt(lines[i], "%DO" var "has gone round 10000 times")
            grownIn = kinds~items
            sig = self~preRun(e + 1, k)
            shift = kinds~items - grownIn
            k = k + shift
            after = after + shift
            if sig \== "" then do
              parse var sig what ":" lab ":" .
              if what \== "L" & what \== "I" then leave
              if lab \== "" & wordPos(lab, mine) = 0 then leave
              sig = ""
              if what == "L" then leave
            end
            if part~hasIndex("UNTIL") then if self~preTruth(self~preExpr(part["UNTIL"][1], part["UNTIL"][2], lines[i])) then leave
            if part~hasIndex("ONCE") then leave
            if part~hasIndex("REPEAT") then pvars[var] = self~preNum(self~preExpr(part["REPEAT"][1], part["REPEAT"][2], lines[i]), lines[i], var)
            else if var \== "" then pvars[var] = self~preNum("F" || (pvars[var] + step), lines[i], var)
          end
        end
        grown = kinds~items - before
        i = after
        stop = stop + grown
      end
      when w == "LEAVE" | w == "ITERATE" then do
        e = self~semiAt(i)
        lab = ""
        if e > i + 2 then lab = texts[i + 2]
        self~preLater("%"w, lines[i])
        sig = w~left(1)":"lab":"lines[i]
        i = e + 1
      end
      when "END THEN ELSE"~wordPos(w) > 0 then self~failAt(lines[i], "%"w "stands where no %IF or %DO is open")
      when "PROCEDURE PROC"~wordPos(w) > 0 then self~failAt(lines[i], "a preprocessor PROCEDURE is written %name: PROCEDURE")
      when ptype[w] == "A" & kinds[i + 2] == "OP" & texts[i + 2] == "(" then do
        e = self~semiAt(i)
        z = self~matchParen(i + 2)
        if \(kinds[z + 1] == "OP" & texts[z + 1] == "=") then self~failAt(lines[i], "%"w "(...): an = is expected")
        subs = self~preArgValues(i + 3, z, lines[i])
        v = self~preExpr(z + 2, e, lines[i])
        key = self~preElement(w, subs, lines[i])
        if parrs[w]~type == "F" then parrs[w]~held[key] = self~preNum(v, lines[i], "%"w)
        else parrs[w]~held[key] = self~preChr(v)
        i = e + 1
      end
      when ptype[w] \== .nil & kinds[i + 2] == "OP" & texts[i + 2] == "=" then do
        e = self~semiAt(i)
        v = self~preExpr(i + 3, e, lines[i])
        if ptype[w] == "F" then pvars[w] = self~preNum(v, lines[i], "%"w)
        else if ptype[w] == "C" then pvars[w] = self~preChr(v)
        else self~failAt(lines[i], "%"w "is no preprocessor variable")
        i = e + 1
      end
      otherwise self~failAt(lines[i], "the preprocessor statement %"w "is not supported")
    end
    if sig \== "" then do
      if sig == "R" | sig~left(2) == "L:" | sig~left(2) == "I:" then return sig
      parse var sig . ":" lab ":" .
      j = self~preFind(lab, from, stop)
      if j = 0 then return sig
      i = j
      sig = ""
    end
  end
  return ""

/* put a token of the program text out; the name of an active preprocessor variable becomes its value */
::method preEmit
  expose kinds texts lines pk pt pl pvars ptype pact pdepth pprocs
  use arg i
  k = kinds[i]
  t = texts[i]
  if k == "ID" then if pact~hasIndex(t) then do
    ty = ptype[t]
    again = (pact[t] = 1)
    nxt = i + 1
    plain = .false
    if ty == "F" then v = pvars[t]
    else if ty == "C" then v = pvars[t]
    else if ty == "P" | ty == "Y" then do
      /* a procedure: its arguments are the texts between the commas */
      args = .array~new
      if kinds[nxt] == "OP" & texts[nxt] == "(" then do
        depth = 1
        a = nxt + 1
        j = a
        do while depth > 0
          if kinds[j] == "EOF" then self~failAt(lines[i], "the arguments of" t "have no )")
          if kinds[j] == "OP" then do
            if texts[j] == "(" then depth = depth + 1
            if texts[j] == ")" then depth = depth - 1
            if depth = 0 | (depth = 1 & texts[j] == ",") then do
              one = self~preArgText(a, j)
              if one == "" then args~append(.nil)
              else args~append("C" || one)
              a = j + 1
            end
          end
          j = j + 1
        end
        nxt = j
      end
      if ty == "P" then if pprocs[t] \== .nil then if pprocs[t]~statement then do
        /* NAME(a, b) KEY(c) KEY(d); : the parameters by their names, to the semicolon, which goes too */
        do while \(kinds[nxt] == "OP" & texts[nxt] == ";")
          if \(kinds[nxt] == "ID" & kinds[nxt + 1] == "OP" & texts[nxt + 1] == "(") then self~failAt(lines[i], t": a parameter as NAME(value) or a ; is expected, but '"texts[nxt]"' is found")
          at = pprocs[t]~params~index(texts[nxt])
          if at == .nil then self~failAt(lines[i], t "has no parameter" texts[nxt])
          z = self~matchParen(nxt + 1)
          one = self~preArgText(nxt + 2, z)
          if args~hasIndex(at) then if args[at] \== .nil then self~failAt(lines[i], t": the parameter" texts[nxt] "is given twice")
          do while args~items < at
            args~append(.nil)
          end
          if one \== "" then args[at] = "C" || one
          nxt = z + 1
        end
        nxt = nxt + 1
      end
      if ty == "Y" then do
        do m = 1 to args~items
          if args[m] == .nil then args[m] = "C"
        end
        v = self~preBuiltin(t, args, lines[i])
      end
      else do
        v = self~preCall(t, args, lines[i])
        plain = (pprocs[t]~returns == "A")
      end
      ty = v~left(1)
      v = v~substr(2)
      if ty == "B" then ty = "C"
    end
    if ty == "F" then do
      if v < 0 then do
        pk~append("OP")
        pt~append("-")
        pl~append(lines[i])
      end
      pk~append("NUM")
      pt~append(v~abs)
      pl~append(lines[i])
      return nxt
    end
    if ty == "R" then do tk over pvars[t]
      pk~append(tk[1])
      pt~append(tk[2])
      pl~append(lines[i])
    end
    else do
      /* the value is program text: it is read as such, and looked through once more */
      sub = .PlLexer~new(v, self~dialect)
      if sub~problem \== "" then self~failAt(lines[i], "the value of the preprocessor name" t "is not program text: line" sub~problem)
      pdepth = pdepth + 1
      if pdepth > 20 then self~failAt(lines[i], "the preprocessor name" t "is replaced by text that names it again, without end")
      at = lines[i]
      hold = .array~of(kinds, texts, lines)
      kinds = sub~kinds
      texts = sub~texts
      lines = .array~new
      do j = 1 to kinds~items
        lines~append(at)
      end
      j = 1
      do while j < kinds~items
        /* NORESCAN: the value goes out as it is; so does the text of ANSWER, which was scanned before */
        if \plain & again & kinds[j] == "ID" & pact~hasIndex(texts[j]) & texts[j] \== t then j = self~preEmit(j)
        else do
          pk~append(kinds[j])
          pt~append(texts[j])
          pl~append(at)
          j = j + 1
        end
      end
      kinds = hold[1]
      texts = hold[2]
      lines = hold[3]
      pdepth = pdepth - 1
    end
    return nxt
  end
  pk~append(k)
  pt~append(t)
  pl~append(lines[i])
  return i + 1

/* Values are kept with a letter for their type in front: F number (FIXED   */
/* DECIMAL(5,0)), C characters, B bits. The rules between them are those of */
/* PL/I, so that a number becomes 8 characters: 'X' || 1 is 'X       1'.    */
::method preNum
  use arg v, ln, what = "preprocessor arithmetic"
  t = v~left(1)
  x = v~substr(2)~strip
  if t == "B" then x = ("0000" || x)~b2x~x2d
  if x == "" then x = 0
  if \x~dataType("W") then self~failAt(ln, what "needs a whole number and is given '"v~substr(2)"'")
  x = x / 1
  if x~abs > 99999 then self~failAt(ln, what":" x "has more than the 5 digits of a preprocessor number (FIXEDOVERFLOW)")
  return x

::method preChr
  use arg v
  if v~left(1) == "F" then return v~substr(2)~right(8)
  return v~substr(2)

::method preBits
  expose preLine
  use arg v
  t = v~left(1)
  x = v~substr(2)
  if t == "B" then return x
  if t == "F" then return x~abs~d2x~x2b~strip("L", "0")~right(17, "0")
  if x~verify("01") > 0 then self~failAt(preLine, "the preprocessor needs a bit string and is given '" || x || "'")
  return x

::method preTruth
  use arg v
  return self~preBits(v)~pos("1") > 0

/* the text with active names replaced, as ANSWER does */
::method preScanText
  expose kinds texts lines
  use arg text, ln
  sub = .PlLexer~new(text, self~dialect)
  if sub~problem \== "" then return text
  hold = .array~of(kinds, texts, lines)
  kinds = sub~kinds
  texts = sub~texts
  lines = .array~new
  do j = 1 to kinds~items
    lines~append(ln)
  end
  any = .false
  do j = 1 to kinds~items - 1
    if kinds[j] == "ID" then if self~preActive(texts[j]) then any = .true
  end
  out = text
  if any then out = self~preArgText(1, kinds~items)
  kinds = hold[1]
  texts = hold[2]
  lines = hold[3]
  return out

::method preActive
  expose pact
  use arg name
  return pact~hasIndex(name)

/* text that goes into the program without another scan */
::method prePlain
  expose pk pt pl
  use arg text, name, ln
  sub = .PlLexer~new(text, self~dialect)
  if sub~problem \== "" then self~failAt(ln, "the text that" name "gives is not program text: line" sub~problem)
  do j = 1 to sub~kinds~items - 1
    pk~append(sub~kinds[j])
    pt~append(sub~texts[j])
    pl~append(ln)
  end

/* the values of a list of expressions between two places */
::method preArgValues
  expose kinds texts
  use arg a, b, ln
  list = .array~new
  if a >= b then return list
  depth = 0
  from = a
  do j = a to b
    if j < b then do
      if kinds[j] == "OP" & texts[j] == "(" then depth = depth + 1
      if kinds[j] == "OP" & texts[j] == ")" then depth = depth - 1
      if \(depth = 0 & kinds[j] == "OP" & texts[j] == ",") then iterate
    end
    if j = from then list~append(.nil)
    else list~append(self~preExpr(from, j, ln))
    from = j + 1
  end
  return list

/* (F) has the first macro processor: what came later is refused there */
::method preLater
  expose dialect
  use arg what, ln
  if dialect \== .nil then if dialect~name == "f" then self~failAt(ln, what "of the preprocessor is not in the language of this flavour")

::method preIsBuiltin
  use arg name
  return wordPos(name, "COLLATE COMMENT COMPILEDATE COMPILETIME COPY COUNTER INDEX LENGTH LOWERCASE MACNAME MAX MIN PARMSET QUOTE REPEAT SUBSTR SYSPARM SYSTEM SYSPOINTERSIZE SYSOFFSETSIZE SYSDIMSIZE SYSVERSION TRANSLATE TRIM UPPERCASE VERIFY") > 0

::method preBuiltin
  expose pcounter pname dialect
  use arg name, a, ln
  n = a~items
  least = 1
  most = 1
  select
    when wordPos(name, "COLLATE COMPILEDATE COMPILETIME COUNTER MACNAME SYSPARM SYSTEM SYSPOINTERSIZE SYSOFFSETSIZE SYSDIMSIZE SYSVERSION") > 0 then do
      least = 0
      most = 0
    end
    when wordPos(name, "COPY REPEAT") > 0 then do
      least = 2
      most = 2
    end
    when wordPos(name, "INDEX SUBSTR TRANSLATE VERIFY") > 0 then do
      least = 2
      most = 3
    end
    when name == "TRIM" then most = 3
    when wordPos(name, "MAX MIN") > 0 then do
      least = 2
      most = 999
    end
    otherwise nop
  end
  if n < least | n > most then self~failAt(ln, "the preprocessor function" name "is given" n "argument(s)")
  x = ""
  if n > 0 & wordPos(name, "MAX MIN") = 0 then x = self~preChr(a[1])
  select
    when name == "LENGTH" then return "F" || x~length
    when name == "INDEX" | name == "VERIFY" then do
      y = self~preChr(a[2])
      from = 1
      if n = 3 then from = self~preNum(a[3], ln, name)
      if from < 1 | from > x~length + 1 then self~failAt(ln, name": the start" from "lies outside the string of" x~length)
      if x == "" | from > x~length then return "F0"
      if name == "VERIFY" then do
        if y == "" then return "F" || from
        return "F" || x~verify(y, "N", from)
      end
      if y == "" then return "F0"
      return "F" || x~pos(y, from)
    end
    when name == "SUBSTR" then do
      at = self~preNum(a[2], ln, name)
      many = x~length - at + 1
      if n = 3 then many = self~preNum(a[3], ln, name)
      if at < 1 | many < 0 | at + many - 1 > x~length then self~failAt(ln, "SUBSTR from" at "for" many "lies outside the string of" x~length)
      return "C" || x~substr(at, many)
    end
    when name == "COPY" | name == "REPEAT" then do
      many = self~preNum(a[2], ln, name)
      if many < 0 then self~failAt(ln, name": the number of copies is below 0")
      if name == "REPEAT" then many = many + 1
      return "C" || x~copies(many)
    end
    when name == "TRANSLATE" then do
      y = self~preChr(a[2])
      z = self~machineChars
      if n = 3 then z = self~preChr(a[3])
      return "C" || x~translate(y~left(z~length), z)
    end
    when name == "TRIM" then do
      lead = " "
      trail = " "
      if n > 1 then lead = self~preChr(a[2])
      if n > 1 then trail = ""
      if n > 2 then trail = self~preChr(a[3])
      if lead \== "" then x = x~strip("L", lead)
      if trail \== "" then x = x~strip("T", trail)
      return "C" || x
    end
    when name == "UPPERCASE" then return "C" || x~upper
    when name == "LOWERCASE" then return "C" || x~lower
    when name == "QUOTE" then return "C'" || x~changeStr("'", "''") || "'"
    when name == "COMMENT" then return "C/*" || x~changeStr("/*", "/>")~changeStr("*/", "</") || "*/"
    when name == "MAX" | name == "MIN" then do
      best = self~preNum(a[1], ln, name)
      do m = 2 to n
        if name == "MAX" then best = max(best, self~preNum(a[m], ln, name))
        else best = min(best, self~preNum(a[m], ln, name))
      end
      return "F" || best
    end
    when name == "COUNTER" then do
      pcounter = (pcounter + 1) // 100000
      return "C" || pcounter~right(5, "0")
    end
    when name == "MACNAME" then do
      if pname == "" then self~failAt(ln, "MACNAME stands outside a preprocessor procedure")
      return "C" || pname
    end
    when name == "COLLATE" then return "C" || self~machineChars
    when name == "SYSPARM" then do
      if dialect == .nil then return "C"
      return "C" || dialect~sysParm
    end
    when name == "SYSTEM" then return "CMVS"
    when name == "SYSVERSION" then do
      /* the manual at hand is that of V5.3 */
      if dialect \== .nil then if dialect~name == "enterprise-zos" then return "CPL/I for z/OS V5.R3.M0"
      self~failAt(ln, "SYSVERSION is 'PL/I for z/OS V5.R3.M0' in the zos flavour; which compiler to name in this one is not known")
    end
    when name == "COMPILEDATE" then do
      now = .DateTime~new
      return "C" || now~standardDate || now~normalTime~changeStr(":", "") || (now~microseconds % 1000)~right(3, "0")
    end
    when name == "COMPILETIME" then do
      now = .DateTime~new
      return "C" || now~day~right(2)"."now~monthName~left(3)~upper"." || (now~year // 100)~right(2, "0") now~normalTime~changeStr(":", ".")
    end
    otherwise return "F4"
  end

/* the value of a preprocessor expression in the tokens from a to one before b */
::method preExpr
  expose prePos preEnd preLine
  use arg a, b, ln
  prePos = a
  preEnd = b
  preLine = ln
  v = self~preOr
  if prePos < preEnd then self~failAt(ln, "the preprocessor expression does not end where it should")
  return v

::method preIs
  expose kinds texts prePos preEnd
  use arg t
  if prePos >= preEnd then return .false
  return kinds[prePos] == "OP" & texts[prePos] == t

::method preOr
  expose prePos
  v = self~preAnd
  do while self~preIs("|")
    prePos = prePos + 1
    v = self~preJoin("|", v, self~preAnd)
  end
  return v

::method preAnd
  expose prePos
  v = self~preCmp
  do while self~preIs("&")
    prePos = prePos + 1
    v = self~preJoin("&", v, self~preCmp)
  end
  return v

::method preJoin
  use arg op, v, w
  x = self~preBits(v)
  y = self~preBits(w)
  l = max(x~length, y~length)
  if op == "&" then return "B" || x~left(l, "0")~bitAnd(y~left(l, "0"))
  return "B" || x~left(l, "0")~bitOr(y~left(l, "0"))

::method preCmp
  expose prePos preLine
  v = self~preCat
  do forever
    op = ""
    do c over .array~of("=", "^=", "<", ">", "<=", ">=", "^<", "^>")
      if self~preIs(c) then op = c
    end
    if op == "" then return v
    prePos = prePos + 1
    w = self~preCat
    c = self~preOrder(v, w, preLine)
    select
      when op == "=" then v = (c = 0)
      when op == "^=" then v = (c \= 0)
      when op == "<" then v = (c < 0)
      when op == ">" then v = (c > 0)
      when op == "<=" | op == "^>" then v = (c <= 0)
      otherwise v = (c >= 0)
    end
    v = "B" || v
  end

/* -1, 0 or 1: how two values of the preprocessor compare */
::method preOrder
  use arg v, w, preLine
  if v~left(1) == "F" | w~left(1) == "F" then do
    x = self~preNum(v, preLine)
    y = self~preNum(w, preLine)
    c = (x - y)~sign
  end
  else do
    bits = (v~left(1) == "B" & w~left(1) == "B")
    x = v~substr(2)
    y = w~substr(2)
    l = max(x~length, y~length)
    pad = (bits)~?("0", " ")
    x = x~left(l, pad)
    y = y~left(l, pad)
    /* the order of characters is that of the machine the program is compiled on */
    if \bits & self~dialect \== .nil then do
      x = self~dialect~collate(x)
      y = self~dialect~collate(y)
    end
    c = 0
    if x << y then c = -1
    else if x >> y then c = 1
  end
  return c

::method preSame
  use arg v, w, ln
  return self~preOrder(v, w, ln) = 0

::method preCat
  expose prePos
  v = self~preSum
  do while self~preIs("||")
    prePos = prePos + 1
    w = self~preSum
    if v~left(1) == "B" & w~left(1) == "B" then v = v || w~substr(2)
    else v = "C" || self~preChr(v) || self~preChr(w)
  end
  return v

::method preSum
  expose prePos preLine
  v = self~preProd
  do while self~preIs("+") | self~preIs("-")
    minus = self~preIs("-")
    prePos = prePos + 1
    x = self~preNum(v, preLine)
    y = self~preNum(self~preProd, preLine)
    if minus then y = -y
    v = "F" || self~preNum("F" || (x + y), preLine)
  end
  return v

::method preProd
  expose prePos preLine
  v = self~preUnary
  do while self~preIs("*") | self~preIs("/")
    div = self~preIs("/")
    prePos = prePos + 1
    x = self~preNum(v, preLine)
    y = self~preNum(self~preUnary, preLine)
    if div then do
      if y = 0 then self~failAt(preLine, "the preprocessor divides by 0")
      v = "F" || (x % y)
    end
    else v = "F" || self~preNum("F" || (x * y), preLine)
  end
  return v

::method preUnary
  expose prePos preLine
  if self~preIs("-") then do
    prePos = prePos + 1
    return "F" || (-self~preNum(self~preUnary, preLine))
  end
  if self~preIs("+") then do
    prePos = prePos + 1
    return "F" || self~preNum(self~preUnary, preLine)
  end
  if self~preIs("^") then do
    prePos = prePos + 1
    return "B" || self~preBits(self~preUnary)~translate("10", "01")
  end
  return self~prePrimary

::method prePrimary
  expose kinds texts prePos preEnd preLine pvars ptype pprocs pset pcalls parrs
  if prePos >= preEnd then self~failAt(preLine, "the preprocessor expression ends too soon")
  k = kinds[prePos]
  t = texts[prePos]
  prePos = prePos + 1
  select
    when k == "NUM" then do
      if \t~dataType("W") then self~failAt(preLine, t": the preprocessor has whole numbers only")
      return "F" || self~preNum("F" || t, preLine)
    end
    when k == "STR" then return "C" || t
    when k == "BIT" then return "B" || t
    when k == "OP" & t == "(" then do
      v = self~preOr
      if \self~preIs(")") then self~failAt(preLine, "a ) is missing in the preprocessor expression")
      prePos = prePos + 1
      return v
    end
    when k == "ID" & pprocs[t] \== .nil then do
      args = .array~new
      if self~preIs("(") then do
        prePos = prePos + 1
        if \self~preIs(")") then do forever
          args~append(self~preOr)
          if self~preIs(",") then prePos = prePos + 1
          else leave
        end
        if \self~preIs(")") then self~failAt(preLine, "a ) is missing after the arguments of" t)
        prePos = prePos + 1
      end
      if pprocs[t]~returns == "A" then self~failAt(preLine, t "gives its text by ANSWER and cannot stand in an expression")
      return self~preCall(t, args, preLine)
    end
    when k == "ID" & ptype[t] == "A" then do
      if \self~preIs("(") then self~failAt(preLine, t "is an array of the preprocessor: one element of it is needed here")
      z = self~matchParen(prePos)
      hold = .array~of(z + 1, preEnd, preLine)
      subs = self~preArgValues(prePos + 1, z, preLine)
      prePos = hold[1]
      preEnd = hold[2]
      preLine = hold[3]
      key = self~preElement(t, subs, preLine)
      v = parrs[t]~held[key]
      if v == .nil then v = (parrs[t]~type == "F")~?("0", "")
      return parrs[t]~type || v
    end
    when k == "ID" & (ptype[t] == .nil | ptype[t] == "Y") & "HBOUND LBOUND DIM DIMENSION"~wordPos(t) > 0 & self~preIs("(") then do
      nm = texts[prePos + 1]
      if ptype[nm] \== "A" then self~failAt(preLine, t "takes an array of the preprocessor, and" nm "is none")
      z = self~matchParen(prePos)
      n = 1
      if z > prePos + 2 then do
        hold = .array~of(z + 1, preEnd, preLine)
        n = self~preNum(self~preExpr(prePos + 3, z, preLine), preLine, t)
        preEnd = hold[2]
        preLine = hold[3]
      end
      prePos = z + 1
      if n < 1 | n > parrs[nm]~bounds~items then self~failAt(preLine, t": the array" nm "has no dimension" n)
      b = parrs[nm]~bounds[n]
      if t == "HBOUND" then return "F" || b[2]
      if t == "LBOUND" then return "F" || b[1]
      return "F" || (b[2] - b[1] + 1)
    end
    when k == "ID" & (ptype[t] == .nil | ptype[t] == "Y") & self~preIsBuiltin(t) then do
      args = .array~new
      if self~preIs("(") then do
        prePos = prePos + 1
        if t == "PARMSET" then do
          if pcalls = 0 then self~failAt(preLine, "PARMSET stands outside a preprocessor procedure")
          nm = texts[prePos]
          prePos = prePos + 2
          return "B" || pset~hasIndex(nm)
        end
        if \self~preIs(")") then do forever
          args~append(self~preOr)
          if self~preIs(",") then prePos = prePos + 1
          else leave
        end
        if \self~preIs(")") then self~failAt(preLine, "a ) is missing after the arguments of" t)
        prePos = prePos + 1
      end
      hold = .array~of(prePos, preEnd, preLine)
      return self~preBuiltin(t, args, preLine)
    end
    when k == "ID" then do
      if ptype[t] == .nil | ptype[t] == "R" then self~failAt(preLine, t "is used in a preprocessor expression and is not declared with %DECLARE")
      if ptype[t] \== "F" & ptype[t] \== "C" then self~failAt(preLine, t "is no preprocessor variable")
      return ptype[t] || pvars[t]
    end
    otherwise self~failAt(preLine, "'"t"' cannot stand in a preprocessor expression")
  end

::method isOp
  expose kinds texts p
  use arg t
  if kinds[p] \== "OP" then return .false
  return texts[p] == t

::method isId
  expose kinds texts p
  use arg t
  if kinds[p] \== "ID" then return .false
  return texts[p] == t

::method needOp
  expose kinds texts p
  use arg t
  if \self~isOp(t) then self~fail("'"t"' is expected here, but '"texts[p]"' is found")
  p = p + 1

/* the signs and words of other languages that are written by habit */
::method atEof
  expose kinds p
  return kinds[p] == "EOF"

/* the word in hand, and on; blank when it is none */
::method word
  expose kinds texts p
  if kinds[p] \== "ID" then return ""
  p = p + 1
  return texts[p - 1]

::method found
  expose texts p
  return texts[p]

::method isIdAt
  expose kinds texts
  use arg i, w
  return (kinds[i] == "ID" & texts[i] == w)

::method otherLanguage
  expose texts p
  select case texts[p]
    when "AND" then return ". PL/I writes & for AND"
    when "OR" then return ". PL/I writes | for OR"
    when "!", "!=", "|=" then return ". PL/I writes ^= for not equal; ! is read as |"
    when "EQ", "NE", "LT", "GT", "LE", "GE" then return ". PL/I writes = ^= < > <= >="
    otherwise return plMeant(texts[p], "THEN")
  end

::method needId
  expose kinds texts p
  if kinds[p] \== "ID" then self~fail("a name is expected here, but '"texts[p]"' is found")
  p = p + 1
  return texts[p - 1]

::method matchParen
  expose kinds texts
  use arg i
  depth = 0
  do forever
    if kinds[i] == "EOF" then self~fail("a parenthesis is opened and never closed")
    if kinds[i] == "OP" then do
      t = texts[i]
      if t == "(" then depth = depth + 1
      else if t == ")" then do
        depth = depth - 1
        if depth = 0 then return i
      end
      else if t == ";" then self~fail("a parenthesis is opened and not closed before the ';'")
    end
    i = i + 1
  end

::method node
  expose lines p
  use arg kind
  n = .directory~new
  n~kind = kind
  n~line = lines[p]
  return n

/* ------------------------------------------------------------ program */
::method program
  expose kinds p closing
  prog = self~node("PROGRAM")
  procs = .array~new
  do while kinds[p] \== "EOF"
    s = self~statement
    if s == .nil then self~fail("END without a PROCEDURE, BEGIN, DO or SELECT to close")
    if closing \== "" then self~fail("END" closing": no group of that name is open")
    if s~kind == "PROC" then procs~append(s)
    else if s~kind == "PACKAGE" then do
      if prog~pkg \== .nil then self~failAt(s~line, "a second PACKAGE in one source is not supported")
      prog~pkg = s
    end
    else if s~kind \== "NULL" then self~failAt(s~line, "a PL/I program is made of external procedures; this statement stands outside every PROCEDURE")
  end
  if prog~pkg \== .nil then do
    if procs~items > 0 then self~failAt(procs[1]~line, "a PROCEDURE outside the PACKAGE of the source is not supported: a source is one PACKAGE or a row of procedures")
    procs = prog~pkg~procedures
  end
  if procs~items = 0 then self~fail("there is no PROCEDURE statement in the source")
  prog~procs = procs
  prog~fetchNames = self~fetchNames
  prog~formats = self~formats
  prog~contexts = self~contexts
  prog~defaultRules = self~defaultRules
  /* DATE may be a name of the program's own */
  own = .false
  do sc over self~allScopes
    if sc~decls \== .nil then do d over sc~decls
      if d~name == "DATE" & d~builtin \== 1 then own = .true
    end
  end
  if \own then self~preNotes~appendAll(self~yearNotes)
  prog~preNotes = self~preNotes
  if self~defaultRules~items > 0 then do sc over self~allScopes
    /* DEFAULT may give them their attributes: see DECLARED_BARE */
    do d over sc~decls
      d~remove("BAREBEFORE")
    end
    do d over sc~decls
      call plApplyDefaults d, sc
    end
  end
  return prog

/* one statement given as text, for fault injection */
/* AS/400: one END for each DO, SELECT, BEGIN and PROCEDURE */
::method plainEnds
  expose dialect
  if dialect == .nil then return .false
  return dialect~subsetG

/* the names in CHECK(A, B.C): each one an array of its parts */
::method checkNames
  expose kinds texts
  use arg from, upto
  list = .array~new
  parts = .array~new
  do i = from to upto
    if kinds[i] == "ID" then parts~append(texts[i])
    else if kinds[i] == "OP" & texts[i] == "," then do
      list~append(parts)
      parts = .array~new
    end
    else if \(kinds[i] == "OP" & texts[i] == ".") then self~fail("CHECK takes a list of names without subscripts, and '"texts[i]"' stands in it")
  end
  list~append(parts)
  return list

::method injected
  expose kinds p
  list = .array~new
  do while kinds[p] \== "EOF"
    s = self~statement
    if s == .nil then self~fail("END cannot be injected")
    if s~kind == "PACKAGE" then self~fail("a PACKAGE cannot be injected")
    s~inner = 1
    list~append(s)
  end
  return list

::method multiClose
  if self~dialect == .nil then return .true
  return self~dialect~lax("CLOSE")

::method condName
  use arg w
  select
    when w == "ZDIV" then return "ZERODIVIDE"
    when w == "FOFL" then return "FIXEDOVERFLOW"
    when w == "OFL" then return "OVERFLOW"
    when w == "UFL" then return "UNDERFLOW"
    when w == "CONV" then return "CONVERSION"
    when w == "SUBRG" then return "SUBSCRIPTRANGE"
    when w == "STRG" then return "STRINGRANGE"
    when w == "STRZ" then return "STRINGSIZE"
    when w == "UNDF" then return "UNDEFINEDFILE"
    when w == "COND" then return "CONDITION"
    when w == "ANYCOND" then return "ANYCONDITION"
    when w == "ATTN" then return "ATTENTION"
    otherwise return w
  end

::method statement
  expose kinds texts lines p endLabel dialect
  line = lines[p]
  prefix = .nil
  labels = .array~new
  do forever
    if kinds[p] == "OP" & texts[p] == "(" then do
      q = self~matchParen(p)
      if kinds[q + 1] == "OP" & texts[q + 1] == ":" then do
        if prefix == .nil then prefix = .directory~new
        do i = p + 1 to q - 1
          if kinds[i] == "ID" then do
            w = texts[i]
            on = 1
            if w~left(2) == "NO" & w \== "NOCHECK" then do
              on = 0
              w = w~substr(3)
            end
            w = self~condName(w)
            if "CHECK CONVERSION FIXEDOVERFLOW INVALIDOP NOCHECK OVERFLOW SIZE STRINGRANGE STRINGSIZE SUBSCRIPTRANGE UNDERFLOW ZERODIVIDE"~wordPos(w) = 0 then,
              self~fail("'"texts[i]"' is no condition that can stand in a condition prefix")
            if w == "CHECK" | w == "NOCHECK" then if kinds[i + 1] == "OP" & texts[i + 1] == "(" then do
              if prefix["CHECKS"] == .nil then prefix["CHECKS"] = .array~new
              to = self~matchParen(i + 1)
              do parts over self~checkNames(i + 2, to - 1)
                e = .directory~new
                e~on = (w == "CHECK")
                e~parts = parts
                prefix["CHECKS"]~append(e)
              end
              i = to
              iterate
            end
            if w == "CHECK" | w == "NOCHECK" then prefix["CHECKBARE"] = 1
            else prefix[w] = on
          end
        end
        p = q + 2
        iterate
      end
      leave
    end
    if kinds[p] == "ID" & kinds[p + 1] == "OP" & texts[p + 1] == ":" then do
      labels~append(texts[p])
      p = p + 2
      iterate
    end
    /* CASE(2): a label with a subscript, one of an array of label constants */
    if kinds[p] == "ID" & kinds[p + 1] == "OP" & texts[p + 1] == "(" then do
      q = p + 2
      subs = ""
      do forever
        sign = ""
        if kinds[q] == "OP" then if texts[q] == "-" | texts[q] == "+" then do
          if texts[q] == "-" then sign = "-"
          q = q + 1
        end
        if kinds[q] \== "NUM" | kinds[q + 1] \== "OP" then leave
        subs = subs || sign || texts[q]
        q = q + 2
        if texts[q - 1] \== "," then leave
        subs = subs","
      end
      if texts[q - 1] == ")" & kinds[q - 1] == "OP" & subs \== "" & subs~right(1) \== "," then if kinds[q] == "OP" & texts[q] == ":" then do
        labels~append(texts[p] || "(" || subs || ")")
        p = q + 1
        iterate
      end
    end
    leave
  end
  if prefix \== .nil then if kinds[p] == "ID" then if \self~isAssign(p) then if "DECLARE DCL DEFAULT DFT FORMAT END ENTRY ELSE OTHERWISE WHEN"~wordPos(texts[p]) > 0 then,
    self~fail("a condition prefix cannot stand before" texts[p] "(LR, Condition prefixes): put it before the statement, the block or the group that it is for")
  if kinds[p] == "ID" then if \self~isAssign(p) then do
    if prefix \== .nil & texts[p] == "DO" then if self~dialect~name \== "f" then,
      self~preNotes~append(.array~of(lines[p], "a condition prefix stands before DO, which the manual calls invalid: it covers the expressions of the DO statement only, not the statements of the group. Put it before those", "PREFIX_ON_DO"))
    if labels~items > 0 & (texts[p] == "DCL" | texts[p] == "DECLARE") then,
      self~preNotes~append(.array~of(lines[p], "the label" labels[1] "stands before DECLARE, where the manual has none: a DECLARE is not executed. GO TO" labels[1] "goes on with the statement behind it here", "LABEL_ON_DECLARE"))
  end
  if self~isAssign(p) then n = self~assignment
  else if kinds[p] \== "ID" then do
    if self~isOp(";") then do
      n = self~node("NULL")
      p = p + 1
    end
    else self~fail("a statement cannot begin with '"texts[p]"'")
  end
  else do
    kw = texts[p]
    select
      when kw == "END" then do
        if labels~items > 0 then n = self~node("NULL")
        else do
          p = p + 1
          endLabel = ""
          if kinds[p] == "ID" then do
            endLabel = texts[p]
            p = p + 1
          end
          self~needOp(";")
          return .nil
        end
      end
      when kw == "IF" then n = self~ifStmt
      when kw == "DO" then n = self~doStmt(labels)
      when kw == "SELECT" then n = self~selectStmt(labels)
      when kw == "PROCEDURE" | kw == "PROC" then n = self~procStmt(labels)
      when kw == "BEGIN" then n = self~beginStmt(labels)
      when kw == "PACKAGE" then n = self~packageStmt(labels)
      when kw == "DEFINE" | kw == "XDEFINE" then n = self~defineStmt
      when kw == "DECLARE" | kw == "DCL" then n = self~dclStmt
      when kw == "CALL" then do
        n = self~node("CALL")
        p = p + 1
        n~ref = self~reference
        if self~isId("TASK") | self~isId("EVENT") | self~isId("PRIORITY") then self~fail("CALL with" texts[p]": a procedure that runs beside its caller is not supported")
        self~needOp(";")
      end
      when kw == "ASSERT" then n = self~assertStmt
      when kw == "UNLOCK" then do
        /* lets other programs have a record that READ locked; there are no others here */
        n = self~node("UNLOCK")
        p = p + 1
        if \self~isId("FILE") & \self~isId("KEY") then self~fail("UNLOCK needs FILE(name) and KEY(...)")
        do while self~isId("FILE") | self~isId("KEY")
          w = texts[p]
          p = p + 1
          self~needOp("(")
          if w == "FILE" then n~file = self~reference
          else n~keyE = self~expression
          self~needOp(")")
        end
        if n~file == .nil then self~fail("UNLOCK needs FILE(name)")
        self~needOp(";")
      end
      when kw == "RETURN" then do
        n = self~node("RETURN")
        p = p + 1
        if self~isOp("(") then do
          p = p + 1
          n~rhs = self~expression
          self~needOp(")")
        end
        self~needOp(";")
      end
      when kw == "EXEC" & (self~isIdAt(p + 1, "SQL") | self~isIdAt(p + 1, "CICS") | self~isIdAt(p + 1, "DLI")) then do
        text = texts[p + 2]
        if texts[p + 1] == "SQL" then n = self~sqlStmt(text)
        else if texts[p + 1] == "DLI" then n = self~dliStmt(text)
        else n = self~cicsStmt(text)
        p = p + 3
        self~needOp(";")
      end
      when kw == "GOTO" | kw == "GO" then do
        n = self~node("GOTO")
        p = p + 1
        if kw == "GO" then do
          if \self~isId("TO") then self~fail("GO is followed by TO")
          p = p + 1
        end
        n~target = self~reference
        self~needOp(";")
      end
      when kw == "LEAVE" | kw == "ITERATE" then do
        n = self~node(kw)
        p = p + 1
        n~name = ""
        if kinds[p] == "ID" then n~name = self~needId
        self~needOp(";")
        self~checkLeave(kw, n~name)
      end
      when kw == "STOP" | kw == "EXIT" then do
        n = self~node("STOP")
        p = p + 1
        self~needOp(";")
      end
      when kw == "ON" then n = self~onStmt
      when kw == "SIGNAL" then do
        n = self~node("SIGNAL")
        p = p + 1
        n~cond = self~condition
        self~needOp(";")
      end
      when kw == "REVERT" then do
        n = self~node("REVERT")
        p = p + 1
        n~conds = self~conditions
        self~needOp(";")
      end
      when kw == "REINIT" then do
        n = self~node("REINIT")
        p = p + 1
        n~ref = self~reference
        self~needOp(";")
      end
      when kw == "RESIGNAL" then do
        n = self~node("RESIGNAL")
        p = p + 1
        self~needOp(";")
      end
      when kw == "FLUSH" then do
        /* FLUSH FILE(f) or FLUSH FILE(*); no reference is kept for the second */
        n = self~node("FLUSH")
        p = p + 1
        if \self~isId("FILE") then self~fail("FLUSH needs FILE(name) or FILE(*)")
        p = p + 1
        self~needOp("(")
        if self~isOp("*") then p = p + 1
        else n~ref = self~reference
        self~needOp(")")
        self~needOp(";")
      end
      when kw == "PUT" | kw == "GET" then n = self~streamStmt(kw)
      when kw == "OPEN" | kw == "CLOSE" then n = self~openStmt(kw)
      when kw == "READ" | kw == "WRITE" | kw == "REWRITE" | kw == "DELETE" then n = self~recordStmt(kw)
      when kw == "ALLOCATE" | kw == "ALLOC" then do
        n = self~node("ALLOCATE")
        p = p + 1
        n~refs = .array~new
        do forever
          it = .directory~new
          nextWord = ""
          if kinds[p + 1] == "ID" then nextWord = texts[p + 1]
          if kinds[p] == "NUM" then do
            /* ALLOCATE 1 S, 2 A(3), 2 B CHAR(4): a structure with the extents written here */
            given = .array~new
            do forever
              self~dclItem(given, .nil)
              if \(self~isOp(",") & kinds[p + 1] == "NUM") then leave
              if texts[p + 1] = 1 then leave
              p = p + 1
            end
            tops = self~buildTree(given)
            if tops~items \= 1 | given[1]~level \== "1" then self~fail("ALLOCATE with level numbers begins with the level 1")
            it~over = tops[1]
            it~ref = self~node("REF")
            part = .directory~new
            part~name = tops[1]~name
            it~ref~parts = .array~of(part)
          end
          else if (kinds[p + 1] == "OP" & texts[p + 1] == "(") | "CHAR CHARACTER BIT INIT INITIAL AREA"~wordPos(nextWord) > 0 then do
            /* bounds, lengths and INITIAL written here override the DECLARE */
            given = .array~new
            self~dclItem(given, .nil)
            it~over = given[1]
            it~ref = self~node("REF")
            part = .directory~new
            part~name = given[1]~name
            it~ref~parts = .array~of(part)
          end
          else it~ref = self~reference
          do while self~isId("SET") | self~isId("IN")
            which = texts[p]
            p = p + 1
            self~needOp("(")
            if which == "SET" then it~setRef = self~inContext(self~reference, "POINTER")
            else it~inRef = self~inContext(self~reference, "AREA")
            self~needOp(")")
          end
          n~refs~append(it)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(";")
      end
      when kw == "FREE" then do
        n = self~node("FREE")
        p = p + 1
        n~refs = .array~new
        n~inRefs = .array~new
        do forever
          n~refs~append(self~reference)
          if self~isId("IN") then do
            p = p + 1
            self~needOp("(")
            n~inRefs~append(self~reference)
            self~needOp(")")
          end
          else n~inRefs~append(.nil)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(";")
      end
      when kw == "DISPLAY" then do
        n = self~node("DISPLAY")
        p = p + 1
        self~needOp("(")
        n~rhs = self~expression
        self~needOp(")")
        do while self~isId("REPLY") | self~isId("ROUTCDE") | self~isId("DESC") | self~isId("EVENT")
          w = texts[p]
          p = p + 1
          if w == "EVENT" then do
            n~event = self~eventOption
            iterate
          end
          /* ROUTCDE and DESC say which consoles get the message, and how it is shown there */
          if w \== "REPLY" then do
            if \self~isOp("(") then self~fail(w "is followed by numbers in parentheses")
            self~skipParens
            iterate
          end
          self~needOp("(")
          n~reply = self~reference
          self~needOp(")")
        end
        if n~event \== .nil & n~reply == .nil then self~fail("DISPLAY has EVENT only together with REPLY")
        self~needOp(";")
      end
      when kw == "ELSE" then self~fail("ELSE without an IF before it. A ; right after THEN, or two statements after THEN without DO and END, ends the IF")
      when kw == "WHEN" | kw == "OTHERWISE" | kw == "OTHER" then self~fail(kw "outside a SELECT group")
      when kw == "ENTRY" then do
        /* a second way into the procedure it stands in */
        if labels~items = 0 then self~fail("an ENTRY statement must have a label: that is the name of the entry point")
        if self~groupDepth > 0 then self~fail("the ENTRY statement" labels[1] "stands inside a DO group or a SELECT, or in a BEGIN block: it is taken only among the statements of the PROCEDURE itself")
        n = self~node("ENTRYPT")
        p = p + 1
        n~names = labels
        n~params = .array~new
        if self~isOp("(") then do
          p = p + 1
          do while \self~isOp(")")
            n~params~append(self~needId)
            if self~openScopes~items > 0 then self~openScopes~lastItem~parms[n~params~lastItem] = 1
            if self~isOp(",") then p = p + 1
          end
          p = p + 1
        end
        do while \self~isOp(";")
          w = self~needId
          if w == "RETURNS" then do
            self~needOp("(")
            n~returns = self~attributes
            self~needOp(")")
          end
          else if w == "OPTIONS" then self~skipNoByValue
          else if \self~bareReturns(n, w) then self~fail("'"w"' is not an option of the ENTRY statement that this interpreter knows")
        end
        p = p + 1
      end
      when kw == "FORMAT" then do
        if labels~items = 0 then self~fail("a FORMAT statement needs a label: R(label) names it")
        n = self~node("FORMAT")
        p = p + 1
        n~list = self~formatList
        self~needOp(";")
        do l over labels
          self~formats[l] = n~list
        end
      end
      when kw == "LOCATE" then do
        /* locate mode for output: the record is built where it will be written from */
        n = self~node("LOCATE")
        p = p + 1
        n~into = self~reference
        do while \self~isOp(";")
          w = self~needId
          self~needOp("(")
          select
            when w == "FILE" then n~file = self~reference
            when w == "SET" then n~setRef = self~inContext(self~reference, "POINTER")
            when w == "KEYFROM" then n~keyE = self~expression
            otherwise self~fail("'"w"' is not an option of LOCATE that this interpreter knows")
          end
          self~needOp(")")
        end
        p = p + 1
        if n~file == .nil then self~fail("LOCATE needs FILE(...)")
      end
      when (kw == "DEFAULT" | kw == "DFT") & kinds[p + 1] == "ID" & wordPos(texts[p + 1], "RANGE DESCRIPTORS") > 0 then do
        /* DEFAULT RANGE(letters) attributes; the attributes of names that are */
        /* given none. It holds for its block and the blocks inside.            */
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the DEFAULT statement is not in the language of this flavour")
        n = self~node("NULL")
        do forever
        p = p + 2
        if texts[p - 1] == "DESCRIPTORS" then do
          /* attributes for the descriptors in DECLARE ... ENTRY(...): these change nothing that is seen here */
          do while kinds[p] == "ID"
            if wordPos(texts[p], "ALIGNED UNALIGNED UNAL CONNECTED CONN NONCONNECTED NONCONN ASSIGNABLE ASGN NONASSIGNABLE NONASGN NORMAL ABNORMAL") = 0 then self~fail("DEFAULT DESCRIPTORS" texts[p] "is not supported: write" texts[p] "in the descriptors of the ENTRY declarations themselves")
            p = p + 1
          end
          if \self~isOp(",") then leave
          iterate
        end
        self~needOp("(")
        heads = ""
        do forever
          if self~isOp("*") then do
            heads = "*"
            p = p + 1
          end
          else do
            if kinds[p] \== "ID" then self~fail("RANGE needs letters, as in RANGE(A:H) or RANGE(I, J, K) or RANGE(*)")
            first = texts[p]
            p = p + 1
            if self~isOp(":") then do
              p = p + 1
              if kinds[p] \== "ID" then self~fail("RANGE(" || first || ": needs a letter after the colon")
              abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
              firstC = abc~pos(first~left(1))
              lastC = abc~pos(texts[p]~left(1))
              p = p + 1
              if firstC = 0 | lastC = 0 | lastC < firstC then self~fail("RANGE: the letters of a range must be in the order of the alphabet")
              do c = firstC to lastC
                heads = heads abc~substr(c, 1)
              end
            end
            else heads = heads first
          end
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(")")
        self~inDefault = .true
        at = lines[p]
        given = self~attributes
        self~inDefault = .false
        if given~hasIndex("PREC") | given~hasIndex("LENE") then self~preNotes~append(.array~of(at, "a precision or a length stands in DEFAULT outside VALUE(...): it is taken here, but the manual allows it in VALUE only, so the compiler may refuse it", "DEFAULT_PRECISION"))
        rule = .array~of(heads~strip, given)
        self~defaultRules~append(rule)
        if self~openScopes~items > 0 then self~openScopes~lastItem~rules~append(rule)
        if self~isOp(",") then do
          /* DEFAULT RANGE(...) attributes, RANGE(...) attributes; */
          if \(kinds[p + 1] == "ID" & wordPos(texts[p + 1], "RANGE DESCRIPTORS") > 0) then self~fail("in DEFAULT, RANGE or DESCRIPTORS is expected after the comma")
          iterate
        end
        leave
        end
      end
      when kw == "DELAY" & texts[p + 1] == "(" then do
        /* DELAY(milliseconds): the interpreter does not wait, it says so */
        n = self~node("DELAY")
        p = p + 1
        self~needOp("(")
        n~expr = self~expression
        self~needOp(")")
      end
      when kw == "FETCH" | kw == "RELEASE" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the" kw "statement is not in the language of this flavour")
        n = self~node(kw)
        p = p + 1
        n~fetches = .array~new
        if kw == "RELEASE" & self~isOp("*") then do
          n~all = 1
          p = p + 1
        end
        else do forever
          if kinds[p] \== "ID" then self~fail(kw "needs the name of a procedure")
          it = .directory~new
          it~name = texts[p]
          p = p + 1
          do while kinds[p] == "ID" & (texts[p] == "TITLE" | texts[p] == "SET")
            if texts[p] == "SET" | kw == "RELEASE" then self~fail("the" texts[p] "option of" kw "is not supported")
            p = p + 1
            self~needOp("(")
            it~title = self~expression
            self~needOp(")")
          end
          n~fetches~append(it)
          self~fetchNames~append(it~name)
          if \self~isOp(",") then leave
          p = p + 1
        end
      end
      when kw == "WAIT" & self~dialect~name == "f" then do
        n = self~node("WAIT")
        p = p + 1
        n~events = .array~new
        self~needOp("(")
        do forever
          n~events~append(self~reference)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(")")
        if self~isOp("(") then do
          p = p + 1
          n~count = self~expression
          self~needOp(")")
        end
        self~needOp(";")
      end
      when "UNLOCK WAIT DELAY DEFAULT DFT ATTACH DETACH"~wordPos(kw) > 0 then,
        self~fail("the" kw "statement is not supported")
      otherwise
        self~fail("'"kw"' does not begin a statement that this interpreter knows" || plMeant(kw, "ALLOCATE BEGIN CALL CLOSE DECLARE DCL DEFAULT DELETE DISPLAY DO ELSE END FREE GET GO GOTO IF ITERATE LEAVE LOCATE ON OPEN OTHERWISE PROC PROCEDURE PUT READ RETURN REVERT REWRITE SELECT SIGNAL STOP WHEN WRITE"))
    end
  end
  n~line = line
  n~labels = labels
  n~prefix = prefix
  return n

::method isAssign
  expose kinds texts
  use arg p0
  i = p0
  if kinds[i] \== "ID" then return .false
  do forever
    if kinds[i] \== "ID" then return .false
    i = i + 1
    do forever
      if kinds[i] \== "OP" then leave
      t = texts[i]
      if t == "(" then do
        i = self~matchParen(i) + 1
        iterate
      end
      if t == "." | t == "->" | t == "=>" then do
        if kinds[i + 1] \== "ID" then return .false
        i = i + 2
        iterate
      end
      leave
    end
    if kinds[i] == "OP" & texts[i] == "," then do
      i = i + 1
      iterate
    end
    leave
  end
  if kinds[i] \== "OP" then return .false
  if "= += -= *= /= ||= &= |= **= ^= <>"~wordPos(texts[i]) = 0 then return .false
  if texts[p0] == "IF" & i > p0 + 1 then do
    /* IF (A) = B THEN ... is an IF statement; IF(A) = B; is an assignment */
    depth = 0
    j = i
    do while kinds[j] \== "EOF"
      if kinds[j] == "OP" then do
        if texts[j] == "(" then depth = depth + 1
        else if texts[j] == ")" then depth = depth - 1
        else if texts[j] == ";" then leave
      end
      else if kinds[j] == "ID" & depth = 0 then if texts[j] == "THEN" then return .false
      j = j + 1
    end
  end
  return .true

::method unit
  expose kinds
  s = self~statement
  if s == .nil then self~fail("a statement is expected here, not END")
  if s~kind == "PACKAGE" then self~failAt(s~line, "a PACKAGE stands by itself, not inside a block or group")
  if "PROC ENTRYPT DCL DEFINE DEFAULT FORMAT"~wordPos(s~kind) > 0 then do
    word = s~kind~changeStr("ENTRYPT", "ENTRY")~changeStr("DCL", "DECLARE")~changeStr("PROC", "PROCEDURE")
    self~failAt(s~line, word "cannot be what THEN, ELSE, WHEN, OTHERWISE or ON carries out: it is no executable statement")
  end
  return s

::method body
  expose kinds p endLabel closing lines
  use arg ownLabels, opener = .nil
  list = .array~new
  what = "group"
  if opener \== .nil then what = (opener~kind == "PROC")~?("PROCEDURE", (opener~kind == "BEGIN")~?("BEGIN", "DO")) "of line" opener~line
  outside = self~groupDepth
  around = self~groups
  self~groupDepth = 0
  if opener \== .nil then if opener~kind \== "PROC" & opener~kind \== "PACKAGE" then self~groupDepth = 1
  /* the DO groups that stand around a statement, the innermost last; a block begins a new list */
  if self~groupDepth = 0 then self~groups = .array~new
  else if opener~kind == "BEGIN" then self~groups = self~withOne(around, "BEGIN")
  else self~groups = self~withOne(around, .array~of(opener~kind, ownLabels))
  do forever
    if closing \== "" then leave
    if kinds[p] == "EOF" then self~fail("the source ends before the END of the" what)
    s = self~statement
    if s == .nil then do
      if endLabel \== "" then if \ownLabels~hasItem(endLabel) then closing = endLabel
      leave
    end
    if s~kind == "PACKAGE" then self~failAt(s~line, "a PACKAGE stands by itself, not inside a block or group")
    list~append(s)
  end
  self~groupDepth = outside
  self~groups = around
  if closing \== "" then do
    if ownLabels~hasItem(closing) then closing = ""
    else if self~plainEnds then self~failAt(lines[p - 1], "END" closing "does not name the statement it ends: in this flavour each END ends one block or group (manual p. 13-11)")
    else if opener \== .nil then self~preNotes~append(.array~of(lines[p - 1], "END" closing "closes the" what "too, which has no END of its own. This is allowed; if it is not meant, an END is missing" || (self~multiClose)~?("", ". The compiler flags it by default, which is RULES(NOMULTICLOSE)"), "END_CLOSES_MORE"))
  end
  return list

::method assignment
  expose kinds texts p dialect
  n = self~node("ASSIGN")
  n~targets = .array~new
  do forever
    n~targets~append(self~reference)
    if \self~isOp(",") then leave
    p = p + 1
  end
  op = texts[p]
  if kinds[p] == "OP" & "+= -= *= /= ||= &= |= **= ^= <>"~wordPos(op) > 0 then do
    /* X op= e is X = X op (e) */
    p = p + 1
    if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the compound assignment" op "is not in the language of this flavour: write it out")
    if op == "<>" then op = "^="
    if n~targets~items > 1 then do
      /* A, B += C: the source is worked out once, and each target takes its turn (LR, Multiple assignments) */
      n~kind = "COMPOUND"
      n~op = op~left(op~length - 1)
      n~rhs = self~expression
      self~needOp(";")
      return n
    end
    t = n~targets[1]
    do part over t~parts
      if part~args \== .nil then do a over part~args
        /* the subscripts are evaluated once; what calls something is worked out before the rest */
        if \self~plainSubscript(a) then n~once = 1
      end
    end
    e = self~node("PAREN")
    e~rhs = self~expression
    b = self~node("BIN")
    b~op = op~left(op~length - 1)
    b~lhs = t
    b~rhs = e
    n~rhs = b
    self~needOp(";")
    return n
  end
  self~needOp("=")
  n~rhs = self~expression
  if self~isOp(",") then do
    p = p + 1
    if \self~isId("BY") then self~fail("after the expression only ', BY NAME' can follow")
    p = p + 1
    if self~isId("DIMACROSS") then do
      p = p + 1
      self~needOp("(")
      n~across = self~expression
      self~needOp(")")
      n~kind = "ACROSS"
      if n~targets~items > 1 then self~fail("BY DIMACROSS is not allowed with more than one target (LR, Multiple assignments)")
    end
    else do
      if \self~isId("NAME") then self~fail("after BY only NAME or DIMACROSS(...) can follow")
      p = p + 1
      n~byName = 1
    end
  end
  self~needOp(";")
  return n

::method withOne
  use arg list, one
  new = list~copy
  new~append(one)
  return new

::method lineHere
  expose lines p
  return lines[max(1, p - 1)]

/* LEAVE and ITERATE name a DO group that they stand in, in the same block (LR, LEAVE and ITERATE statements) */
::method checkLeave
  use arg kw, name
  crossed = .false
  do i = self~groups~items to 1 by -1
    g = self~groups[i]
    if g == "BEGIN" then do
      crossed = .true
      iterate
    end
    if name \== "" then if \g[2]~hasItem(name) then iterate
    if kw == "ITERATE" & g[1] \== "LOOP" then do
      if name == "" then iterate
      self~fail("ITERATE" name":" name "is a DO group that is carried out once; only a group with WHILE, UNTIL or a control variable has a next time")
    end
    if crossed then self~preNotes~append(.array~of(self~lineHere, kw (name || " ")~strip "leaves the BEGIN block that it stands in. The manual does not allow it: the group and the statement must be in the same block. Here it is carried out; GO TO a label behind the group is the form that compilers take", "LEAVES_BLOCK"))
    return
  end
  if name == "" then self~fail(kw "stands in no" (kw == "ITERATE")~?("iterative DO group", "DO group") "of this block")
  self~fail(kw name":" name "is no label of a DO group that this statement stands in")

/* a subscript that can be worked out twice without doing anything */
::method plainSubscript
  use arg a
  k = a~kind
  if k == "NUM" then return .true
  if k == "REF" then do
    if a~callArgs \== .nil then return .false
    if a~ptr \== .nil then if \self~plainSubscript(a~ptr) then return .false
    /* one name with a list may be a function; a qualified name is a member, whatever its subscripts */
    if a~parts~items = 1 then return a~parts[1]~args == .nil
    do part over a~parts
      if part~args \== .nil then do b over part~args
        if \self~plainSubscript(b) then return .false
      end
    end
    return .true
  end
  if k == "PAREN" then return self~plainSubscript(a~rhs)
  if k == "BIN" then return self~plainSubscript(a~lhs) & self~plainSubscript(a~rhs)
  return .false

::method ifStmt
  expose p texts lines
  n = self~node("IF")
  p = p + 1
  n~cond = self~expression
  if \self~isId("THEN") then self~fail("THEN is expected after the condition of IF, and '"texts[p]"' is found" || self~otherLanguage)
  p = p + 1
  n~thenS = self~unit
  if n~thenS~line = n~line then n~thenS~inner = 1
  if self~isId("ELSE") then if \self~isAssign(p) then do
    n~elseLine = lines[p]
    p = p + 1
    n~elseS = self~unit
    if n~elseS~line = n~line then n~elseS~inner = 1
  end
  return n

::method loopSpecs
  expose p dialect
  specs = .array~new
  do forever
    sp = .directory~new
    sp~fromE = self~expression
    do forever
      select
        when self~isId("TO") then do
          p = p + 1
          if sp~toE \== .nil then self~fail("TO is written twice in one specification of DO")
          sp~toE = self~expression
        end
        when self~isId("BY") then do
          p = p + 1
          if sp~byE \== .nil then self~fail("BY is written twice in one specification of DO")
          sp~byE = self~expression
        end
        when self~isId("REPEAT") then do
          p = p + 1
          if sp~repeatE \== .nil then self~fail("REPEAT is written twice in one specification of DO")
          sp~repeatE = self~expression
        end
        when self~isId("UPTHRU") | self~isId("DOWNTHRU") then do
          word = (self~isId("UPTHRU"))~?("UPTHRU", "DOWNTHRU")
          if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail(word "is not in the language of this flavour")
          if sp~thruE \== .nil then self~fail("UPTHRU and DOWNTHRU: one of them, once, in one specification of DO")
          p = p + 1
          sp~thruE = self~expression
          sp~down = (word == "DOWNTHRU")
        end
        when self~isId("WHILE") then do
          p = p + 1
          self~needOp("(")
          sp~whileE = self~expression
          self~needOp(")")
        end
        when self~isId("UNTIL") then do
          p = p + 1
          self~needOp("(")
          sp~untilE = self~expression
          self~needOp(")")
        end
        otherwise leave
      end
    end
    ways = (sp~toE \== .nil | sp~byE \== .nil) + (sp~repeatE \== .nil) + (sp~thruE \== .nil)
    if ways > 1 then self~fail("one specification of DO moves its variable in one way: TO with BY, or REPEAT, or UPTHRU, or DOWNTHRU")
    specs~append(sp)
    if \self~isOp(",") then leave
    p = p + 1
  end
  return specs

::method doStmt
  expose kinds texts p
  use arg labels
  p = p + 1
  if self~isOp(";") then do
    n = self~node("GROUP")
    p = p + 1
    n~body = self~body(labels, n)
    return n
  end
  n = self~node("LOOP")
  nextParen = (kinds[p + 1] == "OP" & texts[p + 1] == "(")
  select
    when (self~isId("WHILE") | self~isId("UNTIL")) & nextParen then do
      do while self~isId("WHILE") | self~isId("UNTIL")
        w = texts[p]
        p = p + 1
        self~needOp("(")
        e = self~expression
        self~needOp(")")
        if w == "WHILE" then n~whileE = e
        else n~untilE = e
      end
    end
    when (self~isId("FOREVER") | self~isId("LOOP")) & kinds[p + 1] == "OP" & texts[p + 1] == ";" then do
      n~forever = 1
      p = p + 1
    end
    otherwise
      n~var = self~reference
      self~needOp("=")
      n~specs = self~loopSpecs
  end
  self~needOp(";")
  n~body = self~body(labels, n)
  return n

::method selectStmt
  expose kinds texts p endLabel closing
  use arg labels
  n = self~node("SELECT")
  p = p + 1
  if self~isOp("(") then do
    p = p + 1
    n~expr = self~expression
    self~needOp(")")
  end
  self~needOp(";")
  n~whens = .array~new
  do forever
    select
      when self~isId("WHEN") then do
        if n~other \== .nil then self~fail("WHEN after OTHERWISE: OTHERWISE is the last clause of a SELECT")
        w = .directory~new
        p = p + 1
        self~needOp("(")
        w~exprs = .array~new
        do forever
          w~exprs~append(self~expression)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(")")
        w~body = self~unit
        n~whens~append(w)
      end
      when self~isId("OTHERWISE") | self~isId("OTHER") then do
        if n~other \== .nil then self~fail("a SELECT has one OTHERWISE, and a second one is found")
        p = p + 1
        n~other = self~unit
      end
      when self~isId("END") then do
        p = p + 1
        if kinds[p] == "ID" then do
          if \labels~hasItem(texts[p]) then closing = texts[p]
          p = p + 1
        end
        self~needOp(";")
        leave
      end
      when self~isOp(";") then p = p + 1
      otherwise self~fail("inside SELECT only WHEN, OTHERWISE and END can stand; found '"texts[p]"'")
    end
    if closing \== "" then leave
  end
  return n

/* a parameter list or OPTIONS that is skipped: BYVALUE in it would be lost */
::method skipNoByValue
  expose kinds texts p
  if \self~isOp("(") then return
  q = self~matchParen(p)
  do i = p to q
    if kinds[i] == "ID" & texts[i] == "BYVALUE" then self~failByValue
  end
  p = q + 1

::method failByValue
  self~fail("BYVALUE is honoured on the parameter's own declaration only: here it would be passed over, and the caller's variable would change")

::method skipParens
  expose p
  if self~isOp("(") then p = self~matchParen(p) + 1

/* F: PROCEDURE(X) FIXED BINARY(31) RECURSIVE;  PL/I (F) writes the attributes of the value without */
/* RETURNS, and in any order with the options (C28-8201, PROCEDURE statement). w is read already.    */
::method bareReturns
  expose kinds texts lines p dialect
  use arg n, w
  known = "FIXED FLOAT REAL COMPLEX CPLX DECIMAL DEC BINARY BIN CHARACTER CHAR BIT PICTURE PIC POINTER PTR OFFSET VARYING VAR AREA"
  if known~wordPos(w) = 0 then return .false
  if dialect \== .nil then if dialect~name \== "f" then self~fail("'"w"' stands bare in the PROCEDURE or ENTRY statement: PL/I (F) has it that way; here the attributes of the value are written RETURNS("w "...)")
  if n~returns \== .nil then self~fail("the attributes of the value are given twice, the second time by" w)
  p = p - 1
  deep = 0
  do q = p while \(deep = 0 & kinds[q] == "OP" & texts[q] == ";")
    if kinds[q] == "OP" then do
      if texts[q] == "(" then deep = deep + 1
      if texts[q] == ")" then deep = deep - 1
    end
    if deep = 0 & q > p & kinds[q] == "ID" then if "RECURSIVE OPTIONS RETURNS ORDER REORDER"~wordPos(texts[q]) > 0 then leave
  end
  /* a ; stands there while they are read */
  kinds~insert("OP", q - 1)
  texts~insert(";", q - 1)
  lines~insert(lines[p], q - 1)
  n~returns = self~attributes
  do at over n~returns~words~makeArray(" ")
    if known~wordPos(at) = 0 then self~fail("'"at"' is not an attribute of a returned value")
  end
  if p \= q then self~fail("'"texts[p]"' is not an attribute of a returned value")
  kinds~delete(q)
  texts~delete(q)
  lines~delete(q)
  return .true

::method procStmt
  expose kinds texts p
  use arg labels
  n = self~node("PROC")
  if labels~items = 0 then self~fail("a PROCEDURE statement must have a label: that is the name of the procedure")
  p = p + 1
  n~names = labels
  n~params = .array~new
  n~main = 0
  if self~isOp("(") then do
    p = p + 1
    do while \self~isOp(")")
      n~params~append(self~needId)
      if self~isOp(",") then p = p + 1
    end
    p = p + 1
  end
  do while \self~isOp(";")
    w = self~needId
    select
      when w == "OPTIONS" then do
        q = self~matchParen(p)
        do i = p to q
          if kinds[i] == "ID" & texts[i] == "MAIN" then n~main = 1
          if kinds[i] == "ID" & texts[i] == "BYVALUE" then n~allByValue = 1
        end
        p = q + 1
      end
      when w == "RETURNS" then do
        self~needOp("(")
        n~returns = self~attributes
        self~needOp(")")
      end
      when w == "RECURSIVE" then n~recursive = 1
      when w == "REENTRANT" & self~dialect~subsetG then nop        -- AS/400 PL/I has it beside OPTIONS
      when "REORDER ORDER EXTERNAL EXT INTERNAL SCOPE NOCHARGRAPHIC CHARGRAPHIC IRREDUCIBLE REDUCIBLE"~wordPos(w) > 0 then self~skipParens
      when self~bareReturns(n, w) then nop
      otherwise self~fail("'"w"' is not an option of the PROCEDURE statement that this interpreter knows")
    end
  end
  p = p + 1
  n~body = self~blockBody(labels, n~params, n)
  n~defaultScope = self~lastScope
  return n

/* name: PACKAGE EXPORTS(...); declarations and procedures; END (LR, Packages) */
::method packageStmt
  expose kinds texts p dialect
  use arg labels
  if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("PACKAGE is not in the language of this flavour")
  n = self~node("PACKAGE")
  if labels~items \= 1 then self~fail("a PACKAGE statement must have one label: that is the name of the package")
  p = p + 1
  n~names = labels
  n~procedures = .array~new
  exports = .nil
  do while \self~isOp(";")
    w = self~needId
    select
      when w == "EXPORTS" then do
        self~needOp("(")
        if self~isOp("*") then p = p + 1
        else do
          exports = .array~new
          do forever
            exports~append(self~needId)
            if self~isId("EXTERNAL") | self~isId("EXT") then do
              p = p + 1
              self~skipParens
            end
            if \self~isOp(",") then leave
            p = p + 1
          end
        end
        self~needOp(")")
      end
      when w == "RESERVES" then self~fail("RESERVES of a PACKAGE is not supported")
      when w == "OPTIONS" then self~skipNoByValue
      otherwise self~fail("'"w"' is not an option of the PACKAGE statement")
    end
  end
  p = p + 1
  n~body = .array~new
  do s over self~blockBody(labels, , n)
    select
      when s~kind == "PROC" then do
        n~procedures~append(s)
        n~body~append(s)
      end
      when s~kind == "DCL" | s~kind == "DEFINE" then n~body~append(s)
      when s~kind == "NULL" then nop
      otherwise self~failAt(s~line, "a PACKAGE holds declarations, DEFAULT statements and procedures; this statement stands outside every PROCEDURE of it")
    end
  end
  if exports \== .nil then do x over exports
    found = .false
    do pr over n~procedures
      if pr~names~hasItem(x) then found = .true
    end
    if \found then self~failAt(n~line, "EXPORTS names" x", which is no procedure of the PACKAGE at its first level")
  end
  n~exports = exports
  return n

/* the body of a block: the types that it defines end with it */
::method blockBody
  use arg labels, params = (.array~new), opener = .nil
  self~typeScopes~append(.directory~new)
  sc = .directory~new
  sc~rules = .array~new
  sc~decls = .array~new
  sc~parms = .directory~new
  sc~up = .nil
  if self~openScopes~items > 0 then sc~up = self~openScopes~lastItem
  self~openScopes~append(sc)
  self~allScopes~append(sc)
  do pn over params
    sc~parms[pn] = 1
  end
  list = self~body(labels, opener)
  self~typeScopes~delete(self~typeScopes~items)
  self~openScopes~delete(self~openScopes~items)
  self~lastScope = sc
  return list

/* the type of a name, innermost block first; .nil when there is none */
::method typeNamed
  use arg name
  do i = self~typeScopes~items to 1 by -1
    t = self~typeScopes[i][name]
    if t \== .nil then return t
  end
  return .nil

/* DEFINE ALIAS name attributes;  DEFINE ORDINAL name (member VALUE(n), ...); */
/* XDEFINE does nothing when the block has that name for the same kind.       */
::method checkMembers
  use arg name, kids
  seen = .directory~new
  do k over kids
    if k~name \== "*" then do
      if seen~hasIndex(k~name) then self~failAt(k~line, "DEFINE STRUCTURE" name": the member" k~name "is there twice")
      seen[k~name] = 1
    end
    do key over "STG EXT DEFREF LIKE VALUEE BYVALUE GENERIC COND BUILTIN BASEDREF RETURNS ISENTRY FILE LBL LENSTAR OPTIONAL NONASSIGN PARM AREAATTR OFFSETATTR"~makeArray(" ")
      if k~hasIndex(key) then self~failAt(k~line, "DEFINE STRUCTURE" name", member" k~name": only data attributes and INITIAL are supported there")
    end
    if k~kids \== .nil & k~structType == .nil then self~checkMembers(name, k~kids)
  end

::method defineStmt
  expose kinds texts p dialect lines
  word = texts[p]
  if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail(word "is not in the language of this flavour")
  n = self~node("DEFINE")
  p = p + 1
  what = self~needId
  if what == "STRUCT" then what = "STRUCTURE"
  if what \== "ALIAS" & what \== "ORDINAL" & what \== "STRUCTURE" then self~fail(word what "is not supported")
  if what == "STRUCTURE" then do
    if kinds[p] \== "NUM" then self~fail("DEFINE STRUCTURE begins with the level 1")
    if texts[p] \= 1 then self~fail("DEFINE STRUCTURE begins with the level 1")
    p = p + 1
  end
  name = self~needId
  if self~isOp(".") then self~fail("a type name of several parts is not supported")
  here = self~typeScopes[self~typeScopes~items]
  old = here[name]
  skip = .false
  if old \== .nil then do
    was = "ALIAS"
    if old~isA(.PlOrdinalSet) then was = "ORDINAL"
    if old~isA(.PlStructType) then was = "STRUCTURE"
    same = (was == what)
    if same then if what == "STRUCTURE" then if old~kids == .nil then old = .nil
  end
  if old \== .nil then do
    if word \== "XDEFINE" | \same then self~fail("the type" name "is defined twice in this block")
    skip = .true
  end
  if what == "ALIAS" then do
    a = self~attributes
    do key over "STG INITLIST EXT DIMS DEFREF LIKE VALUEE BYVALUE GENERIC COND BUILTIN BASEDREF RETURNS ISENTRY FILE LENSTAR OPTIONAL NONASSIGN"~makeArray(" ")
      if a~hasIndex(key) then self~fail("DEFINE ALIAS" name": an alias stands for data attributes with their lengths, and for nothing else")
    end
    if a~items = 0 then self~fail("DEFINE ALIAS" name "needs attributes")
    self~needOp(";")
    if \skip then here[name] = a
    a~name = name
    n~freeze = .array~of(a~copy)
    a~remove("NAME")
    return n
  end
  if what == "STRUCTURE" then do
    /* the type is known from its name on: a member can be a HANDLE to it. One */
    /* without members is unspecified, and a later DEFINE gives it its members */
    set = .PlStructType~new(name, self~typeCount + 1, .nil)
    self~typeCount = self~typeCount + 1
    set~line = n~line
    if \skip then do
      if here[name] \== .nil then set = here[name]
      here[name] = set
    end
    if self~isOp(";") then do
      p = p + 1
      return n
    end
    flat = .array~new
    top = .directory~new
    if self~isId("UNION") | self~isId("CELL") then do
      p = p + 1
      top~unionAttr = 1
    end
    top~name = name
    top~level = 1
    top~line = lines[p]
    flat~append(top)
    do while self~isOp(",")
      p = p + 1
      self~dclItem(flat, .nil)
    end
    self~needOp(";")
    roots = self~buildTree(flat)
    if roots~items \= 1 then self~fail("DEFINE STRUCTURE" name": the members have levels above 1")
    if top~kids == .nil then self~fail("DEFINE STRUCTURE" name "has no members")
    self~checkMembers(name, top~kids)
    if \skip then do
      set~kids = top~kids
      if top~unionAttr == 1 then set~isUnion = 1
      n~freeze = top~kids
    end
    return n
  end
  self~typeCount = self~typeCount + 1
  set = .PlOrdinalSet~new(name, self~typeCount)
  set~line = lines[p]
  self~needOp("(")
  next = 0
  do forever
    m = self~needId
    if self~isId("VALUE") then do
      p = p + 1
      self~needOp("(")
      sign = 1
      if self~isOp("-") | self~isOp("+") then do
        if texts[p] == "-" then sign = -1
        p = p + 1
      end
      ok = (kinds[p] == "NUM")
      if ok then ok = texts[p]~datatype("W")
      if \ok then self~fail("the VALUE of the member" m "is a whole number written out")
      v = sign * texts[p]
      p = p + 1
      self~needOp(")")
      if set~names~items > 0 then if v < next then self~fail("the values of an ORDINAL increase:" m "has" v "and comes after" next - 1)
      next = v
    end
    if set~names~hasItem(m) then self~fail("the member" m "is there twice")
    set~add(m, next)
    next = next + 1
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(")")
  first = set~values[1]
  last = set~values[set~values~items]
  prec = 31
  signed = (first < 0)
  do while \self~isOp(";")
    w = self~needId
    select
      when w == "PRECISION" | w == "PREC" then do
        self~needOp("(")
        prec = texts[p]
        if \prec~datatype("W") then self~fail("PRECISION needs a whole number")
        p = p + 1
        self~needOp(")")
      end
      when w == "SIGNED" then signed = .true
      when w == "UNSIGNED" then do
        if first < 0 then self~fail("the ORDINAL" name "is UNSIGNED and has a member below zero")
      end
      otherwise self~fail("'"w"' is not an option of DEFINE ORDINAL")
    end
  end
  self~needOp(";")
  if prec < 1 | prec > 31 | max(last, -first) >= 2 ** prec then self~fail("the values of the ORDINAL" name "do not fit PRECISION("prec")")
  if \skip then do
    here[name] = set
    n~ordSet = set
  end
  return n

::method beginStmt
  expose p
  use arg labels
  n = self~node("BEGIN")
  p = p + 1
  do while \self~isOp(";")
    w = self~needId
    if "OPTIONS ORDER REORDER RECURSIVE NOCHARGRAPHIC CHARGRAPHIC"~wordPos(w) = 0 then self~fail("'"w"' is not an option of BEGIN")
    self~skipParens
  end
  p = p + 1
  n~body = self~blockBody(labels, , n)
  return n

::method condition
  expose p
  c = .directory~new
  c~name = self~condName(self~needId)
  c~arg = ""
  if c~name == "CHECK" & self~isOp("(") then do
    to = self~matchParen(p)
    c~names = self~checkNames(p + 1, to - 1)
    c~arg = c~names[1]~makeString("L", ".")
    p = to + 1
  end
  else if self~isOp("(") then do
    p = p + 1
    c~arg = self~needId
    self~needOp(")")
  end
  if "ANYCONDITION AREA ASSERTION ATTENTION CHECK CONDITION CONVERSION ENDFILE ENDPAGE ERROR FINISH FIXEDOVERFLOW INVALIDOP KEY NAME OVERFLOW PENDING RECORD SIZE STORAGE STRINGRANGE STRINGSIZE SUBSCRIPTRANGE TRANSMIT UNDEFINEDFILE UNDERFLOW ZERODIVIDE"~wordPos(c~name) = 0 then,
    self~fail("'"c~name"' is no condition" || plMeant(c~name, "AREA ATTENTION CONDITION CONVERSION ENDFILE ENDPAGE ERROR FINISH FIXEDOVERFLOW KEY NAME OVERFLOW RECORD SIZE STORAGE STRINGRANGE STRINGSIZE SUBSCRIPTRANGE TRANSMIT UNDEFINEDFILE UNDERFLOW ZERODIVIDE")". One of your own is written CONDITION(name)")
  needs = ""
  if "ENDFILE ENDPAGE KEY NAME PENDING RECORD TRANSMIT UNDEFINEDFILE"~wordPos(c~name) > 0 then needs = "a file"
  if c~name == "CONDITION" then needs = "a name of your own"
  if needs \== "" & c~arg == "" then self~fail(c~name "needs" needs "in parentheses:" c~name"(name)")
  c~key = c~name
  if c~arg \== "" then c~key = c~name":"c~arg
  return c

::method conditions
  expose p
  list = .array~new
  do forever
    list~append(self~condition)
    if \self~isOp(",") then leave
    p = p + 1
  end
  return list

::method onStmt
  expose kinds texts p
  n = self~node("ON")
  p = p + 1
  n~conds = self~conditions
  n~snap = 0
  n~system = 0
  if self~isId("SNAP") & \self~isAssign(p) then do
    n~snap = 1
    p = p + 1
  end
  if self~isId("SYSTEM") & kinds[p + 1] == "OP" & texts[p + 1] == ";" then do
    n~system = 1
    p = p + 2
  end
  else n~body = self~unit
  return n

/* ----------------------------------------------------------- stream I/O */
::method isDoSpec
  expose kinds texts
  use arg i
  j = self~matchParen(i)
  depth = 0
  do k = i + 1 to j - 1
    if kinds[k] == "OP" then do
      if texts[k] == "(" then depth = depth + 1
      else if texts[k] == ")" then depth = depth - 1
    end
    else if kinds[k] == "ID" & depth = 0 then if texts[k] == "DO" then do
      pk = kinds[k - 1]
      if pk == "ID" | pk == "NUM" | pk == "STR" | pk == "BIT" then return .true
      if pk == "OP" then if texts[k - 1] == ")" then return .true
    end
  end
  return .false

::method dataItem
  expose p
  if self~isOp("(") then if self~isDoSpec(p) then do
    n = self~node("DOLIST")
    p = p + 1
    n~list = .array~new
    do forever
      self~dataItems(n~list)
      if \self~isOp(",") then leave
      p = p + 1
    end
    if \self~isId("DO") then self~fail("DO is expected in the repetitive data list")
    p = p + 1
    n~var = self~reference
    self~needOp("=")
    n~specs = self~loopSpecs
    self~needOp(")")
    return n
  end
  return self~expression

::method dataList
  expose p
  self~needOp("(")
  list = .array~new
  do forever
    self~dataItems(list)
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(")")
  return list

/* one item, or a list in parentheses of its own: (('A', K) DO K = 1 TO 10) */
::method dataItems
  expose p lines
  use arg list
  if \self~isGroup(p) then do
    list~append(self~dataItem)
    return
  end
  self~preNotes~append(.array~of(lines[p], "a data list has a list in parentheses inside: the manual does not show that; the items are taken one after another", "LIST_IN_LIST"))
  list~appendAll(self~dataList)

::method isGroup
  expose kinds texts
  use arg i
  if \(kinds[i] == "OP" & texts[i] == "(") then return .false
  if self~isDoSpec(i) then return .false
  j = self~matchParen(i)
  /* what follows belongs to an expression */
  if \(kinds[j + 1] == "OP" & (texts[j + 1] == "," | texts[j + 1] == ")")) then if \(kinds[j + 1] == "ID" & texts[j + 1] == "DO") then return .false
  depth = 0
  do k = i + 1 to j - 1
    if kinds[k] \== "OP" then iterate
    if texts[k] == "(" then depth = depth + 1
    else if texts[k] == ")" then depth = depth - 1
    else if texts[k] == "," & depth = 0 then return .true
  end
  if kinds[i + 1] == "OP" & texts[i + 1] == "(" then if self~matchParen(i + 1) = j - 1 then return self~isDoSpec(i + 1) | self~isGroup(i + 1)
  return .false

::method formatList
  expose kinds texts p dialect
  self~needOp("(")
  list = .array~new
  do forever
    factor = .nil
    if kinds[p] == "NUM" then do
      factor = self~primary
    end
    else if self~isOp("(") then do
      p = p + 1
      factor = self~expression
      self~needOp(")")
    end
    if self~isOp("(") then do
      it = .directory~new
      it~f = "GROUP"
      it~n = factor
      it~list = self~formatList
    end
    else do
      it = .directory~new
      w = self~needId
      if w == "COL" then w = "COLUMN"
      if w == "B1" | w == "B4" then do
        /* SC09-1156 p. 11-32: B1 is B, B4 writes and reads hexadecimal digits */
        ok = .false
        if dialect \== .nil then ok = dialect~subsetG
        if \ok then self~fail("the format item" w "is one of AS/400 PL/I only")
        if w == "B1" then w = "B"
      end
      it~f = w
      select
        when w == "R" then do
          self~needOp("(")
          it~ref = self~reference
          self~needOp(")")
        end
        when w == "C" then do
          /* C(real item): one item for both parts of a COMPLEX value */
          inner = self~formatList
          ok = (inner~items = 1)
          if ok then ok = ("F E P"~wordPos(inner[1]~f) > 0)
          if \ok then self~fail("the C format item takes one real item, F, E or P. (The manual names a second one and says both that it is ignored and that it decides the sign.)")
          it~inner = inner[1]
        end
        when w == "P" then do
          if kinds[p] \== "STR" then self~fail("the P format item is followed by a picture in quotes")
          it~pic = texts[p]
          p = p + 1
        end
        when w == "L" | w == "V" then nop
        when "A B B4 F E X SKIP COLUMN PAGE LINE"~wordPos(w) > 0 then do
          if self~isOp("(") then do
            p = p + 1
            it~w = self~expression
            if self~isOp(",") then do
              p = p + 1
              it~d = self~expression
            end
            if self~isOp(",") then do
              p = p + 1
              it~s = self~expression
            end
            self~needOp(")")
            if "F E"~wordPos(w) = 0 then if it~d \== .nil | it~s \== .nil then self~fail("the format item" w "takes one value in the parentheses")
          end
        end
        otherwise self~fail("the format item" w "is not supported")
      end
      if "X COLUMN LINE"~wordPos(w) > 0 then if it~w == .nil then self~fail("the format item" w "needs a number, as in" w"(5)")
      if factor \== .nil then do
        g = .directory~new
        g~f = "GROUP"
        g~n = factor
        g~list = .array~of(it)
        it = g
      end
    end
    list~append(it)
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(")")
  return list

/* the 256 characters in the order of the machine */
::method machineChars
  all = xrange("00"x, "FF"x)
  if self~dialect == .nil then return all
  return self~dialect~fromStorage(all)

/* ASSERT TRUE(x) | FALSE(x) | COMPARE(a, b [, 'op']) | UNREACHABLE, each with TEXT(t) */
::method assertStmt
  expose texts p dialect
  if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("ASSERT is not in the language of this flavour")
  n = self~node("ASSERT")
  p = p + 1
  n~test = self~needId
  select
    when n~test == "TRUE" | n~test == "FALSE" then do
      self~needOp("(")
      n~lhs = self~expression
      self~needOp(")")
    end
    when n~test == "COMPARE" then do
      self~needOp("(")
      n~lhs = self~expression
      self~needOp(",")
      n~rhs = self~expression
      n~op = "EQ"
      if self~isOp(",") then do
        p = p + 1
        n~op = texts[p]~upper
        p = p + 1
        if "EQ LE LT GT GE NE"~wordPos(n~op) = 0 then self~fail("ASSERT COMPARE: the operator is 'EQ', 'NE', 'LT', 'LE', 'GT' or 'GE'")
      end
      self~needOp(")")
    end
    when n~test == "UNREACHABLE" then nop
    otherwise self~fail("ASSERT is followed by TRUE(...), FALSE(...), COMPARE(...) or UNREACHABLE")
  end
  if self~isId("TEXT") then do
    p = p + 1
    self~needOp("(")
    n~text = self~expression
    self~needOp(")")
  end
  self~needOp(";")
  return n

::method streamStmt
  expose kinds texts p dialect
  use arg kw
  n = self~node(kw)
  p = p + 1
  n~mode = ""
  n~specs = .array~new
  used = ""
  /* PUT ('X'); GET (A, B) SKIP; LIST is the default, and the data list stands right behind the keyword (LR) */
  plain = self~isOp("(")
  if plain & dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("a data list needs LIST, DATA or EDIT in front of it in this flavour")
  do while \self~isOp(";")
    if plain then w = "LIST"
    else do
      if self~isOp("(") then self~fail("a data list without LIST stands right behind" kw", before all options (LR, Data specification); write LIST in front of it")
      w = self~needId
    end
    plain = .false
    if "FILE STRING SKIP PAGE LINE COPY LIST DATA"~wordPos(w) > 0 then do
      if used~wordPos(w) > 0 then self~fail(w "is written twice in" kw)
      used = used w
      if used~wordPos("FILE") > 0 & used~wordPos("STRING") > 0 then self~fail(kw "has FILE or STRING, not both")
    end
    select
      when w == "FILE" then do
        self~needOp("(")
        n~file = self~reference
        self~needOp(")")
      end
      when w == "STRING" then do
        self~needOp("(")
        n~stringE = self~expression
        self~needOp(")")
      end
      when w == "SKIP" then do
        n~skipE = 1
        if self~isOp("(") then do
          p = p + 1
          n~skipE = self~expression
          self~needOp(")")
        end
      end
      when w == "PAGE" then n~page = 1
      when w == "LINE" then do
        self~needOp("(")
        n~lineE = self~expression
        self~needOp(")")
      end
      when w == "COPY" & kw == "GET" then do
        n~copied = 1
        if self~isOp("(") then do
          p = p + 1
          if self~isId("FILE") then do
            p = p + 1
            self~needOp("(")
            n~copyFile = self~reference
            self~needOp(")")
          end
          else n~copyFile = self~reference
          self~needOp(")")
        end
      end
      when w == "LIST" then do
        n~mode = "LIST"
        sp = .directory~new
        sp~data = self~dataList
        n~specs~append(sp)
      end
      when w == "DATA" then do
        n~mode = "DATA"
        sp = .directory~new
        sp~data = .array~new
        if self~isOp("(") then sp~data = self~dataList
        n~specs~append(sp)
      end
      when w == "EDIT" then do
        n~mode = "EDIT"
        do while self~isOp("(")
          sp = .directory~new
          sp~data = self~dataList
          sp~fmt = self~formatList
          n~specs~append(sp)
        end
      end
      otherwise self~fail("'"w"' is not an option of" kw "that this interpreter knows")
    end
  end
  if n~stringE \== .nil then if n~page == 1 | n~lineE \== .nil | n~skipE \== .nil then,
    self~fail("PAGE, SKIP and LINE belong to a file:" kw "STRING takes none of them")
  p = p + 1
  return n

::method openStmt
  expose p
  use arg kw
  n = self~node(kw)
  p = p + 1
  n~files = .array~new
  cur = .nil
  do while \self~isOp(";")
    if self~isOp(",") then do
      /* the options of one file stand in any order, also before FILE: a comma ends them */
      if cur \== .nil then if cur~file == .nil & cur~every == .nil then self~fail("the options before the comma belong to no FILE(...)")
      cur = .nil
      p = p + 1
      iterate
    end
    w = self~needId
    if cur \== .nil & w == "FILE" then if cur~file \== .nil | cur~every \== .nil then self~fail("a comma stands between two files of" kw)
    if cur == .nil & w \== "FILE" then do
      cur = .directory~new
      cur~attrs = ""
      n~files~append(cur)
    end
    select
      when w == "FILE" then do
        fresh = (cur == .nil)
        if fresh then do
          cur = .directory~new
          cur~attrs = ""
          n~files~append(cur)
        end
        self~needOp("(")
        if kw == "CLOSE" & self~isOp("*") then do
          cur~every = 1
          p = p + 1
        end
        else cur~file = self~reference
        self~needOp(")")
      end
      when w == "TITLE" | w == "LINESIZE" | w == "PAGESIZE" then do
        if kw == "CLOSE" then self~fail(w "is not an option of CLOSE")
        self~needOp("(")
        e = self~expression
        self~needOp(")")
        if w == "TITLE" then cur~title = e
        else if w == "LINESIZE" then cur~linesize = e
        else cur~pagesize = e
      end
      otherwise
        if kw == "CLOSE" then do
          /* what is to become of a tape (LEAVE, REREAD, UNLOAD) changes nothing here */
          if w \== "ENVIRONMENT" & w \== "ENV" then self~fail("'"w"' is not an option of CLOSE")
          self~skipParens
        end
        else do
          if w == "ENVIRONMENT" | w == "ENV" then self~fail("ENVIRONMENT belongs in the DECLARE of the file, not on OPEN")
          if "STREAM RECORD INPUT OUTPUT UPDATE SEQUENTIAL SEQL DIRECT KEYED PRINT BUFFERED BUF UNBUFFERED UNBUF BACKWARDS EXCLUSIVE EXCL"~wordPos(w) = 0 then,
            self~fail("'"w"' is not an option of OPEN that this interpreter knows")
          cur~attrs = cur~attrs w
        end
    end
  end
  if cur \== .nil then if cur~file == .nil & cur~every == .nil then self~fail(kw "names no FILE(...)")
  p = p + 1
  return n

/* EVENT(E) behind a record statement or DISPLAY ... REPLY */
::method eventOption
  expose dialect
  if dialect == .nil then other = .true
  else other = (dialect~name \== "f")
  if other then self~fail("the option EVENT belongs to PL/I (F) here")
  self~needOp("(")
  e = self~reference
  self~needOp(")")
  return e

::method recordStmt
  expose p texts dialect
  use arg kw
  n = self~node(kw)
  p = p + 1
  used = ""
  do while \self~isOp(";")
    w = self~needId
    if w == "OPTIONS" then do
      /* implementation-defined: kept as text and handed to the file host */
      q = self~matchParen(p)
      txt = ""
      do i = p + 1 to q - 1
        txt = txt texts[i]
      end
      n~options = txt~strip
      p = q + 1
      iterate
    end
    if w == "NOLOCK" & kw == "READ" then iterate
    select
      when kw == "READ" then may = "FILE INTO SET KEY KEYTO IGNORE"
      when kw == "WRITE" then may = "FILE FROM KEYFROM KEYTO"
      when kw == "REWRITE" then may = "FILE FROM KEY"
      otherwise may = "FILE KEY"
    end
    if w == "EVENT" then do
      n~event = self~eventOption
      iterate
    end
    if may~wordPos(w) = 0 then self~fail("'"w"' is not an option of" kw": it has" may~changeStr(" ", ", "))
    if used~wordPos(w) > 0 then self~fail(w "is written twice in" kw)
    used = used w
    self~needOp("(")
    select
      when w == "FILE" then n~file = self~reference
      when w == "INTO" | w == "FROM" then n~into = self~reference
      when w == "KEYFROM" & self~isOp("*") then do
        /* AS/400 PL/I: the key lies in the record already */
        if \self~dialect~readOptions then self~fail("KEYFROM(*) is AS/400 PL/I; here KEYFROM needs an expression")
        n~keyStar = 1
        p = p + 1
      end
      when w == "KEY" | w == "KEYFROM" then n~keyE = self~expression
      when w == "KEYTO" then n~keyTo = self~reference
      when w == "IGNORE" & kw == "READ" then n~ignore = self~expression
      when w == "SET" then do
        if kw \== "READ" then self~fail(kw "with SET is not supported; only READ ... SET (locate mode)")
        n~setRef = self~inContext(self~reference, "POINTER")
      end
      otherwise self~fail("'"w"' is not an option of" kw "that this interpreter knows")
    end
    self~needOp(")")
  end
  p = p + 1
  if n~file == .nil then self~fail(kw "needs FILE(...)")
  if kw == "READ" & n~ignore \== .nil then,
    if n~into \== .nil | n~setRef \== .nil | n~keyE \== .nil | n~keyTo \== .nil then self~fail("READ with IGNORE has no INTO, SET, KEY or KEYTO")
  if kw == "WRITE" & n~into == .nil then self~fail("WRITE needs FROM(...)")
  if kw == "WRITE" & n~keyTo \== .nil then self~fail("WRITE with KEYTO is not supported: it asks for the number that a relative data set gives the record")
  if n~into \== .nil & n~setRef \== .nil then self~fail("READ has INTO or SET, not both")
  if n~keyE \== .nil & n~keyTo \== .nil then self~fail("READ has KEY or KEYTO, not both")
  if n~into == .nil & n~setRef == .nil & (kw == "READ" | kw == "REWRITE") then do
    if n~keyE \== .nil | n~keyTo \== .nil then self~fail(kw "with KEY or KEYTO needs INTO(...), SET(...) or FROM(...)")
    if dialect \== .nil then if dialect~subsetG then self~fail(kw "with no INTO, SET or FROM is not in the language of this flavour")
  end
  return n

/* --------------------------------------------------------- declarations */
::method dclStmt
  expose p kinds
  n = self~node("DCL")
  p = p + 1
  flat = .array~new
  bare = .nil
  do forever
    alone = \self~isOp("(") & kinds[p] \== "NUM"
    self~dclItem(flat, .nil)
    /* DCL A, B FIXED; only B is FIXED */
    d = .nil
    if alone then d = flat~lastItem
    if d \== .nil then do
      w = d["WORDS"]
      if w == .nil then w = ""
      if w \== "" & bare \== .nil then do t over "FIXED FLOAT DECIMAL DEC BINARY BIN CHARACTER CHAR BIT PICTURE PIC POINTER PTR"~makeArray(" ")
        if w~wordPos(t) > 0 then bare~bareBefore = d~name
      end
      if w \== "" then d = .nil
    end
    bare = d
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(";")
  if self~openScopes~items > 0 then self~openScopes~lastItem~decls~appendAll(flat)
  n~decls = self~buildTree(flat)
  return n

::method dclItem
  expose kinds texts lines p
  use arg flat, level
  lvl = level
  if kinds[p] == "NUM" then do
    lvl = texts[p]
    p = p + 1
  end
  if self~isOp("(") then do
    p = p + 1
    sub = .array~new
    do forever
      if self~isOp("(") & self~plainEnds then self~fail("factored attributes inside factored attributes are not in this flavour (AS/400 manual p. 12-2): write one pair of parentheses")
      self~dclItem(sub, lvl)
      if \self~isOp(",") then leave
      p = p + 1
    end
    self~needOp(")")
    /* (R, S)(*) FLOAT: bounds written once for all the names in the parentheses */
    shared = .nil
    if self~isOp("(") then shared = self~bounds
    a = self~attributes
    if shared \== .nil then a~dims = shared
    do d over sub
      do key over a~allIndexes
        if key \== "WORDS" & \d~hasIndex(key) then d[key] = a[key]
      end
      if a~hasIndex("WORDS") then self~together(d, a~words)
      flat~append(d)
    end
    return
  end
  d = .directory~new
  d~line = lines[p]
  d~level = lvl
  if self~isOp("*") then do
    d~name = "*"
    p = p + 1
  end
  else d~name = self~needId
  if self~isOp("(") then d~dims = self~bounds
  a = self~attributes
  do key over a~allIndexes
    if \d~hasIndex(key) then d[key] = a[key]
  end
  d~remove("WORDS")
  if a~hasIndex("WORDS") then self~together(d, a~words)
  flat~append(d)

/* the attributes written for one name, those of its factors included, must */
/* go together: a compiler refuses FIXED CHARACTER, and so does this         */
::method together
  use arg d, words
  if d~hasIndex("WORDS") then words = d~words words
  d~words = words
  bad = plAttributeClash(words)
  if bad \== "" then self~failAt(d~line, "the attributes of" d~name "contradict one another:" bad)

/* expr REFER(member): the member of the structure that holds the bound or */
/* length once the storage is there. Its name, or .nil when none is written */
::method referOption
  expose kinds texts p
  if kinds[p] \== "ID" then return .nil
  if texts[p]~upper \== "REFER" then return .nil
  p = p + 1
  self~needOp("(")
  name = ""
  do while \self~isOp(")")
    if kinds[p] == "ID" then name = texts[p]~upper
    else if \self~isOp(".") then self~fail("REFER names a member of the same structure, without a pointer and without subscripts (LR, REFER option)")
    p = p + 1
  end
  self~needOp(")")
  if name == "" then self~fail("REFER needs the name of a member in its parentheses")
  return name

::method bounds
  expose p
  self~needOp("(")
  list = .array~new
  do forever
    b = .directory~new
    if self~isOp("*") then do
      b~star = 1
      p = p + 1
    end
    else do
      b~hi = self~expression
      if self~isOp(":") then do
        p = p + 1
        b~lo = b~hi
        b~hi = self~expression
      end
      b~refer = self~referOption
    end
    list~append(b)
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(")")
  return list

/* ENTRY(FIXED BIN(31), *, (3) CHAR(5)): what each argument is turned into. An item that says */
/* nothing that is compared, * or a structure, is .nil in the list                             */
::method descriptors
  expose kinds texts p
  use arg from, to
  list = .array~new
  p = from + 1
  if p = to then return list
  do while p < to
    d = .nil
    /* where this item ends */
    e = p
    depth = 0
    structure = (kinds[p] == "NUM")
    do while e < to
      if kinds[e] == "OP" then do
        if texts[e] == "(" then depth = depth + 1
        if texts[e] == ")" then depth = depth - 1
        if texts[e] == "," & depth = 0 then do
          if \structure then leave
          /* the members of a structure go on with a level number above 1 */
          if kinds[e + 1] \== "NUM" | texts[e + 1] = 1 then leave
        end
      end
      e = e + 1
    end
    if \structure & e > p & \self~isOp("*") then do
      dims = .nil
      if self~isOp("(") then dims = self~bounds
      d = .directory~new
      if p < e then d = self~attributes
      if dims \== .nil then d~dims = dims
      if p \= e then d = .nil
    end
    list~append(d)
    p = e + 1
  end
  return list

::method attributes
  expose kinds texts p dialect
  a = .directory~new
  do forever
    if self~isOp("(") then do
      if a~arith \== 1 | a~hasIndex("PREC") then leave
      p = p + 1
      if kinds[p] \== "NUM" then self~fail("a precision is a whole number written out, as in FIXED DECIMAL(7,2)")
      a~prec = texts[p]
      p = p + 1
      if self~isOp(",") then do
        p = p + 1
        sign = 1
        if self~isOp("-") then do
          sign = -1
          p = p + 1
        end
        if kinds[p] \== "NUM" then self~fail("a scale factor is a whole number written out")
        a~scaleQ = sign * texts[p]
        p = p + 1
      end
      self~needOp(")")
      iterate
    end
    if kinds[p] \== "ID" then leave
    w = texts[p]
    p = p + 1
    if a~hasIndex("WORDS") then a~words = a~words w
    else a~words = w
    select
      when w == "FIXED" | w == "FLOAT" then do
        a~scale = w
        a~arith = 1
      end
      when w == "BINARY" | w == "BIN" then do
        a~base = "BIN"
        a~arith = 1
      end
      when w == "DECIMAL" | w == "DEC" then do
        a~base = "DEC"
        a~arith = 1
      end
      when w == "REAL" then a~arith = 1
      when w == "PRECISION" | w == "PREC" then do
        if \self~isOp("(") then self~fail(w "is followed by the precision in parentheses")
        if a~hasIndex("PREC") then self~fail(w "gives a precision, and there is one already")
        a~arith = 1
      end
      when w == "COMPLEX" | w == "CPLX" then do
        if dialect \== .nil then if dialect~subsetG then self~fail("COMPLEX is not supported in this flavour")
        a~arith = 1
        a~cplx = 1
      end
      when w == "CHARACTER" | w == "CHAR" | w == "BIT" then do
        a~str = (w == "BIT")~?("BIT", "CHAR")
        if self~isOp("(") then do
          p = p + 1
          if self~isOp("*") then do
            a~lenStar = 1
            p = p + 1
          end
          else do
            a~lenE = self~expression
            a~lenRefer = self~referOption
          end
          self~needOp(")")
        end
      end
      when w == "VARYING" | w == "VAR" then a~varying = 1
      when w == "VARYING4" | w == "VAR4" | w == "VARYINGZ" | w == "VARZ" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the attribute" w "came with the later compilers; PL/I of this flavour has VARYING")
        a~varying = 1
        a~varKind = w~right(1)
      end
      when w == "NONVARYING" | w == "NONVAR" then a~nonvarying = 1
      when w == "PICTURE" | w == "PIC" then do
        if kinds[p] \== "STR" then self~fail("PICTURE is followed by the picture in quotes")
        a~pic = texts[p]
        p = p + 1
      end
      when w == "POINTER" | w == "PTR" then a~ptr = 1
      when w == "LABEL" then do
        a~lbl = 1
        /* LABEL(A, B): the labels it may hold, which told the compiler what to expect */
        from = p
        self~skipParens
        if p > from then do
          a~lblNames = ""
          do j = from + 1 to p - 2
            if kinds[j] == "ID" then a~lblNames = a~lblNames texts[j]
          end
        end
      end
      /* they told the optimizer how often a procedure must be called; nothing changes here */
      when "IRREDUCIBLE IRRED REDUCIBLE RED"~wordPos(w) > 0 then a~isEntry = 1
      when (w == "USES" | w == "SETS") & self~dialect~name == "f" then do
        a~isEntry = 1
        self~skipParens
      end
      when w == "ENTRY" then do
        a~isEntry = 1
        from = p
        self~skipNoByValue
        if p > from then do
          after = p
          a~descs = self~descriptors(from, after - 1)
          p = after
        end
      end
      when w == "RETURNS" then do
        self~needOp("(")
        a~returns = self~attributes
        self~needOp(")")
      end
      when w == "FILE" then a~file = 1
      when "STREAM RECORD INPUT OUTPUT UPDATE PRINT SEQUENTIAL SEQL DIRECT KEYED BUFFERED BUF UNBUFFERED UNBUF BACKWARDS EXCLUSIVE EXCL"~wordPos(w) > 0 then do
        a~file = 1
        if a~fileAttrs == .nil then a~fileAttrs = w
        else a~fileAttrs = a~fileAttrs w
      end
      when w == "ENVIRONMENT" | w == "ENV" then do
        a~file = 1
        if self~isOp("(") then do
          e = self~matchParen(p)
          a~env = ""
          do k = p + 1 to e - 1
            a~env = a~env texts[k]
          end
          a~env = a~env~strip
          /* REGIONAL(1): numbered regions. (2) and (3), with recorded keys, went with the old compilers */
          if a~env~upper~pos("REGIONAL") > 0 then do
            parse value a~env~upper~space(0) with "REGIONAL(" kindOf ")"
            if "1 2 3"~wordPos(kindOf) = 0 | kindOf == "" then self~fail("REGIONAL("kindOf") is not REGIONAL(1), (2) or (3)")
            if kindOf \== "1" & self~dialect~name \== "f" then self~fail("REGIONAL("kindOf") belongs to PL/I (F) and the compilers of its time; the manual of this one knows REGIONAL(1) only. The flavour f runs it")
          end
          p = e + 1
        end
      end
      when w == "OPTIONS" then self~skipNoByValue
      when w == "BUILTIN" then a~builtin = 1
      when w == "GENERIC" then do
        /* GENERIC(entry WHEN(descriptor, ...), ..., entry OTHERWISE): one name for several */
        /* procedures; the one whose descriptors fit the arguments is called                */
        self~needOp("(")
        choices = .array~new
        do forever
          if kinds[p] \== "ID" then self~fail("GENERIC needs the name of a procedure before WHEN")
          ch = .directory~new
          ch~procName = texts[p]
          p = p + 1
          if kinds[p] == "ID" & (texts[p] == "OTHERWISE" | texts[p] == "OTHER") then do
            ch~other = 1
            p = p + 1
          end
          else do
            if kinds[p] == "ID" & texts[p] \== "WHEN" & dialect~name == "f" then do
              /* PL/I (F): each member is declared here, GENERIC(A ENTRY(FIXED) RETURNS(FLOAT), ...) */
              own = self~attributes
              if own~isEntry \== 1 then self~fail("GENERIC:" ch~procName "needs the attribute ENTRY with the attributes of its parameters (C28-8201, GENERIC attribute)")
              ch~exact = own~descs
              if ch~exact == .nil then ch~exact = .array~new
              choices~append(ch)
              if \self~isOp(",") then leave
              p = p + 1
              iterate
            end
            if \(kinds[p] == "ID" & texts[p] == "WHEN") then self~fail("GENERIC:" ch~procName "needs WHEN(...) or OTHERWISE")
            p = p + 1
            self~needOp("(")
            ch~descs = .array~new
            words = ""
            depth = 0
            do forever
              if self~isOp(")") & depth = 0 then leave
              if self~isOp(",") & depth = 0 then do
                ch~descs~append(words~strip)
                words = ""
              end
              else if self~isOp("(") then depth = depth + 1
              else if self~isOp(")") then depth = depth - 1
              else if depth = 0 then words = words texts[p]
              p = p + 1
            end
            if words~strip \== "" | ch~descs~items > 0 then ch~descs~append(words~strip)
            p = p + 1
          end
          choices~append(ch)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(")")
        a~generic = choices
      end
      when w == "EXTERNAL" | w == "EXT" then do
        a~ext = 1
        /* EXTERNAL('name'): the name the system knows it by, which FETCH looks for */
        if self~isOp("(") & kinds[p + 1] == "STR" then a~extName = texts[p + 1]
        self~skipParens
      end
      when w == "STATIC" then a~stg = "STATIC"
      when w == "AUTOMATIC" | w == "AUTO" then a~stg = "AUTO"
      when w == "BASED" then do
        a~stg = "BASED"
        if self~isOp("(") then do
          p = p + 1
          a~basedRef = self~inContext(self~reference, "POINTER")
          self~needOp(")")
        end
      end
      when w == "CONTROLLED" | w == "CTL" then a~stg = "CTL"
      when w == "DEFINED" | w == "DEF" then do
        if self~isOp("(") then do
          p = p + 1
          self~isubOk = .true
          self~isubSeen = .false
          a~defRef = self~reference
          self~isubOk = .false
          if self~isubSeen then a~isub = 1
          self~needOp(")")
        end
        else do
          self~isubOk = .true
          self~isubSeen = .false
          a~defRef = self~reference
          self~isubOk = .false
          if self~isubSeen then a~isub = 1
        end
      end
      when w == "POSITION" | w == "POS" then do
        self~needOp("(")
        a~posE = self~expression
        self~needOp(")")
      end
      when (w == "INITIAL" | w == "INIT") & self~isId("CALL") then do
        /* INITIAL CALL S(...): a procedure gives the values when the storage is made */
        n = self~node("CALL")
        p = p + 1
        n~ref = self~reference
        a~initCall = n
      end
      when w == "INITIAL" | w == "INIT" then do
        if self~isId("TO") then self~fail("INITIAL TO is not supported")
        a~initList = self~initList
      end
      when w == "VALUELIST" | w == "VALUERANGE" then do
        self~needOp("(")
        list = .array~new
        do forever
          list~append(self~expression)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~needOp(")")
        if w == "VALUERANGE" & list~items \= 2 then self~fail("VALUERANGE takes two values, the least and the greatest")
        a[w] = list
      end
      when w == "VALUELISTFROM" & dialect~name \== "f" & \dialect~subsetG then do
        paren = self~isOp("(")
        if paren then p = p + 1
        a~valueFrom = self~reference
        if paren then self~needOp(")")
      end
      when w == "INDFOR" & dialect~name \== "f" & \dialect~subsetG then do
        a~like = self~reference
        a~indFor = 1
      end
      when (w == "STRUCTURE" | w == "STRUCT") & dialect~name \== "f" & \dialect~subsetG then a~structAttr = 1
      when w == "NOINIT" then a~noInit = 1
      when w == "NULLINIT" then a~nullInit = 1
      when w == "DIMENSION" | w == "DIM" then a~dims = self~bounds
      when w == "LIKE" then do
        a~like = self~reference
        do part over a~like~parts
          if part~args \== .nil then self~fail("LIKE names a structure and has no subscripts (LR, LIKE attribute): the dimensions of" part~name "are not taken over")
        end
      end
      when w == "CONDITION" | w == "COND" then a~cond = 1
      when w == "UNSIGNED" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("UNSIGNED is not in the language of this flavour")
        a~unsigned = 1
      end
      when w == "REFER" then self~fail("REFER (self-defining structures) is not supported")
      when w == "AREA" | w == "OFFSET" then do
        if dialect \== .nil then if dialect~subsetG then self~fail(w "is not supported in this flavour")
        if w == "AREA" then do
          a~areaAttr = 1
          if self~isOp("(") then do
            p = p + 1
            if self~isOp("*") then self~fail("AREA(*) is not supported: give the size")
            a~areaSize = self~expression
            self~needOp(")")
          end
        end
        else do
          a~offsetAttr = 1
          if self~isOp("(") then do
            p = p + 1
            a~areaRef = self~inContext(self~reference, "AREA")
            self~needOp(")")
          end
        end
      end
      when w == "TYPE" | w == "ORDINAL" then do
        /* the manual has TYPE POINT; TYPE (POINT) is written too */
        round = self~isOp("(")
        if round then p = p + 1
        name = self~needId
        if round then self~needOp(")")
        if self~isOp(".") then self~fail("a type name of several parts is not supported")
        t = self~typeNamed(name)
        if t == .nil then self~fail(w name": no DEFINE before this place makes that type")
        do key over "SCALE BASE STR PIC PTR ARITH ORDSET CPLX STRUCTTYPE"~makeArray(" ")
          if a~hasIndex(key) then self~fail(w name "stands beside another data attribute")
        end
        if t~isA(.PlOrdinalSet) then a~ordSet = t
        else if t~isA(.PlStructType) then do
          if w == "ORDINAL" then self~fail(name "is not an ORDINAL type")
          if t~kids == .nil then self~fail(w name":" name "is an unspecified structure: its members are not known here")
          a~structType = t
          if t~isUnion = 1 then a~unionAttr = 1
          a~kids = t~kids
        end
        else do
          if w == "ORDINAL" then if t~ordSet == .nil then self~fail(name "is not an ORDINAL type")
          do key over t~allIndexes
            a[key] = t[key]
          end
        end
        a~typedBy = a~copy
      end
      when w == "HANDLE" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the attribute HANDLE is not in the language of this flavour")
        if self~isOp("(") & kinds[p + 1] == "NUM" then do
          if texts[p + 1] = 64 then self~fail("HANDLE(64) is for the compiler option LP(64); this is the 32-bit language")
          if texts[p + 1] \= 32 then self~fail("HANDLE("texts[p + 1]"): 32 or 64 is the size of a handle")
          p = p + 2
          self~needOp(")")
        end
        round = self~isOp("(")
        if round then p = p + 1
        name = self~needId
        if round then self~needOp(")")
        if self~isOp(".") then self~fail("a type name of several parts is not supported")
        a~ptr = 1
        a~handleSet = self~structureNamed(name, "HANDLE" name, .false)
      end
      when w == "EVENT" & dialect~name == "f" then a~isEvent = 1
      when w == "TASK" | w == "EVENT" | w == "GRAPHIC" | w == "WIDECHAR" | w == "WCHAR" | w == "UCHAR" | w == "WIDEPIC" | w == "LOCATES" | w == "FORMAT" then,
        self~fail("the attribute" w "is not supported")
      when w == "UNION" | w == "CELL" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the attribute" w "is not in the language of this flavour")
        a~unionAttr = 1
      end
      when w == "VALUE" & \self~inDefault then do
        /* a named constant */
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("VALUE (a named constant) is not in the language of this flavour")
        self~needOp("(")
        a~valueE = self~expression
        self~needOp(")")
      end
      when w == "VALUE" & self~inDefault then do
        /* VALUE(FIXED BINARY(31), CHARACTER(8)): the precision or length for */
        /* what is given none; it gives no other attribute                    */
        self~needOp("(")
        list = .array~new
        self~inDefault = .false
        do forever
          one = self~attributes
          good = .false
          if one~str \== .nil then good = (one~lenE \== .nil & one~lenRefer == .nil & one~arith \== 1)
          else if one~scale \== .nil & one~base \== .nil then good = one~hasIndex("PREC")
          if good then if one~str \== .nil then good = (one~lenE~kind == "NUM")
          if \good then self~fail("in VALUE, give FIXED or FLOAT with BINARY or DECIMAL and a precision, or CHARACTER or BIT with a length written as a number; nothing else is known here")
          list~append(one)
          if \self~isOp(",") then leave
          p = p + 1
        end
        self~inDefault = .true
        self~needOp(")")
        a~values = list
      end
      when w == "VARIABLE" then a~variable = 1
      when w == "DATE" & dialect~name \== "f" & \dialect~subsetG then do
        /* DATE('pattern'): see PlDates in PlEngine; without a pattern it is YYMMDD */
        a~datePat = "YYMMDD"
        if self~isOp("(") then do
          p = p + 1
          if kinds[p] \== "STR" then self~fail("DATE(...) needs a pattern in quotes, as in DATE('YYYYMMDD')")
          a~datePat = texts[p]
          p = p + 1
          self~needOp(")")
        end
      end
      when "JSONNAME JSONOMIT XMLNAME XMLATTR XMLOMIT XMLCONTENT"~wordPos(w) > 0 & dialect~name \== "f" & \dialect~subsetG then do
        /* they say how JSONPUT, JSONGET and XMLCHAR write or expect the variable: see PlJson.cls */
        given = 1
        if w~right(4) == "NAME" then do
          self~needOp("(")
          if kinds[p] \== "STR" then self~fail(w "takes the name in quotes, as in" w"('a-name')")
          given = texts[p]
          p = p + 1
          self~needOp(")")
        end
        a[w] = given
      end
      when w == "DIMACROSS" & dialect~name \== "f" & \dialect~subsetG then do
        a~dimAcross = 1
        if self~isOp("(") then a~dims = self~bounds
      end
      when w == "ALIGNED" then a~aligned = 1
      when w == "UNALIGNED" | w == "UNAL" then a~unaligned = 1
      when w == "NONASSIGNABLE" | w == "NONASGN" then a~nonassign = 1
      when w == "INONLY" then a~nonassign = 1
      when w == "LIMITED" then a~isEntry = 1
      when w == "SUPPRESS" | w == "FORCE" | w == "RESERVED" then self~skipParens
      when w == "PARAMETER" | w == "PARM" then a~parm = 1
      when w == "OPTIONAL" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("OPTIONAL is not in the language of this flavour")
        a~optional = 1
      end
      when w == "BYVALUE" then a~byValue = 1
      when w == "BYADDR" then a~byAddr = 1
      when w == "HEXADEC" | w == "IEEE" then do
        if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail(w "is not in the language of this flavour")
        a~floatForm = w
      end
      when w == "BIGENDIAN" | w == "LITTLEENDIAN" then do
        high = .false
        if dialect \== .nil then high = (dialect~name \== "workstation")
        if (w == "BIGENDIAN") \== high then,
          self~fail(w "asks for a byte order that this flavour does not have, and it is not applied to one variable: its bytes would be stored the other way round")
      end
      when "ALIGNED UNALIGNED UNAL CONNECTED CONN NONCONNECTED SIGNED INTERNAL INT ASSIGNABLE ASGN INOUT OUTONLY ABNORMAL NORMAL BYADDR NATIVE"~wordPos(w) > 0 then nop
      otherwise
        self~fail("the attribute '"w"' is not known to this interpreter" || plMeant(w, "FIXED FLOAT BINARY BIN DECIMAL DEC CHARACTER CHAR BIT PICTURE PIC POINTER VARYING INITIAL INIT STATIC AUTOMATIC BASED CONTROLLED DEFINED EXTERNAL INTERNAL ENTRY FILE RECORD STREAM INPUT OUTPUT UPDATE PRINT LABEL ALIGNED UNALIGNED LIKE BUILTIN RETURNS CONDITION SEQUENTIAL DIRECT KEYED ENVIRONMENT UNSIGNED"))
    end
  end
  if a~floatForm \== .nil & a~scale == "FLOAT" then do
    /* they say nothing of a variable that is not FLOAT (LR, HEXADEC and IEEE) */
    own = "IEEE"
    if dialect \== .nil then if dialect~name == "enterprise-zos" then own = "HEXADEC"
    if a~floatForm \== own then self~fail(a~floatForm "asks for a form of FLOAT that this flavour does not have for one variable: here FLOAT is" own)
  end
  if a~posE \== .nil & a~defRef == .nil then self~fail("POSITION belongs to DEFINED: without it, it places nothing")
  if a~varKind \== .nil & a~str == "BIT" then do
    if a~varKind == "Z" then self~fail("VARYINGZ is not allowed with BIT strings (LR, VARYINGZ)")
    self~fail("BIT with VARYING4 is not supported; BIT with VARYING is")
  end
  /* a data attribute written after TYPE would quietly change the type */
  if a~typedBy \== .nil then do
    was = a~typedBy
    a~remove("TYPEDBY")
    do key over "SCALE BASE PREC SCALEQ STR LENE VARYING VARKIND PIC PTR CPLX UNSIGNED ORDSET STRUCTTYPE HANDLESET LBL ISENTRY FILE AREAATTR OFFSETATTR"~makeArray(" ")
      if a[key] \== was[key] then self~fail("a data attribute stands beside TYPE or ORDINAL, which gives them all")
    end
  end
  return a

::method initList
  expose kinds texts p dialect
  self~needOp("(")
  list = .array~new
  do forever
    it = .directory~new
    if self~isOp("*") then do
      it~star = 1
      p = p + 1
    end
    else if self~isOp("(") then do
      q = self~matchParen(p)
      nk = kinds[q + 1]
      nt = texts[q + 1]
      isFactor = .true
      if nk == "OP" then do
        if nt == "," | nt == ")" then isFactor = .false
        else if nt == "*" then do
          if kinds[q + 2] == "OP" & (texts[q + 2] == "," | texts[q + 2] == ")") then isFactor = .true
          else isFactor = .false
        end
        /* (5) -197 is five times -197: an expression stands in parentheses as a whole (LR, INITIAL) */
        else if (nt == "-" | nt == "+") & kinds[q + 2] == "NUM" then isFactor = .true
        else if nt \== "(" then isFactor = .false
      end
      /* (2)'AB' is one value, 'ABAB'; to give 'AB' twice one writes (2)(1)'AB' or (2)('AB') (LR, Initializing array variables) */
      else if (nk == "STR" | nk == "BIT") & kinds[p + 1] == "NUM" & q = p + 2 then do
        isFactor = .false
        it~repeated = texts[p + 1]
      end
      if isFactor then do
        p = p + 1
        /* (*) value: all the elements that are left */
        if self~isOp("*") then do
          if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("* as an iteration factor is not in the language of this flavour")
          it~toTheEnd = 1
          p = p + 1
        end
        else it~factor = self~expression
        self~needOp(")")
        /* (3)(1)'AB': the second factor repeats the string, not the item */
        strRep = .false
        if self~isOp("(") then do
          q2 = self~matchParen(p)
          if kinds[q2 + 1] == "STR" | kinds[q2 + 1] == "BIT" then strRep = .true
        end
        if self~isOp("(") & \strRep then it~sub = self~initList
        else do
          one = .directory~new
          if self~isOp("*") then do
            if it~toTheEnd == 1 then self~fail("INITIAL((*) *): one of the two * must be a value")
            one~star = 1
            p = p + 1
          end
          else one~expr = self~expression
          it~sub = .array~of(one)
        end
      end
      else it~expr = self~expression
    end
    else it~expr = self~expression
    list~append(it)
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(")")
  return list

::method buildTree
  use arg flat
  roots = .array~new
  stack = .array~new
  do d over flat
    if d~level == .nil | d~level = 1 then do
      roots~append(d)
      stack = .array~new
      if d~level \== .nil then stack~append(d)
      iterate
    end
    do while stack~items > 0
      if stack[stack~items]~level < d~level then leave
      stack~remove(stack~items)
    end
    if stack~items = 0 then self~failAt(d~line, "level" d~level d~name "has no level 1 above it")
    par = stack[stack~items]
    if par~structType \== .nil then self~failAt(d~line, par~name "has a structure TYPE and cannot have members of its own:" d~name)
    if par~kids == .nil then par~kids = .array~new
    par~kids~append(d)
    stack~append(d)
  end
  do d over flat
    if d~unionAttr == 1 then if d~kids == .nil then self~failAt(d~line, d~name "is a UNION and has no members")
    if d~structAttr == 1 then if d~kids == .nil & d~like == .nil then self~failAt(d~line, d~name "has the attribute STRUCTURE and no members")
    if d~dimAcross == 1 then do
      /* the dimension goes to the members, and the structure is no array */
      if d~kids == .nil then self~failAt(d~line, d~name "has DIMACROSS and is no structure (LR, DIMACROSS attribute)")
      if d~dims == .nil then self~failAt(d~line, d~name "has DIMACROSS and no bounds")
      do k over d~kids
        if k~dims \== .nil then self~failAt(k~line, k~name "has a dimension of its own, and" d~name "above it has DIMACROSS (LR, DIMACROSS attribute)")
        k~dims = d~dims
      end
      d~acrossDims = d~dims
      d~dims = .nil
    end
    self~checkPlace(d)
  end
  do d over roots
    if d~kids \== .nil then self~checkRefer(d, d, .set~new)
    d~remove("INITNAMES")
  end
  return roots

/* what an attribute may be given to: a structure has no type of its own, a member no storage class */
::method checkPlace
  use arg d
  if d~kids \== .nil & d~structType == .nil then do
    do key over .array~of("SCALE", "BASE", "PREC", "STR", "PIC", "PTR", "LBL", "AREAATTR", "OFFSETATTR", "ORDSET")
      if d~hasIndex(key) then if d[key] \== .nil then self~failAt(d~line, d~name "is a structure and has a data attribute: the attributes belong to its members")
    end
    if d~initList \== .nil then self~failAt(d~line, d~name "is a structure and has INITIAL: the values belong to its members")
    if d~like \== .nil then self~failAt(d~line, d~name "has LIKE and members of its own," d~kids[1]~name": no members can be added to those that LIKE gives (LR, LIKE attribute)")
    seen = .set~new
    do k over d~kids
      if k~name \== "*" then do
        if seen~hasIndex(k~name) then self~failAt(k~line, k~name "is twice a member of" d~name)
        seen~put(k~name)
      end
      if k~stg \== .nil then self~failAt(k~line, k~name "is a member of" d~name "and has a storage class: that belongs to the level 1 (LR, Storage classes)")
      if k~ext == 1 then self~failAt(k~line, k~name "is a member of" d~name "and is EXTERNAL: that belongs to the level 1")
      if k~defRef \== .nil then self~failAt(k~line, k~name "is a member of" d~name "and is DEFINED: only a level 1 can be")
    end
  end
  if d~initList \== .nil then do
    if d~areaAttr == 1 then do
      self~preNotes~append(.array~of(d~line, d~name "is an AREA and has INITIAL: that is passed over, and an AREA is empty at first (LR, INITIAL attribute)", "AREA_INITIAL"))
      d~initList = .nil
    end
  end
  if d~initList \== .nil then do
    if d~file == 1 then if d~variable \== 1 then self~failAt(d~line, d~name "is a FILE constant and has INITIAL")
    if d~defRef \== .nil then self~failAt(d~line, d~name "is DEFINED and has INITIAL: its storage is that of" d~defRef~parts[1]~name)
  end
  if d~initCall \== .nil then if d~stg == "STATIC" | d~ext == 1 then self~failAt(d~line, d~name "is STATIC and has INITIAL CALL: only AUTOMATIC and CONTROLLED variables can (LR, INITIAL attribute)")
  if d~file == 1 & d~variable == 1 & d~fileAttrs \== .nil then self~failAt(d~line, d~name "is a file variable and has" d~fileAttrs": these belong to the file constants that it takes (LR, File variable)")
  if d~scaleQ \== .nil then do
    if d~scale == "FLOAT" then self~failAt(d~line, d~name "is FLOAT and has a scale factor: FLOAT has a number of digits only")
    if d~scaleQ~dataType("W") then if d~scaleQ > 127 | d~scaleQ < -128 then self~failAt(d~line, d~name": a scale factor lies between -128 and 127, and" d~scaleQ "is given")
  end

/* REFER: in BASED storage, to a member that comes before, has no INITIAL and lies in no array */
::method checkRefer
  use arg root, d, before, inArray = .false
  if d~dims \== .nil then do b over d~dims
    if b~refer \== .nil then self~oneRefer(root, d, b~refer, before, inArray)
  end
  if d~lenRefer \== .nil then self~oneRefer(root, d, d~lenRefer, before, inArray)
  if d~kids \== .nil then do k over d~kids
    self~checkRefer(root, k, before, inArray | d~dims \== .nil)
  end
  else before~put(d~name)
  if d~initList \== .nil then root~initNames = (root~initNames == .nil)~?("", root~initNames) d~name

::method oneRefer
  use arg root, d, name, before, inArray
  if root~stg \== "BASED" then self~failAt(d~line, d~name": REFER belongs to structures that are BASED, and" root~name "is not (LR, REFER option)")
  if \before~hasIndex(name) then self~failAt(d~line, d~name": REFER("name") needs a member" name "that comes before" d~name "in the structure" root~name)
  if inArray then self~failAt(d~line, d~name "has REFER and lies in an array of structures: how the elements of one array could have different lengths is not said")
  if root~initNames \== .nil then if root~initNames~wordPos(name) > 0 then self~failAt(d~line, name "is named in REFER and has INITIAL (LR, INITIAL attribute): ALLOCATE gives it the value of the expression before REFER")

/* ---------------------------------------------------------- expressions */
::method expression
  expose texts p dialect
  l = self~andExpr
  do while self~isOp("|") | self~isOp("^")
    /* the infix not is the exclusive or; it has the priority of | */
    if texts[p] == "^" then if dialect \== .nil then if dialect~name == "f" | dialect~subsetG then self~fail("the exclusive or, a not between two operands, is not in the language of this flavour")
    n = self~node("BIN")
    n~op = texts[p]
    p = p + 1
    n~lhs = l
    n~rhs = self~andExpr
    l = n
  end
  return l

::method andExpr
  expose p
  l = self~cmpExpr
  do while self~isOp("&")
    n = self~node("BIN")
    p = p + 1
    n~op = "&"
    n~lhs = l
    n~rhs = self~cmpExpr
    l = n
  end
  return l

::method cmpExpr
  expose kinds texts p
  l = self~catExpr
  do while kinds[p] == "OP"
    t = texts[p]
    if "= ^= < > <= >= ^< ^>"~wordPos(t) = 0 then leave
    if t == "^<" then t = ">="
    else if t == "^>" then t = "<="
    n = self~node("BIN")
    p = p + 1
    if l~kind == "BIN" then if "= ^= < > <= >="~wordPos(l~op) > 0 then self~preNotes~append(.array~of(n~line, "a comparison" l~op "is itself compared by" t || ": the first gives '0'B or '1'B, and that is what is compared. 5 < X < 10 is true for every X, and A = B = C does not ask whether three are equal. Write two comparisons and &", "COMPARE_CHAIN"))
    n~op = t
    n~lhs = l
    n~rhs = self~catExpr
    if "< > <= >="~wordPos(t) > 0 then if \self~dialect~respectDate then if self~twoDigitYear(n~lhs) | self~twoDigitYear(n~rhs) then,
      self~yearNotes~append(.array~of(n~line, "DATE gives the year in two digits, and" t "compares it: 991231 is greater than 000101, so the answer is wrong between years of different centuries. DATETIME() has four digits, and so has DAYS with a window", "YEAR_OF_TWO_DIGITS"))
    l = n
  end
  return l

/* DATE, DATE() or the first characters of it */
::method twoDigitYear private
  use arg e
  if e~kind \== "REF" then return .false
  if e~ptr \== .nil then return .false
  if e~parts~items \= 1 then return .false
  r = e~parts[1]
  if r~name == "DATE" then return .true
  if r~name \== "SUBSTR" then return .false
  if r~args == .nil then return .false
  if r~args~items < 2 then return .false
  if r~args[2]~kind \== "NUM" then return .false
  if r~args[2]~val \= 1 then return .false
  return self~twoDigitYear(r~args[1])

::method catExpr
  expose p
  l = self~addExpr
  do while self~isOp("||")
    n = self~node("BIN")
    p = p + 1
    n~op = "||"
    n~lhs = l
    n~rhs = self~addExpr
    l = n
  end
  return l

::method addExpr
  expose texts p
  l = self~mulExpr
  do while self~isOp("+") | self~isOp("-")
    n = self~node("BIN")
    n~op = texts[p]
    p = p + 1
    n~lhs = l
    n~rhs = self~mulExpr
    l = n
  end
  return l

::method mulExpr
  expose texts p
  l = self~prefixExpr
  do while self~isOp("*") | self~isOp("/")
    n = self~node("BIN")
    n~op = texts[p]
    p = p + 1
    n~lhs = l
    n~rhs = self~prefixExpr
    l = n
  end
  return l

::method prefixExpr
  expose texts p
  if self~isOp("+") | self~isOp("-") | self~isOp("^") then do
    n = self~node("UN")
    n~op = texts[p]
    p = p + 1
    n~rhs = self~prefixExpr
    return n
  end
  l = self~primary
  if self~isOp("**") then do
    n = self~node("BIN")
    p = p + 1
    n~op = "**"
    n~lhs = l
    n~rhs = self~prefixExpr
    return n
  end
  return l

::method primary
  expose kinds texts p dialect
  k = kinds[p]
  t = texts[p]
  select
    when k == "NUM" & t~right(1) == "I" then do
      /* an imaginary constant: 27I */
      if dialect \== .nil then if dialect~subsetG then self~fail("COMPLEX and imaginary constants are not supported in this flavour")
      n = self~node("IMAG")
      p = p + 1
      self~numConst(n, t~left(t~length - 1))
      return n
    end
    when k == "NUM" & t~datatype("W") & kinds[p + 1] == "ID" & texts[p + 1] == "SUB" then do
      /* 1SUB, 2SUB: the subscript of the defined array (LR, iSUB defining) */
      if self~isubOk \== .true then self~fail(t"SUB stands only in the subscripts of the array that DEFINED names")
      n = self~node("ISUB")
      n~val = t / 1
      p = p + 2
      self~isubSeen = .true
      return n
    end
    when k == "NUM" then do
      n = self~node("NUM")
      p = p + 1
      self~numConst(n, t)
      if n~scale == "FLOAT" & dialect \== .nil then if n~val~abs > dialect~floatMax then self~fail("the constant" t "is larger than any FLOAT number of this flavour, about" dialect~floatMax)
      return n
    end
    when k == "STR" then do
      n = self~node("STR")
      p = p + 1
      n~val = t
      return n
    end
    when k == "BIT" then do
      n = self~node("BITC")
      p = p + 1
      n~val = t
      return n
    end
    when k == "OP" & t == "(" then do
      p = p + 1
      e = self~expression
      self~needOp(")")
      if (kinds[p] == "STR" | kinds[p] == "BIT") & e~kind == "NUM" then do
        if \e~val~datatype("W") then self~fail("a repetition factor is a whole number")
        if e~val * texts[p]~length > 32767 then self~fail("the constant would be" (e~val * texts[p]~length) "long: 32767 is the most for a string (LR, limits)")
        n = self~node((kinds[p] == "STR")~?("STR", "BITC"))
        n~val = texts[p]~copies(e~val)
        p = p + 1
        return n
      end
      n = self~node("PAREN")
      n~rhs = e
      return n
    end
    when k == "ID" & t == "VALUE" & texts[p + 1] == "(" & texts[p + 2] == ":" & kinds[p + 2] == "OP" then do
      n = self~node("TVAL")
      p = p + 3
      name = self~needId
      set = self~structureNamed(name, "VALUE(:"name":)")
      self~needOp(":")
      self~needOp(")")
      n~structType = set
      return n
    end
    when k == "ID" & "NEW SIZE BIND CAST RESPEC"~wordPos(t) > 0 & texts[p + 1] == "(" & texts[p + 2] == ":" & kinds[p + 2] == "OP" then return self~typeFunction(t)
    when k == "ID" & (t == "FIRST" | t == "LAST") & texts[p + 1] == "(" & texts[p + 2] == ":" & kinds[p + 2] == "OP" then do
      /* the type functions FIRST(:t:) and LAST(:t:) */
      n = self~node("ORDC")
      p = p + 3
      name = self~needId
      set = self~typeNamed(name)
      if set \== .nil then do
        if set~isA(.PlStructType) then set = .nil
        else if \set~isA(.PlOrdinalSet) then set = set~ordSet
      end
      if set == .nil then self~fail(t"(:"name":):" name "is not an ORDINAL type defined before this place")
      self~needOp(":")
      self~needOp(")")
      n~ordSet = set
      n~val = set~values[(t == "FIRST")~?(1, set~values~items)]
      return n
    end
    when k == "ID" then return self~reference
    otherwise self~fail("a value is expected here, but '"t"' is found")
  end

::method numConst
  expose dialect
  use arg n, t
  if t~left(1) == "'" then do
    /* 'FF'XN and 'FF'XU: a FIXED BINARY constant in hexadecimal digits */
    parse var t "'" hex "'" sfx
    long = (hex~length > 8)
    n~val = hex~x2d
    n~scale = "FIXED"
    n~base = "BIN"
    n~q = 0
    n~p = (long)~?(63, 31)
    if sfx == "XU" then do
      n~p = n~p + 1
      n~unsigned = 1
    end
    else if n~val >= 2 ** n~p then n~val = n~val - 2 ** (n~p + 1)
    return
  end
  c = plNumber(t, (dialect == .nil)~?(18, (dialect~name == "enterprise-zos")~?(33, 18)))
  if c == .nil then self~fail("'"t"' is no number")
  if c[3] == "BIN" then if dialect \== .nil then if dialect~subsetG then,
    self~fail("'"t"': AS/400 PL/I has no FIXED or FLOAT BINARY constants (manual p. 12-12 and 12-14). Write the value in decimal")
  n~val = c[1]
  n~scale = c[2]
  n~base = c[3]
  n~p = c[4]
  n~q = c[5]

::method argList
  expose p
  use arg of = ""
  self~needOp("(")
  list = .array~new
  if self~isOp(")") then do
    p = p + 1
    return list
  end
  do forever
    if self~isOp("*") then do
      list~append(self~node("STAR"))
      p = p + 1
    end
    /* MEMREPLACE(..., , 0): a place in the middle left empty, as the manual shows it */
    else if self~isOp(",") & of == "MEMREPLACE" then list~append(self~node("STAR"))
    else list~append(self~expression)
    if \self~isOp(",") then leave
    p = p + 1
  end
  self~needOp(")")
  return list

::method reference
  expose kinds texts p
  n = self~node("REF")
  parts = .array~new
  do forever
    part = .directory~new
    part~name = self~needId
    if self~isOp("(") then part~args = self~argList(part~name)
    parts~append(part)
    if self~isOp(".") & kinds[p + 1] == "ID" then do
      p = p + 1
      iterate
    end
    leave
  end
  n~parts = parts
  /* OPS(I)(A, B): an element of an array of entry variables, called with arguments */
  if self~isOp("(") then if parts[parts~items]~args \== .nil then n~callArgs = self~argList
  if self~isOp("->") | self~isOp("=>") then return self~located(n)
  return n

/* A name that stands where only a pointer or an area can: if no DECLARE has it, it is one */
/* (LR, Implicit declaration: contextual declarations)                                    */
::method inContext
  use arg r, what
  if r~kind == "REF" then if r~parts~items = 1 & r~ptr == .nil then if r~parts[1]~args == .nil then self~contexts[r~parts[1]~name] = what
  return r

/* what stands after P -> or after H =>, which follows a HANDLE to a member of its type */
::method located
  expose texts p
  use arg n
  byHandle = (texts[p] == "=>")
  if \byHandle then self~inContext(n, "POINTER")
  p = p + 1
  inner = self~reference
  t = inner
  do while t~ptr \== .nil
    t = t~ptr
  end
  t~ptr = n
  if byHandle then t~handle = 1
  return inner

/* a structure type by its name, for HANDLE and the type functions; whole: with its members known */
::method structureNamed
  use arg name, who, whole = .true
  set = self~typeNamed(name)
  if set \== .nil then do
    if set~isA(.PlOrdinalSet) then set = .nil
    else if \set~isA(.PlStructType) then set = set~structType
  end
  if set == .nil then self~fail(who":" name "is not a structure type defined before this place")
  if whole then if set~kids == .nil then self~fail(who":" name "is an unspecified structure: its members are not known here")
  return set

/* the type functions NEW(:t:), SIZE(:t:), BIND(:t, pointer:) and CAST(:t, x:) */
::method typeFunction
  expose texts p dialect
  use arg t
  n = self~node("TYPEF")
  n~name = t
  p = p + 3
  name = self~needId
  if self~isOp(".") then self~fail("a type name of several parts is not supported")
  who = t"(:"name":)"
  if t == "CAST" | t == "RESPEC" then do
    if t == "RESPEC" then self~fail("RESPEC, which gives the bits of a value another type, is not supported")
    set = self~typeNamed(name)
    if set == .nil then self~fail(who":" name "is not a type defined before this place")
    if set~isA(.PlStructType) then self~fail(who":" name "is a structure type; CAST is for single values")
    n~toType = set
  end
  else n~structType = self~structureNamed(name, who, t \== "BIND")
  if t == "BIND" | t == "CAST" then do
    self~needOp(",")
    n~rhs = self~expression
  end
  self~needOp(":")
  self~needOp(")")
  if self~isOp("=>") then return self~located(n)
  return n

/* two attributes in a list of keywords that cannot stand together, "" when all can */
::routine plAttributeClash public
  use arg words
  w = " "words" "
  do pair over .array~of("BINARY BIN", "DECIMAL DEC", "CHARACTER CHAR", "PICTURE PIC", "POINTER PTR", "AUTOMATIC AUTO", "CONTROLLED CTL", "DEFINED DEF", "UNALIGNED UNAL", "VARYING VAR",,
                         "NONVARYING NONVAR", "COMPLEX CPLX", "INTERNAL INT", "EXTERNAL EXT", "INITIAL INIT", "CONDITION COND", "ENVIRONMENT ENV")
    w = w~changeStr(" "pair~word(2)" ", " "pair~word(1)" ")~changeStr(" "pair~word(2)" ", " "pair~word(1)" ")
  end
  w = w~space
  do t over .array~of("INITIAL", "DEFINED", "PICTURE", "CHARACTER", "BIT", "BASED")
    if w~subWord(w~wordPos(t) + 1)~wordPos(t) > 0 & w~wordPos(t) > 0 then return t "twice"
  end
  /* one of each row */
  arith = "FIXED FLOAT BINARY DECIMAL REAL COMPLEX SIGNED UNSIGNED"
  do row over .array~of("FIXED FLOAT", "BINARY DECIMAL", "REAL COMPLEX", "SIGNED UNSIGNED", "STATIC AUTOMATIC BASED CONTROLLED DEFINED", "ALIGNED UNALIGNED", "VARYING NONVARYING", "INTERNAL EXTERNAL",,
                        "CHARACTER BIT PICTURE POINTER LABEL ENTRY FILE AREA OFFSET CONDITION BUILTIN GENERIC LIKE", "EXTERNAL AUTOMATIC BASED DEFINED")
    seen = ""
    do k over row~makeArray(" ")
      if w~wordPos(k) > 0 then do
        if seen \== "" & seen \== k then do
          if \(row~word(1) == "EXTERNAL" & seen \== "EXTERNAL") then return seen "and" k
        end
        if seen == "" then seen = k
      end
    end
  end
  do k over "CHARACTER BIT PICTURE POINTER LABEL ENTRY FILE AREA OFFSET CONDITION BUILTIN GENERIC LIKE"~makeArray(" ")
    if w~wordPos(k) = 0 then iterate
    do t over arith~makeArray(" ")
      if w~wordPos(t) > 0 & \(k == "PICTURE" & (t == "REAL" | t == "COMPLEX")) then return k "and" t
    end
    if k \== "CHARACTER" & k \== "BIT" then if w~wordPos("VARYING") > 0 then return k "and VARYING"
  end
  if w~wordPos("VARYING") > 0 then do t over arith~makeArray(" ")
    if w~wordPos(t) > 0 then return t "and VARYING"
  end
  if w~wordPos("DEFINED") > 0 & w~wordPos("INITIAL") > 0 then return "DEFINED and INITIAL"
  return ""

/* DEFAULT: complete the attributes of one declaration by the rules of its block. */
/* The innermost block with a rule for the name is the one that counts; its rules  */
/* are applied in order, and none takes an attribute away (LR, DEFAULT statement). */
::routine plApplyDefaults public
  use arg d, scope
  if d~defaulted == 1 then return d
  d~defaulted = 1
  name = d~name
  sc = scope
  hits = .array~new
  do while sc \== .nil
    do r over sc~rules
      hit = (r[1] == "*")
      if \hit then do w over r[1]~makeArray(" ")
        if name~left(w~length) == w then hit = .true
      end
      if hit then hits~append(r[2])
    end
    if hits~items > 0 then leave
    sc = sc~up
  end
  if hits~items = 0 then return d
  if d~builtin == 1 | d~generic \== .nil | d~cond == 1 | d~valueE \== .nil then return d
  /* the constants: an entry or a file that is not a variable */
  if (d~isEntry == 1 | d~file == 1) & d~variable \== 1 & d~stg == .nil & d~dims == .nil then return d
  isParm = .false
  if scope \== .nil then isParm = scope~parms~hasIndex(name)
  if d~parm == 1 then isParm = .true
  arithKeys = "SCALE BASE PREC SCALEQ ARITH CPLX UNSIGNED"
  do a over hits
    if a~hasIndex("VALUES") then do
      if d~valueRules == .nil then d~valueRules = .array~new
      d~valueRules~append(a~values)
    end
    /* data attributes: not for a structure, nor where LIKE or TYPE gives them */
    if d~kids == .nil & d~like == .nil & d~typedBy == .nil & d~ordSet == .nil then do
      other = (d~pic \== .nil | d~ptr == 1 | d~lbl == 1 | d~isEntry == 1 | d~file == 1 | d~areaAttr == 1 | d~offsetAttr == 1 | d~isEvent == 1)
      arith = .false
      do k over arithKeys~makeArray(" ")
        if d[k] \== .nil then arith = .true
      end
      select
        when other then nop
        when d~str \== .nil then do
          if a~varying == 1 & d~nonvarying \== 1 & d~varying == .nil then do
            d~varying = 1
            d~varKind = a~varKind
          end
        end
        when arith then do
          if d~base == .nil & a~base \== .nil then d~base = a~base
          if d~scale == .nil & a~scale \== .nil then d~scale = (d~scaleQ == .nil)~?(a~scale, "FIXED")
          if d~prec == .nil & a~prec \== .nil & d~base == a~base & d~scale == a~scale then do
            d~prec = a~prec
            if a~scaleQ \== .nil then d~scaleQ = a~scaleQ
          end
        end
        otherwise
          if a~str \== .nil then keys = "STR LENE LENSTAR LENREFER VARYING"
          else if a~pic \== .nil then keys = "PIC"
          else if a~ptr == 1 then keys = "PTR HANDLESET"
          else if a~isEvent == 1 then keys = "ISEVENT"
          else if a~lbl == 1 then keys = "LBL"
          else if a~areaAttr == 1 then keys = "AREAATTR AREASIZE"
          else if a~offsetAttr == 1 then keys = "OFFSETATTR AREAREF"
          else if a~isEntry == 1 then keys = "ISENTRY RETURNS VARIABLE"
          else if a~file == 1 then keys = "FILE VARIABLE"
          else keys = arithKeys
          do k over keys~makeArray(" ")
            if a[k] \== .nil then d[k] = a[k]
          end
      end
    end
    if d~aligned == .nil & d~unaligned == .nil then do
      if a~aligned == 1 then d~aligned = 1
      if a~unaligned == 1 then d~unaligned = 1
    end
    if d~level == .nil then level = 1
    else level = d~level
    if level = 1 & \isParm & d~stg == .nil & d~defRef == .nil then do
      if a~stg \== .nil & \(a~stg == "AUTO" & d~ext == 1) then do
        d~stg = a~stg
        if a~stg == "BASED" & d~basedRef == .nil then d~basedRef = a~basedRef
      end
    end
    if level = 1 & \isParm & a~ext == 1 & d~ext == .nil & d~stg \== "AUTO" & d~stg \== "BASED" & d~defRef == .nil then d~ext = 1
    if a~initList \== .nil & d~initList == .nil & d~kids == .nil & \isParm & d~defRef == .nil then d~initList = a~initList
    if a~nonassign == 1 then d~nonassign = 1
  end
  return d

/* ". Is X meant?" for a word that is nearly one of the list; otherwise "" */
::routine plMeant public
  use arg word, list
  if word~length < 3 then return ""
  if list~isA(.String) then list = list~makeArray(" ")
  do w over list
    if w == word | (w~length - word~length)~abs > 1 then iterate
    if plNear(word, w) then return ". Is" w "meant?"
  end
  return ""

/* one letter too many, one missing, one wrong, or two that changed places */
::routine plNear public
  use strict arg a, b
  do i = 1 to min(a~length, b~length) while a~subchar(i) == b~subchar(i)
  end
  ra = a~substr(i)
  rb = b~substr(i)
  if ra~substr(2) == rb~substr(2) | ra~substr(2) == rb | ra == rb~substr(2) then return .true
  if ra~length >= 2 & rb~length >= 2 then return ra~left(2)~reverse == rb~left(2) & ra~substr(3) == rb~substr(3)
  return .false
