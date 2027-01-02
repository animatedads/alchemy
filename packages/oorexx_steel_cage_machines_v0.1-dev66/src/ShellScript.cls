/* ShellScript.cls -- what the virtual shells calculate and compare with: ShellRex, regular expressions as GNU grep, sed and the
 * =~ of bash read them (POSIX: the leftmost match, and of those the longest), and ShellArith, the arithmetic of $(( )), (( )) and let.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01, lane steel-cage-machines.
 * Each is compared with the real programs: tests/fixtures/sh_language.txt.
 */
::requires "ShellBase.cls"
::options digits 40

/* A pattern is turned into a small program once, and kept. find gives .nil or an Array: start, the place behind the end, and an
   Array of the groups, each Array(start, behind the end) or .nil. */
::class ShellRex public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"

::method for class                        /* the program of a pattern; kept, for a loop asks for the same one again and again */
  expose kept
  use strict arg pat, ere = .true, icase = .false
  if \var("KEPT") then kept = .directory~new
  key = ere || icase || pat
  r = kept~at(key)
  if r == .nil then do
    r = self~new(pat, ere, icase)
    if kept~items > 200 then kept = .directory~new
    kept[key] = r
  end
  return r

::method init
  expose p i n ere icase code groups plain refs bad
  use strict arg p, ere = .true, icase = .false
  i = 1; n = p~length; code = .array~new; groups = 0; refs = .false; plain = .nil
  /* letters only: no program is needed */
  special = ".[]*^$\" || "0a"x; if ere then special = special || "+?(){}|"
  if verify(p, special, "M") = 0 then do; plain = p; if icase then plain = p~lower; return; end
  tree = self~alternatives(0)
  if i <= n then self~refuse("Unmatched ) or \)")
  self~emit(tree); code~append(.array~of("match"))

::method groupCount
  expose groups
  return groups

::method refuse private
  use strict arg why
  raise syntax 93.900 array("REGEX:" || why)

/* ---- reading */
::method alternatives private
  expose p i n ere
  use strict arg depth
  alts = .array~of(self~sequence(depth))
  do while self~atBar
    i = i + 2 - ere
    alts~append(self~sequence(depth))
  end
  if alts~items = 1 then return alts[1]
  return .array~of("alt", alts)

::method atBar private
  expose p i n ere
  if ere then return p~subChar(i) == "|"
  return p~substr(i, 2) == "\|"
::method atClose private
  expose p i n ere
  if ere then return p~subChar(i) == ")"
  return p~substr(i, 2) == "\)"

