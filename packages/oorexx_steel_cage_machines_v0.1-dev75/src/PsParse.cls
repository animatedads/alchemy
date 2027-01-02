/* PsParse.cls -- a PowerShell parser for SLAM's virtual Windows machine.
 * Architecture: Tom Dyer (a virtual Windows PC with PowerShell, to validate
 *   the PowerShell that LLMs get wrong).
 * Coding: Claude (Fable 5.2), 2026-12-21.
 *
 * PowerShell reads a statement in one of two modes: an expression ($x + 1,
 * "text", 1,2,3 -eq 2) or a command (Get-Content file.txt -Tail 2), where
 * bare words are strings. The first character of the statement decides.
 * The tree is made of ooRexx Arrays: (kind, ...).
 *
 * Statements: (pipe, elements, redirect) (assign, target, op, pipe)
 *   (if, clauses, else) (foreach, name, pipe, body) (for, init, cond, step, body)
 *   (while, cond, body) (func, name, params, body) (param, params)
 *   (return, pipe) (break) (continue) (exit, expr) (throw, expr)
 *   (chain, left, op, right)
 * Pipeline elements: (expr, node) (cmd, name-or-node, args, amp)
 * Arguments: (pos, node) (par, name, node-or-.nil)
 * Expressions: (num, PsN) (str, text) (estr, parts) (var, name) (arr, nodes)
 *   (sub, stmts) (arrsub, stmts) (paren, stmts) (hash, pairs) (block, stmts)
 *   (bin, op, l, r, caseSensitive) (un, op, x) (cast, type, x) (mem, x, name)
 *   (call, x, name, args) (idx, x, node) (static, type, name, args-or-.nil)
 *
 * Errors: "PSPARSE:" a parse error PowerShell itself reports;
 *         "virtual PowerShell: ... is not modelled" what this parser leaves out.
 */

/* a number: v is its value; dbl says it is a floating-point double */
/* whole numbers of .NET have up to 19 digits (long) and 28 (decimal): the nine of ooRexx would round them without a word */
::options digits 30

::class PsN public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute v
::attribute dbl
::attribute shown get   /* of a System.Decimal its text, with its zeros; otherwise "" */
::method init
  expose v dbl shown
  use strict arg v, dbl = .false, shown = ""

::method negated
  numeric digits 30
  t = self~shown; if t \== "", self~v \= 0 then do; if t~left(1) == "-" then t = t~substr(2); else t = "-" || t; end
  return self~class~new(-self~v, self~dbl, t)

