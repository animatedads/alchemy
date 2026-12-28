/* PyParse.cls -- Decision Python SLAM, part 1: read Python source into
 * nodes. The tokenizer and parser for the Python that short functions use
 * (definitions, assignment, if / while / for / try, expressions with
 * comprehensions, lambdas, slices and f-strings). Nothing is imported or
 * executed here; anything outside this subset is refused (PyUnsupported).
 *
 *  Architecture: Tom Dyer (SLAM reads code into nodes; the Python sector
 *                evaluates it itself, with no file, network or import access)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  A token is an Array: (type, value, line). Types: NAME NUM STR FSTR OP
 *  NEWLINE INDENT DEDENT END. A node is an Array whose first item names
 *  its kind ("def", "if", "bin", "call", ...); see PyInterp for each.
 */

::requires "PyValues.cls"

::class PyLexer public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method tokenize class
  use strict arg src
  src = src~changeStr("0d0a"x, "0a"x)~changeStr("0d"x, "0a"x) || "0a"x
  toks = .array~new
  indents = .array~of(0)
  depth = 0; pos = 1; n = src~length; line = 1; atStart = .true
  nl = "0a"x
  ops3 = "**= //= >>= <<= ..."
  ops2 = "** // == != <= >= += -= *= /= %= &= |= ^= -> := << >>"
  do forever
    if atStart & depth = 0 then do
      col = 0
      do while pos <= n
        c = src~subchar(pos)
        if c == " " then col = col + 1
        else if c == "09"x then col = (col % 8 + 1) * 8
        else leave
        pos = pos + 1
      end
      if pos > n then leave
      c = src~subchar(pos)
      if c == nl | c == "#" then do
        p2 = src~pos(nl, pos)
        pos = p2 + 1; line = line + 1
        iterate
      end
      if col > indents[indents~items] then do
        indents~append(col); toks~append(.array~of("INDENT", "", line))
      end
      else do while col < indents[indents~items]
        indents~delete(indents~items)
        toks~append(.array~of("DEDENT", "", line))
        if col > indents[indents~items] then raise syntax 98.900 array("PyUnsupported: bad indentation at line" line)
      end
      atStart = .false
    end
    if pos > n then leave
    c = src~subchar(pos)
    if c == " " | c == "09"x then do; pos = pos + 1; iterate; end
    if c == "#" then do; pos = src~pos(nl, pos); iterate; end
    if c == "\" & src~subchar(pos + 1) == nl then do; pos = pos + 2; line = line + 1; iterate; end
    if c == nl then do
      if depth = 0 then do
        if toks~items > 0 then if toks[toks~items][1] \= "NEWLINE" then toks~append(.array~of("NEWLINE", "", line))
        atStart = .true
      end
      pos = pos + 1; line = line + 1
      iterate
    end
    if c~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 | c~c2d > 127 then do
      e = pos
      do while e <= n
        d = src~subchar(e)
        if d~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789") \= 0 & d~c2d <= 127 then leave
        e = e + 1
      end
      word = src~substr(pos, e - pos)
      q = src~subchar(e)
      if (q == "'" | q == '"') & word~length <= 2 & word~lower~verify("rbfu") = 0 then do
        r = .PyLexer~readString(src, e, word~lower, line)
        toks~append(.array~of(r[1], r[2], line))
        line = line + r[4]
        pos = r[3]
        iterate
      end
      toks~append(.array~of("NAME", word, line))
      pos = e
      iterate
    end
    if c~datatype("W") | (c == "." & src~subchar(pos + 1)~datatype("W")) then do
      e = pos
      if src~substr(pos, 2)~lower = "0x" | src~substr(pos, 2)~lower = "0o" | src~substr(pos, 2)~lower = "0b" then do
        e = pos + 2
        do while e <= n & src~subchar(e)~verify("0123456789abcdefABCDEF_") = 0; e = e + 1; end
      end
      else do
        do while e <= n
          d = src~subchar(e)
          if d~verify("0123456789._") = 0 then e = e + 1
          else if (d == "e" | d == "E") then do
            e = e + 1
            if src~subchar(e)~verify("+-") = 0 then e = e + 1
          end
          else leave
        end
        if src~subchar(e)~lower = "j" then raise syntax 98.900 array("PyUnsupported: complex numbers")
      end
      toks~append(.array~of("NUM", src~substr(pos, e - pos)~changeStr("_", ""), line))
      pos = e
      iterate
    end
    if c == "'" | c == '"' then do
      r = .PyLexer~readString(src, pos, "", line)
      toks~append(.array~of(r[1], r[2], line))
      line = line + r[4]
      pos = r[3]
      iterate
    end
    t3 = src~substr(pos, 3); t2 = src~substr(pos, 2)
    if ops3~wordPos(t3) > 0 then do; toks~append(.array~of("OP", t3, line)); pos = pos + 3; iterate; end
    if ops2~wordPos(t2) > 0 then do; toks~append(.array~of("OP", t2, line)); pos = pos + 2; iterate; end
    if "([{"~pos(c) > 0 then depth = depth + 1
    if ")]}"~pos(c) > 0 then depth = depth - 1
    if "()[]{}:,;.+-*/%<>=!&|^~@"~pos(c) = 0 then raise syntax 98.900 array("PyUnsupported: character" c~c2x "at line" line)
    toks~append(.array~of("OP", c, line))
    pos = pos + 1
  end
  if toks~items > 0 then if toks[toks~items][1] \= "NEWLINE" then toks~append(.array~of("NEWLINE", "", line))
  do while indents~items > 1
    indents~delete(indents~items)
    toks~append(.array~of("DEDENT", "", line))
  end
  toks~append(.array~of("END", "", line))
  return toks

