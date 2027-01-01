/* ShellMore.cls -- the words of bash that scripts from elsewhere use and the shell of oorexx_steel_cage_machines does not have:
 * case ... esac, [[ ... ]]. Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 * They are written over into words that the parser knows, in the same line, so that line numbers stay:
 *   case W in A|B) body;; esac    ->  if false; then :; elif __case W A B; then :; body; fi
 *   [[ expression ]]              ->  __cond words
 * An unquoted * ? [ ] of a pattern travels as a control byte, so that no file name takes its place. (( )) is refused by name.
 */
::requires "ShellCommands.cls"
::requires "SvcTools.cls"

::class ShellRewrite public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant blanks "20090a"x
::method apply class; use strict arg text; if text~pos("case ") = 0, text~pos("[[") = 0, text~pos("((") = 0 then return text; return self~new~work(text)

::method work
  expose t i n
  use strict arg t
  i = 1; n = t~length; out = .mutableBuffer~new; stack = .array~new; cmd = .true; here = .array~new; nl = "0a"x
  do while i <= n
    c = t~subchar(i)
    top = .nil; if stack~items > 0 then top = stack[stack~items]
    if top \== .nil then if top["state"] == "pattern" then do
      if pos(c, self~blanks) > 0 then do; out~append(c); i = i + 1; iterate; end
      if c == "#" then do; e = t~pos(nl, i); if e = 0 then e = n + 1; out~append(t~substr(i, e - i)); i = e; iterate; end
      if self~isWord("esac") then do; out~append("fi"); i = i + 4; stack~delete(stack~items); cmd = .false; iterate; end
      if c == "(" then i = i + 1
      pats = ""; one = ""
      do while i <= n
        c = t~subchar(i)
        if c == ")" then leave
        if c == "|" then do; pats = pats one~strip; one = ""; i = i + 1; iterate; end
        if c == "'" | c == '"' | c == "\" | c == "$" then do; one = one || self~piece; iterate; end
        one = one || self~glob(c); i = i + 1
      end
      pats = pats one~strip; i = i + 1
      out~append("elif __case" top["word"] pats || "; then :; "); top["state"] = "body"; cmd = .true; iterate
    end
    select
      when c == nl then do
        out~append(c); i = i + 1; cmd = .true
        do h over here                          /* the texts of here-documents are left alone */
          do while i <= n
            e = t~pos(nl, i); if e = 0 then e = n; line = t~substr(i, e - i + 1); out~append(line); i = e + 1
            w = line~strip("T", nl); if h[2] then w = w~strip("L", "09"x); if w == h[1] then leave
          end
        end
        here = .array~new
      end
      when c == " " | c == "09"x then do; out~append(c); i = i + 1; end
      when c == "#" & (cmd | pos(t~substr(max(1, i - 1), 1), self~blanks) > 0) then do; e = t~pos(nl, i); if e = 0 then e = n + 1; out~append(t~substr(i, e - i)); i = e; end
      when t~substr(i, 3) == "<<<" then do; out~append("<<<"); i = i + 3; end
      when t~substr(i, 2) == "<<" then do
        e = t~pos(nl, i); if e = 0 then e = n + 1
        if here~items = 0 then here = .ShellRewrite~waiting(t~substr(i, e - i))
        out~append("<<"); i = i + 2; cmd = .false
      end
      when t~substr(i, 2) == ";;" & top \== .nil then do; out~append(";"); i = i + 2; top["state"] = "pattern"; cmd = .true; end
      when pos(c, ";&|(") > 0 then do
        if cmd, t~substr(i, 2) == "((" then do; e = t~pos("))", i); if e > 0 then do; out~append("__arith"); i = e + 2; cmd = .false; iterate; end; end
        out~append(c); i = i + 1; cmd = .true
      end
      when cmd, self~isWord("case") then do
        i = i + 4; do while pos(t~substr(i, 1), self~blanks) > 0 & i <= n; i = i + 1; end
        w = ""; do while i <= n; c = t~subchar(i); if pos(c, self~blanks) > 0 then leave; if c == "'" | c == '"' | c == "\" | c == "$" then w = w || self~piece; else do; w = w || c; i = i + 1; end; end
        do while pos(t~substr(i, 1), self~blanks) > 0 & i <= n; i = i + 1; end
        if \self~isWord("in") then raise syntax 93.900 array("case without in")
        i = i + 2; d = .directory~new; d["word"] = self~whole(w); d["state"] = "pattern"; stack~append(d); out~append("if false; then :; ")
      end
      when cmd & top \== .nil & self~isWord("esac") then do; out~append("; fi"); i = i + 4; stack~delete(stack~items); cmd = .false; end
      when cmd, t~substr(i, 3) == "[[ " then do; i = i + 3; out~append("__cond" self~condition); cmd = .false; end
      when c == "'" | c == '"' | c == "\" | c == "$" | c == "`" then do; out~append(self~piece(.true)); cmd = .false; end
      otherwise do
        e = t~verify(self~blanks || ";&|()<>'\$`" || '"', "M", i); if e = 0 then e = n + 1; if e = i then e = i + 1
        w = t~substr(i, e - i); out~append(w); i = e
        cmd = (w == ")") | (wordPos(w, "then do else elif if while until { ! time") > 0 & cmd)
      end
    end
  end
  return out~string

