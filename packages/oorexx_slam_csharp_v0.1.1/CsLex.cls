/* CsLex.cls -- C# source as tokens, tolerant of what LLMs mix into it.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24, from the
 *  same author's CsLex.cls (oorexx_slam_java v0.1).
 *
 *  CsLex~new(text) -> tokens (array of CsTok, comments left out) and comments.
 *  Positions are 1-based bytes; a token is text~substr(s, e - s).
 *  Kinds: id, num, op; str ("..", @"..", $".." with no hole); tb (three
 *  quotes); chr ('.'); sq ('..' that C# does not allow); bt (`..`); bad (a
 *  quote never closed). An interpolated string is its pieces with the code
 *  between them as tokens of their own: is ($"text{), im (}text{), ie
 *  (}text"). Comments: com, dir (#if, #region ...), hash (any other # line).
 */
::class CsTok public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute k get
::attribute v get
::attribute s get
::attribute e get
::method init
  expose k v s e
  use strict arg k, v, s, e

::class CsWords public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::constant all "abstract as base bool break byte case catch char checked class const continue decimal default delegate do double else enum event explicit extern false finally fixed float for foreach goto if implicit in int interface internal is lock long namespace new null object operator out override params private protected public readonly ref return sbyte sealed short sizeof stackalloc static string struct switch this throw true try typeof uint ulong unchecked unsafe ushort using virtual void volatile while"
::constant types "bool byte sbyte char decimal double float int uint long ulong object short ushort string"
::constant numbers "byte sbyte short ushort char int uint long ulong float double decimal"
::method keyword class
  use strict arg w
  return wordpos(w, self~all) > 0
::method builtin class          /* a keyword that names a type */
  use strict arg w
  return wordpos(w~strip("T", "?"), self~types) > 0
::method numeric class
  use strict arg w
  return wordpos(w~strip("T", "?"), self~numbers) > 0

