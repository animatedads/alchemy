/* CsOtherLanguage.cls -- C# written by someone thinking in another language.
 *  Architecture: Tom Dyer (LLMs who have hallucinated the language).
 *  Code: Claude (Opus 5.6), 2026-12-24, from the same author's JavaPython.cls
 *  (oorexx_slam_java v0.1).
 *
 *  Runs only on text the C# parser has already refused, so right C# is never
 *  touched. It rewrites what cannot be C# at all: Python blocks by colon and
 *  indentation, # comments, 'strings', f"..", and/or/not; Java's extends,
 *  throws, final, @Override, System.out.println and for (T x : xs);
 *  JavaScript's ===, let and `..${x}..`; keyword casing. The compiler then
 *  judges the whole. What C# needs and the text does not say (the type of a
 *  parameter or of a returned value) is never guessed: NO_FIX says so.
 *
 *  Edit codes: SMART_CHARS QUOTES DOCSTRING HASH_COMMENT TEMPLATE_STRING
 *  FLOOR_DIVISION PYTHON_BLOCK PYTHON_DEF PYTHON_CLASS PYTHON_FOR
 *  PYTHON_EXCEPT PYTHON_IMPORT COMPREHENSION SEMICOLONS WORD_OPERATOR
 *  OPERATOR POWER KEYWORD_CASE FOREACH MEMBERSHIP TERNARY LAMBDA RAISE SLICE
 *  CAST_CALL DECLARATION_WORD NAME_FIXED INHERITANCE THROWS_REMOVED
 *  JAVA_FINAL JAVA_OVERRIDE JAVA_SUPER JAVA_IMPORT PYTHON_DECLARATION
 *  BRACKETS_ADDED PAIRS JAVA_ANNOTATION JAVA_WORD JAVA_GENERIC
 *  COLLECTION_MADE TUPLE
 */
::requires "CsLex.cls"
::requires "CsNames.cls"

::class CsOtherLanguage public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"

::method init
  expose text broken fixer isPython stopped
  use strict arg text, broken, fixer
  isPython = .false; stopped = .false

::attribute isPython get
::attribute stopped get

::method run
  expose text broken isPython stopped
  if broken > 0 then isPython = self~pythonic
  self~console
  if broken = 0 then return text
  self~smart
  self~untyped
  if stopped then return text
  self~pythonImports
  self~floorDivision
  self~strings
  self~strings            /* those inside the holes of the first pass */
  self~hashes
  self~lambdas
  self~pythonLiterals
  self~blocks
  if stopped then return text
  self~noBrackets
  self~pairs
  self~javaHeads
  self~words
  self~forEach
  self~comprehensions
  self~ternary
  self~membership
  self~powers
  self~slices
  return text

::method note private
  expose fixer
  use strict arg code, pos, what, f = ""
  fixer~note(code, .CsLex~new(self~now)~lineOf(pos), what, f)

::method now private
  expose text
  return text

::method apply private
  expose text fixer
  use strict arg splices
  text = fixer~apply(text, splices)

::method operandEndsAt private
  use strict arg t
  if wordpos(t~k, "num str chr tb sq bt ie") > 0 then return .true
  if t~v == ")" | t~v == "]" then return .true
  if t~k \== "id" then return .false
  return \(.CsWords~keyword(t~v)) & wordpos(t~v, "and or not in is lambda elif print") = 0 | wordpos(t~v, "true false null this base") > 0

/* int.class, or the > of  x instanceof List<?>  */
::method typeEndsAt private
  use strict arg t
  if t == .nil then return .false
  return t~v == ">"

::method operandStartsAt private
  use strict arg t
  if wordpos(t~v, "string int long double char bool decimal object typeof nameof") > 0 then return .true
  if wordpos(t~k, "num str chr tb sq bt is") > 0 then return .true
  if wordpos(t~v, "( ! - [") > 0 then return .true
  if t~k \== "id" then return .false
  return \(.CsWords~keyword(t~v)) | wordpos(t~v, "true false null this new") > 0

/* console.log, System.out.println, and Python's print */
::method console private
  expose text isPython
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  if isPython then do i = 1 to T~items - 1
    if T[i]~v \== "print" | T[i + 1]~v \== "(" then iterate
    m = lex~match(i + 1)
    if m = 0 then iterate
    if i > 1 then if T[i - 1]~v == "." | T[i - 1]~v == "def" then iterate
    parts = self~split(text~substr(T[i + 1]~e, T[m]~s - T[i + 1]~e))
    bad = .false
    do p over parts
      l = .CsLex~new(p)~tokens
      if l~items > 1 then if l[2]~v == "=" then bad = .true
    end
    if bad then iterate
    if parts~items = 0 then j = ""
    else j = parts[1]
    if parts~items > 1 then do
      j = '$"'
      do k = 1 to parts~items
        if k > 1 then j = j || " "
        l = .CsLex~new(parts[k])~tokens
        if l~items = 1 & wordpos(l[1]~k, "str sq") > 0 & pos(parts[k]~left(1), "$@") = 0 then j = j || self~plainBody(parts[k]~substr(2, parts[k]~length - 2))~changeStr("{", "{{")~changeStr("}", "}}")
        else if l~items > 0 & l[1]~v == "f" then j = j || "{(" || parts[k] || ")}"
        else j = j || "{" || parts[k] || "}"
      end
      j = j || '"'
    end
    s~append(.array~of(T[i]~s, T[m]~e - T[i]~s, "Console.WriteLine(" || j || ")"))
    self~note("NAME_FIXED", T[i]~s, "C# has no print(): Console.WriteLine")
  end
  self~apply(s)
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items - 3
    if T[i]~k \== "id" | T[i + 1]~v \== "." then iterate
    if i > 1 then if T[i - 1]~v == "." then iterate
    w = T[i]~v || "." || T[i + 2]~v; last = i + 2
    if T[i + 3]~v == "." & i + 5 <= T~items then do; w = w || "." || T[i + 4]~v; last = i + 4; end
    if last >= T~items then iterate
    if T[last + 1]~v \== "(" then iterate
    n = ""
    select case w~lower
      when "console.log", "system.out.println", "fmt.println" then n = "Console.WriteLine"
      when "system.out.print" then n = "Console.Write"
      when "console.error", "system.err.println" then n = "Console.Error.WriteLine"
      when "system.out.printf", "system.out.format" then n = "printf"
      otherwise nop
    end
    if n == "" then iterate
    s~append(.array~of(T[i]~s, T[last]~e - T[i]~s, n))
    if n \== "printf" then self~note("NAME_FIXED", T[i]~s, w "is not C#:" n)
  end
  self~apply(s)

::method plainBody private
  use strict arg b
  q = self~csString(b)
  return q~substr(2, q~length - 2)

/* characters a word processor put in, outside strings and comments */
::method smart private
  expose text
  marks = .array~of("e2809c"x, "e2809d"x, "e28098"x, "e28099"x, "c2a0"x, "e28093"x, "e28094"x, "e2808b"x)
  asc = .array~of('"', '"', "'", "'", " ", "-", "-", "")
  at = 0
  do pass = 1 to 20
    if text~verify(xrange("80"x, "ff"x), "M") = 0 then leave
    lex = .CsLex~new(text)
    hit = .false
    do t over lex~tokens
      if t~k \== "id" then iterate
      if t~v~verify(xrange("80"x, "ff"x), "M") = 0 then iterate
      n = t~v
      do i = 1 to marks~items
        n = n~changeStr(marks[i], asc[i])
      end
      if n == t~v then iterate
      text = text~left(t~s - 1) || n || text~substr(t~e)
      if at = 0 then at = t~s
      hit = .true
      leave
    end
    if \hit then leave
  end
  /* the pass above is one token at a time: finish outside literals */
  if at > 0 then self~note("SMART_CHARS", at, "typographic quotes, dashes or spaces in the code made plain")

/* the text shows Python blocks? */
::method pythonic private
  expose text
  lines = text~makeArray("0a"x)
  do i = 1 to lines~items
    s = lines[i]~strip
    if s~right(1) \== ":" then do
      h = s~pos("#")
      if h > 1 then s = s~left(h - 1)~strip
    end
    if s~right(1) == ":" & wordpos(s~word(1)~strip("T", ":"), "if elif else for while def class try except finally with") > 0 & s~pos("{") = 0 then if \self~braced(lines, i) then return .true
  end
  return .false

/* class A() :  <newline>  Base(1)  <newline>  {   is C# */
::method braced private
  use strict arg lines, i
  if lines[i]~word(1) \== "class" then return .false
  seen = 0
  do j = i + 1 to lines~items while seen < 3
    if lines[j]~strip == "" then iterate
    if lines[j]~strip~left(1) == "{" then return .true
    seen = seen + 1
  end
  return .false

/* a // b in a Python-shaped text is division, not a comment */
::method floorDivision private
  expose text
  if \self~pythonic then return
  told = .set~new
  do pass = 1 to 50
    lex = .CsLex~new(text); T = lex~tokens
    done = .false
    do c over lex~comments
      if c~k \== "com" | c~v~left(2) \== "//" then iterate
      rest = c~v~substr(3)
      i = lex~indexAt(c~s) - 1
      if i < 1 then iterate
      p = T[i]
      if \self~operandEndsAt(p) then iterate
      if text~substr(p~e, c~s - p~e)~pos("0a"x) > 0 then iterate
      r = .CsLex~new(rest)
      if r~tokens~items = 0 then iterate
      e = r~operandEnd(1)
      if e = 0 then iterate
      if e < r~tokens~items then if r~tokens[e + 1]~k \== "op" & wordpos(r~tokens[e + 1]~v, "if else and or not in is for") = 0 then do
        if told~hasIndex(rest) then iterate
        told~put(rest)
        self~note("FLOOR_DIVISION", c~s, "what follows // is left as the comment it is in C#; if a division was meant, it is lost", "A")
        iterate
      end
      /* a * b // c is (a * b) // c */
      a = lex~operandStart(i)
      if a = 0 then iterate
      do while a > 2
        if wordpos(T[a - 1]~v, "* / %") = 0 then leave
        m = lex~operandStart(a - 2)
        if m = 0 then leave
        a = m
      end
      left = text~substr(T[a]~s, p~e - T[a]~s)
      right = rest~substr(r~tokens[1]~s, r~tokens[e]~e - r~tokens[1]~s)
      stop = c~s + 2 + r~tokens[e]~e - 1
      self~note("FLOOR_DIVISION", c~s, "Python's // is a comment in C#: Math.Floor, which rounds down as Python does")
      self~apply(.array~of(.array~of(T[a]~s, stop - T[a]~s, "(int) Math.Floor((double) (" || left || ") / " || right || ")")))
      done = .true
      leave
    end
    if \done then leave
  end