/* the words that end the here-documents that a line begins: Array of (word, tabs are taken off) */
::method waiting class
  use strict arg line
  out = .array~new; q = ""; i = 1
  do while i <= line~length
    c = line~subchar(i)
    select
      when q \== "" then if c == q then q = ""
      when c == "\" then i = i + 1
      when c == "'" | c == '"' then q = c
      when c == "#" then if i = 1 | line~subchar(max(i - 1, 1)) == " " then leave
      when line~substr(i, 3) == "<<<" then i = i + 2
      when line~substr(i, 2) == "<<" then do
        rest = line~substr(i + 2); tabs = .false
        if rest~left(1) == "-" then do; tabs = .true; rest = rest~substr(2); end
        rest = rest~strip("L"); e = rest~verify(" ;|&<>()" || "09"x, "M"); if e = 0 then e = rest~length + 1
        w = rest~left(e - 1)~changeStr("'", "")~changeStr('"', "")~changeStr("\", "")
        if w \== "" then out~append(.array~of(w, tabs))
        i = i + 2
      end
      otherwise nop
    end
    i = i + 1
  end
  return out

/* is this word here, with an end behind it */
::method isWord
  expose t i
  use strict arg w
  if t~substr(i, w~length) \== w then return .false
  if i + w~length > t~length then return .true
  return pos(t~subchar(i + w~length), self~blanks || ";)&|") > 0
/* one quoted or $ part, as it stands; i goes behind it */
::method piece
  expose t i n
  use strict arg plain = .false
  from = i; c = t~subchar(i)
  select
    when c == "\" then i = i + 2
    when c == "'" then do; e = t~pos("'", i + 1); if e = 0 then e = n; i = e + 1; end
    when c == '"' | c == "`" then do; i = i + 1; do while i <= n; d = t~subchar(i); if d == "\" then do; i = i + 2; iterate; end; if d == c then leave; if t~substr(i, 2) == "$(" then do; i = i + 2; self~close(")", "("); iterate; end; i = i + 1; end; i = i + 1; end
    when t~substr(i, 2) == "$(" then do; i = i + 2; self~close(")", "("); end
    when t~substr(i, 2) == "${" then do; i = i + 2; self~close("}", "{"); end
    otherwise do; i = i + 1; e = t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_", "N", i); if e = 0 then e = n + 1; if e = i then e = i + (pos(t~substr(i, 1), "@*#?!$-") > 0); i = e; end
  end
  i = min(i, n + 1); p = t~substr(from, i - from)
  if \plain, c == "$" then return '"' || p || '"'          /* a value is one word, empty or not */
  return p
::method close
  expose t i n
  use strict arg end, open
  deep = 1
  do while i <= n
    c = t~subchar(i)
    if c == "\" then do; i = i + 2; iterate; end
    if c == "'" then do; e = t~pos("'", i + 1); if e = 0 then e = n; i = e + 1; iterate; end
    if c == open then deep = deep + 1; if c == end then deep = deep - 1
    i = i + 1; if deep = 0 then return
  end
::method whole; use strict arg w; if w == "" then return '""'; return w
::method glob; use strict arg c; return c~translate("01020304"x, "*?[]")

/* the words of [[ ]] up to ]], each one word for __cond; operators are marked with 05 */
::method condition
  expose t i n
  out = ""; regex = .false
  do forever
    do while i <= n & pos(t~substr(i, 1), self~blanks) > 0; i = i + 1; end
    if i > n then raise syntax 93.900 array("[[ without ]]")
    if t~substr(i, 2) == "]]", pos(t~substr(i + 2, 1, " "), self~blanks || ";&|)") > 0 then do; i = i + 2; return out~strip; end
    two = t~substr(i, 2)
    if \regex then do
      if two == "&&" | two == "||" then do; out = out "'" || "05"x || two || "'"; i = i + 2; iterate; end
      if pos(t~subchar(i), "()<>") > 0 then do; out = out "'" || "05"x || t~subchar(i) || "'"; i = i + 1; iterate; end
      if t~subchar(i) == "!", pos(t~substr(i + 1, 1), self~blanks) > 0 then do; out = out "'" || "05"x || "!'"; i = i + 1; iterate; end
    end
    w = ""; deep = 0; bare = .true
    do while i <= n
      c = t~subchar(i)
      if pos(c, self~blanks) > 0, deep = 0 then leave
      if \regex, pos(c, "()<>") > 0 | t~substr(i, 2) == "&&" | t~substr(i, 2) == "||" then leave
      if regex then do
        if c == "(" then deep = deep + 1; if c == ")" then deep = deep - 1
        if c == "'" | c == '"' | (c == "$" & pos(t~substr(i + 1, 1), "{(ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_") > 0) then do; w = w || self~piece; iterate; end
        w = w || "'" || c~changeStr("'", "'\''") || "'"; i = i + 1; iterate
      end
      if c == "'" | c == '"' | c == "\" | c == "$" | c == "`" then do; w = w || self~piece; bare = .false; iterate; end
      w = w || self~glob(c); i = i + 1
    end
    out = out self~whole(w); regex = (bare & w == "=~")
  end

/* ------------------------------------------------------------------ what they are written over into */
::class PatternWord public
::method match class                     /* a pattern whose live * ? [ ] are control bytes; all else is literal */
  use strict arg pattern, s
  return .ShellPath~match(.ShellPath~escapeGlob(pattern)~translate("*?[]", "01020304"x), s)
::class CmdCaseWord subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  do k = 3 to argv~items; if .PatternWord~match(argv[k], argv[2]) then return 0; end
  return 1
::class CmdArithWord subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run; use strict arg exec, argv, io; self~err(io, "bash: (( )) is not modelled here; nothing was done"); return 126

::class CmdCond subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  expose a k exec io
  use strict arg exec, argv, io
  a = argv; k = 2
  v = self~either
  if k <= a~items then do; self~err(io, "bash: syntax error in conditional expression"); return 2; end
  return \v
::method is; expose a k; use strict arg op; if k > a~items then return .false; return a[k] == "05"x || op
::method either; expose k; v = self~both; do while self~is("||"); k = k + 1; w = self~both; v = v | w; end; return v
::method both; expose k; v = self~not; do while self~is("&&"); k = k + 1; w = self~not; v = v & w; end; return v
::method not
  expose a k
  if self~is("!") then do; k = k + 1; return \self~not; end
  if self~is("(") then do; k = k + 1; v = self~either; if self~is(")") then k = k + 1; return v; end
  return self~one
::method one
  expose a k exec io
  if k > a~items then return .false
  star = "01020304"x; x = a[k]~translate("*?[]", star)
  if k < a~items, x~length = 2, x~left(1) == "-", a[k + 1]~left(1) \== "05"x then if pos(x~right(1), "abcdefghknprstuvwxzGLNOS") > 0 then do
    y = a[k + 1]~translate("*?[]", star); k = k + 2
    if x == "-v" then return exec~world~env~hasIndex(y)
    return .CmdTest~new~run(exec, .array~of("test", x, y), io) = 0
  end
  if k + 1 > a~items then do; k = k + 1; return x \== ""; end
  op = a[k + 1]~strip("L", "05"x)
  if wordPos(op, "== = != =~ < > -eq -ne -lt -le -gt -ge -nt -ot -ef") = 0 | (a[k + 1]~left(1) == "05"x & op \== "<" & op \== ">") then do; k = k + 1; return x \== ""; end
  if k + 2 > a~items then do; k = a~items + 1; return .false; end
  r = a[k + 2]; k = k + 3
  select
    when op == "==" | op == "=" then return .PatternWord~match(r, x)
    when op == "!=" then return \.PatternWord~match(r, x)
    when op == "=~" then return .GroupRegex~new(r, .true)~find(x) \== .nil
    when op == "<" then return x << r
    when op == ">" then return x >> r
    otherwise return .CmdTest~new~run(exec, .array~of("test", x, op, r~translate("*?[]", star)), io) = 0
  end