::method sequence private
  expose p i n ere groups refs
  use strict arg depth
  seq = .array~new; begin = .true
  do while i <= n
    if self~atBar then leave
    if self~atClose then do
      if depth > 0 then leave
      if \ere then self~refuse("Unmatched ) or \)")
    end
    c = p~subChar(i); two = p~substr(i, 2); atom = .nil
    select
      when c == "^", ere | begin then do; atom = .array~of("bol"); i = i + 1; end
      when c == "$", ere | i = n | p~substr(i + 1, 2) == "\)" | p~substr(i + 1, 2) == "\|" then do; atom = .array~of("eol"); i = i + 1; end
      when c == "." then do; atom = .array~of("any"); i = i + 1; end
      when c == "[" then atom = self~bracket
      when (ere & c == "(" ) | (\ere & two == "\(") then do
        i = i + 2 - ere; groups = groups + 1; g = groups
        inner = self~alternatives(depth + 1)
        if \self~atClose then self~refuse("Unmatched ( or \(")
        i = i + 2 - ere
        atom = .array~of("group", g, inner)
      end
      when c == "\" then do
        if i = n then self~refuse("Trailing backslash")
        d = p~subChar(i + 1); i = i + 2
        select
          when d == "b" then atom = .array~of("wordedge", .true)
          when d == "B" then atom = .array~of("wordedge", .false)
          when d == "<" then atom = .array~of("wordstart")
          when d == ">" then atom = .array~of("wordend")
          when d == "w" then atom = .array~of("set", .ShellRex~class("alnum") || "_", .false)
          when d == "W" then atom = .array~of("set", .ShellRex~class("alnum") || "_", .true)
          when d == "s" then atom = .array~of("set", .ShellRex~class("space"), .false)
          when d == "S" then atom = .array~of("set", .ShellRex~class("space"), .true)
          when datatype(d, "W"), d \== "0" then do
            if d > groups then self~refuse("Invalid back reference")
            atom = .array~of("ref", d + 0); refs = .true
          end
          when d == "n" then atom = .array~of("char", "0a"x)
          when d == "t" then atom = .array~of("char", "09"x)
          otherwise atom = .array~of("char", d)
        end
      end
      when c == "*", begin then do; atom = .array~of("char", "*"); i = i + 1; end
      when ere, begin, pos(c, "+?") > 0 then do; i = i + 1; iterate; end
      otherwise do; atom = .array~of("char", c); i = i + 1; end
    end
    /* how often */
    do forever
      c = p~subChar(i); two = p~substr(i, 2); lo = ""
      select
        when c == "" then leave
        when c == "*" then do; if atom[1] == "bol", \ere then leave; lo = 0; hi = -1; i = i + 1; end
        when (ere & c == "+") | (\ere & two == "\+") then do; lo = 1; hi = -1; i = i + 2 - ere; end
        when (ere & c == "?") | (\ere & two == "\?") then do; lo = 0; hi = 1; i = i + 2 - ere; end
        when (ere & c == "{") | (\ere & two == "\{") then do
          k = i + 2 - ere; close = "}"; if \ere then close = "\}"
          e = p~pos(close, k)
          if e = 0 then do; if ere then leave; self~refuse("Unmatched \{"); end
          t = p~substr(k, e - k)
          parse var t lo "," hi
          if t~pos(",") = 0 then hi = lo; else if hi == "" then hi = -1
          if lo == "" then lo = 0
          if \datatype(lo, "W") | \datatype(hi, "W") then do; if ere then do; lo = ""; leave; end; self~refuse("Invalid content of \{\}"); end
          if lo > 255 | hi > 255 then self~refuse("Regular expression too big")
          if hi >= 0, hi < lo then self~refuse("Invalid content of \{\}")
          i = e + close~length
        end
        otherwise leave
      end
      atom = .array~of("repeat", atom, lo, hi)
    end
    seq~append(atom); begin = (atom[1] == "bol")
  end
  return .array~of("seq", seq)

::method class class
  use strict arg name
  return .ShellPath~lettersOf(name)

::method bracket private
  expose p i n
  k = i + 1; neg = .false; set = ""
  if p~subChar(k) == "^" then do; neg = .true; k = k + 1; end
  first = .true
  do forever
    if k > n then self~refuse("Unmatched [, [^, [:, [., or [=")
    c = p~subChar(k)
    if c == "]", \first then leave
    first = .false
    if p~substr(k, 2) == "[:" then do
      e = p~pos(":]", k + 2); if e = 0 then self~refuse("Unmatched [, [^, [:, [., or [=")
      w = .ShellRex~class(p~substr(k + 2, e - k - 2)); if w == .nil then self~refuse("Invalid character class name")
      set = set || w; k = e + 2; iterate
    end
    if p~subChar(k + 1) == "-", p~subChar(k + 2) \== "]", k + 2 <= n then do
      d = p~subChar(k + 2)
      if d << c then self~refuse("Invalid range end")
      set = set || xrange(c, d); k = k + 3; iterate
    end
    set = set || c; k = k + 1
  end
  i = k + 1
  return .array~of("set", set, neg)