/* read a string literal at pos (the opening quote); prefix is lower case.
   Answers (type, value, next pos, newlines inside). FSTR keeps its raw
   text for the parser; STR has its escapes done. */
::method readString class
  use strict arg src, pos, prefix, line
  if prefix~pos("b") > 0 then raise syntax 98.900 array("PyUnsupported: bytes literal")
  raw = prefix~pos("r") > 0
  q = src~subchar(pos)
  triple = src~substr(pos, 3) = q~copies(3)
  if triple then do; quote = q~copies(3); p = pos + 3; end
  else do; quote = q; p = pos + 1; end
  out = ""; lines = 0
  do forever
    if p > src~length then raise syntax 98.900 array("PyUnsupported: unterminated string at line" line)
    if src~substr(p, quote~length) == quote then leave
    c = src~subchar(p)
    if c == "0a"x then do
      if \triple then raise syntax 98.900 array("PyUnsupported: newline in string at line" line)
      lines = lines + 1
    end
    if c == "\" then do
      d = src~subchar(p + 1)
      if raw | prefix~pos("f") > 0 then do
        out = out || c || d; p = p + 2
        if d == "0a"x then lines = lines + 1
        iterate
      end
      out = out || .PyLexer~escape(src, p)
      p = p + .PyLexer~escapeLength(src, p)
      iterate
    end
    out = out || c
    p = p + 1
  end
  type = "STR"
  if prefix~pos("f") > 0 then do
    type = "FSTR"
    if raw then out = "R" || out
    else out = "E" || out
  end
  return .array~of(type, out, p + quote~length, lines)

::method escape class
  use strict arg src, p
  d = src~subchar(p + 1)
  select
    when d == "n" then return "0a"x
    when d == "t" then return "09"x
    when d == "r" then return "0d"x
    when d == "0" then return "00"x
    when d == "\" then return "\"
    when d == "'" then return "'"
    when d == '"' then return '"'
    when d == "a" then return "07"x
    when d == "b" then return "08"x
    when d == "f" then return "0c"x
    when d == "v" then return "0b"x
    when d == "0a"x then return ""
    when d == "x" then return src~substr(p + 2, 2)~x2c
    when d == "u" then return .PyLexer~utf8(src~substr(p + 2, 4)~x2d)
    when d == "U" then return .PyLexer~utf8(src~substr(p + 2, 8)~x2d)
    otherwise return "\" || d
  end

::method escapeLength class
  use strict arg src, p
  d = src~subchar(p + 1)
  if d == "x" then return 4
  if d == "u" then return 6
  if d == "U" then return 10
  return 2

