/* JavaPython.cls -- Java written by someone thinking in another language.
 *  Architecture: Tom Dyer (LLMs who have hallucinated the language and
 *    thought they were writing Python).  Code: Claude (Opus 5.6), 2026-12-21.
 *
 *  Runs only on text the Java parser has already refused, so right Java is
 *  never touched. It rewrites what cannot be Java at all (blocks by colon
 *  and indentation, # comments, 'strings', and/or/not, === , f"...", keyword
 *  casing); the compiler then judges the whole.
 *
 *  What Java needs and the text does not say (the type of a parameter or of
 *  a returned value) is never guessed: NO_FIX says what is missing.
 *
 *  Edit codes: SMART_CHARS QUOTES DOCSTRING HASH_COMMENT TEMPLATE_STRING
 *  FLOOR_DIVISION PYTHON_BLOCK PYTHON_DEF PYTHON_CLASS PYTHON_FOR
 *  PYTHON_EXCEPT SEMICOLONS WORD_OPERATOR OPERATOR POWER KEYWORD_CASE
 *  FOREACH MEMBERSHIP TERNARY LAMBDA RAISE ARRAY_LITERAL COLLECTION_MADE(A)
 *  SLICE(A) CAST_CALL DECLARATION_WORD NAME_FIXED
 */
::requires "JavaLex.cls"

::class JavaPython public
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
  self~floorDivision
  self~strings
  self~hashes
  self~lambdas
  self~blocks
  if stopped then return text
  self~words
  self~forEach
  self~ternary
  self~membership
  self~powers
  self~brackets
  return text

::method note private
  expose fixer
  use strict arg code, pos, what, f = ""
  fixer~note(code, .JavaLex~new(self~now)~lineOf(pos), what, f)

::method now private
  expose text
  return text

::method apply private
  expose text fixer
  use strict arg splices
  text = fixer~apply(text, splices)

::method operandEndsAt private
  use strict arg t
  if wordpos(t~k, "num str chr tb sq bt") > 0 then return .true
  if t~v == ")" | t~v == "]" then return .true
  if t~k \== "id" then return .false
  return \(.JavaWords~keyword(t~v)) & wordpos(t~v, "and or not in is lambda elif print") = 0 | wordpos(t~v, "true false null this") > 0

/* int.class, or the > of  x instanceof List<?>  */
::method typeEndsAt private
  use strict arg t
  if t == .nil then return .false
  return t~v == "class" | t~v == ">" | t~v == ">>"

::method operandStartsAt private
  use strict arg t
  if wordpos(t~k, "num str chr tb sq bt") > 0 then return .true
  if wordpos(t~v, "( ! - [") > 0 then return .true
  if t~k \== "id" then return .false
  return \(.JavaWords~keyword(t~v)) | wordpos(t~v, "true false null this new") > 0

