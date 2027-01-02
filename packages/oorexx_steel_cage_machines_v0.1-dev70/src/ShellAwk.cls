/* ShellAwk.cls -- awk for the virtual shells: the language of POSIX awk, run over the lines of the virtual files.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01, lane steel-cage-machines.
 * Compared with mawk 1.3.4, which is the awk of Debian and Ubuntu (tests/fixtures/sh_awk.txt).
 * Not modelled, and said: rand, the time functions, RS as a regular expression, and the extensions of gawk.
 * The order of "for (k in a)" is not defined by awk; here it is the order in which the elements were made.
 *
 * A value is: a String (a text), an AwkNum (a number), an AwkField (a text from the input that looks like a number: it is
 * compared as one), or .nil (a variable that was never set).
 */
::requires "ShellScript.cls"
::requires "rxmath" LIBRARY
::options digits 17

::class AwkNum public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-01"
::attribute v get
::method init
  expose v
  use strict arg v
  if v~abs < 9007199254740992 then return
  v = self~class~asDouble(v)
::method asDouble class                    /* beyond 2**53 a number of a machine has gaps: to the nearest that there is, halves to the even one */
  use strict arg v
  if v~abs < 9007199254740992 | v~abs > 1e25 then return v
  numeric digits 40
  k = 1; do while v~abs / k >= 9007199254740992; k = k * 2; end
  m = v~abs % k; r = v~abs - m * k
  if r * 2 > k | (r * 2 = k & m // 2 = 1) then m = m + 1
  if v < 0 then return -m * k
  return m * k

::class AwkField public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-01"
::attribute t get
::attribute v get
::method init; expose t v; use strict arg t, v

/* ------------------------------------------------------------------ the parser: text -> trees */
::class AwkParser public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-01"
::constant builtins "length substr index split sub gsub match sprintf sin cos atan2 exp log sqrt int rand srand tolower toupper system close fflush"
::attribute funcs get
::attribute rules get

::method init
  expose s i n toks k funcs rules
  use strict arg s
  i = 1; n = s~length; toks = .array~new; funcs = .directory~new; rules = .array~new; k = 1
  self~scan; self~program

::method unescaped class                  /* \t and its like in -v x=..., -F ... */
  use strict arg t
  if t~pos("\") = 0 then return t
  return self~new('BEGIN{x="' || t~changeStr('"', '\"') || '"}')~rules[1][2][2][1][2][4][2]

::method bad private
  use strict arg why
  raise syntax 93.900 array("AWK:" || why)
::method unmodelled private
  use strict arg what
  raise syntax 93.900 array("virtual shell: awk:" what "is not modelled")

::method scan private
  expose s i n toks
  words = "BEGIN END function func if else while for do in next nextfile exit return delete print printf getline break continue"
  do while i <= n
    c = s~subChar(i)
    if c == " " | c == "09"x | c == "0d"x then do; i = i + 1; iterate; end
    if c == "\", s~subChar(i + 1) == "0a"x then do; i = i + 2; iterate; end
    if c == "#" then do; do while i <= n, s~subChar(i) \== "0a"x; i = i + 1; end; iterate; end
    if c == "0a"x then do; toks~append(.array~of("nl", "0a"x)); i = i + 1; iterate; end
    if datatype(c, "W") | (c == "." & datatype(s~subChar(i + 1), "W")) then do
      j = i
      do while j <= n, datatype(s~subChar(j), "W") | s~subChar(j) == "."; j = j + 1; end
      if s~subChar(j)~lower == "e" then do
        m = j + 1; if pos(s~subChar(m), "+-") > 0, m <= n then m = m + 1
        if datatype(s~subChar(m), "W") then do; do while m <= n, datatype(s~subChar(m), "W"); m = m + 1; end; j = m; end
      end
      t = s~substr(i, j - i); if t~countStr(".") > 1 then self~bad("syntax error at or near" t)
      toks~append(.array~of("num", t + 0)); i = j; iterate
    end
    if datatype(c, "M") | c == "_" then do
      j = i; do while j <= n, datatype(s~subChar(j), "A") | s~subChar(j) == "_"; j = j + 1; end
      w = s~substr(i, j - i); i = j
      kind = "name"; if wordpos(w, words) > 0 then kind = "word"; else if wordpos(w, self~builtins) > 0 then kind = "builtin"
      if kind == "name", s~subChar(i) == "(" then kind = "call"
      toks~append(.array~of(kind, w)); iterate
    end
    if c == '"' then do; toks~append(.array~of("str", self~quoted('"'))); iterate; end
    if c == "/", self~wantsOperand then do; toks~append(.array~of("re", self~regex)); iterate; end
    two = s~substr(i, 2)
    if wordpos(two, "&& || == != <= >= ++ -- += -= *= /= %= ^= !~ >>") > 0 then do; toks~append(.array~of("op", two)); i = i + 2; iterate; end
    if pos(c, "{}()[];,+-*/%^!<>|?:~$=") > 0 then do; toks~append(.array~of("op", c)); i = i + 1; iterate; end
    self~bad("syntax error at or near" c)
  end
  toks~append(.array~of("end", ""))

/* a / here begins a regular expression, unless a value stands before it */
::method wantsOperand private
  expose toks
  if toks~items = 0 then return .true
  t = toks[toks~items]
  if wordpos(t[1], "num str re name builtin") > 0 then return .false
  return \(t[1] == "op" & wordpos(t[2], ") ] $ ++ --") > 0)

::method quoted private
  expose s i n
  use strict arg q
  out = .mutableBuffer~new; i = i + 1
  do forever
    if i > n then self~bad("runaway string constant")
    c = s~subChar(i)
    if c == q then leave
    if c == "0a"x then self~bad("newline in string")
    if c == "\" then do
      d = s~subChar(i + 1); i = i + 2; p = pos(d, 'ntr\"/abfv')
      if d == "0a"x then iterate
      if p > 0, d \== "" then out~append("0a090d5c222f07080c0b"x~substr(p, 1))
      else if pos(d, "01234567") > 0, d \== "" then do
        o = d; do 2 while pos(s~subChar(i), "01234567") > 0, i <= n; o = o || s~subChar(i); i = i + 1; end
        v = 0; do x over o~makeArray(""); v = v * 8 + x; end; out~append(d2c(v // 256))
      end
      else out~append("\" || d)
      iterate
    end
    out~append(c); i = i + 1
  end
  i = i + 1
  return out~string

::method regex private
  expose s i n
  i = i + 1; out = .mutableBuffer~new; set = .false
  do forever
    if i > n | s~subChar(i) == "0a"x then self~bad("runaway regular expression /" || out~string || " ...")
    c = s~subChar(i)
    if c == "\" then do
      if s~subChar(i + 1) == "/" then out~append("/"); else out~append(c || s~subChar(i + 1))
      i = i + 2; iterate
    end
    if c == "[", \set then set = .true; else if c == "]" then set = .false
    if c == "/", \set then leave
    out~append(c); i = i + 1
  end
  i = i + 1
  return out~string

/* ---- helpers over the tokens */
::method kind private; expose toks k; return toks[k][1]
::method text private; expose toks k; return toks[k][2]
::method isOp private
  expose toks k
  use strict arg ops
  return toks[k][1] == "op" & wordpos(toks[k][2], ops) > 0
::method isWord private
  expose toks k
  use strict arg w
  return toks[k][1] == "word" & toks[k][2] == w
::method need private
  expose toks k
  use strict arg o
  if \self~isOp(o) then self~bad("syntax error at or near" self~shown)
  k = k + 1
::method shown private
  expose toks k
  if toks[k][1] == "end" then return "end of file"
  if toks[k][1] == "nl" then return "end of line"
  return toks[k][2]
::method skipNl private
  expose toks k
  do while toks[k][1] == "nl"; k = k + 1; end
::method skipEnds private
  expose toks k
  do while toks[k][1] == "nl" | self~isOp(";"); k = k + 1; end

/* ---- the grammar */
::method program private
  expose toks k funcs rules
  do forever
    self~skipEnds
    if self~kind == "end" then leave
    if self~isWord("function") | self~isWord("func") then do
      k = k + 1; name = self~text; k = k + 1; self~need("("); params = .array~new
      do while \self~isOp(")"); params~append(self~text); k = k + 1; if self~isOp(",") then do; k = k + 1; self~skipNl; end; end
      k = k + 1; self~skipNl
      funcs[name] = .array~of(params, self~block); iterate
    end
    if self~isWord("BEGIN") then do; k = k + 1; rules~append(.array~of("BEGIN", self~block)); iterate; end
    if self~isWord("END") then do; k = k + 1; rules~append(.array~of("END", self~block)); iterate; end
    pat = .nil; pat2 = .nil
    if \self~isOp("{") then do
      pat = self~expr
      if self~isOp(",") then do; k = k + 1; self~skipNl; pat2 = self~expr; end
    end
    body = .nil; if self~isOp("{") then body = self~block
    kind = "line"; if pat2 \== .nil then kind = "range"
    rules~append(.array~of(kind, body, pat, pat2, .false))
  end

::method block private
  expose k
  self~need("{"); list = .array~new
  do forever
    self~skipEnds
    if self~isOp("}") then leave
    if self~kind == "end" then self~bad("syntax error at or near end of file")
    list~append(self~statement)
  end
  k = k + 1
  return .array~of("block", list)

::method endOf private
  expose k
  if self~isOp(";") | self~kind == "nl" then do; k = k + 1; return; end
  if self~isOp("}") | self~kind == "end" then return
  self~bad("syntax error at or near" self~shown)

::method body private
  expose k
  self~skipNl
  if self~isOp(";") then do; k = k + 1; return .array~of("block", .array~new); end
  return self~statement

::method statement private
  expose toks k
  if self~isOp("{") then return self~block
  if self~kind == "word" then do
    w = self~text
    select
      when w == "if" then do
        k = k + 1; self~need("("); c = self~expr; self~need(")"); a = self~body; b = .nil
        was = k; self~skipEnds
        if self~isWord("else") then do; k = k + 1; b = self~body; end; else k = was
        return .array~of("if", c, a, b)
      end
      when w == "while" then do; k = k + 1; self~need("("); c = self~expr; self~need(")"); return .array~of("while", c, self~body); end
      when w == "do" then do
        k = k + 1; b = self~body; self~skipEnds
        if \self~isWord("while") then self~bad("syntax error at or near" self~shown)
        k = k + 1; self~need("("); c = self~expr; self~need(")"); self~endOf
        return .array~of("do", c, b)
      end
      when w == "for" then do
        k = k + 1; self~need("(")
        if self~kind == "name", toks[k + 1][1] == "word", toks[k + 1][2] == "in", toks[k + 2][1] == "name", toks[k + 3][1] == "op", toks[k + 3][2] == ")" then do
          v = self~text; a = toks[k + 2][2]; k = k + 4
          return .array~of("forin", v, a, self~body)
        end
        a = .nil; c = .nil; z = .nil
        if \self~isOp(";") then a = self~simple
        self~need(";"); self~skipNl; if \self~isOp(";") then c = self~expr
        self~need(";"); self~skipNl; if \self~isOp(")") then z = self~simple
        self~need(")")
        return .array~of("for", a, c, z, self~body)
      end
      when wordpos(w, "next break continue") > 0 then do; k = k + 1; self~endOf; return .array~of(w); end
      when w == "nextfile" then self~unmodelled("nextfile")
      when w == "exit" | w == "return" then do
        k = k + 1; e = .nil; if \self~isOp("; }"), self~kind \== "nl", self~kind \== "end" then e = self~expr
        self~endOf; return .array~of(w, e)
      end
      otherwise nop
    end
  end
  st = self~simple; self~endOf
  return st

::method simple private
  expose toks k
  if self~isWord("print") | self~isWord("printf") then do
    w = self~text; k = k + 1; args = .array~new
    if self~isOp("("), self~wholeList then do
      k = k + 1; self~skipNl
      do while \self~isOp(")"); args~append(self~expr); self~skipNl; if self~isOp(",") then do; k = k + 1; self~skipNl; end; end
      k = k + 1
    end
    else if \self~isOp("; } > >> |"), self~kind \== "nl", self~kind \== "end" then do forever
      args~append(self~ternary(.true))
      if \self~isOp(",") then leave
      k = k + 1; self~skipNl
    end
    how = ""; to = .nil
    if self~isOp("> >> |") then do; how = self~text; k = k + 1; to = self~ternary(.false); end
    return .array~of(w, args, how, to)
  end
  if self~isWord("delete") then do
    k = k + 1; name = self~text; k = k + 1; subs = .nil
    if self~isOp("[") then do; k = k + 1; subs = self~list("]"); end
    return .array~of("delete", name, subs)
  end
  return .array~of("expr", self~expr)

/* print (a, b) and print (a)(b): does the ( of print hold the whole list? */
::method wholeList private
  expose toks k
  deep = 0; j = k
  do forever
    t = toks[j]; if t[1] == "end" then return .false
    if t[1] == "op", t[2] == "(" then deep = deep + 1
    if t[1] == "op", t[2] == ")" then do; deep = deep - 1; if deep = 0 then leave; end
    j = j + 1
  end
  t = toks[j + 1]
  return t[1] == "nl" | t[1] == "end" | (t[1] == "op" & wordpos(t[2], "; } > >> |") > 0)

::method list private
  expose k
  use strict arg close
  out = .array~new; self~skipNl
  do while \self~isOp(close)
    out~append(self~expr); self~skipNl
    if self~isOp(",") then do; k = k + 1; self~skipNl; end
    else if \self~isOp(close) then self~bad("syntax error at or near" self~shown)
  end
  k = k + 1
  return out

/* noGt: in the list of print a > is a redirection */
::method expr private
  return self~ternary(.false)

::method ternary private
  expose k
  use strict arg noGt
  c = self~either(noGt)
  if self~isOp("?") then do
    k = k + 1; self~skipNl; a = self~ternary(noGt); self~skipNl; self~need(":"); self~skipNl; b = self~ternary(noGt)
    return .array~of("?", c, a, b)
  end
  if self~isOp("= += -= *= /= %= ^=") then do
    if wordpos(c[1], "var idx field") = 0 then self~bad("syntax error at or near" self~shown)
    o = self~text; k = k + 1; self~skipNl
    return .array~of("assign", o, c, self~ternary(noGt))
  end
  return c

::method either private
  expose k
  use strict arg noGt
  a = self~both(noGt)
  do while self~isOp("||"); k = k + 1; self~skipNl; a = .array~of("||", a, self~both(noGt)); end
  return a
::method both private
  expose k
  use strict arg noGt
  a = self~member(noGt)
  do while self~isOp("&&"); k = k + 1; self~skipNl; a = .array~of("&&", a, self~member(noGt)); end
  return a
::method member private
  expose k
  use strict arg noGt
  a = self~matching(noGt)
  do while self~isWord("in"); k = k + 1; name = self~text; k = k + 1; a = .array~of("in", .array~of(a), name); end
  return a
::method matching private
  expose k
  use strict arg noGt
  a = self~compare(noGt)
  do while self~isOp("~ !~"); o = self~text; k = k + 1; a = .array~of(o, a, self~compare(noGt)); end
  return a
::method compare private
  expose k
  use strict arg noGt
  a = self~concat(noGt)
  ops = "< <= == != >= >"; if noGt then ops = "< <= == != >="
  if self~isOp(ops) then do
    o = self~text; k = k + 1; b = self~concat(noGt)
    return .array~of("cmp", o, a, b)
  end
  /* "command" | getline */
  do while self~isOp("|"), self~after("getline"); k = k + 2; a = .array~of("getline", "|", a, self~target); end
  return a
::method after private
  expose toks k
  use strict arg w
  return toks[k + 1][1] == "word" & toks[k + 1][2] == w
::method target private
  expose k
  if self~kind == "name" | self~isOp("$") then return self~primary
  return .nil

::method concat private
  expose toks k
  use strict arg noGt
  a = self~sum
  do while self~beginsValue
    a = .array~of("cat", a, self~sum)
  end
  return a
::method beginsValue private
  expose toks k
  t = toks[k]
  if wordpos(t[1], "num str re name builtin call") > 0 then return .true
  return t[1] == "op" & wordpos(t[2], "$ ! ( - + ++ --") > 0
::method sum private
  expose k
  a = self~term
  do while self~isOp("+ -"); o = self~text; k = k + 1; a = .array~of("ar", o, a, self~term); end
  return a
::method term private
  expose k
  a = self~unary
  do while self~isOp("* / %"); o = self~text; k = k + 1; a = .array~of("ar", o, a, self~unary); end
  return a
::method unary private
  expose k
  if self~isOp("! - +") then do; o = self~text; k = k + 1; return .array~of("un", o, self~unary); end
  return self~power
::method power private
  expose k
  a = self~postfix
  if self~isOp("^") then do; k = k + 1; if self~isOp("-") then do; k = k + 1; b = .array~of("un", "-", self~power); end; else b = self~power; return .array~of("ar", "^", a, b); end
  return a
::method postfix private
  expose k
  a = self~primary
  if self~isOp("++ --"), wordpos(a[1], "var idx field") > 0 then do; o = self~text; k = k + 1; return .array~of("post", o, a); end
  return a

::method primary private
  expose toks k
  t = toks[k]; k = k + 1
  select
    when t[1] == "num" then return .array~of("const", .AwkNum~new(t[2]))
    when t[1] == "str" then return .array~of("const", t[2])
    when t[1] == "re" then return .array~of("re", t[2])
    when t[1] == "name" then do
      if self~isOp("[") then do; k = k + 1; return .array~of("idx", t[2], self~list("]")); end
      return .array~of("var", t[2])
    end
    when t[1] == "call" then do; k = k + 1; return .array~of("call", t[2], self~list(")")); end
    when t[1] == "builtin" then do
      args = .nil; if self~isOp("(") then do; k = k + 1; args = self~list(")"); end
      if args == .nil then do; if t[2] \== "length" then self~bad("syntax error at or near" self~shown); args = .array~new; end
      return .array~of("fn", t[2], args)
    end
    when t[1] == "word", t[2] == "getline" then do
      v = self~target
      if self~isOp("<") then do; k = k + 1; return .array~of("getline", "<", self~postfix, v); end
      return .array~of("getline", "", .nil, v)
    end
    when t[1] == "op", t[2] == "$" then do
      if self~isOp("++ --") then do; o = self~text; k = k + 1; return .array~of("field", .array~of("pre", o, self~primary)); end
      if self~isOp("-") then do; k = k + 1; return .array~of("field", .array~of("un", "-", self~primary)); end
      return .array~of("field", self~primary)
    end
    when t[1] == "op", t[2] == "++" | t[2] == "--" then return .array~of("pre", t[2], self~primary)
    when t[1] == "op", t[2] == "-" | t[2] == "+" | t[2] == "!" then return .array~of("un", t[2], self~unary)
    when t[1] == "op", t[2] == "(" then do
      e = self~list(")")
      if e~items = 1 then return .array~of("group", e[1])
      if self~isWord("in"), e~items > 1 then do; k = k + 1; name = self~text; k = k + 1; return .array~of("in", e, name); end
      self~bad("syntax error at or near )")
    end
    otherwise do; k = k - 1; self~bad("syntax error at or near" self~shown); end
  end

/* ------------------------------------------------------------------ the run */
::class AwkRun public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-01"
::attribute status get

/* host answers: awkOut(text), awkFile(name) -> text or .nil, awkOpen(name, append) -> something with write, or a String why not,
   awkCommand(text, input) -> Array(output, status) */
::method init
  expose p host vars arrays fields nf nr fnr line locals ins inAt buf bufAt outs readers status steps rexes ended
  use strict arg p, host, sets, ins, environment         /* ins: Array of (name, text) or a name=value String */
  vars = .directory~new; arrays = .directory~new; fields = .array~new; nf = 0; nr = 0; fnr = 0; line = ""; locals = .nil; inAt = 0; buf = .nil; bufAt = 1
  outs = .directory~new; readers = .directory~new; status = 0; steps = 0; ended = .false
  vars["FS"] = " "; vars["OFS"] = " "; vars["ORS"] = "0a"x; vars["RS"] = "0a"x; vars["SUBSEP"] = "1c"x; vars["CONVFMT"] = "%.6g"; vars["OFMT"] = "%.6g"; vars["RSTART"] = .AwkNum~new(0); vars["RLENGTH"] = .AwkNum~new(-1); vars["FILENAME"] = ""
  e = .AwkArray~new; do n over environment~allIndexes; if environment[n]~isA(.String) then e~put(self~look(environment[n]), n); end; arrays["ENVIRON"] = e
  do x over sets; self~preset(x); end

::method preset private
  expose vars
  use strict arg x
  parse var x n "=" v
  v = .AwkParser~unescaped(v); vars[n] = self~look(v)

::method args
  expose arrays vars
  use strict arg list
  a = .AwkArray~new; do i = 1 to list~items; a~put(self~look(list[i]), i - 1); end
  arrays["ARGV"] = a; vars["ARGC"] = .AwkNum~new(list~items)

::method go
  expose p ended status outs host
  signal on syntax name over
  do r over p~rules; if r[1] == "BEGIN" then self~execBlock(r[2]); end
  if p~rules~items > 0 then do
    reads = .false; do r over p~rules; if r[1] \== "BEGIN" then reads = .true; end
    if reads then do while self~nextLine; self~eachRule; end
  end
  signal finish
over:
  if \self~isExit(condition("O")) then raise propagate
finish:
  signal on syntax name over2
  if \ended then do; ended = .true; do r over p~rules; if r[1] == "END" then self~execBlock(r[2]); end; end
  signal done
over2:
  if \self~isExit(condition("O")) then raise propagate
done:
  do k over outs~allIndexes; self~closeOut(k); end
  return status

::method isExit private
  use strict arg c
  said = ""; if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  return said == "AWKEXIT"

::method eachRule private
  expose p
  do r over p~rules
    select
      when r[1] == "line" then hit = (r[3] == .nil) 
      when r[1] == "range" then hit = .false
      otherwise iterate
    end
    if r[1] == "line", r[3] \== .nil then hit = self~truth(self~eval(r[3]))
    if r[1] == "range" then do
      if r[5] then do; hit = .true; if self~truth(self~eval(r[4])) then r[5] = .false; end
      else if self~truth(self~eval(r[3])) then do; hit = .true; r[5] = \self~truth(self~eval(r[4])); end
    end
    if \hit then iterate
    if r[2] == .nil then do; self~write(self~record || self~str(self~get("ORS"))); iterate; end
    if self~exec(r[2]) == "next" then return
  end

::method execBlock private
  use strict arg b
  x = self~exec(b)
  if x == "next" then raise syntax 93.900 array("AWK:next used in BEGIN or END")

/* ---- the input */
::method nextLine
  expose ins inAt buf bufAt nr fnr vars host status
  do forever
    if buf \== .nil then do
      r = self~cutRecord(buf, bufAt)
      if r \== .nil then do; bufAt = r[2]; nr = nr + 1; fnr = fnr + 1; self~setRecord(r[1]); return .true; end
      buf = .nil
    end
    inAt = inAt + 1
    if inAt > ins~items then return .false
    x = ins[inAt]
    if x~isA(.String) then do; self~preset(x); iterate; end
    t = host~awkInput(x[1]); if t == .nil then do; status = 2; raise syntax 93.900 array("AWKEXIT"); end
    buf = t; bufAt = 1; fnr = 0; vars["FILENAME"] = x[1]
  end

/* the record that begins at a place -> Array(text, the place behind it), or .nil at the end */
::method cutRecord private
  use strict arg t, at
  if at > t~length then return .nil
  rs = self~str(self~get("RS"))
  if rs == "" then do
    do while at <= t~length, t~subChar(at) == "0a"x; at = at + 1; end
    if at > t~length then return .nil
    e = t~pos("0a0a"x, at); if e = 0 then return .array~of(t~substr(at)~strip("T", "0a"x), t~length + 1)
    j = e; do while j <= t~length, t~subChar(j) == "0a"x; j = j + 1; end
    return .array~of(t~substr(at, e - at), j)
  end
  if rs~length > 1 then raise syntax 93.900 array("virtual shell: awk: RS with more than one letter is not modelled")
  e = t~pos(rs, at)
  if e = 0 then return .array~of(t~substr(at), t~length + 1)
  return .array~of(t~substr(at, e - at), e + 1)

::method setRecord private
  expose line fields nf split stale
  use strict arg t
  line = t; split = .false; stale = .false; fields = .array~new; nf = 0
::method record private
  expose line fields nf stale
  if \var("STALE") then stale = .false
  if stale then do
    ofs = self~str(self~get("OFS")); b = .mutableBuffer~new
    do j = 1 to nf; if j > 1 then b~append(ofs); if fields~hasIndex(j) then b~append(self~str(fields[j])); end
    line = b~string; stale = .false
  end
  return line
::method cut private
  expose line fields nf split
  if var("SPLIT") then if split then return
  split = .true; fields = .array~new; nf = 0
  do x over self~pieces(line, self~str(self~get("FS")), self~str(self~get("RS")) == ""); nf = nf + 1; fields[nf] = self~look(x); end

::method pieces private
  use strict arg t, fs, para = .false
  out = .array~new
  if t == "" then return out
  if fs == " " then do w over t~translate("  ", "090a"x)~makeArray(" "); if w \== "" then out~append(w); end
  else if fs == "" then out = t~makeArray("")
  else if fs~length = 1, \para then do
    at = 1
    do forever
      e = t~pos(fs, at); if e = 0 then leave
      out~append(t~substr(at, e - at)); at = e + 1
    end
    out~append(t~substr(at))
  end
  else do
    if fs~length = 1 then re = "[" || fs || "]"; else re = fs
    if para then re = "(" || re || ")|" || "0a"x
    rex = .ShellRex~for(re); at = 1; from = 1
    do forever
      h = rex~find(t, from); if h == .nil then leave
      if h[1] = h[2] then do; from = h[2] + 1; if from > t~length then leave; iterate; end
      out~append(t~substr(at, h[1] - at)); at = h[2]; from = at
    end
    out~append(t~substr(at))
  end
  return out

/* ---- values */
::method look                              /* a text from outside: does it look like a number? */
  use strict arg t
  u = t~strip("B", " ")~strip("B", "09"x)~strip("B", "0a"x)
  if u == "" then return t
  c = u~left(1); if pos(c, "0123456789+-.") = 0 then return t
  if \datatype(u, "N") | u~pos(" ") > 0 then return t
  return .AwkField~new(t, u + 0)
::method num
  use strict arg v
  if v == .nil then return 0
  if v~isA(.AwkNum) | v~isA(.AwkField) then return v~v
  t = v~strip("L", " ")~strip("L", "09"x)~strip("L", "0a"x)
  if t == "" then return 0
  /* mawk reads 0x1A in a text as 26 */
  h = .ShellRex~for("^[-+]?0[xX][0-9a-fA-F]+")~find(t)
  if h \== .nil then do; x = t~left(h[2] - 1); sign = 1; if x~left(1) == "-" then sign = -1; return sign * x2d(x~substr(x~pos("x") + x~pos("X") + 1)); end
  h = .ShellRex~for("^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?")~find(t)
  if h == .nil then return 0
  return t~left(h[2] - 1) + 0
::method str
  use strict arg v, output = .false
  if v == .nil then return ""
  if v~isA(.String) then return v
  if v~isA(.AwkField) then return v~t
  x = v~v
  if x = x~trunc, x~abs < 18446744073709551616 then do; numeric digits 30; return x~trunc; end
  if output then return self~sprintf(self~str(self~get("OFMT")), .array~of(v)); return self~sprintf(self~str(self~get("CONVFMT")), .array~of(v))
::method truth private
  use strict arg v
  if v == .nil then return .false
  if v~isA(.String) then return v \== ""
  return v~v \= 0

::method get private
  expose vars locals nf nr fnr
  use strict arg name
  if locals \== .nil then if locals~hasIndex(name) then return locals[name]
  select
    when name == "NF" then do; self~cut; return .AwkNum~new(nf); end
    when name == "NR" then return .AwkNum~new(nr)
    when name == "FNR" then return .AwkNum~new(fnr)
    otherwise return vars~at(name)
  end
::method set private
  expose vars locals nf nr fnr fields stale
  use strict arg name, v
  if locals \== .nil then if locals~hasIndex(name) then do; locals[name] = v; return; end
  select
    when name == "NF" then do
      self~cut; m = self~num(v); do j = nf + 1 to m; fields[j] = ""; end; do j = m + 1 to nf; fields~remove(j); end
      nf = m; stale = .true
    end
    when name == "NR" then nr = self~num(v)
    when name == "FNR" then fnr = self~num(v)
    otherwise vars[name] = v
  end
::method array private
  expose arrays locals
  use strict arg name
  if locals \== .nil then if locals~hasIndex(name) then do
    a = locals[name]; if a == .nil then do; a = .AwkArray~new; locals[name] = a; end
    if \a~isA(.AwkArray) then raise syntax 93.900 array("AWK:type error in arg of function:" name "is not an array")
    return a
  end
  a = arrays~at(name); if a == .nil then do; a = .AwkArray~new; arrays[name] = a; end
  return a
::method key private
  use strict arg subs
  if subs~items = 1 then return self~str(self~eval(subs[1]))
  t = ""; sep = self~str(self~get("SUBSEP")); do x over subs; t = t || sep || self~str(self~eval(x)); end
  return t~substr(sep~length + 1)
::method field private
  expose fields nf
  use strict arg j
  if j < 0 then raise syntax 93.900 array("AWK:negative field index $" || j)
  j = j~trunc
  if j = 0 then return self~look(self~record)
  self~cut
  if j > nf then return .nil
  return fields[j]
::method store private
  expose fields nf stale
  use strict arg t, v
  select
    when t[1] == "group" then self~store(t[2], v)
    when t[1] == "var" then self~set(t[2], v)
    when t[1] == "idx" then self~array(t[2])~put(v, self~key(t[3]))
    when t[1] == "field" then do
      j = self~num(self~eval(t[2]))~trunc
      if j = 0 then do; self~setRecord(self~str(v)); return; end
      self~cut; do m = nf + 1 to j - 1; fields[m] = ""; end
      fields[j] = self~str(v); if \v~isA(.String) then fields[j] = v
      nf = max(nf, j); stale = .true
    end
    otherwise raise syntax 93.900 array("AWK:syntax error: this cannot be assigned to")
  end

/* ---- statements: "" goes on; next, break, continue, or return leave */
::method exec private
  expose steps returned status locals
  use strict arg t
  steps = steps + 1; if steps > 2000000 then raise syntax 93.900 array("virtual shell: awk: a program this long-running is not modelled")
  select
    when t[1] == "block" then do x over t[2]; r = self~exec(x); if r \== "" then return r; end
    when t[1] == "expr" then ignore = self~eval(t[2])
    when t[1] == "print" then do
      if t[2]~items = 0 then o = self~record
      else do; ofs = self~str(self~get("OFS")); b = .mutableBuffer~new; f = .true; do x over t[2]; if \f then b~append(ofs); f = .false; b~append(self~str(self~eval(x), .true)); end; o = b~string; end
      self~write(o || self~str(self~get("ORS")), t[3], t[4])
    end
    when t[1] == "printf" then do
      a = .array~new; do x over t[2]; v = self~eval(x); if v == .nil then v = ""; a~append(v); end
      if a~items = 0 then raise syntax 93.900 array("AWK:no arguments in call to printf")
      fmt = self~str(a[1]); a~delete(1); self~write(self~sprintf(fmt, a), t[3], t[4])
    end
    when t[1] == "if" then do
      if self~truth(self~eval(t[2])) then return self~exec(t[3])
      if t[4] \== .nil then return self~exec(t[4])
    end
    when t[1] == "while" then do while self~truth(self~eval(t[2])); r = self~exec(t[3]); if r == "break" then leave; if r \== "", r \== "continue" then return r; end
    when t[1] == "do" then do until \self~truth(self~eval(t[2])); r = self~exec(t[3]); if r == "break" then leave; if r \== "", r \== "continue" then return r; end
    when t[1] == "for" then do
      if t[2] \== .nil then ignore = self~exec(t[2])
      do forever
        if t[3] \== .nil then if \self~truth(self~eval(t[3])) then leave
        r = self~exec(t[5]); if r == "break" then leave; if r \== "", r \== "continue" then return r
        if t[4] \== .nil then ignore = self~exec(t[4])
      end
    end
    when t[1] == "forin" then do x over self~array(t[3])~keys
      self~set(t[2], self~look(x)); r = self~exec(t[4]); if r == "break" then leave; if r \== "", r \== "continue" then return r
    end
    when t[1] == "delete" then do; a = self~array(t[2]); if t[3] == .nil then a~clear; else a~drop(self~key(t[3])); end
    when t[1] == "exit" then do; if t[2] \== .nil then status = self~num(self~eval(t[2]))~trunc // 256; raise syntax 93.900 array("AWKEXIT"); end
    when t[1] == "return" then do; returned = .nil; if t[2] \== .nil then returned = self~eval(t[2]); return "return"; end
    otherwise return t[1]                  /* next, break, continue */
  end
  return ""

::method write private
  expose host outs
  use strict arg text, how = "", to = .nil
  if how == "" then do; host~awkOut(text); return; end
  name = self~str(self~eval(to)); key = how || name; if how == ">>" then key = ">" || name
  if how == "|" then do; if \outs~hasIndex(key) then outs[key] = .mutableBuffer~new; outs[key]~append(text); return; end
  if name == "/dev/stdout" | name == "-" then do; host~awkOut(text); return; end
  if \outs~hasIndex(key) then do
    s = host~awkOpen(name, how == ">>"); if s~isA(.String) then raise syntax 93.900 array("AWK:cannot open" s)
    outs[key] = s
  end
  outs[key]~write(text)
::method closeOut private
  expose host outs
  use strict arg key
  o = outs[key]; outs~remove(key)
  if key~left(1) \== "|" then return 0
  r = host~awkCommand(key~substr(2), o~string); host~awkOut(r[1])
  return r[2]

/* ---- expressions */
::method eval
  expose p host returned locals readers nr fnr line
  use strict arg t
  select case t[1]
    when "const" then return t[2]
    when "group" then return self~eval(t[2])
    when "var" then return self~get(t[2])
    when "field" then return self~field(self~num(self~eval(t[2])))
    when "idx" then do; a = self~array(t[2]); key = self~key(t[3]); return a~fetch(key); end
    when "re" then return self~bool(.ShellRex~for(t[2])~find(self~record) \== .nil)
    when "ar" then do; a = self~num(self~eval(t[3])); return self~calc(t[2], a, self~num(self~eval(t[4]))); end
    when "cat" then do; a = self~str(self~eval(t[2])); return a || self~str(self~eval(t[3])); end
    when "cmp" then do; a = self~eval(t[3]); return self~compared(t[2], a, self~eval(t[4])); end
    when "~" , "!~" then do; a = self~str(self~eval(t[2])); hit = .ShellRex~for(self~pattern(t[3]))~find(a) \== .nil; if t[1] == "!~" then hit = \hit; return self~bool(hit); end
    when "&&" then do; if \self~truth(self~eval(t[2])) then return self~bool(.false); return self~bool(self~truth(self~eval(t[3]))); end
    when "||" then do; if self~truth(self~eval(t[2])) then return self~bool(.true); return self~bool(self~truth(self~eval(t[3]))); end
    when "?" then do; if self~truth(self~eval(t[2])) then return self~eval(t[3]); return self~eval(t[4]); end
    when "un" then do
      v = self~eval(t[3])
      if t[2] == "!" then return self~bool(\self~truth(v))
      if t[2] == "-" then return .AwkNum~new(-self~num(v))
      return .AwkNum~new(self~num(v))
    end
    when "in" then return self~bool(self~array(t[3])~has(self~key(t[2])))
    when "assign" then do
      if t[2] == "=" then do; v = self~eval(t[4]); if v == .nil then v = ""; end
      else do; b = self~num(self~eval(t[4])); v = self~calc(t[2]~left(1), self~num(self~eval(t[3])), b); end
      self~store(t[3], v)
      return v
    end
    when "pre" then do; v = .AwkNum~new(self~num(self~eval(t[3])) + (1 - 2 * (t[2] == "--"))); self~store(t[3], v); return v; end
    when "post" then do; v = self~num(self~eval(t[3])); self~store(t[3], .AwkNum~new(v + (1 - 2 * (t[2] == "--")))); return .AwkNum~new(v); end
    when "call" then return self~callFunction(t[2], t[3])
    when "fn" then return self~builtin(t[2], t[3])
    when "getline" then return self~getline(t)
    otherwise raise syntax 93.900 array("AWK:unknown" t[1])
  end

::method bool private
  use strict arg b
  if b then return .AwkNum~new(1)
  return .AwkNum~new(0)
::method pattern private                   /* /re/ or a text that is one */
  use strict arg t
  if t[1] == "re" then return t[2]
  return self~str(self~eval(t))
::method calc private
  use strict arg o, a, b
  select
    when o == "+" then return .AwkNum~new(a + b)
    when o == "-" then return .AwkNum~new(a - b)
    when o == "*" then return .AwkNum~new(a * b)
    when o == "/" then do; if b = 0 then raise syntax 93.900 array("AWK:division by zero"); return .AwkNum~new(a / b); end
    when o == "%" then do; if b = 0 then raise syntax 93.900 array("AWK:division by zero in %"); return .AwkNum~new(a - b * (a / b)~trunc); end
    otherwise do
      if b = b~trunc then return .AwkNum~new(a ** b~trunc)
      return .AwkNum~new(rxCalcPower(a, b, 16))
    end
  end
::method compared private
  use strict arg o, a, b
  numeric = (a == .nil | \a~isA(.String)) & (b == .nil | \b~isA(.String))
  if numeric then do; x = self~num(a); y = self~num(b); c = (x > y) - (x < y); end
  else do; x = self~str(a); y = self~str(b); c = (x >> y) - (x << y); end
  select
    when o == "<" then return self~bool(c < 0)
    when o == "<=" then return self~bool(c <= 0)
    when o == "==" then return self~bool(c = 0)
    when o == "!=" then return self~bool(c \= 0)
    when o == ">" then return self~bool(c > 0)
    otherwise return self~bool(c >= 0)
  end

::method callFunction private
  expose p locals returned deep
  use strict arg name, args
  f = p~funcs~at(name); if f == .nil then raise syntax 93.900 array("AWK:function" name "never defined")
  if \var("DEEP") then deep = 0
  if args~items > f[1]~items then raise syntax 93.900 array("AWK:too many arguments in call to" name)
  deep = deep + 1; if deep > 200 then raise syntax 93.900 array("virtual shell: awk: functions nested this deep are not modelled")
  mine = .directory~new
  do i = 1 to f[1]~items
    v = .nil
    if i <= args~items then do
      a = args[i]
      /* a name alone may be an array: it is handed over itself */
      if a[1] == "var" then do; v = self~arrayOrValue(a[2], f, i); end; else v = self~eval(a)
    end
    mine[f[1][i]] = v
  end
  outer = locals; locals = mine; returned = .nil
  r = self~exec(f[2]); v = returned; returned = .nil
  locals = outer; deep = deep - 1
  if r == "next" then raise syntax 93.900 array("AWK:next in a function is not modelled")
  return v
::method arrayOrValue private
  expose arrays locals
  use strict arg name, f, i
  if locals \== .nil then if locals~hasIndex(name) then do
    if locals[name] == .nil, self~usesArray(f[2], f[1][i]) then locals[name] = .AwkArray~new
    return locals[name]
  end
  if arrays~hasIndex(name) then return arrays[name]
  if self~usesArray(f[2], f[1][i]) then return self~array(name)
  return self~get(name)
::method usesArray private                 /* is this name an array in that tree? */
  use strict arg t, name
  if \t~isA(.Array) then return .false
  if t~items > 1, t[1]~isA(.String), t[2]~isA(.String) then do
    if (t[1] == "idx" | t[1] == "delete"), t[2] == name then return .true
    if t[1] == "fn", t[2] == "split", t[3]~items > 1 then if t[3][2][1] == "var", t[3][2][2] == name then return .true
    if t[1] == "call" then do x over t[3]; if x[1] == "var", x[2] == name then return .true; end
  end
  if t~items > 2, t[1]~isA(.String) then do; if t[1] == "in", t[3] == name then return .true; if t[1] == "forin", t[3] == name then return .true; end
  do x over t; if x~isA(.Array) then if self~usesArray(x, name) then return .true; end
  return .false

::method getline private
  expose readers host nr fnr
  use strict arg t
  how = t[2]
  if how == "" then do
    if t[4] == .nil then return .AwkNum~new(self~nextLine)
    keep = self~record; ok = self~nextLine; got = self~record; self~setRecord(keep)
    if ok then self~store(t[4], self~look(got))
    return .AwkNum~new(ok)
  end
  name = self~str(self~eval(t[3])); key = how || name
  if \readers~hasIndex(key) then do
    if how == "|" then text = host~awkCommand(name, "")[1]; else text = host~awkFile(name)
    if text == .nil then return .AwkNum~new(-1)
    readers[key] = .array~of(text, 1)
  end
  r = self~cutRecord(readers[key][1], readers[key][2])
  if r == .nil then return .AwkNum~new(0)
  readers[key][2] = r[2]
  if how == "|" then nr = nr + 1
  if t[4] == .nil then self~setRecord(r[1]); else self~store(t[4], self~look(r[1]))
  return .AwkNum~new(1)

::method builtin private
  expose host outs readers vars
  use strict arg f, args
  m = args~items
  if f == "length" then do
    if m = 0 then return .AwkNum~new(self~record~length)
    if args[1][1] == "var", self~holdsArray(args[1][2]) then return .AwkNum~new(self~array(args[1][2])~items)
    return .AwkNum~new(self~str(self~eval(args[1]))~length)
  end
  if f == "split" then do
    t = self~str(self~eval(args[1])); a = self~array(args[2][2])
    if m > 2 then do; if args[3][1] == "re" then fs = args[3][2]; else fs = self~str(self~eval(args[3])); if args[3][1] == "re", fs~length = 1 then fs = "(" || fs || ")"; end
    else fs = self~str(self~get("FS"))
    list = self~pieces(t, fs); a~clear; do i = 1 to list~items; a~put(self~look(list[i]), i); end
    return .AwkNum~new(list~items)
  end
  if f == "sub" | f == "gsub" then do
    re = self~pattern(args[1]); to = self~str(self~eval(args[2])); at = .array~of("field", .array~of("const", .AwkNum~new(0))); if m > 2 then at = args[3]
    r = self~replaced(re, to, self~str(self~eval(at)), f == "gsub")
    if r[2] > 0 then self~store(at, r[1])
    return .AwkNum~new(r[2])
  end
  if f == "match" then do
    h = .ShellRex~for(self~pattern(args[2]))~find(self~str(self~eval(args[1]))); a = 0; b = -1
    if h \== .nil then do; a = h[1]; b = h[2] - h[1]; end
    vars["RSTART"] = .AwkNum~new(a); vars["RLENGTH"] = .AwkNum~new(b)
    return .AwkNum~new(a)
  end
  v = .array~new; do x over args; y = self~eval(x); if y == .nil then y = ""; v~append(y); end
  select case f
    when "substr" then do
      t = self~str(v[1]); a = self~round(self~num(v[2])); e = t~length + 1; if m > 2 then e = self~round(self~num(v[2]) + self~num(v[3]))
      b = max(a, 1); e = min(e, t~length + 1)
      if e <= b then return ""
      return t~substr(b, e - b)
    end
    when "index" then do; if self~str(v[2]) == "" then return .AwkNum~new(0); return .AwkNum~new(self~str(v[1])~pos(self~str(v[2]))); end
    when "sprintf" then do; fmt = self~str(v[1]); v~delete(1); return self~sprintf(fmt, v); end
    when "tolower" then return self~str(v[1])~lower
    when "toupper" then return self~str(v[1])~upper
    when "int" then return .AwkNum~new(self~num(v[1])~trunc)
    when "sqrt" then return .AwkNum~new(rxCalcSqrt(self~num(v[1]), 16))
    when "exp" then return .AwkNum~new(rxCalcExp(self~num(v[1]), 16))
    when "log" then return .AwkNum~new(rxCalcLog(self~num(v[1]), 16))
    when "sin" then return .AwkNum~new(rxCalcSin(self~num(v[1]), 16, "R"))
    when "cos" then return .AwkNum~new(rxCalcCos(self~num(v[1]), 16, "R"))
    when "atan2" then do
      y = self~num(v[1]); x = self~num(v[2]); pi = rxCalcPi(16)
      if x > 0 then return .AwkNum~new(rxCalcArcTan(y / x, 16, "R"))
      if x < 0 then do; r = rxCalcArcTan(y / x, 16, "R"); if y >= 0 then return .AwkNum~new(r + pi); return .AwkNum~new(r - pi); end
      return .AwkNum~new(pi / 2 * ((y > 0) - (y < 0)))
    end
    when "system" then do; do k over outs~allIndexes; if k~left(1) == "|" then ignore = self~closeOut(k); end; r = host~awkCommand(self~str(v[1]), .nil); host~awkOut(r[1]); return .AwkNum~new(r[2]); end
    when "close" then do
      n = self~str(v[1]); r = -1
      do k over .array~of(">" || n, "|" || n); if outs~hasIndex(k) then r = self~closeOut(k); if readers~hasIndex(k) then do; readers~remove(k); r = 0; end; end
      if readers~hasIndex("<" || n) then do; readers~remove("<" || n); r = 0; end
      return .AwkNum~new(r)
    end
    when "fflush" then return .AwkNum~new(0)
    otherwise raise syntax 93.900 array("virtual shell: awk: the function" f "is not modelled")
  end
::method holdsArray private
  expose arrays locals
  use strict arg name
  if locals \== .nil then if locals~hasIndex(name) then return locals[name]~isA(.AwkArray)
  return arrays~hasIndex(name)
::method round private                     /* to the nearest whole number, halves to the even one */
  use strict arg x
  r = (x + 0.5)~floor; if r - x = 0.5, r // 2 \= 0 then r = r - 1
  return r

/* in a replacement & is the match, \\& a plain & */
::method replaced private
  use strict arg re, to, t, all
  rex = .ShellRex~for(re); out = .mutableBuffer~new; at = 1; n = t~length; count = 0; behind = 0
  do while at <= n + 1
    h = rex~find(t, at); if h == .nil then leave
    if h[1] = h[2], h[1] = behind then do; if at > n then leave; out~append(t~subChar(at)); at = at + 1; behind = 0; iterate; end
    count = count + 1; out~append(t~substr(at, h[1] - at)); i = 1
    do while i <= to~length
      c = to~subChar(i)
      if c == "\", pos(to~subChar(i + 1), "&\") > 0, i < to~length then do; out~append(to~subChar(i + 1)); i = i + 2; iterate; end
      if c == "&" then out~append(t~substr(h[1], h[2] - h[1])); else out~append(c)
      i = i + 1
    end
    at = h[2]; behind = h[2]
    if \all then leave
    if h[1] = h[2] then do; if at > n then do; at = at + 1; leave; end; out~append(t~subChar(at)); at = at + 1; behind = 0; end
  end
  if at <= n then out~append(t~substr(at))
  return .array~of(out~string, count)

/* ---- printf */
::method sprintf
  use strict arg fmt, args
  out = .mutableBuffer~new; i = 1; a = 1; n = fmt~length
  do while i <= n
    c = fmt~subChar(i)
    if c \== "%" then do; out~append(c); i = i + 1; iterate; end
    if fmt~subChar(i + 1) == "%" then do; out~append("%"); i = i + 2; iterate; end
    j = i + 1; flags = ""; do while pos(fmt~subChar(j), "-+ #0") > 0, j <= n; flags = flags || fmt~subChar(j); j = j + 1; end
    width = ""; if fmt~subChar(j) == "*" then do; width = self~num(args~at(a))~trunc; a = a + 1; j = j + 1; if width < 0 then do; flags = flags || "-"; width = -width; end; end
    else do while datatype(fmt~subChar(j), "W"); width = width || fmt~subChar(j); j = j + 1; end
    prec = ""
    if fmt~subChar(j) == "." then do
      j = j + 1; prec = 0
      if fmt~subChar(j) == "*" then do; prec = self~num(args~at(a))~trunc; a = a + 1; j = j + 1; end
      else do; t = ""; do while datatype(fmt~subChar(j), "W"); t = t || fmt~subChar(j); j = j + 1; end; if t \== "" then prec = t + 0; end
    end
    do while pos(fmt~subChar(j), "hlL") > 0, j <= n; j = j + 1; end
    conv = fmt~subChar(j); i = j + 1
    if conv == "" then do; out~append(fmt~substr(i - 1)); leave; end
    if a > args~items then raise syntax 93.900 array("AWK:not enough arguments passed to sprintf(" || '"' || fmt || '"' || ")")
    v = args[a]; a = a + 1
    select
      when conv == "s" then do; t = self~str(v); if prec \== "" then t = t~left(min(prec, t~length)); end
      when conv == "c" then do; if v~isA(.String) then t = v~left(min(1, v~length)); else t = d2c(self~num(v)~trunc // 256); end
      when conv == "d" | conv == "i" then do; t = self~num(v)~trunc; if prec \== "" then t = self~signed(t, prec); end
      when pos(conv, "xXou") > 0 then do
        x = self~num(v)~trunc; if x < 0 then x = x + 18446744073709551616
        if conv == "u" then t = x
        else if conv == "o" then do; t = ""; do until x = 0; t = (x // 8) || t; x = x % 8; end; end
        else do; t = d2x(x)~strip("L", "0"); if t == "" then t = 0; if conv == "x" then t = t~lower; end
      end
      when pos(conv, "fFeEgG") > 0 then do; if prec == "" then prec = 6; t = self~float(self~num(v), conv, prec, flags~pos("#") > 0); end
      otherwise raise syntax 93.900 array("AWK:bad conversion in sprintf(" || '"' || fmt || '"' || ")")
    end
    if pos(conv, "difFeEgG") > 0, t~left(1) \== "-" then do; if flags~pos("+") > 0 then t = "+" || t; else if flags~pos(" ") > 0 then t = " " || t; end
    if width \== "", t~length < width then do
      if flags~pos("-") > 0 then t = t~left(width)
      else if flags~pos("0") > 0, pos(conv, "sc") = 0 then do; sign = ""; if pos(t~left(1), "+- ") > 0 then do; sign = t~left(1); t = t~substr(2); end; t = sign || t~right(width - sign~length, "0"); end
      else t = t~right(width)
    end
    out~append(t)
  end
  return out~string
::method signed private
  use strict arg t, prec
  sign = ""; if t~left(1) == "-" then do; sign = "-"; t = t~substr(2); end
  if t~length < prec then t = t~right(prec, "0")
  return sign || t

/* x with that many places, as C writes it: the number of the machine is nearest to x, and an exact half goes to the even one */
::method places private
  use strict arg x, prec
  numeric digits 60
  if x = 0 | x > 1e15 | prec > 15 then return format(x, , prec, 0)~strip
  k = 1
  do while x * k < 4503599627370496; k = k * 2; end
  do while x * k >= 9007199254740992; k = k / 2; end
  m = (x * k + 0.5)~floor; y = m / k                        /* what a double holds for x */
  z = y * 10 ** prec; f = z~floor; r = z - f
  if r > 0.5 | (r = 0.5 & f // 2 = 1) then f = f + 1
  if prec = 0 then return f
  f = f~right(max(f~length, prec + 1), "0")
  return f~left(f~length - prec) || "." || f~right(prec)

::method float private
  use strict arg x, conv, prec, keepZeros = .false
  numeric digits 40
  sign = ""; if x < 0 then do; sign = "-"; x = -x; end
  low = conv~lower
  if low == "f" then return sign || self~places(x, prec)
  /* the exponent, with the rounding at that many places */
  places = prec; if low == "g" then do; if prec = 0 then prec = 1; places = prec - 1; end
  e = 0
  if x \= 0 then do
    parse value format(x, 1, 30, 4, 0) with m "E" e; if e == "" then e = 0; e = e + 0
    r = format(m, , places)~strip; if r >= 10 then do; e = e + 1; r = format(r / 10, , places)~strip; end
  end
  else r = format(0, , places)~strip
  if low == "g" then do
    if e < -4 | e >= prec then t = r; else t = format(x, , max(prec - 1 - e, 0), 0)~strip
    if t~pos(".") > 0, \keepZeros then t = t~strip("T", "0")~strip("T", ".")
    if e >= -4, e < prec then return sign || t
    r = t
  end
  mark = "e"; if conv == "E" | conv == "G" then mark = "E"
  es = "+"; if e < 0 then do; es = "-"; e = -e; end
  return sign || r || mark || es || e~right(max(2, e~length), "0")

/* ------------------------------------------------------------------ an array of awk */
::class AwkArray public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-01"
::method init; expose d order; d = .directory~new; order = .orderedSet
  self~clear
::method clear; expose d order at; d = .directory~new; order = .directory~new; at = 0
::method put; expose d order at; use strict arg v, k; k = k~string; if \d~hasIndex(k) then do; at = at + 1; order[k] = at; end; d[k] = .array~of(v)
::method fetch; expose d; use strict arg k; k = k~string; if \d~hasIndex(k) then do; self~put(.nil, k); return .nil; end; return d[k][1]
::method has; expose d; use strict arg k; return d~hasIndex(k~string)
::method drop; expose d order; use strict arg k; d~remove(k~string); order~remove(k~string)
::method items; expose d; return d~items
::method keys
  expose order
  l = .array~new; do k over order~allIndexes; l~append(right(order[k], 12, "0") k); end
  out = .array~new; do x over l~sort; out~append(x~substr(14)); end
  return out
