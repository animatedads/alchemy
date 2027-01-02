/* TSqlText.cls - reading T-SQL text: quotes, parentheses, words.  Part of mssqlshim.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026. */

/* A fault with SQL Server's own number, class (severity) and state. */
::class TSqlFault public
::attribute number
::attribute class
::attribute state
::attribute message
::attribute line                                         /* the line of the batch where the statement begins (v0.1-dev6) */
::method init
  expose number class state message line
  use arg number, class, message, state = 1
  line = 1
/* As a text, so that it comes whole through a layer that keeps only the words of a fault. */
::method string
  expose number class message
  return "TSQLFAULT:" || number || ":" || class || ":" || message
::method fromText class
  use arg text
  p = text~pos("TSQLFAULT:")
  if p = 0 then return .nil
  parse value text~substr(p + 10) with number ":" class ":" message
  if \datatype(number, "W") | \datatype(class, "W") then return .nil
  if message~right(2) == ".." & message~right(3) \== "..." then message = message~left(message~length - 1)     /* the engine puts a full stop behind what it passes on */
  return self~new(number, class, message)

::class TSqlText public

/* The text with every character inside '...' turned into a blank-free filler, same length.  Quotes stay. */
::method mask class
  use arg text
  out = .MutableBuffer~new
  inside = .false
  n = text~length
  i = 1
  do while i <= n
    c = text~subChar(i)
    if inside then do
      if c == "'" then do
        if text~subChar(i + 1) == "'" then do; out~append("~~"); i += 2; iterate; end
        inside = .false; out~append(c)
      end
      else out~append("~")
    end
    else do
      if c == "'" then inside = .true
      out~append(c)
    end
    i += 1
  end
  return out~string

/* Upper case outside of quoted texts. */
::method upper class
  use arg text
  m = self~mask(text)
  out = .MutableBuffer~new
  do i = 1 to text~length
    if m~subChar(i) == "~" then out~append(text~subChar(i))
    else out~append(text~subChar(i)~upper)
  end
  return out~string

/* Comments away, N'..' to '..', [name] and "name" to name.  The case is kept. */
::method clean class
  use arg text
  out = .MutableBuffer~new
  n = text~length
  i = 1
  do while i <= n
    c = text~subChar(i)
    two = text~substr(i, 2)
    select
      when c == "'" then do
        j = i + 1
        do forever
          p = text~pos("'", j)
          if p = 0 then raise syntax 93.900 array(.TSqlFault~new(105, 15, "Unclosed quotation mark after the character string '" || text~substr(i + 1, 20) || "'."))
          if text~subChar(p + 1) == "'" then j = p + 2
          else leave
        end
        out~append(text~substr(i, p - i + 1))
        i = p + 1
      end
      when two == "--" then do
        p = text~pos("0A"~x2c, i)
        if p = 0 then i = n + 1
        else i = p
        out~append(" ")
      end
      when two == "/*" then do
        p = text~pos("*/", i + 2)
        if p = 0 then raise syntax 93.900 array(.TSqlFault~new(113, 15, "Missing end comment mark '*/'."))
        i = p + 2
        out~append(" ")
      end
      when c == "[" then do
        p = text~pos("]", i)
        if p = 0 then raise syntax 93.900 array(.TSqlFault~new(105, 15, "Unclosed quotation mark after the character string '" || text~substr(i + 1, 20) || "'."))
        out~append(self~plainName(text~substr(i + 1, p - i - 1)))
        i = p + 1
      end
      when c == '"' then do
        p = text~pos('"', i + 1)
        if p = 0 then raise syntax 93.900 array(.TSqlFault~new(105, 15, "Unclosed quotation mark after the character string '" || text~substr(i + 1, 20) || "'."))
        out~append(self~plainName(text~substr(i + 1, p - i - 1)))
        i = p + 1
      end
      when (c == "N" | c == "n") & text~subChar(i + 1) == "'" then do
        if out~string~right(24)~space(0)~upper~right(11) == "DATALENGTH(" then out~append("N")      /* two bytes for a character (v0.1-dev29) */
        before = ""
        if i > 1 then before = text~subChar(i - 1)
        if before \== "" & self~nameChar(before) then out~append(c)
        i += 1
      end
      when c == "09"~x2c | c == "0D"~x2c | c == "0A"~x2c then do; out~append(" "); i += 1; end
      otherwise out~append(c); i += 1
    end
  end
  return out~string~strip

::method plainName class
  use arg name
  name = name~strip
  if name = "" | verify(name~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$") > 0 then
    raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server: the name [" || name || "]. A name has letters, digits and _ only."))
  return name

::method nameChar class
  use arg c
  return verify(c~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$") = 0

/* The pieces between the separator characters that stand outside of quotes and parentheses. */
::method split class
  use arg text, separator = ","
  m = self~mask(text)
  parts = .array~new
  depth = 0
  start = 1
  do i = 1 to m~length
    c = m~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then depth -= 1
    else if c == separator & depth = 0 then do
      parts~append(text~substr(start, i - start)~strip)
      start = i + 1
    end
  end
  parts~append(text~substr(start)~strip)
  return parts

/* Where a word stands outside of quotes and parentheses, from a position on; 0 when nowhere.  The text is masked and upper case. */
::method word class
  use arg masked, word, from = 1
  depth = 0
  n = masked~length
  w = word~length
  i = 1
  do while i <= n
    c = masked~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then depth -= 1
    else if depth = 0 & i >= from then do
      if masked~substr(i, w) == word then do
        before = " "
        if i > 1 then before = masked~subChar(i - 1)
        after = masked~subChar(i + w)
        if after == "" then after = " "
        if \self~nameChar(before) & \self~nameChar(after) then return i
      end
    end
    i += 1
  end
  return 0

/* The position of the parenthesis that closes the one at a position; 0 when none. */
::method closing class
  use arg text, open
  m = self~mask(text)
  depth = 0
  do i = open to m~length
    c = m~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then do
      depth -= 1
      if depth = 0 then return i
    end
  end
  return 0

/* A value as a literal of SQL. */
::method literal class
  use arg value
  if value == .nil then return "NULL"
  if datatype(value, "N") & value~pos("E") = 0 & value~upper~pos("E") = 0 & value = value~strip then return value
  return "'" || value~changeStr("'", "''") || "'"

/* Is this the whole of one name, a or a.b? */
::method isName class
  use arg text
  if text = "" then return .false
  if verify(text~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$.") > 0 then return .false
  if datatype(text~left(1), "W") then return .false
  return .true