/* console.log and Console.WriteLine */
::method console private
  expose text isPython
  lex = .JavaLex~new(text); T = lex~tokens
  s = .array~new
  /* the compiler says nothing of print(x) when it does not know x */
  if isPython then do i = 1 to T~items - 1
    if T[i]~v \== "print" | T[i + 1]~v \== "(" then iterate
    m = lex~match(i + 1)
    if m = 0 | m = i + 2 then iterate
    if i > 1 then if T[i - 1]~v == "." | T[i - 1]~v == "def" then iterate
    parts = self~split(text~substr(T[i + 1]~e, T[m]~s - T[i + 1]~e))
    if parts~makeString("L", " ")~pos("=") > 0 then iterate
    j = parts[1]
    if parts~items > 1 then do
      if j~left(1) \== '"' & j~left(1) \== "'" then j = '"" +' j
      do k = 2 to parts~items
        p = .JavaLex~new(parts[k]); x = parts[k]
        if p~operandEnd(1) \= p~tokens~items & x~left(2) \== 'f"' & x~left(2) \== "f'" then x = "(" || x || ")"
        j = j '+ " " +' x
      end
    end
    s~append(.array~of(T[i]~s, T[m]~e - T[i]~s, "System.out.println(" || j || ")"))
    self~note("NAME_FIXED", T[i]~s, "Java has no print(): System.out.println")
  end
  self~apply(s)
  lex = .JavaLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items - 3
    if T[i]~k \== "id" | T[i + 1]~v \== "." | T[i + 3]~v \== "(" then iterate
    w = T[i]~v || "." || T[i + 2]~v
    if i > 1 then if T[i - 1]~v == "." then iterate
    n = ""
    if wordpos(w, "console.log Console.WriteLine fmt.Println") > 0 then n = "System.out.println"
    if w == "Console.Write" then n = "System.out.print"
    if w == "console.error" then n = "System.err.println"
    if n == "" then iterate
    s~append(.array~of(T[i]~s, T[i + 2]~e - T[i]~s, n))
    self~note("NAME_FIXED", T[i]~s, w "is not Java:" n)
  end
  self~apply(s)

/* characters a word processor put in, outside strings and comments */
::method smart private
  expose text
  marks = .array~of("e2809c"x, "e2809d"x, "e28098"x, "e28099"x, "c2a0"x, "e28093"x, "e28094"x, "e2808b"x)
  asc = .array~of('"', '"', "'", "'", " ", "-", "-", "")
  at = 0
  do pass = 1 to 20
    if text~verify(xrange("80"x, "ff"x), "M") = 0 then leave
    lex = .JavaLex~new(text)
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
  do l over text~makeArray("0a"x)
    s = l~strip
    if s~right(1) \== ":" then do
      h = s~pos("#")
      if h > 1 then s = s~left(h - 1)~strip
    end
    if s~right(1) == ":" & wordpos(s~word(1)~strip("T", ":"), "if elif else for while def class try except finally with") > 0 & s~pos("{") = 0 then return .true
  end
  return .false

/* a // b in a Python-shaped text is division, not a comment */
::method floorDivision private
  expose text
  if \self~pythonic then return
  told = .set~new
  do pass = 1 to 50
    lex = .JavaLex~new(text); T = lex~tokens
    done = .false
    do c over lex~comments
      if c~k \== "com" | c~v~left(2) \== "//" then iterate
      rest = c~v~substr(3)
      i = lex~indexAt(c~s) - 1
      if i < 1 then iterate
      p = T[i]
      if \self~operandEndsAt(p) then iterate
      if text~substr(p~e, c~s - p~e)~pos("0a"x) > 0 then iterate
      r = .JavaLex~new(rest)
      if r~tokens~items = 0 then iterate
      e = r~operandEnd(1)
      if e = 0 then iterate
      if e < r~tokens~items then if r~tokens[e + 1]~k \== "op" & wordpos(r~tokens[e + 1]~v, "if else and or not in is for") = 0 then do
        if told~hasIndex(rest) then iterate
        told~put(rest)
        self~note("FLOOR_DIVISION", c~s, "what follows // is left as the comment it is in Java; if a division was meant, it is lost", "A")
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
      self~note("FLOOR_DIVISION", c~s, "Python's // is a comment in Java: Math.floorDiv, which rounds down as Python does")
      self~apply(.array~of(.array~of(T[a]~s, stop - T[a]~s, "Math.floorDiv(" || left || "," right || ")")))
      done = .true
      leave
    end
    if \done then leave
  end

::method javaString private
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

