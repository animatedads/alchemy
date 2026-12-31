/* MySQLText.cls - reads a MySQL statement into tokens and writes it in the engine's own words.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). msqlshim v0.22-dev5.
   The text of a program is read once, by MySQL's rules, and becomes a value. The engine never sees a backslash. */
::options digits 40

::class MySQLFault public
::attribute code get
::attribute state get
::attribute text get
::method init
  expose code state text
  use strict arg code, state, text
::method raise class
  use strict arg code, state, text
  raise syntax 93.900 array (self~new(code, state, text))
::method unsupported class
  use strict arg what
  self~raise(1235, "42000", "This version of msqlshim doesn't yet support '"what"'")
::method syntax class
  use strict arg near
  self~raise(1064, "42000", "You have an error in your SQL syntax near '"near~string~left(min(80, near~string~length))"'")
/* the fault in a condition object, or .nil */
::method of class
  use strict arg object
  a = object["ADDITIONAL"]
  if \a~isA(.array) then return .nil
  do x over a
    if x~isA(.MySQLFault) then return x
  end
  return .nil

/* kind: W word, Q quoted name, S string, N number, O operator, P parameter, U null */
::class MySQLToken public
::attribute kind
::attribute text
::attribute raw
::attribute spaced
::method init
  expose kind text raw spaced
  use strict arg kind, text, raw = (text), spaced = .true
::method is
  expose kind text
  use strict arg words
  if kind \== "W", kind \== "O" then return .false
  return words~translate~wordPos(text~translate) > 0
::method isName
  expose kind
  return kind == "W" | kind == "Q"
::method isValue
  expose kind
  return "SNU"~pos(kind) > 0
::method value
  expose kind text
  if kind == "U" then return .nil
  return text

::class MySQLText public
::constant WORDS "SELECT FROM WHERE GROUP ORDER BY HAVING LIMIT JOIN ON AND OR NOT NULL IN IS LIKE BETWEEN UNION SET VALUES INSERT UPDATE DELETE CREATE DROP TABLE AS DISTINCT CASE WHEN THEN ELSE END EXISTS PRIMARY UNIQUE FOREIGN REFERENCES INNER LEFT RIGHT FULL OUTER CROSS NATURAL WITH INTERSECT EXCEPT FETCH OFFSET ASC DESC ALL ANY"