/* ---- the program: char set any, split a b (a is tried first), jmp, save, edges, ref, match */
::method emit private
  expose code icase
  use strict arg t
  select
    when t[1] == "seq" then do x over t[2]; self~emit(x); end
    when t[1] == "alt" then do
      jumps = .array~new; m = t[2]~items
      do a = 1 to m
        if a < m then do; at = code~append(.array~of("split", 0, 0)); code[at][2] = at + 1; end
        self~emit(t[2][a])
        if a < m then do; jumps~append(code~append(.array~of("jmp", 0))); code[at][3] = code~items + 1; end
      end
      do j over jumps; code[j][2] = code~items + 1; end
    end
    when t[1] == "group" then do
      code~append(.array~of("save", t[2] * 2 - 1)); self~emit(t[3]); code~append(.array~of("save", t[2] * 2))
    end
    when t[1] == "repeat" then do
      do t[3]; self~emit(t[2]); end
      if t[4] < 0 then do
        at = code~append(.array~of("split", 0, 0)); code[at][2] = at + 1
        self~emit(t[2]); code~append(.array~of("jmp", at)); code[at][3] = code~items + 1
      end
      else do
        outs = .array~new
        do t[4] - t[3]
          at = code~append(.array~of("split", 0, 0)); code[at][2] = at + 1; outs~append(at)
          self~emit(t[2])
        end
        do at over outs; code[at][3] = code~items + 1; end
      end
    end
    when t[1] == "char" then do; c = t[2]; if icase then c = c~lower; code~append(.array~of("char", c)); end
    when t[1] == "set" then do; s = t[2]; if icase then s = s~lower || s~upper; code~append(.array~of("set", s, t[3])); end
    otherwise code~append(t)
  end

/* ---- running it */
::method find
  expose plain code groups icase refs
  use strict arg text, from = 1, lineStart = .true
  low = text; if icase then low = text~lower
  if plain \== .nil then do
    if plain == "" then do; if from > text~length + 1 then return .nil; return .array~of(from, from, .array~new); end
    k = low~pos(plain, from); if k = 0 then return .nil
    return .array~of(k, k + plain~length, .array~new)
  end
  n = text~length
  do s = from to n + 1
    r = self~matchAt(low, s, n, lineStart)
    if r \== .nil then return r
    if code[1][1] == "bol" then return .nil
  end
  return .nil

/* all ways are tried, the preferred one first; the longest wins. A place of the program is visited once for each place of the
   text, so nothing runs away; with a back reference that is not right, and there all ways are walked, up to a limit. */