/* f"..{x}..", `..${x}..`, $"..{x}.." */
::method template private
  use strict arg body, open
  parts = .array~new
  lit = ""
  i = 1
  do while i <= body~length
    c = body~substr(i, open~length)
    if open == "{" & (body~substr(i, 2) == "{{" | body~substr(i, 2) == "}}") then do; lit = lit || body~subchar(i); i = i + 2; iterate; end
    if c == open then do
      q = body~pos("}", i)
      if q = 0 then return ""
      x = body~substr(i + open~length, q - i - open~length)~strip
      if lit \== "" | parts~items = 0 then parts~append(self~javaString(lit))
      lit = ""
      spec = ""
      p = x~pos(":")
      if p > 0 then do; spec = x~substr(p + 1)~strip; x = x~left(p - 1)~strip; end
      if x == "" then return ""
      lx = .JavaLex~new(x)
      if spec \== "" then do
        if spec~right(1) \== "f" | spec~left(1) \== "." | \spec~substr(2, spec~length - 2)~datatype("W") then return ""
        x = 'String.format("%' || spec || '",' x || ")"
      end
      else if lx~operandEnd(1) \= lx~tokens~items then x = "(" || x || ")"
      parts~append(x)
      i = q + 1
      iterate
    end
    lit = lit || body~subchar(i)
    i = i + 1
  end
  if lit \== "" | parts~items = 0 then parts~append(self~javaString(lit))
  if parts[1] == '""' & parts~items > 1 then if parts[2]~left(14) == "String.format(" then parts~delete(1)
  r = parts~makeString("L", " + ")
  if parts~items > 1 then r = "(" || r || ")"
  return r