::method csString private
  use strict arg body
  out = ""
  i = 1
  do while i <= body~length
    c = body~subchar(i)
    if c == "\" then do
      n = body~substr(i + 1, 1)
      if n == "'" then out = out || "'"
      else out = out || c || n
      i = i + 2
      iterate
    end
    if c == '"' then out = out || '\"'
    else if c == "0a"x then out = out || "\n"
    else out = out || c
    i = i + 1
  end
  return '"' || out || '"'

/* f"..{x}..", `..${x}..`  ->  $"..{x}.." */
::method template private
  use strict arg body, open
  o = '$"'; lit = ""
  i = 1
  do while i <= body~length
    c = body~subchar(i)
    if open == "{" & (body~substr(i, 2) == "{{" | body~substr(i, 2) == "}}") then do; lit = lit || body~substr(i, 2); i = i + 2; iterate; end
    if body~substr(i, open~length) == open then do
      /* to the brace that closes it */
      q = i + open~length; depth = 0
      do while q <= body~length
        if body~subchar(q) == "{" then depth = depth + 1
        if body~subchar(q) == "}" then do; if depth = 0 then leave; depth = depth - 1; end
        q = q + 1
      end
      if q > body~length then return ""
      x = body~substr(i + open~length, q - i - open~length)~strip
      o = o || self~plainBody(lit); lit = ""
      spec = ""
      do p = 1 to .CsLex~new(x)~tokens~items
        t1 = .CsLex~new(x)~tokens[p]
        if t1~v == ":" then do; spec = x~substr(t1~e)~strip; x = x~left(t1~s - 1)~strip; leave; end
      end
      x = x~strip("T", "=")
      if x~right(2) == "!r" | x~right(2) == "!s" then x = x~left(x~length - 2)
      if x == "" then return ""
      f = ""
      if spec \== "" then do
        f = self~spec(spec)
        if f == "" then return ""
      end
      lx = .CsLex~new(x)
      if lx~tokens~items > 0 then if lx~operandEnd(1) \= lx~tokens~items & x~pos("?") > 0 then x = "(" || x || ")"
      o = o || "{" || x || f || "}"
      i = q + 1
      iterate
    end
    if open \== "{" & (c == "{" | c == "}") then lit = lit || c || c
    else if c == "\" then do; lit = lit || body~substr(i, 2); i = i + 2; iterate; end
    else lit = lit || c
    i = i + 1
  end
  return o || self~plainBody(lit) || '"'

/* .2f -> :F2   , -> :N0   ,.2f -> :N2   .1% -> :P1   d -> none   >10 -> ,10 */
::method spec private
  use strict arg s
  if s == "d" then return ":D"
  if s == "," then return ":N0"
  p = s~pos(".")
  if p > 0 then do
    n = s~substr(p + 1, s~length - p - 1); k = s~right(1); lead = s~left(p - 1)
    if n~datatype("W") then do
      if k == "f" & lead == "" then return ":F" || n
      if k == "f" & lead == "," then return ":N" || n
      if k == "%" & lead == "" then return ":P" || n
      if k == "e" & lead == "" then return ":e" || n
    end
    return ""
  end
  if s~left(1) == ">" & s~substr(2)~datatype("W") then return "," || s~substr(2)
  if s~left(1) == "<" & s~substr(2)~datatype("W") then return ",-" || s~substr(2)
  if s~left(1) == "0" & s~right(1) == "d" & s~substr(2, s~length - 2)~datatype("W") then return ":D" || s~substr(2, s~length - 2)
  return ""