/* a number of Unicode as its bytes in UTF-8 */
::routine psUtf8 public
  use strict arg u
  select
    when u < 128 then return d2c(u)
    when u < 2048 then return d2c(192 + u % 64) || d2c(128 + u // 64)
    when u < 65536 then return d2c(224 + u % 4096) || d2c(128 + u % 64 // 64) || d2c(128 + u // 64)
    otherwise return d2c(240 + u % 262144) || d2c(128 + u % 4096 // 64) || d2c(128 + u % 64 // 64) || d2c(128 + u // 64)
  end

::class PsParser public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute i
::attribute noComma

::method init
  expose s i n dialect noComma
  use strict arg s, dialect = "ps7"
  i = 1; n = s~length; noComma = .false

::method sub private
  expose dialect
  use strict arg text
  return .PsParser~new(text, dialect)

::method perr
  use strict arg msg
  raise syntax 93.900 array("PSPARSE:" || msg)

::method nm
  use strict arg what
  raise syntax 93.900 array("virtual PowerShell:" what "is not modelled")

::method ch
  expose s i
  return s~subChar(i)

::method nx
  expose s i
  return s~subChar(i + 1)

::method la
  expose s i n
  use strict arg k
  if i > n then return ""
  return s~substr(i, min(k, n - i + 1))

::method atEnd
  expose i n
  return i > n

/* spaces, tabs, and a backtick that continues the line */
::method ws
  expose s i n
  do while i <= n
    c = s~subChar(i)
    if c == " " | c == "09"x then i = i + 1
    else if c == "`", pos(s~subChar(i + 1), "0a0d"x) > 0, i < n then do
      i = i + 2
      if s~subChar(i) == "0a"x, s~subChar(i - 1) == "0d"x then i = i + 1
    end
    else leave
  end

/* also line ends and comments */
::method wsnl
  expose s i n
  do while i <= n
    c = s~subChar(i)
    select
      when pos(c, " " || "090a0d"x) > 0 then i = i + 1
      when c == "#" then do
        k = s~pos("0a"x, i)
        if k = 0 then i = n + 1; else i = k
      end
      when c == "`", pos(s~subChar(i + 1), "0a0d"x) > 0 then i = i + 2
      otherwise leave
    end
  end

::method skipSep
  expose s i n
  do forever
    self~wsnl
    if i <= n, s~subChar(i) == ";" then i = i + 1
    else leave
  end

::method isIdent class
  use strict arg c
  if c == "" then return .false
  return verify(c, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") = 0

::method isLetter class
  use strict arg c
  if c == "" then return .false
  return verify(c, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_") = 0

/* a keyword here, not part of a longer word */
::method kw
  expose s i n
  use strict arg word
  if i + word~length - 1 > n then return .false
  if \s~substr(i, word~length)~caselessEquals(word) then return .false
  c = s~subChar(i + word~length)
  if .PsParser~isIdent(c) | c == "-" then return .false
  return .true

/* ---------------------------------------------------------------- balanced text */
::method skipSq
  expose s i n
  i = i + 1
  do while i <= n
    k = s~pos("'", i)
    if k = 0 then leave
    if s~subChar(k + 1) == "'" then do; i = k + 2; iterate; end
    i = k + 1
    return
  end
  self~perr("The string is missing the terminator: '.")

::method skipDq
  expose s i n
  i = i + 1
  do while i <= n
    c = s~subChar(i)
    select
      when c == "`" then i = i + 2
      when c == '"' then do
        if s~subChar(i + 1) == '"' then i = i + 2
        else do; i = i + 1; return; end
      end
      when c == "$", s~subChar(i + 1) == "(" then do
        i = i + 2
        self~skipBalanced("(", ")")
      end
      otherwise i = i + 1
    end
  end
  self~perr('The string is missing the terminator: ".')

/* i is just inside an opener: the text up to its closer; i moves past it */
::method skipBalanced
  expose s i n
  use strict arg open, close
  start = i; depth = 1
  do while i <= n
    c = s~subChar(i)
    select
      when c == "`" then i = i + 2
      when c == "'" then self~skipSq
      when c == '"' then self~skipDq
      when c == open then do; depth = depth + 1; i = i + 1; end
      when c == close then do
        depth = depth - 1
        if depth = 0 then do
          inner = s~substr(start, i - start)
          i = i + 1
          return inner
        end
        i = i + 1
      end
      otherwise i = i + 1
    end
  end
  self~perr("Missing closing '" || close || "' in statement block or type definition.")

/* ---------------------------------------------------------------- statements */
::method parseScript
  expose i n
  stmts = .array~new
  do forever
    self~skipSep
    if i > n then leave
    if self~ch == "}" | self~ch == ")" then self~perr("Unexpected token '" || self~ch || "' in expression or statement.")
    st = self~statement
    stmts~append(st)
    if st[1] == "param" then iterate
    self~ws
    if i <= n, pos(self~ch, ";" || "0a0d"x || "#") = 0 then self~perr("Unexpected token '" || self~word || "' in expression or statement.")
  end
  return stmts

/* the next run of non-blank characters, for messages */
::method word
  expose s i n
  k = i
  do while k <= n, pos(s~subChar(k), " " || "090a0d"x) = 0
    k = k + 1
  end
  return s~substr(i, k - i)

::method statement
  expose s i dialect
  self~ws
  select
    when self~kw("if") then return self~ifStmt
    when self~kw("foreach") then return self~foreachStmt
    when self~kw("for") then return self~forStmt
    when self~kw("while") then return self~whileStmt
    when self~kw("try"), pos(self~la(4)~right(1), " {" || "0a"x) > 0 then return self~tryStmt
    when self~kw("function") then return self~funcStmt
    when self~kw("param") then do
      i = i + 5; self~ws
      if self~ch \== "(" then self~perr("Missing '(' after 'param'.")
      i = i + 1
      return .array~of("param", self~paramList(self~skipBalanced("(", ")")), .false)
    end
    when self~ch == "[", s~substr(i + 1, 14)~lower == "cmdletbinding(" then do
      i = i + 15
      if self~skipBalanced("(", ")")~strip \== "" then self~nm("[CmdletBinding(...)] with something in it")
      self~ws; if self~ch == "]" then i = i + 1
      self~wsnl
      if \self~kw("param") then self~perr("Unexpected attribute 'CmdletBinding'.")
      st = self~statement; st[3] = .true
      return st
    end
    when self~kw("return") then do
      i = i + 6; self~ws
      if self~stmtEnd then return .array~of("return", .nil)
      return .array~of("return", self~pipeline)
    end
    when self~kw("break") then do; i = i + 5; return .array~of("break"); end
    when self~kw("continue") then do; i = i + 8; return .array~of("continue"); end
    when self~kw("exit") then do
      i = i + 4; self~ws
      if self~stmtEnd then return .array~of("exit", .nil)
      return .array~of("exit", self~expression)
    end
    when self~kw("throw") then do
      i = i + 5; self~ws
      if self~stmtEnd then return .array~of("throw", .nil)
      return .array~of("throw", self~expression)
    end
    otherwise nop
  end
  do k over .array~of("switch", "do", "class", "trap", "using", "filter", "workflow", "begin", "process", "end", "enum", "data")
    if self~kw(k) then do
      /* only when used as a keyword: followed by a blank, ( or { */
      c = self~la(k~length + 1)~right(1)
      if pos(c, " ({" || "0a"x) > 0 then self~nm("the" k "statement")
    end
  end
  st = self~pipeline
  self~ws
  op = self~la(2)
  if op == "&&" | op == "||" then do
    if dialect == "ps51" then self~perr("The token '" || op || "' is not a valid statement separator in this version.")
    i = i + 2; self~wsnl
    return .array~of("chain", st, op, self~statement)
  end
  return st

::method stmtEnd
  expose i n
  if i > n then return .true
  return pos(self~ch, ";})" || "0a0d"x) > 0

::method block private
  expose i
  self~wsnl
  if self~ch \== "{" then self~perr("Missing statement block.")
  i = i + 1
  return self~sub(self~skipBalanced("{", "}"))~parseScript

::method parenText private
  expose i
  use strict arg what
  self~ws
  if self~ch \== "(" then self~perr("Missing '(' after '" || what || "'.")
  i = i + 1
  return self~skipBalanced("(", ")")

::method ifStmt private
  expose i
  i = i + 2
  clauses = .array~new
  cond = self~sub(self~parenText("if"))~parseScript
  clauses~append(.array~of(cond, self~block))
  else = .nil
  do forever
    save = i
    self~wsnl
    if self~kw("elseif") then do
      i = i + 6
      cond = self~sub(self~parenText("elseif"))~parseScript
      clauses~append(.array~of(cond, self~block))
      iterate
    end
    if self~kw("else") then do
      i = i + 4
      else = self~block
      leave
    end
    i = save
    leave
  end
  return .array~of("if", clauses, else)

::method foreachStmt private
  expose i
  i = i + 7
  self~ws
  if self~ch \== "(" then do
    /* "foreach" as the alias of ForEach-Object, in a pipeline */
    i = i - 7
    return self~pipeline
  end
  p = self~sub(self~parenText("foreach"))
  p~ws
  if p~ch \== "$" then self~perr("Missing variable name after foreach.")
  p~i = p~i + 1
  name = p~varName
  p~ws
  if \p~kw("in") then self~perr("Missing 'in' after variable in foreach loop.")
  p~i = p~i + 2
  src = p~pipeline
  return .array~of("foreach", name, src, self~block)

::method forStmt private
  expose i
  i = i + 3
  p = self~sub(self~parenText("for"))
  parts = .array~new
  do k = 1 to 3
    p~wsnl
    if p~atEnd | p~ch == ";" then parts[k] = .nil
    else parts[k] = p~statement
    p~wsnl
    if p~ch == ";" then p~i = p~i + 1
  end
  return .array~of("for", parts[1], parts[2], parts[3], self~block)

/* try { } [catch [Type], [Type] { }] ... [finally { }] -> ("try", body, catches: Array of (types, body), finally or .nil) */
::method tryStmt private
  expose i
  i = i + 3
  body = self~block
  catches = .array~new; fin = .nil
  do forever
    save = i; self~wsnl
    if self~kw("catch") then do
      i = i + 5; self~wsnl; types = .array~new
      do while self~ch == "["
        i = i + 1; types~append(self~skipBalanced("[", "]")~strip); self~wsnl
        if self~ch == "," then do; i = i + 1; self~wsnl; end
      end
      catches~append(.array~of(types, self~block)); iterate
    end
    if self~kw("finally") then do; i = i + 7; fin = self~block; leave; end
    i = save; leave
  end
  if catches~items = 0, fin == .nil then self~perr("The Try statement is missing its Catch or Finally block.")
  return .array~of("try", body, catches, fin)

::method whileStmt private
  expose i
  i = i + 5
  cond = self~sub(self~parenText("while"))~parseScript
  return .array~of("while", cond, self~block)

::method funcStmt private
  expose i
  i = i + 8
  self~ws
  name = self~bareword
  self~ws
  params = .array~new
  if self~ch == "(" then do
    i = i + 1
    params = self~paramList(self~skipBalanced("(", ")"))
  end
  return .array~of("func", name, params, self~block)

/* "$a, [int]$b = 2": names and default expressions */
::method paramList private
  use strict arg text
  p = self~sub(text)
  out = .array~new
  do forever
    p~wsnl
    if p~atEnd then leave
    /* [type] and [Attribute(...)] before the name: both act when the function is called (v0.1-dev58; they were read over) */
    types = .array~new; attrs = .array~new
    do while p~ch == "["
      p~i = p~i + 1
      inner = p~skipBalanced("[", "]")~strip
      k = inner~pos("(")
      if k = 0 then types~append(inner~lower)
      else attrs~append(self~paramAttribute(inner~left(k - 1)~strip, inner~substr(k + 1, inner~length - k - 1)))
      p~wsnl
    end
    if p~ch \== "$" then self~perr("Missing variable name in the parameter list.")
    p~i = p~i + 1
    name = p~varName
    def = .nil
    p~ws
    if p~ch == "=" then do
      p~i = p~i + 1
      p~noComma = .true
      def = p~expression
      p~noComma = .false
    end
    out~append(.array~of(name, def, types, attrs))
    p~wsnl
    if p~ch == "," then p~i = p~i + 1
  end
  return out

/* -> Array of (name in lower case, what stands in it): for Parameter a Directory of key -> expression, otherwise an expression or .nil */
::method paramAttribute private
  use strict arg name, text
  low = name~lower
  if low~right(9) == "attribute" then low = low~left(low~length - 9)
  q = self~sub(text); q~wsnl
  if low \== "parameter" then do
    if q~atEnd then return .array~of(low, .nil)
    if wordpos(low, "validateset validaterange validatepattern alias") = 0 then self~nm("the attribute [" || name || "(...)] of a parameter")
    return .array~of(low, q~expression)
  end
  d = .directory~new
  do until q~atEnd
    key = q~varName~lower; q~wsnl
    d[key] = .nil
    if q~ch == "=" then do; q~i = q~i + 1; q~wsnl; q~noComma = .true; d[key] = q~expression; q~noComma = .false; q~wsnl; end
    if q~ch == "," then do; q~i = q~i + 1; q~wsnl; end
    else if \q~atEnd then self~perr("Unexpected attribute text '" || text || "'.")
  end
  return .array~of(low, d)

/* ---------------------------------------------------------------- pipelines */
::method exprStart private
  c = self~ch
  if c == "" then return .false
  if pos(c, "$([" || "'" || '"@{!,') > 0 then return .true
  if datatype(c, "W") then return .true
  if c == "." then return datatype(self~nx, "W")
  if c == "-" then return .true
  if c == "+" then return .true
  return .false

::method pipeline
  expose i dialect
  self~ws
  elems = .array~new
  if self~exprStart then do
    e = self~expression
    self~ws
    op = ""
    two = self~la(2)
    select
      when two == "++" | two == "--" then op = two
      when two == "+=" | two == "-=" | two == "*=" | two == "/=" | two == "%=" then op = two
      when two == "??" then self~nm("the ?? operator")
      when self~ch == "=", two \== "==" then op = "="
      when self~ch == "?" then do
        if dialect == "ps51" then self~perr("Unexpected token '?' in expression or statement.")
        self~nm("the ternary operator")
      end
      otherwise nop
    end
    if op \== "" then do
      i = i + op~length
      if op == "++" | op == "--" then
        return .array~of("assign", e, op~left(1) || "=", .array~of("pipe", .array~of(.array~of("expr", .array~of("num", .PsN~new(1)))), .nil))
      self~wsnl
      if self~kw("if") | self~kw("foreach") | self~kw("switch") | self~kw("for") | self~kw("while") | self~kw("try") then self~nm("a statement used as a value")
      return .array~of("assign", e, op, self~pipeline)
    end
    elems~append(.array~of("expr", e))
  end
  else elems~append(self~command)
  redir = .nil
  do forever
    self~ws
    /* 3>$null (warnings) to 6>$null: the streams that are no output. This shell has warnings of ConvertTo-Json alone */
    if self~quietStream then do
      elems[elems~items][7] = "3>"; iterate
    end
    /* 2>$null before the pipe: the errors of that command alone (v0.1-dev62, REQ-00018875) */
    if self~la(7)~caselessEquals("2>$null") then do
      here = i; i = i + 7; self~ws
      if self~ch == "|", self~nx \== "|" then elems[elems~items][6] = "2>"; else i = here
    end
    c = self~ch
    if c == "|", self~nx \== "|" then do
      i = i + 1; self~wsnl
      if self~atEnd then self~perr("An empty pipe element is not allowed.")
      elems~append(self~command)
      iterate
    end
    leave
  end
  two = self~la(2)
  if two == "2>" | two == "*>" | self~la(3) == "2>&" then do
    /* only discarding the error stream is modelled */
    rest = self~word
    /* 2>$null; and 2>$null) and 2>$null}: what ends the statement is not part of the word (a fault until v0.1-dev28) */
    if rest~length > 7, rest~left(7)~caselessEquals("2>$null"), pos(rest~subChar(8), ";)}") > 0 then rest = rest~left(7)
    if rest~caselessEquals("2>$null") then do; i = i + rest~length; redir = .array~of("2>", .nil); end
    else self~nm("redirection" rest)
  end
  else if two == ">>" then do
    i = i + 2; self~ws
    redir = .array~of(">>", self~argValue)
  end
  else if self~ch == ">" then do
    i = i + 1; self~ws
    redir = .array~of(">", self~argValue)
  end
  return .array~of("pipe", elems, redir)

/* N>$null of a stream from 3 to 6: read and gone over -> .true */
::method quietStream private
  expose s i
  t = s~substr(i, 7); if pos(t~left(1), "3456") = 0 then return .false
  if \t~substr(2)~caselessEquals(">$null") then return .false
  if s~substr(i + 7, 1)~verify(" ;)}|" || "0a0d09"x) > 0 then return .false
  i = i + 7; return .true

/* a word up to a blank or a character that ends a command word */
::method bareword
  expose s i n
  k = i
  do while k <= n
    c = s~subChar(k)
    if pos(c, " " || "090a0d"x || "|;(){}") > 0 then leave
    k = k + 1
  end
  if k = i then self~perr("Unexpected token '" || self~ch || "' in expression or statement.")
  w = s~substr(i, k - i)
  i = k
  return w

::method command
  expose i
  self~ws
  amp = .false; dot = .false
  if self~ch == ".", self~nx == " " then do
    /* dot-sourcing: . .\file.ps1 words, or . { block }: what follows is named as after & and runs in the scope that typed it */
    i = i + 1; self~ws
    amp = .true; dot = .true
    name = self~argValue
  end
  else if self~ch == "&" then do
    if self~nx == "&" then self~perr("The token '&&' is not a valid statement separator in this version.")
    i = i + 1; self~ws
    amp = .true
    name = self~argValue
  end
  else do
    name = self~bareword
  end
  args = .array~new
  do forever
    self~ws
    if self~atEnd then leave
    c = self~ch
    if pos(c, "|;)}" || "0a0d"x) > 0 then leave
    if c == "#" then leave
    two = self~la(2)
    if two == "&&" | two == "||" | c == ">" | two == "2>" | two == "*>" | (pos(c, "3456") > 0 & two~right(1) == ">") then leave
    args~append(self~argument)
  end
  return .array~of("cmd", name, args, amp, dot)

::method argument
  expose i
  c = self~ch
  if c == "-", .PsParser~isLetter(self~nx) then do
    i = i + 1
    k = i
    do while .PsParser~isIdent(self~ch); i = i + 1; end
    name = self~slice(k)
    if self~ch == ":" then do
      i = i + 1; self~ws
      if self~atEnd | pos(self~ch, "|;)}" || "0a0d"x) > 0 then return .array~of("par", name, .nil)
      return .array~of("par", name, self~argList, .true)
    end
    return .array~of("par", name, .nil)
  end
  return .array~of("pos", self~argList)

::method slice private
  expose s i
  use strict arg from
  return s~substr(from, i - from)

/* one argument value, or several joined by commas: an array */
::method argList
  expose i
  v = self~argValue
  if self~ch \== "," then return v
  items = .array~of(v)
  do while self~ch == ","
    i = i + 1; self~ws
    items~append(self~argValue)
  end
  return .array~of("arr", items)

::method argValue
  expose s i n
  c = self~ch
  if c == "{" then do
    i = i + 1
    do; inner = self~skipBalanced("{", "}"); return .array~of("block", self~sub(inner)~parseScript, inner); end
  end
  if c == "$" | c == "(" | c == "'" | c == '"' then return self~postfix
  if c == "@", pos(self~nx, "({") > 0 then return self~postfix
  if c == "[", self~closesType then return self~unaryOps
  /* a bare word: a number, or text (with variables expanded) */
  k = i; parts = .array~new; from = i; quoted = .false
  do while k <= n
    d = s~subChar(k)
    if pos(d, " " || "090a0d"x || "|;)},") > 0 then leave
    if d == "(" then leave
    /* quotation marks inside a word hold its blanks together and are not part of it: /fullname:"Bo Berg" (v0.1-dev58) */
    if d == '"' | d == "'" then do
      e = k + 1
      do forever
        if e > n then self~perr("The string is missing the terminator:" d || ".")
        c2 = s~subChar(e)
        if c2 == "`", d == '"' then do; e = e + 2; iterate; end
        if c2 == d then do
          if s~subChar(e + 1) \== d then leave
          e = e + 1
        end
        e = e + 1
      end
      if k > from then parts~appendAll(self~dqParts(s~substr(from, k - from)))
      inner = s~substr(k + 1, e - k - 1)
      if d == '"' then parts~appendAll(self~dqParts(inner)); else parts~append(inner~changestr("''", "'"))
      quoted = .true; k = e + 1; from = k
      iterate
    end
    if d == "`", k < n then k = k + 1
    k = k + 1
  end
  if k = i then self~perr("Unexpected token '" || c || "' in expression or statement.")
  w = s~substr(i, k - i)
  i = k
  if quoted then do
    if k > from then parts~appendAll(self~dqParts(s~substr(from, k - from)))
    return .array~of("estr", parts)
  end
  num = .PsParser~number(w)
  if num \== .nil then return .array~of("num", num)
  if w~pos("$") > 0 | w~pos("`") > 0 then return .array~of("estr", self~dqParts(w))
  return .array~of("str", w)

/* "[int]" or "[System.IO.Path]" here? */
::method closesType private
  expose s i
  k = s~pos("]", i)
  if k = 0 then return .false
  return s~substr(i + 1, k - i - 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.[]") = 0

/* 12, 1.5, 0x1F, 2kb: a PsN, or .nil */
::method number class
  use strict arg w
  t = w~lower
  mult = 1
  if t~length > 2, wordpos(t~right(2), "kb mb gb") > 0 then do
    mult = word("1024 1048576 1073741824", wordpos(t~right(2), "kb mb gb"))
    t = t~left(t~length - 2)
  end
  if t~left(2) == "0x", t~length > 2, t~substr(3)~verify("0123456789abcdef") = 0 then do
    h = t~substr(3)
    /* up to 8 digits an int, up to 16 a long, both with a sign: 0xFFFFFFFF is -1 */
    if h~length <= 8 then return .PsN~new(x2d(h, 8) * mult)
    if h~length <= 16 then return .PsN~new(x2d(h, 16) * mult)
    return .nil
  end
  if t~right(1) == "d", t~length > 1, t~left(t~length - 1)~verify("0123456789.") = 0, t~countStr(".") <= 1, t~left(1) \== ".", mult = 1 then do      /* 1.50d: a System.Decimal */
    t = t~left(t~length - 1); if t~right(1) == "." then return .nil
    return .PsN~new(t + 0, .false, t)
  end
  if t~right(1) == "l", t~length > 1, t~left(t~length - 1)~verify("0123456789") = 0 then return .PsN~new(t~left(t~length - 1) * mult)
  if t~pos("e") > 1 then do
    parse var t m "e" x
    if x~left(1) == "+" | x~left(1) == "-" then sign = x~left(1); else sign = ""
    d = x~substr(1 + sign~length)
    if d == "" | d~verify("0123456789") > 0 | m~verify("0123456789.") > 0 | m~countStr(".") > 1 | m == "." | m~right(1) == "." then return .nil
    if d > 300 then return .nil
    if sign == "-" then d = -d
    return .PsN~new(m * 10 ** d * mult, .true)
  end
  if t == "" | t~verify("0123456789.") > 0 | t~countStr(".") > 1 | t == "." then return .nil
  if t~right(1) == "." then return .nil
  if t~pos(".") > 0 then return .PsN~new(t * mult, .true)
  return .PsN~new(t * mult)

/* ---------------------------------------------------------------- expressions */
::method expression
  return self~logical

/* -name here: the operator name in lower case, or "" */
::method opAhead
  expose s i n
  if self~ch \== "-" then return ""
  k = i + 1
  do while k <= n, .PsParser~isLetter(s~subChar(k))
    k = k + 1
  end
  if k = i + 1 then return ""
  return s~substr(i + 1, k - i - 1)~lower

::method logical private
  expose i
  l = self~comparison
  do forever
    self~ws
    op = self~opAhead
    if wordpos(op, "and or xor") = 0 then leave
    i = i + op~length + 1; self~wsnl
    l = .array~of("bin", op, l, self~comparison, .false)
  end
  return l

/* the comparison operators; a c prefix is case-sensitive, an i prefix is not */
::method cmpOp private
  op = self~opAhead
  if op == "" then return ""
  set = "eq ne gt ge lt le like notlike match notmatch contains notcontains in notin replace split join"
  if wordpos(op, set) > 0 then return op
  if wordpos(op, "is isnot as band bor bxor shl shr") > 0 then self~nm("the -" || op "operator")
  if op~left(1) == "c", wordpos(op~substr(2), set) > 0 then return op
  if op~left(1) == "i", wordpos(op~substr(2), set) > 0 then return op
  return ""

::method comparison private
  expose i
  l = self~additive
  do forever
    self~ws
    op = self~cmpOp
    if op == "" then leave
    i = i + op~length + 1; self~wsnl
    set = "eq ne gt ge lt le like notlike match notmatch contains notcontains in notin replace split join"
    cs = .false
    if wordpos(op, set) = 0 then do
      cs = (op~left(1) == "c"); op = op~substr(2)
    end
    l = .array~of("bin", op, l, self~additive, cs)
  end
  return l

::method additive private
  expose i
  l = self~multiplicative
  do forever
    self~ws
    c = self~ch; d = self~nx
    if c == "+", d \== "=", d \== "+" then do
      i = i + 1; self~wsnl
      l = .array~of("bin", "+", l, self~multiplicative, .false)
      iterate
    end
    if c == "-", d \== "=", d \== "-", \.PsParser~isLetter(d) then do
      i = i + 1; self~wsnl
      l = .array~of("bin", "-", l, self~multiplicative, .false)
      iterate
    end
    leave
  end
  return l

::method multiplicative private
  expose i
  l = self~unary
  do forever
    self~ws
    c = self~ch
    if c \== "", pos(c, "*/%") > 0, self~nx \== "=" then do
      i = i + 1; self~wsnl
      l = .array~of("bin", c, l, self~unary, .false)
      iterate
    end
    leave
  end
  return l

::method unary private
  expose i
  self~ws
  if self~ch == "-", \.PsParser~isLetter(self~nx), \datatype(self~nx, "W"), self~nx \== "." then do
    i = i + 1
    return .array~of("un", "neg", self~unary)
  end
  if self~ch == "+", self~nx \== "+" then do; i = i + 1; return self~unary; end
  return self~formatLevel

::method formatLevel private
  expose i
  l = self~rangeLevel
  do forever
    self~ws
    if self~opAhead \== "f" then leave
    i = i + 2; self~wsnl
    l = .array~of("bin", "f", l, self~rangeLevel, .false)
  end
  return l

::method rangeLevel private
  expose i
  l = self~notLevel
  if self~la(2) == ".." then do
    i = i + 2
    l = .array~of("bin", "..", l, self~notLevel, .false)
  end
  return l

::method notLevel private
  expose i
  self~ws
  if self~ch == "!" then do; i = i + 1; return .array~of("un", "not", self~notLevel); end
  if self~opAhead == "not" then do; i = i + 4; return .array~of("un", "not", self~notLevel); end
  return self~commaList

::method commaList private
  expose i noComma
  self~ws
  if self~ch == ",", \noComma then do
    i = i + 1
    return .array~of("arr", .array~of(self~unaryOps))
  end
  first = self~unaryOps
  if noComma then return first
  save = i
  self~ws
  if self~ch \== "," then do; i = save; return first; end
  items = .array~of(first)
  do forever
    save = i
    self~ws
    if self~ch \== "," then do; i = save; leave; end
    i = i + 1; self~wsnl
    items~append(self~unaryOps)
  end
  return .array~of("arr", items)

::method unaryOps
  expose i
  self~ws
  op = self~opAhead
  if op == "join" | op == "split" then do
    i = i + op~length + 1
    return .array~of("un", op, self~unaryOps)
  end
  if op == "bnot" then self~nm("the -bnot operator")
  if self~ch == "[" then do
    save = i
    i = i + 1
    t = self~skipBalanced("[", "]")~strip~lower
    if self~la(2) == "::" then do; i = save; return self~postfix; end
    self~ws
    if self~stmtEnd | pos(self~ch, ",=") > 0 then self~nm("a type used as a value")
    return .array~of("cast", t, self~unaryOps)
  end
  return self~postfix

::method postfix
  expose i
  p = self~primary
  do forever
    c = self~ch
    if c == ".", .PsParser~isLetter(self~nx) then do
      i = i + 1
      k = i
      do while .PsParser~isIdent(self~ch); i = i + 1; end
      name = self~slice(k)
      if self~ch == "(" then do
        i = i + 1
        p = .array~of("call", p, name, self~callArgs(self~skipBalanced("(", ")")))
      end
      else p = .array~of("mem", p, name)
      iterate
    end
    /* $o.'a-b', $o."$n", $o.$n, $o.($n + 1) */
    if c == ".", self~nx \== "", pos(self~nx, "'""$(") > 0 then do
      i = i + 1; what = self~primary
      if self~ch == "(" then do; if what[1] \== "str" then raise syntax 93.900 array("virtual PowerShell: a method whose name is a value is not modelled"); i = i + 1; p = .array~of("call", p, what[2], self~callArgs(self~skipBalanced("(", ")"))); iterate; end
      if what[1] == "str" then p = .array~of("mem", p, what[2]); else p = .array~of("memx", p, what)
      iterate
    end
    if c == "[" then do
      i = i + 1
      inner = self~skipBalanced("[", "]")
      p = .array~of("idx", p, self~sub(inner)~expression)
      iterate
    end
    leave
  end
  return p

/* "a, b + 1": the arguments of a method call */
::method callArgs
  use strict arg text
  args = .array~new
  p = self~sub(text)
  p~wsnl
  if p~atEnd then return args
  p~noComma = .true
  do forever
    args~append(p~expression)
    p~wsnl
    if p~ch \== "," then leave
    p~i = p~i + 1
    p~wsnl
  end
  if \p~atEnd then self~perr("Missing ')' in method call.")
  return args

/* the name after "$": letters, digits, _, with a scope or drive prefix */
::method varName
  expose s i n
  c = self~ch
  if c == "_" , \.PsParser~isIdent(self~nx) then do; i = i + 1; return "_"; end
  if c == "?" | c == "$" | c == "^" then do; i = i + 1; return c; end
  if c == "{" then do
    i = i + 1
    return self~skipBalanced("{", "}")
  end
  k = i
  do while .PsParser~isIdent(self~ch); i = i + 1; end
  if i = k then self~perr("Unexpected token '$' in expression or statement.")
  name = self~slice(k)
  if self~ch == ":", .PsParser~isLetter(self~nx) then do
    i = i + 1
    k = i
    do while .PsParser~isIdent(self~ch); i = i + 1; end
    name = name || ":" || self~slice(k)
  end
  return name

::method primary
  expose s i n
  self~ws
  c = self~ch; d = self~nx
  if c == "" then self~perr("You must provide a value expression following the operator.")
  /* a number, possibly negative */
  if datatype(c, "W") | (c == "." & datatype(d, "W")) | (c == "-" & (datatype(d, "W") | d == ".")) then do
    k = i
    if c == "-" then i = i + 1
    if self~la(2)~lower == "0x" then do
      i = i + 2
      do while i <= n, pos(s~subChar(i)~lower, "0123456789abcdef") > 0; i = i + 1; end
      if wordpos(self~la(2)~lower, "kb mb gb") > 0, \.PsParser~isIdent(s~subChar(i + 2)) then i = i + 2
    end
    else do
      do while i <= n
        e = s~subChar(i)
        if datatype(e, "W") then do; i = i + 1; iterate; end
        if e == ".", datatype(s~subChar(i + 1), "W") then do; i = i + 1; iterate; end
        leave
      end
      /* 1e3, 2.5E-4; 12L */
      if self~ch~lower == "e" then do
        j = i + 1; if pos(s~subChar(j), "+-") > 0, s~subChar(j) \== "" then j = j + 1
        if datatype(s~subChar(j), "W") then do
          do while j <= n, datatype(s~subChar(j), "W"); j = j + 1; end
          i = j
        end
      end
      else if pos(self~ch~lower, "ld") > 0, self~ch \== "", \.PsParser~isIdent(s~subChar(i + 1)) then i = i + 1
      if wordpos(self~la(2)~lower, "kb mb gb") > 0, \.PsParser~isIdent(s~subChar(i + 2)) then i = i + 2
    end
    text = self~slice(k)
    neg = (text~left(1) == "-")
    num = .PsParser~number(text~strip("L", "-"))
    if num == .nil then self~perr("Unexpected token '" || text || "' in expression or statement.")
    if neg then num = num~negated
    return .array~of("num", num)
  end
  select
    when c == "'" then do
      k = i
      self~skipSq
      return .array~of("str", s~substr(k + 1, i - k - 2)~changestr("''", "'"))
    end
    when c == '"' then do
      k = i
      self~skipDq
      return .array~of("estr", self~dqParts(s~substr(k + 1, i - k - 2)))
    end
    when c == "$" then do
      if d == "(" then do
        i = i + 2
        return .array~of("sub", self~sub(self~skipBalanced("(", ")"))~parseScript)
      end
      i = i + 1
      return .array~of("var", self~varName)
    end
    when c == "@" then do
      if d == "(" then do
        i = i + 2
        return .array~of("arrsub", self~sub(self~skipBalanced("(", ")"))~parseScript)
      end
      if d == "{" then do
        i = i + 2
        return .array~of("hash", self~hashPairs(self~skipBalanced("{", "}")))
      end
      if d == '"' | d == "'" then self~nm("a here-string")
      self~nm("splatting")
    end
    when c == "(" then do
      i = i + 1
      return .array~of("paren", self~sub(self~skipBalanced("(", ")"))~parseScript)
    end
    when c == "{" then do
      i = i + 1
      do; inner = self~skipBalanced("{", "}"); return .array~of("block", self~sub(inner)~parseScript, inner); end
    end
    when c == "[" then do
      i = i + 1
      t = self~skipBalanced("[", "]")~strip~lower
      if self~la(2) \== "::" then self~nm("a type used as a value")
      i = i + 2
      k = i
      do while .PsParser~isIdent(self~ch); i = i + 1; end
      name = self~slice(k)
      if self~ch == "(" then do
        i = i + 1
        return .array~of("static", t, name, self~callArgs(self~skipBalanced("(", ")")))
      end
      return .array~of("static", t, name, .nil)
    end
    otherwise self~perr("Unexpected token '" || self~word || "' in expression or statement.")
  end

/* key = value pairs of @{ } */
::method hashPairs private
  use strict arg text
  p = self~sub(text)
  pairs = .array~new
  do forever
    p~skipSep
    if p~atEnd then leave
    c = p~ch
    if c == "'" | c == '"' | c == "$" | c == "(" then key = p~postfix
    else do
      src = p~rest
      k = 1
      do while k <= src~length, pos(src~subChar(k), " =" || "09"x) = 0
        k = k + 1
      end
      w = src~left(k - 1)
      p~i = p~i + k - 1
      num = .PsParser~number(w)
      if num \== .nil then key = .array~of("num", num)
      else key = .array~of("str", w)
    end
    p~ws
    if p~ch \== "=" then self~perr("Missing '=' operator after key in hash literal.")
    p~i = p~i + 1
    p~wsnl
    pairs~append(.array~of(key, p~statement))
  end
  return pairs

::method rest
  expose s i n
  if i > n then return ""
  return s~substr(i)

/* the parts of an expandable string: text, (var, name), (sub, stmts) */
::method dqParts
  expose dialect
  use strict arg raw
  parts = .array~new
  lit = .mutableBuffer~new
  k = 1; m = raw~length
  do while k <= m
    c = raw~subChar(k)
    select
      when c == "`" then do
        e = raw~subChar(k + 1)
        if e == "u", dialect \== "ps51", raw~subChar(k + 2) == "{" then do        /* `u{20ac}: of PowerShell 6 and later */
          z = raw~pos("}", k); h = ""; if z > 0 then h = raw~substr(k + 3, z - k - 3)
          if h == "" | h~length > 6 | h~verify("0123456789abcdefABCDEF") > 0 then self~perr("The Unicode escape sequence is not valid. A valid sequence is `u{ followed by one to six hex digits and a closing '}'.")
          lit~append(psUtf8(x2d(h))); k = z + 1; iterate
        end
        select
          when e == "n" then lit~append("0a"x)
          when e == "t" then lit~append("09"x)
          when e == "r" then lit~append("0d"x)
          when e == "0" then lit~append("00"x)
          when e == "a" then lit~append("07"x)
          when e == "b" then lit~append("08"x)
          when e == "e" then lit~append("1b"x)
          otherwise lit~append(e)
        end
        k = k + 2
      end
      when c == '"', raw~subChar(k + 1) == '"' then do; lit~append('"'); k = k + 2; end
      when c == "$" then do
        e = raw~subChar(k + 1)
        if e == "(" then do
          q = self~sub(raw)
          q~i = k + 2
          inner = q~skipBalanced("(", ")")
          if lit~length > 0 then do; parts~append(lit~string); lit = .mutableBuffer~new; end
          parts~append(.array~of("sub", self~sub(inner)~parseScript))
          k = q~i
        end
        else if .PsParser~isIdent(e) | e == "{" | (e == "?" ) then do
          q = self~sub(raw)
          q~i = k + 1
          name = q~varName
          if lit~length > 0 then do; parts~append(lit~string); lit = .mutableBuffer~new; end
          parts~append(.array~of("var", name))
          k = q~i
        end
        else do; lit~append("$"); k = k + 1; end
      end
      otherwise do; lit~append(c); k = k + 1; end
    end
  end
  if lit~length > 0 then parts~append(lit~string)
  return parts