::method tokens class
  use strict arg sql
  out = .array~new; i = 1; n = sql~length; spaced = .true
  letters = .MySQLText~letters
  do while i <= n
    c = sql~subChar(i); d = ""
    if i < n then d = sql~subChar(i + 1)
    select
      when " "~pos(c) > 0 | c == "09"x | c == "0a"x | c == "0d"x | c == "0b"x | c == "0c"x then do; spaced = .true; i += 1; iterate; end
      when c == "#" then do; i = self~lineEnd(sql, i); spaced = .true; iterate; end
      when c == "-", d == "-", (i + 2 > n | c2d(sql~substr(i + 2, 1)) <= 32) then do; i = self~lineEnd(sql, i); spaced = .true; iterate; end
      when c == "/", d == "*" then do
        e = sql~pos("*/", i + 2); spaced = .true
        /* text for MySQL alone is part of the statement: its marks go, its words stay */
        if sql~substr(i + 2, 1) == "!" then do
          i += 3; do while i <= n, sql~subChar(i)~datatype("W"); i += 1; end
          iterate
        end
        if e = 0 then .MySQLFault~syntax(sql~substr(i))
        i = e + 2; iterate
      end
      when c == "*", d == "/" then do; i += 2; spaced = .true; iterate; end
      when c == "'" | c == '"' then do
        s = self~quoted(sql, i, c); i = s[2]
        if out~items > 0, spaced, out~lastItem~kind == "S", out~lastItem~raw \== "X" then out~lastItem~text = out~lastItem~text || s[1]
        else out~append(.MySQLToken~new("S", s[1], s[1], spaced))
      end
      when c == "`" then do
        s = ""; j = i + 1
        do forever
          e = sql~pos("`", j); if e = 0 then .MySQLFault~syntax(sql~substr(i))
          s = s || sql~substr(j, e - j)
          if sql~substr(e + 1, 1) \== "`" then leave
          s = s || "`"; j = e + 2
        end
        i = e + 1; out~append(.MySQLToken~new("Q", s, s, spaced))
      end
      when (c == "x" | c == "X"), d == "'" then do
        e = sql~pos("'", i + 2); h = ""
        if e > 0 then h = sql~substr(i + 2, e - i - 2)
        if e = 0 | h~length // 2 = 1 | \h~datatype("X") then .MySQLFault~syntax(sql~substr(i))
        out~append(.MySQLToken~new("S", x2c(h), "X", spaced)); i = e + 1
      end
      when (c == "n" | c == "N"), d == "'" then do; i += 1; spaced = .true; iterate; end
      when c == "0", d == "x", sql~substr(i + 2, 1)~datatype("X") then do
        j = i + 2; do while j <= n, sql~subChar(j)~datatype("X"), sql~subChar(j) \== " "; j += 1; end
        out~append(.MySQLToken~new("S", x2c(sql~substr(i + 2, j - i - 2)), "X", spaced)); i = j
      end
      when c~datatype("W") | (c == "." & d~datatype("W") & \(out~items > 0 & \spaced & self~nameBefore(out))) then do
        j = i; do while j <= n, "0123456789"~pos(sql~subChar(j)) > 0; j += 1; end
        if sql~substr(j, 1) == "." then do; j += 1; do while j <= n, "0123456789"~pos(sql~subChar(j)) > 0; j += 1; end; end
        if "eE"~pos(sql~substr(j, 1)) > 0, j <= n then do
          k = j + 1; if "+-"~pos(sql~substr(k, 1)) > 0, k <= n then k += 1
          if sql~substr(k, 1)~datatype("W") then do; j = k; do while j <= n, "0123456789"~pos(sql~subChar(j)) > 0; j += 1; end; end
        end
        if j <= n, letters~pos(sql~subChar(j)) > 0 then do   /* a name such as 1abc */
          do while j <= n, letters~pos(sql~subChar(j)) > 0; j += 1; end
          out~append(.MySQLToken~new("W", sql~substr(i, j - i), sql~substr(i, j - i), spaced))
        end
        else out~append(.MySQLToken~new("N", sql~substr(i, j - i), sql~substr(i, j - i), spaced))
        i = j
      end
      when letters~pos(c) > 0 | c == "@" then do
        j = i; do while j <= n, (letters"@")~pos(sql~subChar(j)) > 0; j += 1; end
        if c == "@", sql~substr(j, 1) == "." then do   /* @@session.name */
          j += 1; do while j <= n, letters~pos(sql~subChar(j)) > 0; j += 1; end
        end
        w = sql~substr(i, j - i); i = j
        if w~left(1) == "_", sql~substr(j)~strip("L")~left(1) == "'", "_UTF8MB4 _UTF8 _LATIN1 _BINARY _ASCII"~wordPos(w~translate) > 0 then do; spaced = .true; iterate; end
        select
          when w~translate == "NULL" then out~append(.MySQLToken~new("U", "NULL", w, spaced))
          when w~translate == "TRUE" then out~append(.MySQLToken~new("N", "1", w, spaced))
          when w~translate == "FALSE" then out~append(.MySQLToken~new("N", "0", w, spaced))
          otherwise out~append(.MySQLToken~new("W", w, w, spaced))
        end
      end
      when c == "?" then do; out~append(.MySQLToken~new("P", "?", "?", spaced)); i += 1; end
      otherwise do
        o = c
        if "<= >= <> != || && := << >>"~wordPos(c || d) > 0 then o = c || d
        if sql~substr(i, 3) == "<=>" then o = "<=>"
        if "=<>!|&:+-*/%(),.;^~"~pos(c) = 0 then .MySQLFault~syntax(sql~substr(i))
        i += o~length
        if o == "!=" then o = "<>"
        out~append(.MySQLToken~new("O", o, o, spaced))
      end
    end
    spaced = .false
  end
  return out

::method letters class
  expose set
  if \var("set") then set = xrange("a", "z")xrange("A", "Z")"0123456789_$"xrange("80"x, "ff"x)
  return set
::method lineEnd class private
  use strict arg sql, i
  e = sql~pos("0a"x, i); if e = 0 then return sql~length + 1
  return e + 1
::method nameBefore class private
  use strict arg out
  if out~items = 0 then return .false
  return out~lastItem~isName