::method matchAt private
  expose code groups refs
  use strict arg text, s, n, lineStart
  stack = .array~of(.array~of(1, s, .array~new)); best = .nil; seen = .directory~new; steps = 0
  word = .ShellRex~class("alnum") || "_"
  do while stack~items > 0
    f = stack~remove(stack~items); pc = f[1]; at = f[2]; caps = f[3]
    do forever
      steps = steps + 1; if steps > 500000 then raise syntax 93.900 array("virtual shell: a regular expression this costly is not modelled")
      op = code[pc]; o = op[1]
      select
        when o == "char" then do; if text~subChar(at) \== op[2] | at > n then leave; pc = pc + 1; at = at + 1; end
        when o == "any" then do; if at > n then leave; pc = pc + 1; at = at + 1; end
        when o == "set" then do
          if at > n then leave
          if (op[2]~pos(text~subChar(at)) > 0) == op[3] then leave
          pc = pc + 1; at = at + 1
        end
        when o == "split" then do
          key = pc || "," || at
          if refs then do; if caps~hasIndex(1000 + pc) then if caps[1000 + pc] = at then do; pc = op[3]; iterate; end; caps = caps~copy; caps[1000 + pc] = at; end
          else do; if seen~hasIndex(key) then leave; seen[key] = 1; end
          stack~append(.array~of(op[3], at, caps)); pc = op[2]
        end
        when o == "jmp" then pc = op[2]
        when o == "save" then do; caps = caps~copy; caps[op[2]] = at; pc = pc + 1; end
        when o == "bol" then do; if at \= 1 | \lineStart then leave; pc = pc + 1; end
        when o == "eol" then do; if at \= n + 1 then leave; pc = pc + 1; end
        when o == "wordedge" | o == "wordstart" | o == "wordend" then do
          b = .false; if at > 1 then b = word~pos(text~subChar(at - 1)) > 0
          a = .false; if at <= n then a = word~pos(text~subChar(at)) > 0
          if o == "wordedge" then ok = ((a \= b) == op[2]); else if o == "wordstart" then ok = (\b & a); else ok = (b & \a)
          if \ok then leave
          pc = pc + 1
        end
        when o == "ref" then do
          if \caps~hasIndex(op[2] * 2) then leave
          t = text~substr(caps[op[2] * 2 - 1], caps[op[2] * 2] - caps[op[2] * 2 - 1])
          if text~substr(at, t~length) \== t | at + t~length > n + 1 then leave
          at = at + t~length; pc = pc + 1
        end
        otherwise do                                                            /* match */
          if best == .nil then best = .array~of(s, at, caps); else if at > best[2] then best = .array~of(s, at, caps)
          if at > n then do; stack~empty; end                                   /* longer is not possible */
          leave
        end
      end
    end
  end
  if best == .nil then return .nil
  caps = best[3]; g = .array~new(groups)
  do k = 1 to groups
    if caps~hasIndex(k * 2), caps~hasIndex(k * 2 - 1) then g[k] = .array~of(caps[k * 2 - 1], caps[k * 2])
  end
  best[3] = g
  return best

/* ------------------------------------------------------------------ arithmetic */
/* The integer arithmetic of the shells: 64 bits with a sign, the operators of C with ** and the comma, assignments, ++ and --,
   and names whose value is itself an expression. home is the shell: arithGet(name, sub), arithSet(name, sub, value). */
::class ShellArith public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"