::class CsLex public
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
  idc = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789" || xrange("80"x, "ff"x)
  dig = "0123456789"
  ws = " " || "090a0b0c0d"x
  nl = "0a"x
  n = text~length
  p = 1
  holes = .array~new     /* open holes: brace depth, bracket depth, verbatim */
  do while p <= n
    q = text~verify(ws, "N", p)
    if q = 0 then leave
    p = q
    c = text~subchar(p)
    c2 = text~substr(p, 2)
    if holes~items > 0 then do
      h = holes~lastItem
      select case c
        when "{" then h[1] = h[1] + 1
        when "(", "[" then h[2] = h[2] + 1
        when ")", "]" then h[2] = h[2] - 1
        otherwise nop
      end
      isFormat = (c == ":" & h[1] = 0 & h[2] = 0 & c2 \== "::")
      if (c == "}" & h[1] = 0) | isFormat then do
        from = p
        if isFormat then do
          p = text~pos("}", p)
          if p = 0 then p = n
        end
        p = self~pieces(from, p + 1, holes)
        iterate
      end
      if c == "}" then h[1] = h[1] - 1
    end
    select
      when c2 == "//" | c == "#" then do
        q = text~pos(nl, p)
        if q = 0 then q = n + 1
        kindOf = "com"
        if c == "#" then do
          kindOf = "hash"
          w = text~substr(p + 1, q - p - 1)~word(1)
          if text~substr(p + 1, 1) \== " " then if wordpos(w, "if elif else endif define undef region endregion pragma nullable error warning line r load") > 0 then kindOf = "dir"
        end
        /* a file run by itself: #!/usr/bin/env dotnet   #:package Name@1.0 */
        if c2 == "#:" | (c2 == "#!" & p = 1 & text~substr(p, q - p)~caselessPos("python") = 0) then kindOf = "dir"
        comments~append(.CsTok~new(kindOf, text~substr(p, q - p), p, q))
      end
      when c2 == "/*" then do
        q = text~pos("*/", p + 2)
        if q = 0 then q = n + 1
        else q = q + 2
        comments~append(.CsTok~new("com", text~substr(p, q - p), p, q))
      end
      when text~substr(p, 3) == '"""' | text~substr(p, 4) == '$"""' then q = self~triple(p, p + (c == "$"))
      when c2 == '$"' then do
        holes~append(.array~of(0, 0, .false))
        p = self~pieces(p, p + 2, holes)
        iterate
      end
      when text~substr(p, 3) == '$@"' | text~substr(p, 3) == '@$"' then do
        holes~append(.array~of(0, 0, .true))
        p = self~pieces(p, p + 3, holes)
        iterate
      end
      when c2 == '@"' then do
        q = p + 2
        do forever
          q = text~pos('"', q)
          if q = 0 then leave
          if text~substr(q + 1, 1) == '"' then do; q = q + 2; iterate; end
          leave
        end
        if q = 0 then do; q = p + 2; tokens~append(.CsTok~new("bad", '"', p, q)); end
        else do; q = q + 1; tokens~append(.CsTok~new("str", text~substr(p, q - p), p, q)); end
      end
      when c == '"' then q = self~quoted(p, '"')
      when c == "'" then q = self~quoted(p, "'")
      when c == "`" then do
        q = text~pos("`", p + 1)
        if q = 0 then q = p + 1
        else q = q + 1
        if q = p + 1 then tokenKind = "bad"
        else tokenKind = "bt"
        tokens~append(.CsTok~new(tokenKind, text~substr(p, q - p), p, q))
      end
      when dig~pos(c) > 0 | (c == "." & dig~pos(text~substr(p + 1, 1)) > 0 & c2 \== "..") then do
        q = self~number(p, n, idc, dig)
        tokens~append(.CsTok~new("num", text~substr(p, q - p), p, q))
      end
      when idc~pos(c) > 0 | ((c == "@" | c == "$") & idc~pos(text~substr(p + 1, 1)) > 0) then do
        q = text~verify(idc, "N", p + 1)
        if q = 0 then q = n + 1
        tokens~append(.CsTok~new("id", text~substr(p, q - p), p, q))
      end
      otherwise do
        op = c
        c3 = text~substr(p, 3)
        if wordpos(c3, "=== !== ... **= ??=") > 0 then op = c3
        else if wordpos(c2, "== != <= >= && || => ++ -- += -= *= /= %= &= |= ^= -> :: ** ?? ?. .. :=") > 0 then op = c2
        q = p + op~length
        tokens~append(.CsTok~new("op", op, p, q))
      end
    end
    p = q
  end

/* the text of an interpolated string from q to its next hole or its end;
   from: where the piece starts. Answers where to go on. */
::method pieces private
  expose text tokens
  use strict arg from, q, holes
  h = holes~lastItem
  opened = pos(text~subchar(from), "$@") > 0
  n = text~length
  do forever
    if q > n then leave
    c = text~subchar(q)
    if c == "0a"x, \h[3] then leave
    if c == "\", \h[3] then do; q = q + 2; iterate; end
    if c == "{" | c == "}" then do
      if text~substr(q + 1, 1) == c then do; q = q + 2; iterate; end
      if c == "}" then do; q = q + 1; iterate; end
      if opened then k = "is"
      else k = "im"
      tokens~append(.CsTok~new(k, text~substr(from, q + 1 - from), from, q + 1))
      h[1] = 0; h[2] = 0
      return q + 1
    end
    if c == '"' then do
      if h[3], text~substr(q + 1, 1) == '"' then do; q = q + 2; iterate; end
      if opened then k = "str"
      else k = "ie"
      tokens~append(.CsTok~new(k, text~substr(from, q + 1 - from), from, q + 1))
      holes~delete(holes~items)
      return q + 1
    end
    q = q + 1
  end
  holes~delete(holes~items)
  tokens~append(.CsTok~new("bad", '"', from, from + 1))
  return max(q, from + 1)

