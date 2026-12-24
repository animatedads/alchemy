/* JavaLex.cls -- Java source as tokens, tolerant of what LLMs mix into it.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *
 *  JavaLex~new(text) -> tokens (array of JavaTok, comments left out) and
 *  comments. Positions are 1-based bytes; a token is text~substr(s, e - s).
 *  Kinds: id, num, str ("..."), tb (text block), chr ('.', one character or
 *  one escape), sq ('...' that Java does not allow: Python or JavaScript
 *  quoting), bt (`...`), op, bad (a quote never closed), hash (a # comment).
 *  Keywords are kind id: ask JavaWords~keyword.
 */
::class JavaTok public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute k get
::attribute v get
::attribute s get
::attribute e get
::method init
  expose k v s e
  use strict arg k, v, s, e

::class JavaWords public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::constant all "abstract assert boolean break byte case catch char class const continue default do double else enum extends final finally float for goto if implements import instanceof int interface long native new package private protected public return short static strictfp super switch synchronized this throw throws transient try void volatile while true false null"
::constant prims "boolean byte char short int long float double"
::method keyword class
  use strict arg w
  return wordpos(w, self~all) > 0
::method primitive class
  use strict arg w
  return wordpos(w, self~prims) > 0
::method boxOf class
  use strict arg p
  select case p
    when "int" then return "Integer"
    when "char" then return "Character"
    otherwise return p~left(1)~upper || p~substr(2)
  end
::method primOf class
  use strict arg t
  n = t
  if n~left(10) == "java.lang." then n = n~substr(11)
  if n == "Integer" then return "int"
  if n == "Character" then return "char"
  if wordpos(n, "Boolean Byte Short Long Float Double") > 0 then return n~lower
  return ""

::class JavaLex public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute tokens get
::attribute comments get
::attribute text get

::method init
  expose text tokens comments starts
  use strict arg text
  tokens = .array~new; comments = .array~new
  starts = .nil
  self~scan

::method scan private
  expose text tokens comments
  idc = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_$0123456789" || xrange("80"x, "ff"x)
  dig = "0123456789"
  ws = " " || "090a0b0c0d"x
  nl = "0a"x
  n = text~length
  p = 1
  do while p <= n
    q = text~verify(ws, "N", p)
    if q = 0 then leave
    p = q
    c = text~subchar(p)
    c2 = text~substr(p, 2)
    select
      when c2 == "//" | c == "#" then do
        q = text~pos(nl, p)
        if q = 0 then q = n + 1
        if c == "#" then tokenKind = "hash"
        else tokenKind = "com"
        comments~append(.JavaTok~new(tokenKind, text~substr(p, q - p), p, q))
      end
      when c2 == "/*" then do
        q = text~pos("*/", p + 2)
        if q = 0 then q = n + 1
        else q = q + 2
        comments~append(.JavaTok~new("com", text~substr(p, q - p), p, q))
      end
      when c == '"' then q = self~quoted(p, '"')
      when c == "'" then q = self~quoted(p, "'")
      when c == "`" then do
        q = text~pos("`", p + 1)
        if q = 0 then q = p + 1
        else q = q + 1
        if q = p + 1 then tokenKind = "bad"
        else tokenKind = "bt"
        tokens~append(.JavaTok~new(tokenKind, text~substr(p, q - p), p, q))
      end
      when dig~pos(c) > 0 | (c == "." & dig~pos(text~substr(p + 1, 1)) > 0) then do
        q = self~number(p, n, idc, dig)
        tokens~append(.JavaTok~new("num", text~substr(p, q - p), p, q))
      end
      when idc~pos(c) > 0 then do
        q = text~verify(idc, "N", p)
        if q = 0 then q = n + 1
        tokens~append(.JavaTok~new("id", text~substr(p, q - p), p, q))
      end
      otherwise do
        op = c
        c3 = text~substr(p, 3)
        if wordpos(c3, "=== !== ... **=") > 0 then op = c3
        else if wordpos(c2, "== != <= >= && || => ++ -- += -= *= /= %= &= |= ^= -> :: ** ?? ?.") > 0 then op = c2
        q = p + op~length
        tokens~append(.JavaTok~new("op", op, p, q))
      end
    end
    p = q
  end

/* a number: hex and binary, underscores, exponent, suffix */
::method number private
  expose text
  use strict arg p, n, idc, dig
  q = text~verify(idc || ".", "N", p)
  if q = 0 then q = n + 1
  lit = text~substr(p, q - p)
  /* 1..5 and 3.method are not one number */
  d = lit~pos("..")
  if d > 0 then return p + d - 1
  d = lit~pos(".")
  if d > 0 then do
    nxt = lit~substr(d + 1, 1)
    if nxt \== "" then if dig~pos(nxt) = 0 & "eEfFdD"~pos(nxt) = 0 then return p + d - 1
    d2 = lit~pos(".", d + 1)
    if d2 > 0 then return p + d2 - 1
  end
  /* 1e-5 */
  if lit~left(2)~lower \== "0x" & "eE"~pos(lit~right(1)) > 0 & "+-"~pos(text~substr(q, 1)) > 0 then do
    if dig~pos(text~substr(q + 1, 1)) > 0 then do
      q = text~verify(idc, "N", q + 1)
      if q = 0 then q = n + 1
    end
  end
  return q