::method strings private
  expose text
  lex = .JavaLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items
    t1 = T[i]
    if wordpos(t1~k, "str sq tb bt") = 0 then iterate
    prefix = ""
    at = t1~s
    if i > 1 then if T[i - 1]~k == "id" & T[i - 1]~e = t1~s then do
      if wordpos(T[i - 1]~v, "f F r R b u $") > 0 then do; prefix = T[i - 1]~v~lower; at = T[i - 1]~s; end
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
        self~note("TEMPLATE_STRING", at, "a `...` template joined with +")
      end
      when prefix == "f" | prefix == "$" then do
        n = self~template(body, "{")
        if n == "" then iterate
        s~append(.array~of(at, t1~e - at, n))
        self~note("TEMPLATE_STRING", at, 'an f"..." string joined with +')
      end
      when prefix == "r" then do
        s~append(.array~of(at, t1~e - at, self~javaString(body~changeStr("\", "\\"))))
        self~note("QUOTES", at, "a raw string with its backslashes doubled")
      end
      when t1~k == "sq" | prefix \== "" then do
        s~append(.array~of(at, t1~e - at, self~javaString(body)))
        self~note("QUOTES", at, "a string in single quotes put in double quotes")
      end
      when t1~k == "tb" then do
        first = body~makeArray("0a"x)
        if body~pos("0a"x) = 0 then n = self~javaString(body)
        else if first[1]~strip \== "" then n = '"""' || "0a"x || body || '"""'
        else iterate
        s~append(.array~of(at, t1~e - at, n))
        self~note("QUOTES", at, 'Java''s """ needs a new line after it')
      end
      otherwise nop
    end
  end
  self~apply(s)

::method hashes private
  expose text
  lex = .JavaLex~new(text)
  s = .array~new
  do c over lex~comments
    if c~k == "hash" then s~append(.array~of(c~s, 1, "//"))
  end
  if s~items = 0 then return
  self~note("HASH_COMMENT", s[1][1], "# comments written with //")
  self~apply(s)

::method lambdas private
  expose text
  lex = .JavaLex~new(text); T = lex~tokens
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
      s~append(.array~of(T[j]~s, 1, ") ->"))
    end
    else do
      s~append(.array~of(T[i]~s, T[i + 1]~s - T[i]~s, ""))
      s~append(.array~of(T[j]~s, 1, " ->"))
    end
    self~note("LAMBDA", T[i]~s, "a Python lambda written with ->")
  end
  self~apply(s)

/* ---- blocks by colon and indentation ---- */
::method blocks private
  expose text stack out fixer stopped
  if \self~pythonic then return
  nl = "0a"x
  src = text~changeStr("0d"x, "")
  lex = .JavaLex~new(src); T = lex~tokens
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
      /* what Java needs is not there: leave the text alone */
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
      add = ""
      last = T[b]
      if last~k \== "op" | wordpos(last~v, ") ] ++ --") > 0 then if T[a]~v \== "@" then do
        /* a line that goes on with a dot or an operator is not finished */
        goes = .false
        if b < T~items then goes = wordpos(T[b + 1]~v, ". + - * / && || ? : { and or ) ]") > 0 & T[b + 1]~k \== "str"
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

/* a line of Java that opens something and rightly has no ; */
::method javaHead private
  use strict arg T, a, b
  if T[a]~v == "}" | T[a]~v == "@" then return .true
  return wordpos(T[a]~v, "if for while else do try switch") > 0

::method cond private
  use strict arg c
  s = c~strip
  l = .JavaLex~new(s)
  if l~tokens~items > 0 then if l~tokens[1]~v == "(" then if l~match(1) = l~tokens~items then return s
  return "(" || s || ")"

/* .nil: not a Python header. A String: why it cannot be Java. */
::method header private
  expose stack
  use strict arg lex, T, a, b, src, ind, lines, lineNo
  w = T[a]~v
  if T[a]~k \== "id" then return .nil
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
        r["head"] = "public static void main(String[] args) {"
        r["what"] = "the __main__ guard made the main method"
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
      n = new~makeString("L", " | ")
      r["head"] = "catch (" || n name || ") {"
      r["what"] = "except" type "written as catch (" || n || ")"
      if n \== type then r["flag"] = "A"
    end
    when "for" then return self~forHeader(between, r)
    when "class" then do
      r["code"] = "PYTHON_CLASS"
      parse var between name "(" base ")"
      name = name~strip; base = base~strip
      r["name"] = name
      r["head"] = "class" name "{"
      if base \== "" & base \== "object" then r["head"] = "class" name "extends" base "{"
      r["what"] = "class" name || ": written with braces"
    end
    when "def" then return self~defHeader(between, r, ind, lines, lineNo)
    otherwise return "Python's with has no direct Java form: try-with-resources needs a declared resource"
  end
  return r

::method exception private
  use strict arg n
  select case n
    when "ValueError" then return "IllegalArgumentException"
    when "ZeroDivisionError" then return "ArithmeticException"
    when "IndexError" then return "IndexOutOfBoundsException"
    when "TypeError" then return "ClassCastException"
    when "RuntimeError" then return "RuntimeException"
    when "FileNotFoundError" then return "java.io.FileNotFoundException"
    when "IOError" then return "java.io.IOException"
    when "OSError" then return "java.io.IOException"
    when "NotImplementedError" then return "UnsupportedOperationException"
    when "BaseException" then return "Throwable"
    otherwise return n
  end

::method split private        /* at commas outside brackets */
  use strict arg s
  r = .array~new
  l = .JavaLex~new(s)
  T = l~tokens; st = 1; depth = 0
  do t1 over T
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
  l = .JavaLex~new(over1); T = l~tokens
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
    r["head"] = "for (int" names[1] "= 0;" names[1] "<" args[1] || ".size();" names[1] || "++) {"
    r["first"]~append("var" names[2] "=" args[1] || ".get(" || names[1] || ");")
    r["what"] = "enumerate written as a counted loop over a List"
    r["flag"] = "A"
    return r
  end
  if names~items = 2 & over1~right(8) == ".items()" then do
    r["head"] = "for (var entry :" over1~left(over1~length - 8) || ".entrySet()) {"
    r["first"]~append("var" names[1] "= entry.getKey();")
    r["first"]~append("var" names[2] "= entry.getValue();")
    r["what"] = "a loop over items() written over entrySet()"
    return r
  end
  if names~items \= 1 then return "a loop that unpacks" target "has no direct Java form"
  r["head"] = "for (var" target ":" over1 || ") {"
  r["what"] = "for" target "in" over1 "written as for (var" target ":" over1 || ")"
  return r

::method defHeader private
  expose stack
  use strict arg between, r, ind, lines, lineNo
  r["code"] = "PYTHON_DEF"
  p = between~pos("("); q = between~lastPos(")")
  if p = 0 | q < p then return .nil
  name = between~left(p - 1)~strip
  l = .JavaLex~new(between)
  o = l~indexAt(p)
  q = l~tokens[l~match(o)]~s
  params = self~split(between~substr(p + 1, q - p - 1))
  tail = between~substr(q + 1)~strip
  self1 = .false
  list = .array~new
  do a over params
    if a == "self" | a == "cls" then do; self1 = a == "self"; iterate; end
    if a~left(1) == "*" then return "parameter" a "of" name || ": Java has no direct form for it"
    if a~pos("=") > 0 then return "parameter" a~left(a~pos("=") - 1)~strip "of" name "has a default value: Java has none (write a second method that passes it)"
    parse var a pn ":" pt
    pn = pn~strip; pt = pt~strip
    if pt == "" then do
      if pn~words = 2 then do; list~append(pn); iterate; end
      return "parameter" pn "of" name "has no type, and Java needs one"
    end
    jt = self~type(pt)
    if jt == "" then return "the type" pt "of parameter" pn "has no known Java form"
    list~append(jt pn)
  end
  ret = ""
  if tail~left(2) == "->" then do
    ret = tail~substr(3)~strip
    if ret == "None" then ret = "void"
    else do
      jt = self~type(ret)
      if jt == "" then return "the return type" ret "of" name "has no known Java form"
      ret = jt
    end
  end
  args = "(" || list~makeString("L", ", ") || ")"
  if name == "__init__" then do
    cn = ""
    if stack~items > 0 then cn = stack~lastItem["name"]
    if cn == "" then return "__init__ outside a class"
    r["head"] = cn || args "{"
    r["what"] = "__init__ made the constructor of" cn
    return r
  end
  if ret == "" then do
    /* does the body return a value? */
    do i = lineNo + 1 to lines~items
      s = lines[i]~strip
      if s == "" then iterate
      if self~width(lines[i]) <= ind then leave
      if s~word(1) == "return" & s~words > 1 & s~word(2) \== "None" then return name "returns a value but does not say of what type, and Java needs one"
    end
    if r["inline"]~word(1) == "return" & r["inline"]~words > 1 then return name "returns a value but does not say of what type, and Java needs one"
    ret = "void"
  end
  head = ret name || args "{"
  select case name
    when "__str__", "__repr__" then head = "public String toString() {"
    when "__len__" then head = "public int size() {"
    otherwise if \self1 then head = "static" head
  end
  r["head"] = head
  r["what"] = "def" name "written as" head~strip("T", "{")~strip
  return r

/* a Python type hint as a Java type; "" when unknown */
::method type
  use strict arg t, boxed = .false
  s = t~strip
  if s~left(1) == '"' then s = s~strip(, '"')
  p = s~pos("[")
  if p > 0 & s~right(1) == "]" then do
    outer = s~left(p - 1)~strip; inner = self~split(s~substr(p + 1, s~length - p - 1))
    if outer~pos(".") > 0 then outer = outer~substr(outer~lastPos(".") + 1)
    if inner~items = 0 then return outer || "[]"
    args = .array~new
    do x over inner
      j = self~type(x, .true)
      if j == "" then return ""
      args~append(j)
    end
    j = args~makeString("L", ", ")
    select case outer~lower
      when "list", "sequence" then return "List<" || j || ">"
      when "iterable" then return "Iterable<" || j || ">"
      when "set" then return "Set<" || j || ">"
      when "dict", "mapping" then return "Map<" || j || ">"
      when "optional" then return j
      otherwise return ""
    end
  end
  p = s~pos("|")
  if p > 0 then do
    parse var s x "|" y
    if y~strip == "None" then return self~type(x, .true)
    return ""
  end
  select case s
    when "int" then if boxed then return "Integer"; else return "int"
    when "float" then if boxed then return "Double"; else return "double"
    when "bool" then if boxed then return "Boolean"; else return "boolean"
    when "str" then return "String"
    when "bytes" then return "byte[]"
    when "object", "Any" then return "Object"
    when "list" then return "List<Object>"
    when "dict" then return "Map<Object, Object>"
    when "set" then return "Set<Object>"
    when "tuple" then return ""
    otherwise nop
  end
  if s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_$0123456789.") = 0 then return s
  return ""

/* ---- words and operators ---- */
::method words private
  expose text fixer
  lex = .JavaLex~new(text); T = lex~tokens
  n = T~items
  s = .array~new
  /* a name someone set or reached through a dot is a name, whatever its case */
  declared = .set~new
  do j = 1 to n
    if T[j]~k \== "id" then iterate
    if j < n then if T[j + 1]~v == "=" then declared~put(T[j]~v)
    if j > 1 then if T[j - 1]~v == "." then declared~put(T[j]~v)
  end
  legal = "Boolean Byte Double Float Long Short Class Enum Package True False Null This"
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
        self~note("OPERATOR", t1~s, "Java has no" t1~v)
      end
      if t1~v == "=>" then do
        s~append(.array~of(t1~s, 2, "->"))
        self~note("LAMBDA", t1~s, "a lambda's => is -> in Java")
      end
      iterate
    end
    if t1~k \== "id" | nxt == .nil then iterate
    if prev \== .nil then if prev~v == "." then iterate
    v = t1~v
    before = .false
    if prev \== .nil then before = self~operandEndsAt(prev)
    /* System.in is a name, whatever the word is */
    if i > 2 then if T[i - 2]~v == "." & prev~k == "id" then before = .true
    after = self~operandStartsAt(nxt) | nxt~v == "not"
    select
      when (v == "and" | v == "or") & after & (before | self~typeEndsAt(prev)) then do
        /* boolean and(...) { is a method someone wrote */
        if nxt~v == "(" & prev~k == "id" & i > 2 then if wordpos(T[i - 2]~v, "public private protected static final ; { }") > 0 then iterate
        w = "&&"
        if v == "or" then w = "||"
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("WORD_OPERATOR", t1~s, v "is" w "in Java")
      end
      when v == "not" & \before & after then do
        if nxt~v == "in" then iterate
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
        self~note("WORD_OPERATOR", t1~s, "not is ! in Java")
      end
      when v == "is" & before then do
        w = "=="; e = t1~e
        if nxt~v == "not" then do; w = "!="; e = nxt~e; end
        else if \self~operandStartsAt(nxt) then iterate
        s~append(.array~of(t1~s, e - t1~s, w))
        self~note("WORD_OPERATOR", t1~s, "is written as" w)
        if nxt~v == "not" then i = i + 1
      end
      when (v == "elif" | v == "elsif" | v == "elseif") & nxt~v == "(" then do
        s~append(.array~of(t1~s, t1~e - t1~s, "else if"))
        self~note("WORD_OPERATOR", t1~s, v "is else if in Java")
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
        w = "var"
        if v == "val" then w = "final var"
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("DECLARATION_WORD", t1~s, v "is" w "in Java")
      end
      when v == "const" & nxt~k == "id" then do
        w = "final var"
        if i + 2 <= n then if T[i + 2]~v \== "=" & T[i + 2]~v \== "of" & T[i + 2]~v \== "in" then w = "final"
        s~append(.array~of(t1~s, t1~e - t1~s, w))
        self~note("DECLARATION_WORD", t1~s, "const is" w "in Java")
      end
      when wordpos(v, "int float double long") > 0 & nxt~v == "(" & \before then do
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
        self~note("CAST_CALL", t1~s, v || "(x) is a cast in Java: (" || w || ") (x)")
      end
      when .JavaWords~keyword(v~lower) & v \== v~lower & wordpos(v, legal) = 0 then do
        if declared~hasIndex(v) then iterate
        if wordpos(nxt~v, "= . ) , ->") > 0 & v~lower \== "this" & v~lower \== "super" then iterate
        if v == "Void" then do
          /* Void is a class: only a method that returns nothing is meant */
          if nxt~k \== "id" | i + 2 > n then iterate
          if T[i + 2]~v \== "(" then iterate
        end
        s~append(.array~of(t1~s, t1~e - t1~s, v~lower))
        self~note("KEYWORD_CASE", t1~s, "Java's keyword is" v~lower || ", not" v)
      end
      when v == "Class" & nxt~k == "id", self~opens(prev) then do
        s~append(.array~of(t1~s, t1~e - t1~s, "class"))
        self~note("KEYWORD_CASE", t1~s, "Java's keyword is class, not Class")
      end
      otherwise nop
    end
  end
  self~apply(s)

::method opens private
  use strict arg t
  if t == .nil then return .true
  return wordpos(t~v~lower, "public private protected final abstract static ; } {") > 0

/* foreach (T x in xs), for (x of xs), for (T x in xs) */
::method forEach private
  expose text
  lex = .JavaLex~new(text); T = lex~tokens
  s = .array~new
  do i = 1 to T~items - 4
    v = T[i]~v
    if wordpos(v, "for foreach forEach") = 0 | T[i]~k \== "id" | T[i + 1]~v \== "(" then iterate
    if i > 1 then if T[i - 1]~v == "." then iterate
    m = lex~match(i + 1)
    if m = 0 then iterate
    k = 0
    do j = i + 3 to m - 1
      if T[j]~v == ";" then leave
      if (T[j]~v == "in" | T[j]~v == "of") & T[j]~k == "id" then if T[j - 1]~k == "id" then do; k = j; leave; end
    end
    if k = 0 & v == "for" then iterate
    if v \== "for" then s~append(.array~of(T[i]~s, T[i]~e - T[i]~s, "for"))
    if k > 0 then do
      s~append(.array~of(T[k]~s, T[k]~e - T[k]~s, ":"))
      if k = i + 3 then s~append(.array~of(T[i + 2]~s, 0, "var "))
    end
    self~note("FOREACH", T[i]~s, "a loop over items written as for (T x : items)")
  end
  self~apply(s)

/* a if c else b */
::method ternary private
  expose text
  do pass = 1 to 50
    lex = .JavaLex~new(text); T = lex~tokens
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
    lex = .JavaLex~new(text); T = lex~tokens
    done = .false
    do i = 2 to T~items - 1
      if T[i]~v \== "in" | T[i]~k \== "id" then iterate
      p = i - 1; neg = ""
      if T[p]~v == "not" then do; p = p - 1; neg = "!"; end
      if p < 1 then iterate
      a = lex~operandStart(p); b = lex~operandEnd(i + 1)
      if a = 0 | b = 0 then iterate
      new = neg || text~substr(T[i + 1]~s, T[b]~e - T[i + 1]~s) || ".contains(" || text~substr(T[a]~s, T[p]~e - T[a]~s) || ")"
      self~note("MEMBERSHIP", T[i]~s, "in written as contains")
      self~apply(.array~of(.array~of(T[a]~s, T[b]~e - T[a]~s, new)))
      done = .true
      leave
    end
    if \done then leave
  end

::method powers private
  expose text
  do pass = 1 to 50
    lex = .JavaLex~new(text); T = lex~tokens
    done = .false
    /* the last one first: ** joins from the right */
    do i = T~items - 1 to 2 by -1
      if T[i]~v \== "**" then iterate
      a = lex~operandStart(i - 1); b = lex~operandEnd(i + 1)
      if a = 0 | b = 0 then iterate
      new = "Math.pow(" || text~substr(T[a]~s, T[i - 1]~e - T[a]~s) || "," text~substr(T[i + 1]~s, T[b]~e - T[i + 1]~s) || ")"
      self~note("POWER", T[i]~s, "Java has no **: Math.pow, which gives a double")
      self~apply(.array~of(.array~of(T[a]~s, T[b]~e - T[a]~s, new)))
      done = .true
      leave
    end
    if \done then leave
  end

/* [1, 2, 3] and x[1:3] */
::method brackets private
  expose text
  do pass = 1 to 50
    lex = .JavaLex~new(text); T = lex~tokens
    done = .false
    do i = 2 to T~items - 1
      if T[i]~v \== "[" then iterate
      m = lex~match(i)
      if m = 0 then iterate
      p = T[i - 1]
      if self~operandEndsAt(p) then do
        c = 0; depth = 0
        do k = i + 1 to m - 1
          if wordpos(T[k]~v, "( [ {") > 0 then depth = depth + 1
          if wordpos(T[k]~v, ") ] }") > 0 then depth = depth - 1
          if T[k]~v == "?" then leave
          if T[k]~v == ":" & depth = 0 then do; c = k; leave; end
        end
        if c = 0 then iterate
        a = lex~operandStart(i - 1)
        if a = 0 then iterate
        r = text~substr(T[a]~s, T[i - 1]~e - T[a]~s)
        from = text~substr(T[i]~e, T[c]~s - T[i]~e)~strip
        to = text~substr(T[c]~e, T[m]~s - T[c]~e)~strip
        if from~left(1) == "-" | to~left(1) == "-" | to~pos(":") > 0 then iterate
        if from == "" then from = "0"
        new = r || ".substring(" || from
        if to \== "" then new = new || "," to
        self~note("SLICE", T[i]~s, "a slice written as substring (for a List it would be subList)", "A")
        self~apply(.array~of(.array~of(T[a]~s, T[m]~e - T[a]~s, new || ")")))
        done = .true
        leave
      end
      if p~k == "id" & p~v \== "return" then iterate
      if p~v == ">" then iterate
      if wordpos(p~v, "= ( , return : ? [") = 0 then iterate
      loopIn = .false
      do k = i + 1 to m - 1
        if T[k]~v == "for" then loopIn = .true
      end
      if loopIn then iterate
      inner = text~substr(T[i]~e, T[m]~s - T[i]~e)~strip
      /* T[] name = [ ... ] */
      if p~v == "=" & i > 3 then if T[i - 3]~v == "]" then do
        self~note("ARRAY_LITERAL", T[i]~s, "an array's values go in { }")
        self~apply(.array~of(.array~of(T[i]~s, T[m]~e - T[i]~s, self~nested(inner))))
        done = .true
        leave
      end
      if inner == "" then new = "new ArrayList<>()"
      else new = "new ArrayList<>(List.of(" || inner || "))"
      self~note("COLLECTION_MADE", T[i]~s, "a [ ] list made" new, "A")
      self~apply(.array~of(.array~of(T[i]~s, T[m]~e - T[i]~s, new)))
      done = .true
      leave
    end
    if \done then leave
  end

/* inner lists of an array literal become { } too */
::method nested private
  use strict arg s
  l = .JavaLex~new(s); T = l~tokens
  x = "{" || s || "}"
  do i = 1 to T~items
    if T[i]~v \== "[" then iterate
    if i > 1 then if self~operandEndsAt(T[i - 1]) then iterate
    m = l~match(i)
    if m = 0 then iterate
    x = x~overlay("{", T[i]~s + 1)~overlay("}", T[m]~s + 1)
  end
  return x