::method triple private
  expose text tokens
  use strict arg p, at
  q = text~pos('"""', at + 3)
  if q = 0 then do
    tokens~append(.CsTok~new("bad", '"""', p, at + 3))
    return at + 3
  end
  do while text~substr(q + 3, 1) == '"'; q = q + 1; end
  tokens~append(.CsTok~new("tb", text~substr(p, q + 3 - p), p, q + 3))
  return q + 3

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
    if nxt \== "" then if dig~pos(nxt) = 0 & "eEfFdDmM"~pos(nxt) = 0 then return p + d - 1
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
      tokens~append(.CsTok~new("bad", three, p, p + 3))
      return p + 3
    end
    tokenKind = "sq"
    tokens~append(.CsTok~new(tokenKind, text~substr(p, q + 3 - p), p, q + 3))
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
      tokens~append(.CsTok~new(tokenKind, text~substr(p, q + 1 - p), p, q + 1))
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
  tokens~append(.CsTok~new("bad", qc, p, p + 1))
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
  if wordpos(tokens[i]~k, "is ie") > 0 then do
    dir = 1; if tokens[i]~k == "ie" then dir = -1
    depth = 0; j = i
    do while j >= 1 & j <= tokens~items
      if tokens[j]~k == "is" then depth = depth + 1
      if tokens[j]~k == "ie" then depth = depth - 1
      if depth = 0 then return j
      j = j + dir
    end
    return 0
  end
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
    if t~k == "ie" then do
      j = self~match(j)
      if j = 0 then return 0
    end
    else if wordpos(t~k, "is im") > 0 then return 0
    else if t~v == ")" | t~v == "]" then do
      m = self~match(j)
      if m = 0 then return 0
      if m > 1 then do
        b = tokens[m - 1]
        if b~v == ")" | b~v == "]" then do; j = m - 1; iterate; end
        if b~k == "id" then if \.CsWords~keyword(b~v) | b~v == "this" | b~v == "base" | .CsWords~builtin(b~v) then do; j = m - 1; iterate; end
      end
      if t~v == "]" then return 0
      j = m
    end
    else if t~k == "id" then do
      if .CsWords~keyword(t~v) & wordpos(t~v, "this base true false null string int double bool object long char decimal") = 0 then return 0
    end
    else if t~k == "op" | t~k == "bad" then return 0
    if j > 2 then if tokens[j - 1]~v == "." | tokens[j - 1]~v == "?." then do; j = j - 2; iterate; end
    if j > 1 then if tokens[j - 1]~v == "new" then return j - 1
    return j
  end

/* the last token index of the operand that starts at token i, or 0 */
::method typeArguments
  expose tokens
  use strict arg i
  depth = 0
  do j = i to tokens~items
    v = tokens[j]~v
    select
      when v == "<" then depth = depth + 1
      when v == ">" then depth = depth - 1
      when v == ">>" then depth = depth - 2
      when wordpos(v, ", . ? [ ]") > 0 then nop
      when tokens[j]~k == "id" then nop
      otherwise return 0
    end
    if depth <= 0 then return j
  end
  return 0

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
    when t~k == "is" then do; j = self~match(j); if j = 0 then return 0; end
    when t~k == "im" | t~k == "ie" then return 0
    when t~v == "(" then do; j = self~match(j); if j = 0 then return 0; end
    when t~k == "op" | t~k == "bad" then return 0
    when t~k == "id" then if .CsWords~keyword(t~v) & wordpos(t~v, "this base true false null string int double bool object long char decimal typeof default") = 0 then return 0
    otherwise nop
  end
  do while j < n
    v = tokens[j + 1]~v
    if tokens[j + 1]~k \== "op" then leave
    if v == "<" & tokens[j]~k == "id" then do       /* List<int>.Empty, Of<T>(x) */
      m = self~typeArguments(j + 1)
      if m = 0 then leave
      if m >= n then leave
      if wordpos(tokens[m + 1]~v, ". ( {") = 0 then leave
      j = m
      iterate
    end
    if v == "(" | v == "[" then do
      m = self~match(j + 1)
      if m = 0 then return 0
      j = m
    end
    else if (v == "." | v == "?.") & j + 1 < n then j = j + 2
    else leave
  end
  return j