/* returns the text and the place after it */
::method quoted class private
  use strict arg sql, i, q
  out = .MutableBuffer~new; j = i + 1
  do forever
    e = sql~pos(q, j); b = sql~pos("\", j)
    if e = 0 then .MySQLFault~syntax(sql~substr(i))
    if b > 0, b < e then do
      out~append(sql~substr(j, b - j)); c = sql~substr(b + 1, 1); j = b + 2
      select
        when c == "n" then out~append("0a"x)
        when c == "r" then out~append("0d"x)
        when c == "t" then out~append("09"x)
        when c == "0" then out~append("00"x)
        when c == "b" then out~append("08"x)
        when c == "Z" then out~append("1a"x)
        when c == "%" | c == "_" then out~append("\"c)
        otherwise out~append(c)
      end
      iterate
    end
    out~append(sql~substr(j, e - j))
    if sql~substr(e + 1, 1) \== q | e = sql~length then return .array~of(out~string, e + 1)
    out~append(q); j = e + 2
  end

/* a name that can be a folder and a word in the engine's SQL; anything else is refused, "../" first of all */
::method name class
  use strict arg token
  t = token~text
  if \token~isName then .MySQLFault~syntax(token~raw)
  if t == "" | t~length > 64 | t~verify(self~letters) > 0 then .MySQLFault~unsupported("the name '"t"'")
  if self~WORDS~wordPos(t~translate) > 0 then do
    if token~kind == "W" then .MySQLFault~syntax(t)
    .MySQLFault~unsupported("the word "t" as a name")
  end
  return t

/* an array of token arrays, cut at the commas of the top level */
::method list class
  use strict arg tokens, first = 1, final = (tokens~items), comma = ","
  out = .array~new; part = .array~new; depth = 0
  do i = first to final
    t = tokens[i]
    if t~is("(") then depth += 1
    if t~is(")") then depth -= 1
    if depth = 0, t~is(comma) then do; out~append(part); part = .array~new; end
    else part~append(t)
  end
  if part~items > 0 | out~items > 0 then out~append(part)
  return out
::method closing class
  use strict arg tokens, first
  depth = 0
  do i = first to tokens~items
    if tokens[i]~is("(") then depth += 1
    if tokens[i]~is(")") then do; depth -= 1; if depth = 0 then return i; end
  end
  .MySQLFault~syntax("(")
/* place of a word at the top level, 0 if none */
::method find class
  use strict arg tokens, words, first = 1
  depth = 0
  do i = first to tokens~items
    if tokens[i]~is("(") then depth += 1
    if tokens[i]~is(")") then depth -= 1
    if depth = 0, tokens[i]~kind == "W", tokens[i]~is(words) then return i
  end
  return 0

/* The engine keeps rows as lines. Two texts do not come back from it as they went in: a carriage return before a
   line end is lost, and the text \N comes back as NULL. The front writes them with an escape, and takes it off again
   on the way out. The same is done with a text in a WHERE, so that it is found. */
::method pack class
  use strict arg text
  if text == "\N" then return "1b"x"N"
  if text~pos("0d0a"x) = 0, text~pos("1b"x) = 0 then return text
  return text~changeStr("1b"x, "1b1b"x)~changeStr("0d0a"x, "1b"x || "r" || "0a"x)
::method unpack class
  use strict arg text
  if text~pos("1b"x) = 0 then return text
  if text == "1b"x"N" then return "\N"
  out = .MutableBuffer~new; i = 1
  do forever
    e = text~pos("1b"x, i)
    if e = 0 then do; out~append(text~substr(i)); return out~string; end
    out~append(text~substr(i, e - i)); c = text~substr(e + 1, 1); i = e + 2
    select
      when c == "r" then out~append("0d"x)
      when c == "1b"x then out~append(c)
      otherwise do; out~append("1b"x); i = e + 1; end     /* written by another program */
    end
  end

::method literal class
  use strict arg text
  return "'"text~changeStr("'", "''")"'"

/* the statement for the engine. With marks (an array) every text becomes a mark and its value goes into the array. */
::method write class
  use strict arg tokens, first = 1, final = (tokens~items), marks = .nil
  out = .MutableBuffer~new; last = .nil
  do i = first to final
    t = tokens[i]
    select
      when t~kind == "S" then do
        if marks == .nil then piece = self~literal(self~pack(t~text))
        else do; marks~append(self~pack(t~text)); piece = "'"self~mark(marks~items)"'"; end
      end
      when t~kind == "Q" then piece = self~name(t)
      when t~kind == "P" then piece = "?"
      when t~kind == "O", t~text == "||" then piece = "OR"
      when t~kind == "O", t~text == "&&" then piece = "AND"
      when t~kind == "O", "<=> := << >> ^ ~ ! & |"~wordPos(t~text) > 0 then .MySQLFault~unsupported("the operator "t~text)
      otherwise piece = t~text
    end
    gap = t~spaced
    if last \== .nil, last~kind \== "O", t~kind \== "O" then gap = .true
    if last \== .nil, last~kind == "W", t~is("("), (self~WORDS "WHERE VALUES")~wordPos(last~text~translate) > 0 then gap = .true
    if last \== .nil, last~is(")"), t~kind \== "O" then gap = .true
    if piece == "OR" | piece == "AND" then gap = .true
    if last \== .nil, last~is("|| &&") then gap = .true
    if gap, out~length > 0 then out~append(" ")
    out~append(piece); last = t
  end
  return out~string
::method mark class
  use strict arg n
  return "~~MQ"n"~~"
/* a text that the engine's reader could take for its own words */
::method risky class
  use strict arg tokens
  do t over tokens
    if t~kind == "S" then do
      u = t~text~translate
      do w over .array~of("SELECT", " JOIN", "~~MQ", " OVER ", "WITH ")
        if u~pos(w) > 0 then return .true
      end
    end
  end
  return .false
/* the length in characters of UTF-8 */
::method characters class
  use strict arg text
  other = text~translate("", xrange("80"x, "bf"x), "00"x)
  return text~length - (other~countStr("00"x) - text~countStr("00"x))