::method strings private
  expose text
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items
    t1 = T[i]
    if wordpos(t1~k, "str sq tb bt") = 0 | t1~v~left(1) == "$" | t1~v~left(1) == "@" then iterate
    prefix = ""
    at = t1~s
    if i > 1 then if T[i - 1]~k == "id" & T[i - 1]~e = t1~s then do
      if wordpos(T[i - 1]~v, "f F r R b u") > 0 then do; prefix = T[i - 1]~v~lower; at = T[i - 1]~s; end
    end
    triple = t1~v~left(3) == '"""' | t1~v~left(3) == "'''"
    if triple then body = t1~v~substr(4, t1~v~length - 6)
    else body = t1~v~substr(2, t1~v~length - 2)
    /* a string standing alone is a docstring */
    if triple & prefix == "" then do
      alone = i = 1
      if i > 1 then alone = wordpos(T[i - 1]~v, "{ } ; :") > 0
      if alone & i < T~items then alone = text~substr(t1~e, T[i + 1]~s - t1~e)~pos("0a"x) > 0
      if alone then do
        s~append(.array~of(at, t1~e - at, "/*" body~strip~changeStr("*/", "* /") "*/"))
        self~note("DOCSTRING", at, "a docstring made a comment")
        iterate
      end
    end
    select
      when t1~k == "bt" then do
        n = self~template(body, "${")
        if n == "" then iterate
        s~append(.array~of(at, t1~e - at, n))
        self~note("TEMPLATE_STRING", at, "a `..${x}..` template written $""..""")
      end
      when prefix == "f" then do
        n = self~template(body, "{")
        if n == "" then iterate
        s~append(.array~of(at, t1~e - at, n))
        self~note("TEMPLATE_STRING", at, 'an f"..." string written $"..."')
      end
      when prefix == "r" then do
        s~append(.array~of(at, t1~e - at, self~csString(body~changeStr("\", "\\"))))
        self~note("QUOTES", at, "a raw string with its backslashes doubled")
      end
      when t1~k == "sq" | prefix \== "" then do
        s~append(.array~of(at, t1~e - at, self~csString(body)))
        self~note("QUOTES", at, "a string in single quotes put in double quotes")
      end
      otherwise nop
    end
  end
  self~apply(s)

::method hashes private
  expose text
  lex = .CsLex~new(text)
  s = .array~new
  do c over lex~comments
    if c~k == "hash" then s~append(.array~of(c~s, 1, "//"))
  end
  if s~items = 0 then return
  self~note("HASH_COMMENT", s[1][1], "# comments written with //")
  self~apply(s)

::method lambdas private
  expose text
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items - 2
    if T[i]~v \== "lambda" | T[i]~k \== "id" then iterate
    j = i + 1; many = 0
    do while j <= T~items
      if T[j]~v == ":" then leave
      if T[j]~v == "," then many = many + 1
      if T[j]~k \== "id" & T[j]~v \== "," then do; j = T~items + 1; leave; end
      j = j + 1
    end
    if j > T~items then iterate
    if j = i + 1 | many > 0 then do
      s~append(.array~of(T[i]~s, T[i + 1]~s - T[i]~s, "("))
      s~append(.array~of(T[j]~s, 1, ") =>"))
    end
    else do
      s~append(.array~of(T[i]~s, T[i + 1]~s - T[i]~s, ""))
      s~append(.array~of(T[j]~s, 1, " =>"))
    end
    self~note("LAMBDA", T[i]~s, "a Python lambda written with =>")
  end
  self~apply(s)

/* ---- blocks by colon and indentation ---- */
::method blocks private
  expose text stack out fixer stopped
  if \self~pythonic then return
  nl = "0a"x
  src = text~changeStr("0d"x, "")
  lex = .CsLex~new(src); T = lex~tokens
  lines = src~makeArray(nl)
  starts = .array~new
  p = 1
  do l over lines
    starts~append(p)
    p = p + l~length + 1
  end
  starts~append(p)
  stack = .array~new; out = .array~new
  notes = .array~new
  semis = 0; firstSemi = 0
  i = 1
  do while i <= lines~items
    a = lex~indexAt(starts[i]); b = lex~indexAt(starts[i + 1]) - 1
    if b < a then do; out~append(lines[i]); i = i + 1; iterate; end
    /* the logical line: to where the brackets close */
    j = i; depth = 0; k = a
    do forever
      do k = k to b
        v = T[k]~v
        if T[k]~k == "op" then do
          if v == "(" | v == "[" then depth = depth + 1
          if v == ")" | v == "]" then depth = depth - 1
        end
      end
      if depth <= 0 | j >= lines~items then leave
      j = j + 1
      b = max(b, lex~indexAt(starts[j + 1]) - 1)
    end
    ind = self~width(lines[i])
    do while stack~items > 0
      if ind > stack~lastItem["ind"] then leave
      self~close
    end
    r = self~header(lex, T, a, b, src, ind, lines, i)
    if r~isA(.String) then do
      /* what C# needs is not there: leave the text alone */
      fixer~note("NO_FIX", lex~lineOf(T[a]~s), r)
      stopped = .true
      return
    end
    if r \== .nil then do
      notes~append(.array~of(r["code"], i, r["what"], r["flag"]))
      out~append(lines[i]~left(lines[i]~verify(" " || "09"x) - 1) || r["head"])
      do x over r["first"]
        out~append(" "~copies(ind + 4) || x)
      end
      e = .directory~new
      e["ind"] = ind; e["kind"] = r["kind"]; e["name"] = r["name"]
      stack~append(e)
      if r["inline"] \== "" then do
        if r["inline"] \== "pass" then out~append(" "~copies(ind + 4) || self~ended(r["inline"]))
        self~close
      end
    end
    else do
      if b = a & T[a]~v == "pass" then do; i = j + 1; iterate; end
      ann = self~annotated(T, a, b, src)
      if ann \== "" then do
        out~append(lines[i]~left(lines[i]~verify(" " || "09"x) - 1) || ann)
        notes~append(.array~of("PYTHON_DECLARATION", i, "a name with its type after it written type first:" ann, ""))
        i = j + 1; iterate
      end
      if b > a + 4 then if T[a]~v == "self" & T[a + 1]~v == "." & T[a + 3]~v == ":" then do
        do k = a + 4 to b
          if T[k]~v == "=" then leave
        end
        if k < b then do
          v = src~substr(T[k + 1]~s, T[b]~e - T[k + 1]~s)
          if v == "{}" | v == "[]" | v == "set()" then v = "new()"
          out~append(lines[i]~left(lines[i]~verify(" " || "09"x) - 1) || "self." || T[a + 2]~v "=" v || ";")
          i = j + 1; iterate
        end
      end
      add = ""
      last = T[b]
      if last~k \== "op" | wordpos(last~v, ") ] ++ --") > 0 then if T[a]~v \== "@" & T[a]~v \== "[" then do
        /* a line that goes on with a dot or an operator is not finished */
        goes = .false
        if b < T~items then goes = wordpos(T[b + 1]~v, ". + - * / && || ? : { and or ) ]") > 0 & T[b + 1]~k == "op"
        if stack~items > 0 | \self~javaHead(T, a, b) then if \goes then add = ";"
      end
      do m = i to j
        l = lines[m]
        if m = j & add \== "" then do
          at = last~e - starts[m]
          l = l~left(at) || ";" || l~substr(at + 1)
          semis = semis + 1
          if firstSemi = 0 then firstSemi = m
        end
        out~append(l)
      end
    end
    i = j + 1
  end
  do while stack~items > 0
    self~close
  end
  do n over notes
    self~noteLine(n[1], n[2], n[3], n[4])
  end
  if semis > 0 then self~noteLine("SEMICOLONS", firstSemi, semis "statement(s) ended with ;", "")
  text = out~makeString("L", nl)
  if src~right(1) == nl then text = text || nl

::method noteLine private
  expose fixer
  use strict arg code, line, what, f
  fixer~note(code, line, what, f)

::method close private
  expose stack out
  e = stack~lastItem
  stack~delete(stack~items)
  /* blank lines stay after the brace */
  blanks = 0
  do while out~items > 0
    if out~lastItem~strip \== "" then leave
    out~delete(out~items); blanks = blanks + 1
  end
  out~append(" "~copies(e["ind"]) || "}")
  do blanks
    out~append("")
  end

::method width private
  use strict arg l
  n = 0
  do i = 1 to l~length
    c = l~subchar(i)
    if c == " " then n = n + 1
    else if c == "09"x then n = n + 8 - n // 8
    else leave
  end
  return n

::method ended private
  use strict arg s
  if ";}{"~pos(s~right(1)) > 0 then return s
  return s || ";"

/* a line of C# that opens something and rightly has no ; */
::method javaHead private
  use strict arg T, a, b
  if T[a]~v == "}" | T[a]~v == "@" then return .true
  return wordpos(T[a]~v, "if for while else do try switch") > 0

::method cond private
  use strict arg c
  s = c~strip
  l = .CsLex~new(s)
  if l~tokens~items > 0 then if l~tokens[1]~v == "(" then if l~match(1) = l~tokens~items then return s
  return "(" || s || ")"

/* .nil: not a Python header. A String: why it cannot be C#. */
::method header private
  expose stack
  use strict arg lex, T, a, b, src, ind, lines, lineNo
  w = T[a]~v
  if T[a]~k \== "id" then return .nil
  r = self~ownHead(T, a, b, src, ind, lines, lineNo)
  if r \== .nil then return r
  if wordpos(w, "if elif else for while def class try except finally with") = 0 then return .nil
  /* the colon outside brackets */
  c = 0; depth = 0
  do k = a to b
    v = T[k]~v
    if T[k]~k \== "op" then iterate
    if v == "{" then return .nil
    if v == "(" | v == "[" then depth = depth + 1
    if v == ")" | v == "]" then depth = depth - 1
    if v == "?" then return .nil
    if v == ":" & depth = 0 then do; c = k; leave; end
  end
  if c = 0 then return .nil
  r = .directory~new
  r["code"] = "PYTHON_BLOCK"; r["flag"] = ""; r["first"] = .array~new; r["kind"] = w; r["name"] = ""; r["inline"] = ""
  if c < b then r["inline"] = src~substr(T[c + 1]~s, T[b]~e - T[c + 1]~s)
  between = ""
  if c > a + 1 then between = src~substr(T[a + 1]~s, T[c - 1]~e - T[a + 1]~s)
  r["what"] = w "...: and its indented block written with braces"
  select case w
    when "if" then do
      if between~changeStr("'", '"')~space(0) == '__name__=="__main__"' then do
        r["head"] = "{"
        r["what"] = "the __main__ guard left out: statements outside a class are the program in C#"
      end
      else r["head"] = "if" self~cond(between) "{"
    end
    when "elif" then r["head"] = "else if" self~cond(between) "{"
    when "else" then do
      if between \== "" then do
        if between~word(1) \== "if" then return .nil
        r["head"] = "else if" self~cond(between~subWord(2)) "{"
      end
      else r["head"] = "else {"
    end
    when "while" then r["head"] = "while" self~cond(between) "{"
    when "try", "finally" then r["head"] = w "{"
    when "except" then do
      r["code"] = "PYTHON_EXCEPT"
      parse var between type " as " name
      type = type~strip; name = name~strip
      if name == "" then name = "e"
      if type == "" then type = "Exception"
      if type~left(1) == "(" then type = type~substr(2, type~length - 2)~changeStr(",", " |")~space
      new = .array~new
      do one over type~makeArray("|")
        new~append(self~exception(one~strip))
      end
      n = new[1]
      r["head"] = "catch (" || n name || ") {"
      if new~items > 1 then do
        n = new~makeString("L", " or ")
        r["head"] = "catch (Exception" name || ") when (" || name "is" n || ") {"
      end
      r["what"] = "except" type "written as" r["head"]~strip("T", "{")~strip
      if n~changeStr(" or ", " | ") \== type then r["flag"] = "A"
    end
    when "for" then return self~forHeader(between, r)
    when "class" then do
      if self~braced(lines, lineNo) then return .nil
      r["code"] = "PYTHON_CLASS"
      parse var between name "(" base ")"
      name = name~strip; base = base~strip
      r["name"] = name
      r["head"] = "class" name "{"
      if base \== "" & base \== "object" then r["head"] = "class" name ":" base "{"
      r["what"] = "class" name || ": written with braces"
      f = self~fields(lines, lineNo, ind)
      if f~isA(.String) then return f
      if f~items > 0 then do
        r["what"] = r["what"] || ", and the fields __init__ sets declared (C# needs them, with their types)"
        r["first"] = f
      end
    end
    when "def" then return self~defHeader(between, r, ind, lines, lineNo)
    when "with" then do
      p = between~lastPos(" as ")
      if p = 0 then return "with without a name has no direct C# form"
      r["head"] = "using (var" between~substr(p + 4)~strip "=" between~left(p - 1)~strip || ") {"
      r["what"] = "with .. as written as using (..)"
    end
    otherwise return .nil
  end
  return r

/* C#'s own head with Python's colon: for (int i = 0; ..):   public int F(int a): */
::method ownHead private
  use strict arg T, a, b, src, ind, lines, lineNo
  if T[b]~v \== ":" | b < a + 3 then return .nil
  if T[b - 1]~v \== ")" then return .nil
  o = 0
  do k = a + 1 to b; if T[k]~v == "(" then do; o = k; leave; end; end
  if o = 0 then return .nil
  l = .CsLex~new(src~substr(T[o]~s, T[b - 1]~e - T[o]~s))
  if l~match(1) \= l~tokens~items then return .nil
  if wordpos(T[a]~v, "for foreach") > 0 then do
    if o \= a + 1 then return .nil
    if T[a]~v == "for" & src~substr(T[o]~s, T[b]~s - T[o]~s)~pos(";") = 0 then return .nil
  end
  else do
    if o < a + 2 | T[o - 1]~k \== "id" then return .nil
    if wordpos(T[a]~v, "def if elif else while class return case for try except with new await throw async") > 0 then return .nil
    do k = a to o - 1
      if T[k]~k \== "id" & wordpos(T[k]~v, "< > [ ] , ? >> .") = 0 then return .nil
    end
  end
  /* what follows must be its body, further in, and not : base(..) */
  do i = lineNo + 1 to lines~items
    if lines[i]~strip == "" then iterate
    if self~width(lines[i]) <= ind then return .nil
    w = lines[i]~strip
    if w~left(4) == "base" | w~left(4) == "this" & w~substr(5, 1) == "(" | w~left(1) == "{" then return .nil
    leave
  end
  r = .directory~new
  r["code"] = "PYTHON_BLOCK"; r["flag"] = ""; r["first"] = .array~new; r["kind"] = "own"; r["name"] = ""; r["inline"] = ""
  r["head"] = src~substr(T[a]~s, T[b - 1]~e - T[a]~s) "{"
  r["what"] = "a C# head with Python's colon: its indented block written with braces"
  return r

/* x: int = 0  ->  int x = 0 ; a field when directly in a class. "" = not one */
::method annotated private
  expose stack
  use strict arg T, a, b, src
  if b < a + 2 | T[a]~k \== "id" then return ""
  if T[a + 1]~v \== ":" | wordpos(T[a]~v, "case default else try finally public private lambda") > 0 then return ""
  q = 0; depth = 0
  do k = a + 2 to b
    if wordpos(T[k]~v, "( [ {") > 0 then depth = depth + 1
    if wordpos(T[k]~v, ") ] }") > 0 then depth = depth - 1
    if T[k]~v == "=" & depth = 0 then do; q = k; leave; end
  end
  field = .false
  if stack~items > 0 then field = stack~lastItem["kind"] == "class"
  e = b; if q > 0 then e = q - 1
  if q = 0 & \field then return ""
  jt = self~type(src~substr(T[a + 2]~s, T[e]~e - T[a + 2]~s))
  if jt == "" then return ""
  n = jt T[a]~v
  if field then n = "public" n
  if q > 0 then do
    v = src~substr(T[q + 1]~s, T[b]~e - T[q + 1]~s)
    if v == "{}" | v == "[]" | v == "set()" then v = "new()"
    n = n "=" v
  end
  return n || ";"

/* the fields a Python class makes in __init__: self.x = x. An Array of
   declarations, or a String: why one has no type */
::method fields private
  use strict arg lines, from, ind
  out = .array~new; params = .directory~new; seen = .set~new; in = .false
  do i = from + 1 to lines~items
    l = lines[i]~strip
    if l == "" then iterate
    if self~width(lines[i]) <= ind then leave
    if l~word(1) == "def" then do
      in = l~pos("__init__") > 0
      params = .directory~new
      if in then do
        parse var l "(" ps
        do a over self~split(ps~left(max(0, ps~lastPos(")") - 1)))
          parse var a n ":" t "="
          if t~strip \== "" then params[n~strip] = self~type(t)
        end
      end
      iterate
    end
    if \in | l~left(5) \== "self." then iterate
    lt = .CsLex~new(l)~tokens
    if lt~items < 5 then iterate
    n = lt[3]~v
    if wordpos(lt[4]~v, "= :") = 0 | seen~hasIndex(n) then iterate
    seen~put(n)
    t = ""
    if lt[4]~v == ":" then do
      do k over lt; if k~v == "=" then do; t = self~type(l~substr(lt[4]~e, k~s - lt[4]~e)); leave; end; end
    end
    else do
      v = l~substr(lt[4]~e)~strip
      one = lt~items = 5
      select
        when params~hasIndex(v) then t = params[v]
        when one & (v == "True" | v == "False") then t = "bool"
        when one & wordpos(lt[5]~k, "str sq") > 0 then t = "string"
        when one & lt[5]~k == "num" then do; t = "int"; if v~pos(".") > 0 then t = "double"; end
        when lt[5]~v == "f" then t = "string"
        when lt[5]~k == "id" & lt[5]~v~left(1)~verify(xrange("A", "Z")) = 0 & lt~items > 6 then if lt[6]~v == "(" then t = lt[5]~v
        otherwise nop
      end
    end
    if t == "" then return "nothing says the type of the field" n || ", and C# needs one"
    out~append("public" t n || ";")
  end
  return out

/* if x > 5 {   for x in xs {  : Go's, Swift's and Rust's heads */
::method noBrackets private
  expose text
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items - 3
    v = T[i]~v
    if T[i]~k \== "id" | wordpos(v, "if while for foreach switch") = 0 then iterate
    if i > 1 then if wordpos(T[i - 1]~v, ". for") > 0 | T[i - 1]~v == ")" & v \== "if" then iterate
    if T[i + 1]~v == "(" then do
      m = lex~match(i + 1)
      if m = 0 | m >= T~items then iterate
      if wordpos(T[m + 1]~v, "&& || == != < > <= >= + - * / . and or in is") = 0 then iterate
    end
    b = 0; q = 0; depth = 0
    do j = i + 1 to T~items
      if wordpos(T[j]~v, "( [") > 0 then depth = depth + 1
      if wordpos(T[j]~v, ") ]") > 0 then depth = depth - 1
      if depth < 0 | T[j]~v == ";" | T[j]~v == "}" then leave
      if T[j]~v == "in" & q = 0 then q = j
      if T[j]~v == "{" & depth = 0 then do
        if wordpos(T[j - 1]~v, "is not and or switch with ,") > 0 | T[j - 1]~k == "op" & T[j - 1]~v == "(" then do; j = max(j, lex~match(j)); iterate; end
        if T[j - 1]~v == "]" & text~substr(T[i]~s, T[j]~s - T[i]~s)~pos("new") > 0 then do; j = max(j, lex~match(j)); iterate; end
        b = j; leave
      end
    end
    if b <= i + 1 then iterate
    if lex~lineOf(T[b]~s) > lex~lineOf(T[i]~s) + 8 then iterate
    if v == "for" & q = 0 then iterate
    lead = "("
    if v == "for" & q = i + 2 then lead = "(var "
    s~append(.array~of(T[i + 1]~s, 0, lead)); s~append(.array~of(T[b - 1]~e, 0, ")"))
    if v == "for" then s~append(.array~of(T[i]~e, 0, "each"))
    self~note("BRACKETS_ADDED", T[i]~s, "C# wants ( ) round what follows" v)
  end
  self~apply(s)

/* { "a": 1 } after a new Dictionary, and new { Name: "x" } */
::method pairs private
  expose text
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  do i = 2 to T~items - 3
    if T[i]~v \== "{" then iterate
    if \(T[i - 1]~v == "new" | wordpos(T[i - 1]~v, "> ) = return ( ,") > 0) then iterate
    if T[i + 2]~v \== ":" | wordpos(T[i + 1]~k, "str sq num id") = 0 then iterate
    m = lex~match(i)
    if m = 0 then iterate
    named = T[i + 1]~k == "id" & T[i - 1]~v \== ">"
    st = i + 1
    k = i + 1; colon = 0; ok = .true; part = .array~new
    do while k <= m
      if wordpos(T[k]~v, "( [ {") > 0 | T[k]~k == "is" then do; k = lex~match(k) + 1; iterate; end
      if T[k]~v == ":" & colon = 0 then colon = k
      if T[k]~v == "," | k = m then do
        if st < k then do
          if colon = 0 then do; ok = .false; leave; end
          if named then part~append(.array~of(T[colon]~s, 1, " ="))
          else do
            part~append(.array~of(T[st]~s, 0, "["))
            part~append(.array~of(T[colon]~s, 1, "] ="))
          end
        end
        st = k + 1; colon = 0
      end
      k = k + 1
    end
    if \ok then iterate
    s~appendAll(part)
    if named then self~note("PAIRS", T[i]~s, "Name: value in new { } is Name = value in C#")
    else self~note("PAIRS", T[i]~s, 'key: value in { } is ["key"] = value in C#')
  end
  self~apply(s)

/* function add(a, b) {  : JavaScript's, with no type to be had */
::method untyped private
  expose text fixer stopped
  lex = .CsLex~new(text); T = lex~tokens
  do i = 1 to T~items - 4
    if T[i]~v \== "function" | T[i + 1]~k \== "id" | T[i + 2]~v \== "(" then iterate
    if T[i + 3]~k == "id" & wordpos(T[i + 4]~v, ", )") > 0 then do
      fixer~note("NO_FIX", lex~lineOf(T[i]~s), "function" T[i + 1]~v || ": parameter" T[i + 3]~v "has no type, and C# needs one")
      stopped = .true
      return
    end
  end

/* d = {"a": 1}   and   a, b = b, a */
::method pythonLiterals private
  expose text isPython
  if text~pos("=") = 0 then return
  lex = .CsLex~new(text); T = lex~tokens; n = T~items
  s = .array~new
  do i = 3 to n - 3
    if T[i]~v \== "{" | T[i - 1]~v \== "=" | T[i - 2]~k \== "id" then iterate
    if i > 3 then if T[i - 3]~k == "id" | wordpos(T[i - 3]~v, "> ] ? .") > 0 then if lex~lineOf(T[i - 3]~s) = lex~lineOf(T[i]~s) & wordpos(T[i - 3]~v, "var let const") = 0 then iterate
    if wordpos(T[i + 1]~k, "str sq num") = 0 | T[i + 2]~v \== ":" then iterate
    m = lex~match(i)
    if m = 0 then iterate
    kt = self~plainType(T[i + 1]); vt = ""; ok = kt \== ""; k = i + 1
    do while k < m
      if k + 2 >= m + 1 then do; ok = .false; leave; end
      if T[k + 1]~v \== ":" | self~plainType(T[k]) \== kt then do; ok = .false; leave; end
      one = self~plainType(T[k + 2])
      if one == "" then do; ok = .false; leave; end
      if vt == "" then vt = one
      if one \== vt then do
        if wordpos(one, "int double") > 0 & wordpos(vt, "int double") > 0 then vt = "double"
        else vt = "object"
      end
      k = k + 3
      if k < m then if T[k]~v \== "," then do; ok = .false; leave; end
      k = k + 1
    end
    if \ok then iterate
    s~append(.array~of(T[i]~s, 0, "new Dictionary<" || kt || "," vt || "> "))
    self~note("COLLECTION_MADE", T[i]~s, "a dict of" kt "to" vt "is a Dictionary<" || kt || "," vt || ">")
  end
  self~apply(s)
  /* a, b = b, a */
  lex = .CsLex~new(text); T = lex~tokens; n = T~items
  s = .array~new; line = 0
  do i = 1 to n
    if lex~lineOf(T[i]~s) = line then iterate
    line = lex~lineOf(T[i]~s)
    e = i
    do while e < n; if lex~lineOf(T[e + 1]~s) \= line then leave; e = e + 1; end
    if T[e]~v == ";" then e = e - 1
    if e < i + 4 then iterate
    if T[i]~k \== "id" | T[i + 1]~v \== "," then iterate
    q = 0; fresh = .true
    do j = i to e
      if T[j]~v == "=" then do; q = j; leave; end
      if (j - i) // 2 = 0 & T[j]~k \== "id" then leave
      if (j - i) // 2 = 1 & T[j]~v \== "," then leave
      if (j - i) // 2 = 0 then do k = 1 to i - 1; if T[k]~v == T[j]~v then do; fresh = .false; leave; end; end
    end
    if q = 0 | q = e then iterate
    names = (q - i + 1) % 2
    if self~split(text~substr(T[q + 1]~s, T[e]~e - T[q + 1]~s))~items = names then do
      s~append(.array~of(T[q + 1]~s, 0, "(")); s~append(.array~of(T[e]~e, 0, ")"))
    end
    else if self~split(text~substr(T[q + 1]~s, T[e]~e - T[q + 1]~s))~items \= 1 then iterate
    w = "("; if fresh then w = "var ("
    s~append(.array~of(T[i]~s, 0, w)); s~append(.array~of(T[q - 1]~e, 0, ")"))
    self~note("TUPLE", T[i]~s, "several names set at once are in ( ) in C#")
  end
  self~apply(s)

::method plainType private
  use strict arg t1
  select
    when wordpos(t1~k, "str sq") > 0 then return "string"
    when t1~k == "num" then do; if t1~v~pos(".") > 0 then return "double"; return "int"; end
    when wordpos(t1~v, "True False true false") > 0 then return "bool"
    otherwise return ""
  end

::method exception private
  use strict arg n
  a = .CsNames~lookup("ERROR", n)
  if a == "" then return n
  return a

::method split private        /* at commas outside brackets */
  use strict arg s
  r = .array~new
  l = .CsLex~new(s)
  T = l~tokens; st = 1; depth = 0
  do t1 over T
    if t1~k == "is" then depth = depth + 1
    if t1~k == "ie" then depth = depth - 1
    if t1~k \== "op" then iterate
    if wordpos(t1~v, "( [ {") > 0 then depth = depth + 1
    if wordpos(t1~v, ") ] }") > 0 then depth = depth - 1
    if t1~v == "," & depth = 0 then do; r~append(s~substr(st, t1~s - st)~strip); st = t1~e; end
  end
  if s~substr(st)~strip \== "" then r~append(s~substr(st)~strip)
  return r

::method forHeader private
  use strict arg between, r
  r["code"] = "PYTHON_FOR"
  p = between~pos(" in ")
  if p = 0 then return .nil
  target = between~left(p - 1)~strip
  over1 = between~substr(p + 4)~strip
  if target~left(1) == "(" then target = target~substr(2, target~length - 2)~strip
  l = .CsLex~new(over1); T = l~tokens
  callOf = ""; args = .array~new
  if T~items > 2 then if T[2]~v == "(" then if l~match(2) = T~items then do
    callOf = T[1]~v
    args = self~split(over1~substr(T[2]~e, T~lastItem~s - T[2]~e))
  end
  if callOf == "range" & target~pos(",") = 0 then do
    from = "0"; step = "1"
    if args~items = 1 then to = args[1]
    else do; from = args[1]; to = args[2]; end
    if args~items = 3 then step = args[3]
    x = target
    if x == "_" then x = "i"
    select
      when step == "1" then r["head"] = "for (int" x "=" from || ";" x "<" to || ";" x || "++) {"
      when step~space(0) == "-1" then r["head"] = "for (int" x "=" from || ";" x ">" to || ";" x || "--) {"
      when step~left(1) == "-" then r["head"] = "for (int" x "=" from || ";" x ">" to || ";" x "-=" step~substr(2)~strip || ") {"
      when step~datatype("W") then r["head"] = "for (int" x "=" from || ";" x "<" to || ";" x "+=" step || ") {"
      otherwise return "range with the step" step || ": its sign decides the test, and it is not known"
    end
    r["what"] = "for" target "in" over1 "written as a counted loop"
    return r
  end
  names = self~split(target)
  if callOf == "enumerate" & names~items = 2 & args~items = 1 then do
    r["head"] = "foreach (var (" || names[2] || "," names[1] || ") in" args[1] || ".Select((item, index) => (item, index))) {"
    r["what"] = "enumerate written with Select, which counts too"
    return r
  end
  if callOf == "zip" & args~items = 2 then over1 = args[1] || ".Zip(" || args[2] || ")"
  if names~items > 1 & over1~right(8) == ".items()" then over1 = over1~left(over1~length - 8)
  if names~items > 1 then do
    r["head"] = "foreach (var (" || names~makeString("L", ", ") || ") in" over1 || ") {"
    r["what"] = "for" target "in" over1 "written with foreach, taking each item apart"
    return r
  end
  r["head"] = "foreach (var" target "in" over1 || ") {"
  r["what"] = "for" target "in" over1 "written as foreach (var" target "in" over1 || ")"
  return r

::method defHeader private
  expose stack
  use strict arg between, r, ind, lines, lineNo
  r["code"] = "PYTHON_DEF"
  p = between~pos("("); q = between~lastPos(")")
  if p = 0 | q < p then return .nil
  name = between~left(p - 1)~strip
  l = .CsLex~new(between)
  o = l~indexAt(p)
  q = l~tokens[l~match(o)]~s
  params = self~split(between~substr(p + 1, q - p - 1))
  tail = between~substr(q + 1)~strip
  self1 = .false
  list = .array~new
  do a over params
    if a == "self" | a == "cls" then do; self1 = a == "self"; iterate; end
    if a~left(1) == "*" then return "parameter" a "of" name || ": C# has no direct form for it"
    dv = ""
    l1 = .CsLex~new(a)~tokens
    do t1 over l1
      if t1~v == "=" then do; dv = " =" a~substr(t1~e)~strip; a = a~left(t1~s - 1)~strip; leave; end
    end
    if dv == " = None" then dv = " = null"
    if dv == " = True" | dv == " = False" then dv = dv~lower
    parse var a pn ":" pt
    pn = pn~strip; pt = pt~strip
    if pt == "" then do
      if pn~words = 2 then do; list~append(pn); iterate; end
      return "parameter" pn "of" name "has no type, and C# needs one"
    end
    jt = self~type(pt)
    if jt == "" then return "the type" pt "of parameter" pn "has no known C# form"
    list~append(jt pn || dv)
  end
  ret = ""
  if tail~left(2) == "->" then do
    ret = tail~substr(3)~strip
    if ret == "None" then ret = "void"
    else do
      jt = self~type(ret)
      if jt == "" then return "the return type" ret "of" name "has no known C# form"
      ret = jt
    end
  end
  args = "(" || list~makeString("L", ", ") || ")"
  if name == "__init__" then do
    cn = ""
    if stack~items > 0 then cn = stack~lastItem["name"]
    if cn == "" then return "__init__ outside a class"
    r["head"] = "public" cn || args "{"
    r["what"] = "__init__ made the constructor of" cn
    return r
  end
  if ret == "" then do
    /* does the body return a value? */
    do i = lineNo + 1 to lines~items
      s = lines[i]~strip
      if s == "" then iterate
      if self~width(lines[i]) <= ind then leave
      if s~word(1) == "return" & s~words > 1 & s~word(2) \== "None" then return name "returns a value but does not say of what type, and C# needs one"
    end
    if r["inline"]~word(1) == "return" & r["inline"]~words > 1 then return name "returns a value but does not say of what type, and C# needs one"
    ret = "void"
  end
  head = ret name || args "{"
  select case name
    when "__str__", "__repr__" then head = "public override string ToString() {"
    when "__len__" then head = "public int Count" || args "{"
    otherwise do
      if \self1 then head = "static" head
      if stack~items > 0 then if stack~lastItem["kind"] == "class" then do
        if name~left(1) == "_" then head = "private" head
        else head = "public" head
      end
    end
  end
  r["head"] = head
  r["what"] = "def" name "written as" head~strip("T", "{")~strip
  return r

/* a Python type hint as a C# type; "" when unknown */
::method type
  use strict arg t
  s = t~strip
  if s~left(1) == '"' then s = s~strip(, '"')
  p = s~pos("[")
  if p > 0 & s~right(1) == "]" then do
    outer = s~left(p - 1)~strip; inner = self~split(s~substr(p + 1, s~length - p - 1))
    if outer~pos(".") > 0 then outer = outer~substr(outer~lastPos(".") + 1)
    if inner~items = 0 then return outer || "[]"
    args = .array~new
    do x over inner
      j = self~type(x)
      if j == "" then return ""
      args~append(j)
    end
    j = args~makeString("L", ", ")
    select case outer~lower
      when "list", "sequence" then return "List<" || j || ">"
      when "iterable", "iterator", "generator" then return "IEnumerable<" || args[1] || ">"
      when "set" then return "HashSet<" || j || ">"
      when "dict", "mapping" then return "Dictionary<" || j || ">"
      when "tuple" then do; if args~items < 2 then return ""; return "(" || j || ")"; end
      when "optional" then return self~orNull(j)
      otherwise return ""
    end
  end
  p = s~pos("|")
  if p > 0 then do
    parse var s x "|" y
    if y~strip \== "None" then return ""
    j = self~type(x)
    if j == "" then return ""
    return self~orNull(j)
  end
  select case s
    when "int" then return "int"
    when "float" then return "double"
    when "bool" then return "bool"
    when "str" then return "string"
    when "bytes" then return "byte[]"
    when "Decimal" then return "decimal"
    when "object", "Any" then return "object"
    when "list" then return "List<object>"
    when "dict" then return "Dictionary<object, object>"
    when "set" then return "HashSet<object>"
    when "datetime" then return "DateTime"
    when "tuple" then return ""
    otherwise nop
  end
  if s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789.") = 0 then return s
  return ""

/* value types take a ?; a class can be null already */
::method orNull private
  use strict arg j
  if .CsWords~numeric(j) | j == "bool" | j == "DateTime" then return j || "?"
  return j

/* ---- words and operators ---- */
::method words private
  expose text fixer isPython
  lex = .CsLex~new(text); T = lex~tokens
  n = T~items
  s = .array~new
  /* a name someone set or reached through a dot is a name, whatever its case */
  declared = .set~new
  do j = 1 to n
    if T[j]~k \== "id" then iterate
    if j < n then if T[j + 1]~v == "=" then declared~put(T[j]~v)
    if j > 1 then if T[j - 1]~v == "." then declared~put(T[j]~v)
  end
  legal = "Object String Boolean Byte SByte Double Decimal Char Enum Delegate Event True False Null This Base Lock"
  i = 0
  do while i < n
    i = i + 1
    t1 = T[i]
    prev = .nil; nxt = .nil
    if i > 1 then prev = T[i - 1]
    if i < n then nxt = T[i + 1]
    if t1~k == "op" then do
      if t1~v == "===" | t1~v == "!==" then do
        s~append(.array~of(t1~s, 3, t1~v~left(2)))
        self~note("OPERATOR", t1~s, "C# has no" t1~v)
      end
      if t1~v == "->" & nxt \== .nil then do
        s~append(.array~of(t1~s, 2, "=>"))
        self~note("LAMBDA", t1~s, "a lambda's -> is => in C#")
      end
      iterate
    end
    if t1~k \== "id" | nxt == .nil then iterate
    if prev \== .nil then if prev~v == "." then do
      /* Parallel.for( : a keyword cannot be a name, and .NET's names begin with a capital */
      if .CsWords~keyword(t1~v) & nxt~v == "(" & wordpos(t1~v, "this base new") = 0 then do
        w = t1~v~left(1)~upper || t1~v~substr(2)
        if t1~v == "foreach" then w = "ForEach"
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("CASE_FIXED", t1~s, t1~v "is spelled" w)
      end
      iterate
    end
    v = t1~v
    before = .false
    if prev \== .nil then before = self~operandEndsAt(prev)
    /* System.in is a name, whatever the word is */
    if i > 2 then if T[i - 2]~v == "." & prev~k == "id" then before = .true
    after = self~operandStartsAt(nxt) | nxt~v == "not"
    select
      when (v == "and" | v == "or") & after & (before | self~typeEndsAt(prev)) then do
        if self~inPattern(T, i) then iterate
        /* boolean and(...) { is a method someone wrote */
        if nxt~v == "(" & prev~k == "id" & i > 2 then if wordpos(T[i - 2]~v, "public private protected static final ; { }") > 0 then iterate
        w = "&&"
        if v == "or" then w = "||"
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("WORD_OPERATOR", t1~s, v "is" w "in C#")
      end
      when v == "not" & \before & after then do
        if nxt~v == "in" then iterate
        if prev \== .nil then if prev~v == "is" then iterate
        if self~inPattern(T, i) then iterate
        e = lex~operandEnd(i + 1)
        wrap = .false
        if e > 0 & e < n then wrap = wordpos(T[e + 1]~v, "== != < > <= >= + - * / is in instanceof") > 0
        if wrap then do
          /* Python's not covers the whole comparison */
          k = e
          do while k < n
            if wordpos(T[k + 1]~v, "and or && || ) ; , { ? :") > 0 then leave
            k = k + 1
            if wordpos(T[k]~v, "( [") > 0 then k = max(k, lex~match(k))
          end
          s~append(.array~of(t1~s, nxt~s - t1~s, "!("))
          s~append(.array~of(T[k]~e, 0, ")"))
        end
        else s~append(.array~of(t1~s, nxt~s - t1~s, "!"))
        self~note("WORD_OPERATOR", t1~s, "not is ! in C#")
      end
      when v == "is" & before then nop     /* C#'s own word: x is null */
      when (v == "elif" | v == "elsif" | v == "elseif") & nxt~v == "(" then do
        s~append(.array~of(t1~s, t1~e - t1~s, "else if"))
        self~note("WORD_OPERATOR", t1~s, v "is else if in C#")
      end
      when v == "raise" & nxt~k == "id" then do
        ex = self~exception(nxt~v)
        w = "throw"
        flag = ""
        if i + 2 <= n then if T[i + 2]~v == "(" then w = "throw new"
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        if ex \== nxt~v then do; s~append(.array~of(nxt~s, nxt~e - nxt~s, ex)); flag = "A"; end
        self~note("RAISE", t1~s, "raise" nxt~v "written as" w ex, flag)
      end
      when (v == "let" | v == "val") & nxt~k == "id" then do
        w = "var"; query = .false                    /* from x in xs let y = .. */
        do j = i - 1 to 1 by -1
          if wordpos(T[j]~v, "; { }") > 0 then leave
          if T[j]~v == "from" then query = .true
        end
        if query then iterate
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("DECLARATION_WORD", t1~s, v "is" w "in C#")
      end
      when v == "const" & nxt~k == "id" & i + 2 <= n then do
        /* const x = 5 : C#'s const needs a type */
        if T[i + 2]~v \== "=" & T[i + 2]~v \== "of" & T[i + 2]~v \== "in" then iterate
        s~append(.array~of(t1~s, t1~e - t1~s, "var"))
        self~note("DECLARATION_WORD", t1~s, "const without a type is var in C#")
      end
      when v == "instanceof" then do
        s~append(.array~of(t1~s, t1~e - t1~s, "is"))
        self~note("WORD_OPERATOR", t1~s, "instanceof is is in C#")
      end
      when v == "self" & isPython & i < n then do
        if nxt~v \== "." then iterate
        s~append(.array~of(t1~s, t1~e - t1~s, "this"))
        self~note("NAME_FIXED", t1~s, "self is this in C#")
      end
      when wordpos(v, "None True False") > 0 & isPython then do
        w = .CsNames~lookup("VALUE", v)
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("NAME_FIXED", t1~s, v "is" w "in C#")
      end
      when wordpos(v, "int float double long bool string") > 0 & nxt~v == "(" & \before then do
        if prev \== .nil then if prev~k == "id" & wordpos(prev~v, "return") = 0 then iterate
        m = lex~match(i + 1)
        if m = 0 then iterate
        w = v
        if v == "float" then w = "double"
        if lex~operandEnd(i + 2) = m - 1 then do
          s~append(.array~of(t1~s, nxt~e - t1~s, "(" || w || ") "))
          s~append(.array~of(T[m]~s, 1, ""))
        end
        else s~append(.array~of(t1~s, t1~e - t1~s, "(" || w || ") "))
        self~note("CAST_CALL", t1~s, v || "(x) is a cast in C#: (" || w || ") (x)")
      end
      when .CsWords~keyword(v~lower) & v \== v~lower & wordpos(v, legal) = 0 then do
        if declared~hasIndex(v) & nxt~k \== "id" then iterate
        /* [Params(1)]  [In, Out] : attributes */
        if prev \== .nil then if prev~v == "[" | (nxt~v == "]" & prev~v == ",") then iterate
        /* string Short { get; }   ImmutableArray<int> Default = */
        if wordpos(nxt~v, "{ ; = , ( =>") > 0 & prev \== .nil then do
          if wordpos(prev~v, "> ] ?") > 0 then iterate
          if prev~k == "id" & wordpos(prev~v~lower, "public private protected internal static sealed abstract virtual override async readonly partial return else new do in and or not await throw case yield using unsafe select where orderby by on equals") = 0 then iterate
        end
        if wordpos(nxt~v, "= . ) , -> =>") > 0 & v~lower \== "this" & v~lower \== "super" then iterate
        if nxt~v == ";" | nxt~v == ":" then if prev \== .nil then if wordpos(prev~v, "; { } ) else") = 0 then iterate
        s~append(.array~of(t1~s, t1~e - t1~s, v~lower))
        self~note("KEYWORD_CASE", t1~s, "C#'s keyword is" v~lower || ", not" v)
      end
      when v == "Class " & nxt~k == "id", self~opens(prev) then do
        s~append(.array~of(t1~s, t1~e - t1~s, "class"))
        self~note("KEYWORD_CASE", t1~s, "C#'s keyword is class, not Class")
      end
      otherwise nop
    end
  end
  self~apply(s)

/* and, or and not are C#'s own words inside a pattern: x is > 1 and < 5 */
::method inPattern private
  use strict arg T, i
  asked = .false
  do j = i - 1 to 1 by -1
    v = T[j]~v
    if v == "is" | v == "case" then do; asked = .true; leave; end
    if wordpos(v, "( ; { } && || , ? : [ => if while return") > 0 then leave
  end
  if asked then do
    /* what follows is a pattern only if it is not a condition of its own */
    if i = T~items then return .true
    do j = i + 1 to T~items
      v = T[j]~v
      if wordpos(v, ") ; { } , ? : and or && ||") > 0 then return .true
      if wordpos(v, "== != is ! (") > 0 then return .false
      if wordpos(v, "< > <= >=") > 0 & j > i + 1 then if T[j - 1]~v \== "not" then return .false
    end
    return .true
  end
  do j = i + 1 to T~items
    v = T[j]~v
    if v == "=>" then return .true
    if wordpos(v, "( ) ; { } , ? :") > 0 then return .false
  end
  return .false

::method opens private
  use strict arg t
  if t == .nil then return .true
  return wordpos(t~v~lower, "public private protected final abstract static ; } {") > 0

/* for (T x : xs), for (x of xs), for (T x in xs), forEach (T x in xs) */
::method forEach private
  expose text
  lex = .CsLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items - 4
    v = T[i]~v
    if wordpos(v, "for foreach forEach ForEach") = 0 | T[i]~k \== "id" | T[i + 1]~v \== "(" then iterate
    if i > 1 then if T[i - 1]~v == "." then iterate
    m = lex~match(i + 1)
    if m = 0 then iterate
    k = 0
    do j = i + 3 to m - 1
      if wordpos(T[j]~v, "; ?") > 0 then leave
      if wordpos(T[j]~v, "in of :") > 0 then if T[j - 1]~k == "id" | T[j - 1]~v == ")" then do; k = j; leave; end
    end
    if k = 0 then iterate
    if v == "foreach" & T[k]~v == "in" & k > i + 3 then iterate
    if v \== "foreach" then s~append(.array~of(T[i]~s, T[i]~e - T[i]~s, "foreach"))
    if T[k]~v \== "in" then do
      w = "in"
      if text~substr(T[k]~s - 1, 1) \== " " then w = " in"
      if text~substr(T[k]~e, 1) \== " " then w = w || " "
      s~append(.array~of(T[k]~s, T[k]~e - T[k]~s, w))
    end
    if k = i + 3 then s~append(.array~of(T[i + 2]~s, 0, "var "))
    self~note("FOREACH", T[i]~s, "a loop over items written as foreach (T x in items)")
  end
  self~apply(s)

/* [f(x) for x in xs if c] */
::method comprehensions private
  expose text
  do pass = 1 to 40
    lex = .CsLex~new(text); T = lex~tokens
    done = .false
    do i = 1 to T~items - 5
      if T[i]~v \== "[" then iterate
      m = lex~match(i)
      if m = 0 then iterate
      f = 0; n = 0; c = 0; depth = 0
      do k = i + 1 to m - 1
        if wordpos(T[k]~v, "( [ {") > 0 then depth = depth + 1
        if wordpos(T[k]~v, ") ] }") > 0 then depth = depth - 1
        if depth > 0 then iterate
        if T[k]~v == "for" & f = 0 then f = k
        else if T[k]~v == "for" then f = -1
        if T[k]~v == "in" & n = 0 & f > 0 then n = k
        if T[k]~v == "if" & n > 0 & c = 0 then c = k
      end
      if f < i + 2 | n \= f + 2 then iterate
      x = T[f + 1]~v
      e = m; if c > 0 then e = c
      item = text~substr(T[i + 1]~s, T[f - 1]~e - T[i + 1]~s)
      from = text~substr(T[n + 1]~s, T[e - 1]~e - T[n + 1]~s)
      l = .CsLex~new(from)
      if l~operandEnd(1) \= l~tokens~items then from = "(" || from || ")"
      new = from
      if c > 0 then new = new || ".Where(" || x "=>" text~substr(T[c + 1]~s, T[m - 1]~e - T[c + 1]~s) || ")"
      if item \== x then new = new || ".Select(" || x "=>" item || ")"
      self~note("COMPREHENSION", T[i]~s, "a list comprehension written with Where, Select and ToList")
      self~apply(.array~of(.array~of(T[i]~s, T[m]~e - T[i]~s, new || ".ToList()")))
      done = .true
      leave
    end
    if \done then leave
  end

/* a if c else b */
::method ternary private
  expose text
  do pass = 1 to 50
    lex = .CsLex~new(text); T = lex~tokens
    done = .false
    do i = 3 to T~items - 3
      if T[i]~v \== "if" | T[i]~k \== "id" then iterate
      if \self~operandEndsAt(T[i - 1]) then iterate
      if T[i - 1]~v == ")" then do
        m = lex~match(i - 1)
        if m > 1 then if wordpos(T[m - 1]~v, "if while for") > 0 then iterate
      end
      e = 0; depth = 0
      do k = i + 1 to T~items
        v = T[k]~v
        if wordpos(v, "( [") > 0 then depth = depth + 1
        if wordpos(v, ") ]") > 0 then depth = depth - 1
        if depth < 0 | wordpos(v, "; { }") > 0 then leave
        if v == "else" & depth = 0 then do; e = k; leave; end
      end
      if e = 0 then iterate
      st = 0; depth = 0
      do k = i - 1 to 1 by -1
        v = T[k]~v
        if wordpos(v, ") ]") > 0 then depth = depth + 1
        if wordpos(v, "( [") > 0 then depth = depth - 1
        if depth < 0 | (depth = 0 & wordpos(v, "= return ,") > 0) then do; st = k + 1; leave; end
        if wordpos(v, "; { }") > 0 then leave
      end
      if st = 0 then iterate
      a = text~substr(T[st]~s, T[i - 1]~e - T[st]~s)
      c = text~substr(T[i + 1]~s, T[e - 1]~e - T[i + 1]~s)
      self~note("TERNARY", T[i]~s, "x if c else y written as c ? x : y")
      self~apply(.array~of(.array~of(T[st]~s, T[e]~e - T[st]~s, c "?" a ":")))
      done = .true
      leave
    end
    if \done then leave
  end

/* a in b, a not in b */
::method membership private
  expose text
  do pass = 1 to 50
    lex = .CsLex~new(text); T = lex~tokens
    done = .false
    do i = 2 to T~items - 1
      if T[i]~v \== "in" | T[i]~k \== "id" then iterate
      literal = T[i + 1]~v == "["
      p = i - 1; neg = ""
      if T[p]~v == "not" then do; p = p - 1; neg = "!"; end
      if p < 1 then iterate
      a = lex~operandStart(p); b = lex~operandEnd(i + 1)
      if literal then b = lex~match(i + 1)
      if a = 0 | b = 0 then iterate
      if self~itsOwnIn(lex, i, a) then iterate
      if literal then set = "new[] {" text~substr(T[i + 1]~e, T[b]~s - T[i + 1]~e) "}"
      else set = text~substr(T[i + 1]~s, T[b]~e - T[i + 1]~s)
      new = neg || set || ".Contains(" || text~substr(T[a]~s, T[p]~e - T[a]~s) || ")"
      self~note("MEMBERSHIP", T[i]~s, "in written as Contains")
      self~apply(.array~of(.array~of(T[a]~s, T[b]~e - T[a]~s, new)))
      done = .true
      leave
    end
    if \done then leave
  end

/* the in of foreach (T x in xs), of a query (from x in xs) and of a parameter */
::method itsOwnIn private
  use strict arg lex, i, a
  T = lex~tokens
  if a > 1 then if wordpos(T[a - 1]~v, "from join") > 0 then return .true
  if wordpos(T[i - 1]~v, "( , <") > 0 then return .true
  depth = 0
  do j = i - 1 to 2 by -1
    if T[j]~v == ")" then depth = depth + 1
    if T[j]~v == ";" | T[j]~v == "{" then return .false
    if T[j]~v == "(" then do
      if depth = 0 then return wordpos(T[j - 1]~v, "foreach for") > 0
      depth = depth - 1
    end
  end
  return .false

::method powers private
  expose text
  do pass = 1 to 50
    lex = .CsLex~new(text); T = lex~tokens
    done = .false
    /* the last one first: ** joins from the right */
    do i = T~items - 1 to 2 by -1
      if T[i]~v \== "**" then iterate
      a = lex~operandStart(i - 1); b = lex~operandEnd(i + 1)
      if a = 0 | b = 0 then iterate
      new = "Math.Pow(" || text~substr(T[a]~s, T[i - 1]~e - T[a]~s) || "," text~substr(T[i + 1]~s, T[b]~e - T[i + 1]~s) || ")"
      self~note("POWER", T[i]~s, "C# has no **: Math.Pow, which gives a double")
      self~apply(.array~of(.array~of(T[a]~s, T[b]~e - T[a]~s, new)))
      done = .true
      leave
    end
    if \done then leave
  end

/* x[1:3] is x[1..3], x[-2:] is x[^2..] */
::method slices private
  expose text
  do pass = 1 to 50
    lex = .CsLex~new(text); T = lex~tokens
    done = .false
    do i = 2 to T~items - 1
      if T[i]~v \== "[" then iterate
      if \self~operandEndsAt(T[i - 1]) then iterate
      if wordpos(T[i + 1]~v, "return assembly module field param property method type event") > 0 then iterate      /* an attribute's target */
      m = lex~match(i)
      if m = 0 then iterate
      c = 0; depth = 0; many = 0
      do k = i + 1 to m - 1
        if wordpos(T[k]~v, "( [ {") > 0 then depth = depth + 1
        if wordpos(T[k]~v, ") ] }") > 0 then depth = depth - 1
        if T[k]~v == "?" then do; many = 9; leave; end
        if T[k]~v == ":" & depth = 0 then do; many = many + 1; if c = 0 then c = k; end
      end
      if many \= 1 then iterate
      from = self~fromEnd(text~substr(T[i]~e, T[c]~s - T[i]~e)~strip)
      to = self~fromEnd(text~substr(T[c]~e, T[m]~s - T[c]~e)~strip)
      self~note("SLICE", T[i]~s, "a slice [a:b] is [a..b] in C#")
      self~apply(.array~of(.array~of(T[i]~s, T[m]~e - T[i]~s, "[" || from || ".." || to || "]")))
      done = .true
      leave
    end
    if \done then leave
  end

::method fromEnd private
  use strict arg x
  if x~left(1) == "-" then return "^" || x~substr(2)~strip
  return x

/* import os / from typing import List: Python's libraries */
::method pythonImports private
  expose text isPython
  if \isPython then return
  known = "typing math os sys re json random datetime collections dataclasses abc functools itertools __future__ time"
  out = .array~new; first = 0; n = 0
  lines = text~makeArray("0a"x)
  do l over lines
    n = n + 1
    w = l~word(1)
    if l~left(1) \== " " & (w == "import" | w == "from") & wordpos(l~word(2)~makeArray(".")[1], known) > 0 & l~pos(";") = 0 then do
      if first = 0 then first = n
      iterate
    end
    out~append(l)
  end
  if first = 0 then return
  self~noteLine("PYTHON_IMPORT", first, "Python's own library imports left out", "")
  text = out~makeString("L", "0a"x) || "0a"x

/* Java's class and method heads */
::method javaHeads private
  expose text
  lex = .CsLex~new(text); T = lex~tokens; n = T~items
  s = .array~new
  i = 0
  do while i < n
    i = i + 1
    t1 = T[i]; v = t1~v
    if t1~k \== "id" | i = n then iterate
    nxt = T[i + 1]
    prev = ""; if i > 1 then prev = T[i - 1]~v
    if prev == "." then iterate
    select
      when v == "import" | v == "package" then do
        if i > 1 & wordpos(prev, "; }") = 0 then iterate
        j = i
        do while j < n; if T[j]~v == ";" then leave; j = j + 1; end
        if T[j]~v \== ";" then iterate
        path = text~substr(nxt~s, T[j]~s - nxt~s)
        if v == "package" then do
          s~append(.array~of(t1~s, t1~e - t1~s, "namespace"))
          self~note("JAVA_IMPORT", t1~s, "package is namespace in C#")
        end
        else if wordpos(path~makeArray(".")[1], "java javax static") > 0 then do
          cut = T[j]~e - t1~s
          if text~substr(T[j]~e, 1) == "0a"x then cut = cut + 1
          s~append(.array~of(t1~s, cut, ""))
          self~note("JAVA_IMPORT", t1~s, "import" path || ": Java's library, left out")
        end
        else do
          s~append(.array~of(t1~s, t1~e - t1~s, "using"))
          self~note("JAVA_IMPORT", t1~s, "import is using in C#")
        end
        i = j
      end
      when v == "extends" & nxt~k == "id" then do
        s~append(.array~of(t1~s, t1~e - t1~s, ":"))
        self~note("INHERITANCE", t1~s, "extends is : in C#")
      end
      when v == "implements" & nxt~k == "id" then do
        w = ":"; at = t1~s
        do j = i - 1 to max(1, i - 12) by -1
          if T[j]~v == "extends" then do; w = ","; leave; end
          if wordpos(T[j]~v, "class { ; }") > 0 then leave
        end
        len = t1~e - t1~s
        if w == "," then do; at = T[i - 1]~e; len = t1~e - at; end
        s~append(.array~of(at, len, w))
        self~note("INHERITANCE", t1~s, "implements is" w "in C#")
      end
      when v == "throws" & prev == ")" then do
        j = i
        do while j < n; if wordpos(T[j]~v, "{ ;") > 0 then leave; j = j + 1; end
        s~append(.array~of(t1~s, T[j]~s - t1~s, ""))
        self~note("THROWS_REMOVED", t1~s, "C# methods do not declare what they throw")
        i = j
      end
      when v == "@Override" then do
        /* the word goes after public, protected or internal */
        j = i + 1
        do while j < n
          if wordpos(T[j]~v, "public protected internal private") = 0 then leave
          j = j + 1
        end
        s~append(.array~of(t1~s, nxt~s - t1~s, ""))
        if T[j]~v \== "override" then s~append(.array~of(T[j]~s, 0, "override "))
        if j = i + 1 then s~append(.array~of(T[j]~s, 0, "public "))
        self~note("JAVA_OVERRIDE", t1~s, "@Override is the word override in C#")
      end
      when v == "@SuppressWarnings" | v == "@SafeVarargs" | v == "@FunctionalInterface" then do
        e = t1~e
        if nxt~v == "(" then do; m = lex~match(i + 1); if m = 0 then iterate; e = T[m]~e; i = m; end
        if i < n then e = T[i + 1]~s
        s~append(.array~of(t1~s, e - t1~s, ""))
        self~note("JAVA_ANNOTATION", t1~s, v~substr(2) "is Java's own: left out")
      end
      when v == "@Deprecated" then do
        s~append(.array~of(t1~s, t1~e - t1~s, "[Obsolete]"))
        self~note("JAVA_ANNOTATION", t1~s, "@Deprecated is [Obsolete] in C#")
      end
      when v == "synchronized" & nxt~v == "(" then do
        s~append(.array~of(t1~s, t1~e - t1~s, "lock"))
        self~note("JAVA_WORD", t1~s, "synchronized (x) is lock (x) in C#")
      end
      when v == "synchronized" & nxt~k == "id" then do
        k = i
        do while k > 1
          if wordpos(T[k - 1]~v, "public private protected static override virtual") = 0 then leave
          k = k - 1
        end
        s~append(.array~of(t1~s, nxt~s - t1~s, ""))
        s~append(.array~of(T[k]~s, 0, "[System.Runtime.CompilerServices.MethodImpl(System.Runtime.CompilerServices.MethodImplOptions.Synchronized)] "))
        self~note("JAVA_WORD", t1~s, "a synchronized method is one marked MethodImplOptions.Synchronized in C#")
      end
      when v == "default" & nxt~k == "id" & wordpos(prev, "{ } ; public") > 0 then do
        s~append(.array~of(t1~s, nxt~s - t1~s, ""))
        self~note("JAVA_WORD", t1~s, "an interface method with a body needs no default in C#")
      end
      when v == "try" & nxt~v == "(" then do
        m = lex~match(i + 1)
        if m = 0 | m >= n then iterate
        if T[m + 1]~v \== "{" then iterate
        b = lex~match(m + 1)
        if b = 0 then iterate
        do j = i + 2 to m - 1; if T[j]~v == ";" & j < m - 1 then leave; end
        if j < m then iterate                                        /* several resources */
        caught = .false
        if b < n then caught = wordpos(T[b + 1]~v, "catch finally") > 0
        w = "using"
        if caught then do; w = "try { using"; s~append(.array~of(T[b]~e, 0, " }")); end
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("JAVA_WORD", t1~s, "try (resource) is using (resource) in C#")
      end
      when v == "catch" & nxt~v == "(" then do
        m = lex~match(i + 1)
        if m < i + 5 then iterate
        types = .array~new; ok = .true
        do j = i + 2 to m - 2 by 2
          if T[j]~k \== "id" | (j < m - 2 & T[j + 1]~v \== "|") then do; ok = .false; leave; end
          types~append(self~exception(T[j]~v))
        end
        if \ok | types~items < 2 | T[m - 1]~k \== "id" then iterate
        s~append(.array~of(nxt~e, T[m]~e - nxt~e, "Exception" T[m - 1]~v || ") when (" || T[m - 1]~v "is" types~makeString("L", " or ") || ")"))
        self~note("JAVA_WORD", t1~s, "catch (A | B e) is catch (Exception e) when (e is A or B) in C#")
      end
      when nxt~v == "." & i + 2 <= n, T[i + 2]~v == "class" then do
        s~append(.array~of(t1~s, T[i + 2]~e - t1~s, "typeof(" || v || ")"))
        self~note("JAVA_WORD", t1~s, v || ".class is typeof(" || v || ") in C#")
        i = i + 2
      end
      when v == "final" & \(nxt~k == "id" & (prev == "" | wordpos(prev, "; { } ( , ) public private protected static internal") > 0)) then nop      /* a name */
      when v == "final" then do
        w = ""; why = "a final local or parameter is an ordinary one in C#"
        if nxt~v == "class" then do; w = "sealed"; why = "a final class is sealed in C#"; end
        else if self~atClassLevel(lex, i) then do
          j = i
          do while j < n; if wordpos(T[j]~v, "= ; (") > 0 then leave; j = j + 1; end
          if T[j]~v == "(" then why = "methods are final already in C#"
          else do; w = "readonly"; why = "a final field is readonly in C#"; end
        end
        if w == "" then s~append(.array~of(t1~s, nxt~s - t1~s, ""))
        else s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("JAVA_FINAL", t1~s, why)
      end
      when v == "super" & nxt~v == "(" & i + 5 <= n, T[i + 2]~v == ")" & T[i + 3]~v == "." then do
        if T[i + 4]~v \== "__init__" then do
          s~append(.array~of(t1~s, T[i + 2]~e - t1~s, "base"))
          self~note("JAVA_SUPER", t1~s, "super() is base in C#")
          iterate
        end
        m = lex~match(i + 5)
        if m = 0 | m >= n | prev \== "{" | i < 4 then iterate
        if T[m + 1]~v \== ";" | T[i - 2]~v \== ")" then iterate
        s~append(.array~of(T[i - 2]~e, 0, " : base" || text~substr(T[i + 5]~s, T[m]~e - T[i + 5]~s)))
        s~append(.array~of(t1~s, T[m + 1]~e - t1~s, ""))
        self~note("JAVA_SUPER", t1~s, "super().__init__(..) is : base(..) on the constructor's head in C#")
        i = m
      end
      when v == "super" & nxt~v == "." then do
        s~append(.array~of(t1~s, t1~e - t1~s, "base"))
        self~note("JAVA_SUPER", t1~s, "super is base in C#")
      end
      when v == "super" & nxt~v == "(" & prev == "{" & i > 3 then do
        m = lex~match(i + 1)
        if m = 0 | m >= n then iterate
        if T[m + 1]~v \== ";" | T[i - 2]~v \== ")" then iterate
        s~append(.array~of(T[i - 2]~e, 0, " : base" || text~substr(nxt~s, T[m]~e - nxt~s)))
        s~append(.array~of(t1~s, T[m + 1]~e - t1~s, ""))
        self~note("JAVA_SUPER", t1~s, "super(..) is : base(..) on the constructor's head in C#")
      end
      otherwise nop
    end
  end
  self~apply(s)
  /* String... a  ->  params String[] a ;   <T> T f(..)  ->  T f<T>(..) */
  lex = .CsLex~new(text); T = lex~tokens; n = T~items
  s = .array~new
  do i = 1 to n - 3
    if i > 1, T[i]~v == "<" & wordpos(T[i - 1]~v, "public private protected static ; { }") > 0 then do
      m = lex~typeArguments(i)
      if m = 0 | m + 2 >= n then iterate
      do j = m + 1 to min(n, m + 14)
        if wordpos(T[j]~v, "( ; { = )") > 0 then leave
      end
      if j > n then iterate
      if T[j]~v \== "(" | T[j - 1]~k \== "id" | j < m + 3 then iterate
      s~append(.array~of(T[i]~s, T[m + 1]~s - T[i]~s, ""))
      s~append(.array~of(T[j]~s, 0, text~substr(T[i]~s, T[m]~e - T[i]~s)))
      self~note("JAVA_GENERIC", T[i]~s, "<T> before the return type goes after the method's name in C#")
    end
    if T[i]~v == "Map" & T[i + 1]~v == "." & T[i + 2]~v == "Entry" then do
      s~append(.array~of(T[i]~s, T[i + 2]~e - T[i]~s, "KeyValuePair"))
      self~note("NAME_FIXED", T[i]~s, "Map.Entry is KeyValuePair in C#")
    end
    d = 0
    if T[i]~v == "..." then d = 1
    if T[i]~v == ".." & T[i + 1]~v == "." then d = 2
    if T[i]~v == "." & T[i + 1]~v == "." & T[i + 2]~v == "." then d = 3
    if d > 0 & i + d <= n then if T[i + d]~k == "id" & (T[i - 1]~k == "id" | T[i - 1]~v == ">") then do
      k = i - 1
      do while k > 1
        if wordpos(T[k - 1]~v, "( ,") > 0 then leave
        k = k - 1
      end
      s~append(.array~of(T[k]~s, 0, "params "))
      s~append(.array~of(T[i]~s, T[i + d - 1]~e - T[i]~s, "[]"))
      self~note("JAVA_WORD", T[i]~s, "Type... name is params Type[] name in C#")
    end
  end
  self~apply(s)

/* is token i directly inside a class body? */
::method atClassLevel private
  use strict arg lex, i
  T = lex~tokens; depth = 0
  do j = i - 1 to 1 by -1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then do
      if depth = 0 then do
        if j = 1 then return .false
        do k = j - 1 to 1 by -1
          if wordpos(T[k]~v, "; { }") > 0 then return .false
          if wordpos(T[k]~v, "class struct record interface enum") > 0 then return .true
          if T[k]~v == ")" then return .false
        end
        return .false
      end
      depth = depth - 1
    end
    if T[j]~v == ")" & depth = 0 then nop
  end
  return .false