::method init
  expose home toks k text depth
  use strict arg home, text, depth = 0
  if depth > 50 then raise syntax 93.900 array("ABORT:bash: " || text || ": expression recursion level exceeded (error token is """ || text || """)")
  toks = .array~new; k = 1; i = 1; n = text~length
  do while i <= n
    c = text~subChar(i)
    if pos(c, "20090a0d"x) > 0 then do; i = i + 1; iterate; end
    three = text~substr(i, 3); two = text~substr(i, 2)
    if three == "<<=" | three == ">>=" then do; toks~append(.array~of("op", three, i)); i = i + 3; iterate; end
    if wordpos(two, "<= >= == != && || << >> ** ++ -- += -= *= /= %= &= |= ^=") > 0 then do; toks~append(.array~of("op", two, i)); i = i + 2; iterate; end
    if pos(c, "+-*/%()<>!~&|^?:,=[]") > 0 then do; toks~append(.array~of("op", c, i)); i = i + 1; iterate; end
    j = i
    do while j <= n, datatype(text~subChar(j), "A") | pos(text~subChar(j), "_#@") > 0; j = j + 1; end
    if j = i then self~fault("syntax error: operand expected", text~substr(i))
    w = text~substr(i, j - i)
    if datatype(w~left(1), "W") then toks~append(.array~of("num", w, i)); else toks~append(.array~of("name", w, i))
    i = j
  end

::method isInteger class                  /* digits, with a sign or without: Rexx takes 1.0 and 1e3 for whole numbers too */
  use strict arg v, blanks = .false
  if blanks then v = v~strip
  if v~left(1) == "-" | v~left(1) == "+" then v = v~substr(2)
  return v \== "" & v~verify("0123456789") = 0

::method fault
  expose text
  use strict arg why, token
  raise syntax 93.900 array("ARITH:" || text~strip("L") || ": " || why || " (error token is """ || token || """)")

::method rest private
  expose toks k text
  if k > toks~items then do; if toks~items = 0 then return text; return text~substr(toks[toks~items][3]); end
  return text~substr(toks[k][3])

::method value
  expose toks k
  if toks~items = 0 then return 0
  v = self~comma(.true)
  if k <= toks~items then self~fault("syntax error in expression", self~rest)
  return v

::method op private
  expose toks k
  if k > toks~items then return ""
  if toks[k][1] \== "op" then return ""
  return toks[k][2]

::method comma private
  expose k
  use strict arg live
  v = self~assignment(live)
  do while self~op == ","; k = k + 1; v = self~assignment(live); end
  return v

::method assignment private
  expose toks k home
  use strict arg live
  /* name = ... , name[...] = ... */
  if k <= toks~items then if toks[k][1] == "name" then do
    was = k; name = toks[k][2]; k = k + 1; sub = self~subscript
    o = self~op
    if wordpos(o, "= += -= *= /= %= &= |= ^= <<= >>=") > 0 then do
      k = k + 1; r = self~assignment(live)
      if \live then return 0
      if o \== "=" then r = self~apply(o~left(o~length - 1), self~fetch(name, sub), r)
      home~arithSet(name, sub, r)
      return r
    end
    k = was
  end
  return self~ternary(live)

::method subscript private
  expose toks k text
  if self~op \== "[" then return .nil
  from = toks[k][3] + 1; deep = 0
  do forever
    if k > toks~items then self~fault("bad array subscript", self~rest)
    if self~op == "[" then deep = deep + 1
    if self~op == "]" then do; deep = deep - 1; if deep = 0 then leave; end
    k = k + 1
  end
  t = text~substr(from, toks[k][3] - from); k = k + 1
  return t

::method fetch private
  expose home depth
  use strict arg name, sub
  v = home~arithGet(name, sub)
  if v == .nil then return 0
  v = v~strip
  if v == "" then return 0
  if datatype(v, "W"), v~strip("L", "-")~strip("L", "+")~left(1) \== "0" | v~length = 1 then return self~wrap(v + 0)
  return self~class~new(home, v, depth + 1)~value

::method ternary private
  expose k
  use strict arg live
  c = self~binary(1, live)
  if self~op \== "?" then return c
  k = k + 1
  a = self~comma(live & c \= 0)
  if self~op \== ":" then self~fault("`:' expected for conditional expression", self~rest)
  k = k + 1
  b = self~assignment(live & c = 0)
  if c \= 0 then return a
  return b

::method levels class
  return .array~of("||", "&&", "|", "^", "&", "== !=", "< > <= >=", "<< >>", "+ -", "* / %")

::method binary private
  expose k
  use strict arg level, live
  ops = self~class~levels
  if level > ops~items then return self~power(live)
  v = self~binary(level + 1, live)
  do while self~op \== "", wordpos(self~op, ops[level]) > 0
    o = self~op; k = k + 1
    select
      when o == "||" then do; r = self~binary(level + 1, live & v = 0); v = (v \= 0 | r \= 0); end
      when o == "&&" then do; r = self~binary(level + 1, live & v \= 0); v = (v \= 0 & r \= 0); end
      otherwise do; at = self~rest; r = self~binary(level + 1, live); if live then v = self~apply(o, v, r, at); end
    end
  end
  return v

::method power private
  expose k
  use strict arg live
  v = self~unary(live)
  if self~op \== "**" then return v
  k = k + 1; r = self~power(live)
  if \live then return 0
  return self~apply("**", v, r)

::method apply private
  use strict arg o, a, b, at = (b || "")
  select
    when o == "+" then v = a + b
    when o == "-" then v = a - b
    when o == "*" then v = a * b
    when o == "/" | o == "%" then do
      if b = 0 then self~fault("division by 0", at)
      if o == "/" then v = a % b; else v = a // b
    end
    when o == "**" then do
      if b < 0 then self~fault("exponent less than 0", at)
      v = 1; do b; v = self~wrap(v * a); end
    end
    when o == "<<" then v = a * 2 ** (b // 64 + 64 * (b < 0))
    when o == ">>" then do; d = 2 ** (b // 64 + 64 * (b < 0)); v = a % d; if a < 0, a // d \= 0 then v = v - 1; end
    when o == "==" then return a = b
    when o == "!=" then return a \= b
    when o == "<" then return a < b
    when o == ">" then return a > b
    when o == "<=" then return a <= b
    when o == ">=" then return a >= b
    otherwise do                       /* & | ^ on 64 bits */
      x = self~bits(a); y = self~bits(b)
      if o == "&" then z = bitand(x, y); else if o == "|" then z = bitor(x, y); else z = bitxor(x, y)
      v = x2d(z~c2x)
    end
  end
  return self~wrap(v)

::method bits private
  use strict arg v
  if v < 0 then v = v + 18446744073709551616
  return right(d2c(v), 8, "00"x)

::method wrap
  use strict arg v
  if v >= -9223372036854775808, v <= 9223372036854775807 then return v
  v = v // 18446744073709551616
  if v < 0 then v = v + 18446744073709551616
  if v > 9223372036854775807 then v = v - 18446744073709551616
  return v

::method unary private
  expose toks k home
  use strict arg live
  o = self~op
  if wordpos(o, "! ~ + -") > 0 then do
    k = k + 1; v = self~unary(live)
    select
      when o == "!" then return v = 0
      when o == "~" then return -v - 1
      when o == "-" then return self~wrap(-v)
      otherwise return v
    end
  end
  if o == "++" | o == "--" then do
    k = k + 1
    if k > toks~items then self~fault("syntax error: operand expected", o)
    if toks[k][1] \== "name" then do; v = self~unary(live); return v; end              /* --5 is 5 */
    name = toks[k][2]; k = k + 1; sub = self~subscript
    if \live then return 0
    v = self~apply(o~left(1), self~fetch(name, sub), 1); home~arithSet(name, sub, v)
    return v
  end
  if o == "(" then do
    k = k + 1; v = self~comma(live)
    if self~op \== ")" then self~fault("missing `)'", self~rest)
    k = k + 1
    return v
  end
  if k > toks~items | o \== "" then self~fault("syntax error: operand expected", self~rest)
  t = toks[k]; k = k + 1
  if t[1] == "num" then return self~number(t[2])
  sub = self~subscript
  o = self~op
  if o == "++" | o == "--" then do
    k = k + 1
    if \live then return 0
    v = self~fetch(t[2], sub); home~arithSet(t[2], sub, self~apply(o~left(1), v, 1))
    return v
  end
  if \live then return 0
  return self~fetch(t[2], sub)

/* 12, 0x1F, 017 (base 8, not in zsh), 2#101 */
::method number private
  expose home
  use strict arg w
  if w~pos("#") > 1 then do
    parse var w base "#" digits
    if \datatype(base, "W") then self~fault("invalid number", w)
    if base < 2 | base > 64 then self~fault("invalid arithmetic base", w)
    return self~wrap(self~based(digits, base, w))
  end
  if w~left(2)~lower == "0x" then do
    if \datatype(w~substr(3), "X") then self~fault("value too great for base", w)
    return self~wrap(x2d(w~substr(3)))
  end
  if w~left(1) == "0", w~length > 1, \home~plainZero then return self~wrap(self~based(w~substr(2), 8, w))
  if \datatype(w, "W") then self~fault("value too great for base", w)
  return self~wrap(w + 0)

::method based private
  use strict arg digits, base, w
  all = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ@_"
  if base <= 36 then digits = digits~lower
  v = 0
  do c over digits~makeArray("")
    d = all~pos(c) - 1
    if d < 0 | d >= base then self~fault("value too great for base", w)
    v = v * base + d
  end
  return v