::method utf8 class
  use strict arg cp
  if cp < 128 then return cp~d2c
  if cp < 2048 then return (192 + cp % 64)~d2c || (128 + cp // 64)~d2c
  if cp < 65536 then return (224 + cp % 4096)~d2c || (128 + cp % 64 // 64)~d2c || (128 + cp // 64)~d2c
  return (240 + cp % 262144)~d2c || (128 + cp % 4096 // 64)~d2c || (128 + cp % 64 // 64)~d2c || (128 + cp // 64)~d2c


::class PyParser public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute toks
::attribute i

::method parseSource class
  use strict arg src
  p = self~new(.PyLexer~tokenize(src))
  return p~file

::method parseExpression class
  use strict arg src
  p = self~new(.PyLexer~tokenize(src))
  e = p~testlist
  do while p~peekType = "NEWLINE"; p~next; end
  if p~peekType \= "END" then raise syntax 98.900 array("PyUnsupported: trailing text after expression")
  return e

::method init
  expose toks i
  use strict arg toks
  i = 1

::method peek
  expose toks i
  return toks[i]
::method peekType
  expose toks i
  return toks[i][1]
::method peekVal
  expose toks i
  return toks[i][2]
::method peekAt
  expose toks i
  use strict arg k
  if i + k > toks~items then return toks[toks~items]
  return toks[i + k]
::method next
  expose toks i
  t = toks[i]
  i = i + 1
  return t
::method isOp
  expose toks i
  use strict arg v
  return toks[i][1] = "OP" & toks[i][2] == v
::method isName
  expose toks i
  use strict arg v
  return toks[i][1] = "NAME" & toks[i][2] == v
::method expectOp
  use strict arg v
  if \self~isOp(v) then self~fail("expected" v)
  return self~next
::method expectName
  use strict arg v = ""
  t = self~next
  if t[1] \= "NAME" then self~fail("expected a name")
  if v \= "" & t[2] \== v then self~fail("expected" v)
  return t[2]
::method fail
  expose toks i
  use strict arg what
  raise syntax 98.900 array("PyUnsupported:" what "at line" toks[i][3] "near" toks[i][2])

/* ---------- statements ---------- */
::method file
  body = .array~new
  do while self~peekType \= "END"
    if self~peekType = "NEWLINE" then do; self~next; iterate; end
    do s over self~statement
      body~append(s)
    end
  end
  return body

/* one logical line or compound statement; answers an array of nodes */
::method statement
  if self~peekType = "NAME" then do
    w = self~peekVal
    select
      when w == "def" then return .array~of(self~funcdef)
      when w == "if" then return .array~of(self~ifStmt)
      when w == "while" then return .array~of(self~whileStmt)
      when w == "for" then return .array~of(self~forStmt)
      when w == "try" then return .array~of(self~tryStmt)
      when w == "class" | w == "with" | w == "async" then self~fail(w "statement")
      when w == "@" then self~fail("decorator")
      otherwise nop
    end
  end
  if self~isOp("@") then self~fail("decorator")
  out = .array~new
  out~append(self~simple)
  do while self~isOp(";")
    self~next
    if self~peekType = "NEWLINE" then leave
    out~append(self~simple)
  end
  if self~peekType = "NEWLINE" then self~next
  else if self~peekType \= "END" then self~fail("end of statement")
  return out

::method suite
  if self~peekType \= "NEWLINE" then do
    body = .array~new
    do s over self~statement; body~append(s); end
    return body
  end
  self~next
  if self~peekType \= "INDENT" then self~fail("indented block")
  self~next
  body = .array~new
  do while self~peekType \= "DEDENT" & self~peekType \= "END"
    if self~peekType = "NEWLINE" then do; self~next; iterate; end
    do s over self~statement; body~append(s); end
  end
  if self~peekType = "DEDENT" then self~next
  return body

::method funcdef
  self~expectName("def")
  name = self~expectName
  self~expectOp("(")
  params = self~params(")")
  self~expectOp(")")
  if self~isOp("->") then do; self~next; self~test; end
  self~expectOp(":")
  return .array~of("def", name, params, self~suite)

/* parameters up to the closing token: (name, default node or .nil, kind) */
::method params
  use strict arg closer
  ps = .array~new
  do while \self~isOp(closer)
    kind = ""
    if self~isOp("*") then do
      self~next; kind = "*"
      if self~isOp(",") then do; self~next; iterate; end    -- bare * (keyword-only marker)
    end
    else if self~isOp("**") then do; self~next; kind = "**"; end
    else if self~isOp("/") then do; self~next; if self~isOp(",") then self~next; iterate; end
    name = self~expectName
    if self~isOp(":") & closer = ")" then do; self~next; self~test; end
    default = .nil
    if self~isOp("=") then do; self~next; default = self~test; end
    ps~append(.array~of(name, default, kind))
    if self~isOp(",") then self~next
    else leave
  end
  return ps

::method ifStmt
  self~next
  arms = .array~new
  cond = self~namedTest
  self~expectOp(":")
  arms~append(.array~of(cond, self~suite))
  other = .nil
  do forever
    if self~isName("elif") then do
      self~next
      cond = self~namedTest
      self~expectOp(":")
      arms~append(.array~of(cond, self~suite))
      iterate
    end
    if self~isName("else") then do
      self~next; self~expectOp(":")
      other = self~suite
    end
    leave
  end
  return .array~of("if", arms, other)

::method whileStmt
  self~next
  cond = self~namedTest
  self~expectOp(":")
  body = self~suite
  other = .nil
  if self~isName("else") then do; self~next; self~expectOp(":"); other = self~suite; end
  return .array~of("while", cond, body, other)

::method forStmt
  self~next
  target = self~targetList
  self~expectName("in")
  it = self~testlist
  self~expectOp(":")
  body = self~suite
  other = .nil
  if self~isName("else") then do; self~next; self~expectOp(":"); other = self~suite; end
  return .array~of("for", target, it, body, other)

::method tryStmt
  self~next
  self~expectOp(":")
  body = self~suite
  handlers = .array~new
  other = .nil; fin = .nil
  do while self~isName("except")
    self~next
    type = .nil; name = ""
    if \self~isOp(":") then do
      type = self~test
      if self~isName("as") then do; self~next; name = self~expectName; end
    end
    self~expectOp(":")
    handlers~append(.array~of(type, name, self~suite))
  end
  if self~isName("else") then do; self~next; self~expectOp(":"); other = self~suite; end
  if self~isName("finally") then do; self~next; self~expectOp(":"); fin = self~suite; end
  return .array~of("try", body, handlers, other, fin)

::method simple
  if self~peekType = "NAME" then do
    w = self~peekVal
    select
      when w == "return" then do
        self~next
        if self~peekType = "NEWLINE" | self~isOp(";") then return .array~of("return", .nil)
        return .array~of("return", self~testlistStar)
      end
      when w == "pass" then do; self~next; return .array~of("pass"); end
      when w == "break" then do; self~next; return .array~of("break"); end
      when w == "continue" then do; self~next; return .array~of("continue"); end
      when w == "del" then do; self~next; return .array~of("del", self~targetList); end
      when w == "global" | w == "nonlocal" then do
        self~next
        names = .array~of(self~expectName)
        do while self~isOp(","); self~next; names~append(self~expectName); end
        return .array~of(w, names)
      end
      when w == "raise" then do
        self~next
        if self~peekType = "NEWLINE" | self~isOp(";") then return .array~of("raise", .nil)
        e = self~test
        if self~isName("from") then do; self~next; self~test; end
        return .array~of("raise", e)
      end
      when w == "assert" then do
        self~next
        e = self~test; msg = .nil
        if self~isOp(",") then do; self~next; msg = self~test; end
        return .array~of("assert", e, msg)
      end
      when w == "import" | w == "from" then self~fail("import")
      when w == "yield" then self~fail("generator function")
      otherwise nop
    end
  end
  first = self~testlistStar
  augs = "+= -= *= /= //= %= **= &= |= ^= >>= <<="
  if self~peekType = "OP" & augs~wordPos(self~peekVal) > 0 then do
    op = self~next[2]
    op = op~left(op~length - 1)
    return .array~of("aug", first, op, self~testlist)
  end
  if self~isOp(":") then do      -- annotated assignment
    self~next; self~test
    if \self~isOp("=") then return .array~of("pass")
  end
  if self~isOp("=") then do
    targets = .array~of(first)
    self~next
    value = self~testlistStar
    do while self~isOp("=")
      self~next
      targets~append(value)
      value = self~testlistStar
    end
    return .array~of("assign", targets, value)
  end
  return .array~of("expr", first)

/* ---------- expressions ---------- */
::method targetList
  items = .array~new
  trailing = .false
  do forever
    if self~isOp("*") then do; self~next; items~append(.array~of("star", self~orExpr)); end
    else items~append(self~orExpr)
    if \self~isOp(",") then leave
    self~next; trailing = .true
    if self~isName("in") | self~isOp("=") | self~isOp(")") | self~peekType = "NEWLINE" then leave
    trailing = .false
  end
  if items~items = 1 & \trailing then return items[1]
  return .array~of("tuple", items)

/* a comma list of tests: one item, or a tuple */
::method testlist
  e = self~test
  if \self~isOp(",") then return e
  items = .array~of(e)
  do while self~isOp(",")
    self~next
    if self~endsList then leave
    items~append(self~test)
  end
  return .array~of("tuple", items)

::method testlistStar
  e = self~starOrTest
  if \self~isOp(",") then return e
  items = .array~of(e)
  do while self~isOp(",")
    self~next
    if self~endsList then leave
    items~append(self~starOrTest)
  end
  return .array~of("tuple", items)

::method starOrTest
  if self~isOp("*") then do; self~next; return .array~of("star", self~orExpr); end
  return self~namedTest

::method endsList
  if self~peekType = "NEWLINE" | self~peekType = "END" then return .true
  if self~peekType = "OP" then return "= ) ] } : ;"~wordPos(self~peekVal) > 0
  return .false

::method namedTest
  if self~peekType = "NAME" & self~peekAt(1)[1] = "OP" & self~peekAt(1)[2] == ":=" then do
    name = self~next[2]; self~next
    return .array~of("walrus", name, self~test)
  end
  return self~test

::method test
  if self~isName("lambda") then do
    self~next
    params = self~params(":")
    self~expectOp(":")
    return .array~of("lambda", params, self~test)
  end
  e = self~orTest
  if self~isName("if") then do
    self~next
    cond = self~orTest
    self~expectName("else")
    other = self~test
    return .array~of("ifexp", cond, e, other)
  end
  return e

::method testNoCond
  if self~isName("lambda") then return self~test
  return self~orTest

::method orTest
  e = self~andTest
  do while self~isName("or")
    self~next
    e = .array~of("bool", "or", e, self~andTest)
  end
  return e

::method andTest
  e = self~notTest
  do while self~isName("and")
    self~next
    e = .array~of("bool", "and", e, self~notTest)
  end
  return e

::method notTest
  if self~isName("not") then do; self~next; return .array~of("not", self~notTest); end
  return self~comparison

::method comparison
  e = self~orExpr
  ops = .array~new; operands = .array~of(e)
  do forever
    op = ""
    if self~peekType = "OP" & "< > == != <= >="~wordPos(self~peekVal) > 0 then op = self~next[2]
    else if self~isName("in") then do; self~next; op = "in"; end
    else if self~isName("not") & self~peekAt(1)[2] == "in" then do; self~next; self~next; op = "not in"; end
    else if self~isName("is") then do
      self~next; op = "is"
      if self~isName("not") then do; self~next; op = "is not"; end
    end
    if op = "" then leave
    ops~append(op); operands~append(self~orExpr)
  end
  if ops~items = 0 then return e
  return .array~of("cmp", ops, operands)

::method orExpr
  e = self~xorExpr
  do while self~isOp("|"); self~next; e = .array~of("bin", "|", e, self~xorExpr); end
  return e
::method xorExpr
  e = self~andExpr
  do while self~isOp("^"); self~next; e = .array~of("bin", "^", e, self~andExpr); end
  return e
::method andExpr
  e = self~shiftExpr
  do while self~isOp("&"); self~next; e = .array~of("bin", "&", e, self~shiftExpr); end
  return e
::method shiftExpr
  e = self~arith
  do while self~isOp("<<") | self~isOp(">>"); op = self~next[2]; e = .array~of("bin", op, e, self~arith); end
  return e
::method arith
  e = self~term
  do while self~isOp("+") | self~isOp("-"); op = self~next[2]; e = .array~of("bin", op, e, self~term); end
  return e
::method term
  e = self~factor
  do while self~isOp("*") | self~isOp("/") | self~isOp("//") | self~isOp("%") | self~isOp("@")
    op = self~next[2]
    if op = "@" then self~fail("matrix multiply")
    e = .array~of("bin", op, e, self~factor)
  end
  return e
::method factor
  if self~isOp("-") | self~isOp("+") | self~isOp("~") then do
    op = self~next[2]
    return .array~of("unary", op, self~factor)
  end
  return self~power
::method power
  e = self~primary
  if self~isOp("**") then do; self~next; return .array~of("bin", "**", e, self~factor); end
  return e

::method primary
  e = self~atom
  do forever
    if self~isOp("(") then do
      self~next
      e = .array~of("call", e, self~callArgs)
      self~expectOp(")")
    end
    else if self~isOp("[") then do
      self~next
      e = .array~of("sub", e, self~subscripts)
      self~expectOp("]")
    end
    else if self~isOp(".") then do
      self~next
      e = .array~of("attr", e, self~expectName)
    end
    else leave
  end
  return e

::method callArgs
  args = .array~new
  do while \self~isOp(")")
    if self~isOp("*") then do; self~next; args~append(.array~of("*", self~test)); end
    else if self~isOp("**") then do; self~next; args~append(.array~of("**", self~test)); end
    else if self~peekType = "NAME" & self~peekAt(1)[1] = "OP" & self~peekAt(1)[2] == "=" then do
      name = self~next[2]; self~next
      args~append(.array~of("kw", self~test, name))
    end
    else do
      e = self~namedTest
      if self~isName("for") then e = .array~of("comp", "gen", e, self~compFor)
      args~append(.array~of("", e))
    end
    if self~isOp(",") then self~next
    else leave
  end
  return args

::method subscripts
  items = .array~new
  do forever
    items~append(self~subscript)
    if \self~isOp(",") then leave
    self~next
    if self~isOp("]") then leave
  end
  if items~items = 1 then return items[1]
  return .array~of("tuple", items)

::method subscript
  lo = .nil; hi = .nil; st = .nil
  if \self~isOp(":") then do
    lo = self~test
    if \self~isOp(":") then return lo
  end
  self~next
  if \self~isOp("]") & \self~isOp(":") & \self~isOp(",") then hi = self~test
  if self~isOp(":") then do
    self~next
    if \self~isOp("]") & \self~isOp(",") then st = self~test
  end
  return .array~of("slice", lo, hi, st)

/* comprehension clauses: (target, iterable, conditions) */
::method compFor
  gens = .array~new
  do while self~isName("for")
    self~next
    target = self~targetList
    self~expectName("in")
    it = self~orTest
    conds = .array~new
    do while self~isName("if")
      self~next
      conds~append(self~testNoCond)
    end
    gens~append(.array~of(target, it, conds))
  end
  return gens

::method atom
  t = self~peek
  select
    when t[1] = "NAME" then do
      self~next
      select
        when t[2] == "None" then return .array~of("const", .PyOps~None)
        when t[2] == "True" then return .array~of("const", .PyOps~True)
        when t[2] == "False" then return .array~of("const", .PyOps~False)
        when "def if elif else while for in return and or not is lambda try except finally class import from with yield del pass break continue global nonlocal raise assert async await"~wordPos(t[2]) > 0 then self~fail("keyword" t[2])
        otherwise return .array~of("name", t[2])
      end
    end
    when t[1] = "NUM" then do
      self~next
      return .array~of("const", .PyOps~number(t[2]))
    end
    when t[1] = "STR" | t[1] = "FSTR" then do
      parts = .array~new; plain = .true; acc = ""
      do while self~peekType = "STR" | self~peekType = "FSTR"
        s = self~next
        if s[1] = "STR" then acc = acc || s[2]
        else do
          plain = .false
          if acc \== "" then do; parts~append(acc); acc = ""; end
          do p over self~fstring(s[2])
            parts~append(p)
          end
        end
      end
      if plain then return .array~of("const", .PyOps~str(acc))
      if acc \== "" then parts~append(acc)
      return .array~of("fstr", parts)
    end
    when t[1] = "OP" & t[2] = "(" then do
      self~next
      if self~isOp(")") then do; self~next; return .array~of("tuple", .array~new); end
      e = self~starOrTest
      if self~isName("for") then do
        e = .array~of("comp", "gen", e, self~compFor)
        self~expectOp(")")
        return e
      end
      if \self~isOp(",") then do; self~expectOp(")"); return .array~of("paren", e); end
      items = .array~of(e)
      do while self~isOp(",")
        self~next
        if self~isOp(")") then leave
        items~append(self~starOrTest)
      end
      self~expectOp(")")
      return .array~of("tuple", items)
    end
    when t[1] = "OP" & t[2] = "[" then do
      self~next
      items = .array~new
      if self~isOp("]") then do; self~next; return .array~of("list", items); end
      e = self~starOrTest
      if self~isName("for") then do
        e = .array~of("comp", "list", e, self~compFor)
        self~expectOp("]")
        return e
      end
      items~append(e)
      do while self~isOp(",")
        self~next
        if self~isOp("]") then leave
        items~append(self~starOrTest)
      end
      self~expectOp("]")
      return .array~of("list", items)
    end
    when t[1] = "OP" & t[2] = "{" then do
      self~next
      if self~isOp("}") then do; self~next; return .array~of("dict", .array~new); end
      if self~isOp("**") then do
        self~next
        pairs = .array~of(.array~of("**", self~orExpr))
        return self~dictRest(pairs)
      end
      k = self~starOrTest
      if self~isOp(":") then do
        self~next
        v = self~test
        if self~isName("for") then do
          e = .array~of("comp", "dict", .array~of(k, v), self~compFor)
          self~expectOp("}")
          return e
        end
        return self~dictRest(.array~of(.array~of(k, v)))
      end
      if self~isName("for") then do
        e = .array~of("comp", "set", k, self~compFor)
        self~expectOp("}")
        return e
      end
      items = .array~of(k)
      do while self~isOp(",")
        self~next
        if self~isOp("}") then leave
        items~append(self~starOrTest)
      end
      self~expectOp("}")
      return .array~of("set", items)
    end
    when t[1] = "OP" & t[2] = "..." then do; self~next; return .array~of("const", .PyOps~None); end
    otherwise self~fail("expression")
  end

::method dictRest
  use strict arg pairs
  do while self~isOp(",")
    self~next
    if self~isOp("}") then leave
    if self~isOp("**") then do; self~next; pairs~append(.array~of("**", self~orExpr)); iterate; end
    k = self~test
    self~expectOp(":")
    pairs~append(.array~of(k, self~test))
  end
  self~expectOp("}")
  return .array~of("dict", pairs)

/* an f-string body (first char R raw or E escaped) into parts: literal
   strings and (expr node, conversion, spec parts) */
::method fstring
  use strict arg body
  raw = body~left(1) = "R"
  body = body~substr(2)
  parts = .array~new
  lit = ""
  p = 1; n = body~length
  do while p <= n
    c = body~subchar(p)
    if c == "{" & body~subchar(p + 1) == "{" then do; lit = lit || "{"; p = p + 2; iterate; end
    if c == "}" & body~subchar(p + 1) == "}" then do; lit = lit || "}"; p = p + 2; iterate; end
    if c == "\" & \raw then do
      lit = lit || .PyLexer~escape(body, p)
      p = p + .PyLexer~escapeLength(body, p)
      iterate
    end
    if c \== "{" then do; lit = lit || c; p = p + 1; iterate; end
    /* an expression: up to the matching } at depth 0, outside strings */
    if lit \== "" then do; parts~append(lit); lit = ""; end
    q = p + 1; d = 0; inq = ""
    do while q <= n
      c = body~subchar(q)
      if inq \= "" then do
        if c == inq then inq = ""
        q = q + 1; iterate
      end
      if c == "'" | c == '"' then do; inq = c; q = q + 1; iterate; end
      if "([{"~pos(c) > 0 then d = d + 1
      if ")]}"~pos(c) > 0 then do
        if d == 0 then leave
        d = d - 1
      end
      if d == 0 & (c == "!" | c == ":") & body~subchar(q + 1) \== "=" then leave
      q = q + 1
    end
    exprText = body~substr(p + 1, q - p - 1)
    if exprText~right(1) = "=" & exprText~right(2) \= "==" then self~fail("f-string = specifier")
    conv = ""; spec = .array~new
    if body~subchar(q) == "!" then do
      conv = body~subchar(q + 1)
      q = q + 2
    end
    if body~subchar(q) == ":" then do
      /* the spec may itself hold {nested} fields */
      s = q + 1; d = 0
      do while s <= n
        c = body~subchar(s)
        if c == "{" then d = d + 1
        if c == "}" then do
          if d == 0 then leave
          d = d - 1
        end
        s = s + 1
      end
      spec = self~fstring("R" || body~substr(q + 1, s - q - 1))
      q = s
    end
    parts~append(.array~of(.PyParser~parseExpression(exprText), conv, spec))
    p = q + 1
  end
  if lit \== "" then parts~append(lit)
  return parts