::method quoted private
  expose text tokens
  use strict arg p, qc
  three = qc~copies(3)
  if text~substr(p, 3) == three then do
    q = text~pos(three, p + 3)
    do while q > 0
      if text~subchar(q - 1) \== "\" then leave
      q = text~pos(three, q + 1)
    end
    if q = 0 then do
      tokens~append(.JavaTok~new("bad", three, p, p + 3))
      return p + 3
    end
    if qc == '"' then tokenKind = "tb"
    else tokenKind = "sq"
    tokens~append(.JavaTok~new(tokenKind, text~substr(p, q + 3 - p), p, q + 3))
    return q + 3
  end
  q = p + 1
  units = 0
  n = text~length
  do forever
    if q > n then leave
    ch = text~subchar(q)
    if ch == "0a"x then leave
    if ch == qc then do
      if qc == '"' then tokenKind = "str"
      else if units = 1 then tokenKind = "chr"
      else tokenKind = "sq"
      tokens~append(.JavaTok~new(tokenKind, text~substr(p, q + 1 - p), p, q + 1))
      return q + 1
    end
    if ch == "\" then do
      units = units + 1
      if text~substr(q + 1, 1) == "u" then q = q + 6
      else do
        q = q + 2
        /* octal escapes: \0 to \377 */
        o = text~verify("01234567", "N", q)
        if "01234567"~pos(text~subchar(q - 1)) > 0 & o > q then q = min(o, q + 2)
      end
    end
    else do
      b = ch~c2d
      select
        when b < 128 then step = 1
        when b >= 240 then step = 4
        when b >= 224 then step = 3
        when b >= 192 then step = 2
        otherwise step = 1
      end
      units = units + 1
      if step = 4 then units = units + 1
      q = q + step
    end
  end
  tokens~append(.JavaTok~new("bad", qc, p, p + 1))
  return p + 1

/* line number of a position */
::method lineOf
  expose text
  use strict arg pos
  if pos <= 1 then return 1
  return text~left(min(pos - 1, text~length))~countStr("0a"x) + 1

/* index of the first token starting at or after pos (items + 1 when none) */
::method indexAt
  expose tokens
  use strict arg pos
  lo = 1; hi = tokens~items + 1
  do while lo < hi
    m = (lo + hi) % 2
    if tokens[m]~s < pos then lo = m + 1
    else hi = m
  end
  return lo

/* the index of the bracket matching tokens[i], or 0 */
::method match
  expose tokens
  use strict arg i
  o = tokens[i]~v
  select case o
    when "(" then do; c = ")"; dir = 1; end
    when "[" then do; c = "]"; dir = 1; end
    when "{" then do; c = "}"; dir = 1; end
    when ")" then do; c = "("; dir = -1; end
    when "]" then do; c = "["; dir = -1; end
    when "}" then do; c = "{"; dir = -1; end
    otherwise return 0
  end
  depth = 0
  j = i
  do while j >= 1 & j <= tokens~items
    t = tokens[j]
    if t~k == "op" then do
      if t~v == o then depth = depth + 1
      if t~v == c then do
        depth = depth - 1
        if depth = 0 then return j
      end
    end
    j = j + dir
  end
  return 0

/* the first token index of the operand that ends at token i: names, calls,
   indexes, literals and brackets joined by dots; 0 when there is none */
::method operandStart
  expose tokens
  use strict arg i
  j = i
  do forever
    if j < 1 then return 0
    t = tokens[j]
    if t~v == ")" | t~v == "]" then do
      m = self~match(j)
      if m = 0 then return 0
      if m > 1 then do
        b = tokens[m - 1]
        if b~v == ")" | b~v == "]" then do; j = m - 1; iterate; end
        if b~k == "id" then if \.JavaWords~keyword(b~v) | b~v == "this" | b~v == "super" then do; j = m - 1; iterate; end
      end
      if t~v == "]" then return 0
      j = m
    end
    else if t~k == "id" then do
      if .JavaWords~keyword(t~v) & wordpos(t~v, "this super true false null") = 0 then return 0
    end
    else if t~k == "op" | t~k == "bad" then return 0
    if j > 2 then if tokens[j - 1]~v == "." then do; j = j - 2; iterate; end
    if j > 1 then if tokens[j - 1]~v == "new" then return j - 1
    return j
  end

/* the last token index of the operand that starts at token i, or 0 */
::method operandEnd
  expose tokens
  use strict arg i
  n = tokens~items
  j = i
  if j > n then return 0
  do while tokens[j]~v == "!" | tokens[j]~v == "-"
    j = j + 1
    if j > n then return 0
  end
  if tokens[j]~v == "new" then j = j + 1
  if j > n then return 0
  t = tokens[j]
  select
    when t~v == "(" then do; j = self~match(j); if j = 0 then return 0; end
    when t~k == "op" | t~k == "bad" then return 0
    when t~k == "id" then if .JavaWords~keyword(t~v) & wordpos(t~v, "this super true false null") = 0 then return 0
    otherwise nop
  end
  do while j < n
    v = tokens[j + 1]~v
    if tokens[j + 1]~k \== "op" then leave
    if v == "(" | v == "[" then do
      m = self~match(j + 1)
      if m = 0 then return 0
      j = m
    end
    else if v == "." & j + 1 < n then j = j + 2
    else leave
  end
  return j
