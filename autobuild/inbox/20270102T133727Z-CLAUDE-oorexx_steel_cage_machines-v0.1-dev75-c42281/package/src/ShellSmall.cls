/* ShellSmall.cls -- the small tools of GNU for the virtual Linux shells: seq nl paste tac rev fold comm join base64 diff cmp od expand
 * unexpand split truncate mktemp shuf factor sha1sum cksum timeout nice nohup.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. It takes the place of the seq, tac, rev, base64, cmp, diff and paste that
 * lane steel-cage wrote for its machines (CageMachines.cls until v0.1-dev63; code: Claude (Opus 5.6)).
 * Compared with GNU coreutils 9.4 and diffutils 3.10 in the locale C (tests/fixtures/sh_small.txt). An option is known or refused by name.
 */
::requires "ShellText.cls"
::requires "ShellFind.cls"
::options digits 40

::class SmallTool subclass TextTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "text_tool"
/* name -> command, for the table of a system */
::method table class
  return .array~of("seq", .CmdSeq, "nl", .CmdNl, "paste", .CmdPaste, "tac", .CmdTac, "rev", .CmdRev, "fold", .CmdFold, "comm", .CmdComm, "join", .CmdJoin, "base64", .CmdBase64, -
      "diff", .CmdDiff, "cmp", .CmdCmp, "od", .CmdOd, "expand", .CmdExpand, "unexpand", .CmdUnexpand, "split", .CmdSplit, "truncate", .CmdTruncate, "mktemp", .CmdMktemp, "shuf", .CmdShuf, -
      "factor", .CmdFactor, "sha1sum", .CmdSha1sum, "cksum", .CmdCksum, "timeout", .CmdTimeout, "nice", .CmdNice, "nohup", .CmdNohup)
/* a text as lines without their line feeds; self~open is .true when the last one has none */
::attribute open
::method linesOf
  use strict arg text
  self~open = text \== "" & text~right(1) \== "0a"x
  return text~makeArray("0a"x)
::method whole
  use strict arg v
  return v \== "" & v~verify("0123456789") = 0
/* a text with \n \t \\ \0 */
::method signs
  use strict arg t
  out = .array~new; i = 1
  do while i <= t~length
    c = t~subChar(i)
    if c == "\", i < t~length then do
      i = i + 1; c = t~subChar(i); k = pos(c, "nt\0"); if k = 0 then c = "\" || c; else if k = 4 then c = ""; else c = "0a095c"x~subChar(k)
    end
    out~append(c); i = i + 1
  end
  return out
/* 10, 2K, 1M, 3kB -> a number, or "" */
::method amount
  use strict arg v
  k = v~verify("0123456789"); if k = 0 then return v; if k = 1 then return ""
  p = wordpos(v~substr(k), "b K M G kB MB GB KiB MiB GiB"); if p = 0 then return ""
  return v~left(k - 1) * word("512 1024 1048576 1073741824 1000 1000000 1000000000 1024 1048576 1073741824", p)
/* the text of a file; /dev/null is empty; "-" is the input; .nil when there is none, and that is said */
::method textOf
  use strict arg exec, io, name, tool
  if name == "-" then return self~allOf(io); if name == "/dev/null" then return ""
  n = exec~world~node(name); why = exec~world~whyNot(name, "r"); if why \== "" then do; if tool == "split" then self~err(io, "split: cannot open '" || name || "' for reading:" why); else self~err(io, tool || ":" name || ":" why); return .nil; end
  if n["type"] == "d" then do; self~err(io, tool || ":" name || ": Is a directory"); return .nil; end
  return n["data"]

::class CmdSeq subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "number_maker"
::method run
  use strict arg exec, argv, io
  sep = "0a"x; wide = .false; form = ""; ops = .array~new; i = 2
  do while i <= argv~items
    a = argv[i]; i = i + 1
    select
      when a~left(1) \== "-" | a == "-" | datatype(a, "N") then ops~append(a)
      when a == "--" then do j = i to argv~items; ops~append(argv[j]); i = j + 1; end
      when a == "-w" | a == "--equal-width" then wide = .true
      when a~left(12) == "--separator=" then sep = self~signs(a~substr(13))~makeString("L", "")
      when a~left(9) == "--format=" then form = a~substr(10)
      when a~left(2) == "-s" | a~left(2) == "-f" then do
        v = a~substr(3); if v == "" then do; if i > argv~items then self~nm("seq", a "without a value"); v = argv[i]; i = i + 1; end
        if a~left(2) == "-f" then form = v; else sep = v
      end
      otherwise self~nm("seq", a)
    end
  end
  if ops~items = 0 then do; self~err(io, "seq: missing operand"); self~err(io, "Try 'seq --help' for more information."); return 1; end
  if ops~items > 3 then do; self~err(io, "seq: extra operand '" || ops[4] || "'"); self~err(io, "Try 'seq --help' for more information."); return 1; end
  do o over ops; if \datatype(o, "N") then do; self~err(io, "seq: invalid floating point argument: '" || o || "'"); self~err(io, "Try 'seq --help' for more information."); return 1; end; end
  first = "1"; step = "1"; last = ops[ops~items]; if ops~items > 1 then first = ops[1]; if ops~items = 3 then step = ops[2]
  if step = 0 then do; self~err(io, "seq: invalid Zero increment value: '" || step || "'"); self~err(io, "Try 'seq --help' for more information."); return 1; end
  places = 0; do o over .array~of(first, step); parse var o "." part; places = max(places, part~length); end
  first = first + 0; step = step + 0; last = last + 0
  if abs(last - first) / abs(step) > 200000 then self~nm("seq", "more than 200000 numbers, which")
  w = 0; if wide then w = max(self~shown(first, places)~length, self~shown(last, places)~length)
  if wide, form \== "" then do; self~err(io, "seq: format string may not be specified when printing equal width strings"); return 1; end
  out = .mutableBuffer~new; n = 0
  do v = first to last by step
    t = self~shown(v, places); if form \== "" then t = self~formed(form, v)
    if wide, t~length < w then if t~left(1) == "-" then t = "-" || t~substr(2)~right(w - 1, "0"); else t = t~right(w, "0")
    if n > 0 then out~append(sep); out~append(t); n = n + 1
  end
  if n > 0 then self~out(io, out~string || "0a"x)
  return 0
::method shown private
  use strict arg v, places
  return v~format(, places)~strip
::method formed private
  use strict arg form, v
  k = form~pos("%"); if k = 0 | form~pos("%%") > 0 then self~nm("seq", "-f" form)
  e = form~verify("-0123456789.+ ", , k + 1); if e = 0 then self~nm("seq", "-f" form); spec = form~substr(k + 1, e - k - 1); c = form~subChar(e)
  parse var spec wide "." cut; if pos(c, "gf") = 0 | wide~verify("-0123456789") > 0 then self~nm("seq", "-f" form)
  if c == "f" then do; if cut == "" then cut = 6; t = v~format(, cut)~strip; end
  else do; if cut \== "" | abs(v) >= 1000000 then self~nm("seq", "-f" form "with this number"); t = v / 1; end
  w = wide~strip("L", "-")~strip("L", "0"); if w == "" then w = 0
  if t~length < w then select
    when wide~left(1) == "-" then t = t~left(w)
    when wide~left(1) == "0" then if t~left(1) == "-" then t = "-" || t~substr(2)~right(w - 1, "0"); else t = t~right(w, "0")
    otherwise t = t~right(w)
  end
  return form~left(k - 1) || t || form~substr(e + 1)

::class CmdNl subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "p", "bvisnw", "--body-numbering=b --starting-line-number=v --line-increment=i --number-separator=s --number-format=n --number-width=w --no-renumber=p")
  b = "t"; v = 1; step = 1; sep = "09"x; form = "rn"; w = 6
  if o~hasIndex("b") then b = o["b"]; if o~hasIndex("v") then v = o["v"]; if o~hasIndex("i") then step = o["i"]; if o~hasIndex("s") then sep = o["s"]; if o~hasIndex("n") then form = o["n"]; if o~hasIndex("w") then w = o["w"]
  if \datatype(v, "W") | \datatype(step, "W") | \self~whole(w) | wordpos(form, "ln rn rz") = 0 | (wordpos(b, "a t n") = 0 & b~left(1) \== "p") then self~nm("nl", "this value of an option, which")
  out = .mutableBuffer~new; t = self~texts(exec, io, o["ops"], "nl"); st = self~bad
  do f over t; do l over self~linesOf(f[2])
    if l == "\:\:\:" | l == "\:\:" | l == "\:" then self~nm("nl", "pages (\:)")
    select case b~left(1)
      when "a" then yes = .true
      when "t" then yes = l \== ""
      when "n" then yes = .false
      otherwise yes = .ShellRegex~matches(b~substr(2), l, .false, .false, .false, .false)
    end
    if yes then do
      n = v + 0; if n~length < w then do; if form == "ln" then n = n~left(w); else if form == "rn" then n = n~right(w); else if n < 0 then n = "-" || abs(n)~right(w - 1, "0"); else n = n~right(w, "0"); end
      out~append(n || sep || l || "0a"x); v = v + step
    end
    else out~append(copies(" ", w + sep~length) || l || "0a"x)
  end; end
  self~out(io, out~string); return st

::class CmdPaste subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "s", "d", "--serial=s --delimiters=d"); d = .array~of("09"x); if o~hasIndex("d") then d = self~signs(o["d"]); if d~items = 0 then d = .array~of("")
  ops = o["ops"]; if ops~items = 0 then ops = .array~of("-"); nl = "0a"x; cols = .array~new; shared = .nil
  st = 0
  do f over ops
    if f == "-" then do; if shared == .nil then shared = .array~of(self~linesOf(self~allOf(io)), 0); cols~append(shared); iterate; end
    t = self~textOf(exec, io, f, "paste"); if t == .nil then do; st = 1; if o~hasIndex("s") then iterate; return 1; end
    cols~append(.array~of(self~linesOf(t), 0))
  end
  out = .mutableBuffer~new
  if o~hasIndex("s") then do c over cols
    k = 0; do l over c[1]; if k > 0 then out~append(d[(k - 1) // d~items + 1]); out~append(l); k = k + 1; end
    out~append(nl)
  end
  else do forever
    row = ""; any = .false
    do i = 1 to cols~items
      c = cols[i]; if c[2] < c[1]~items then do; c[2] = c[2] + 1; row = row || c[1][c[2]]; any = .true; end
      if i < cols~items then row = row || d[(i - 1) // d~items + 1]
    end
    if \any then leave
    out~append(row || nl)
  end
  self~out(io, out~string); return st

::class CmdTac subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "", "", ""); t = self~texts(exec, io, o["ops"], "tac"); st = self~bad
  do f over t
    l = self~linesOf(f[2]); open = self~open; out = .mutableBuffer~new
    do i = l~items to 1 by -1; out~append(l[i]); if \(open & i = l~items) then out~append("0a"x); end
    self~out(io, out~string)
  end
  return st
/* what tac says: "failed to open 'x' for reading" */
::method cannot; use strict arg f; return ": failed to open '" || f || "' for reading"

::class CmdRev subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "", "", ""); st = 0; ops = o["ops"]; if ops~items = 0 then ops = .array~of("-")
  do f over ops
    if f == "-" then t = self~allOf(io)
    else do; n = exec~world~node(f); why = exec~world~whyNot(f, "r"); if why \== "" then do; self~err(io, "rev: cannot open" f || ":" why); st = 1; iterate; end; t = n["data"]; end
    l = self~linesOf(t); open = self~open; utf = exec~world~isUtf8
    do i = 1 to l~items
      r = l[i]~reverse; if utf, l[i]~verify(xrange("80"x, "ff"x), "M") > 0 then do; r = ""; part = ""; do c over l[i]~makeArray(""); if c >>= "80"x, c <<= "bf"x then part = part || c; else do; r = part || r; part = c; end; end; r = part || r; end
      self~out(io, r); if \(open & i = l~items) then self~out(io, "0a"x)
    end
  end
  return st

::class CmdFold subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  argv = argv~copy; do i = 2 to argv~items; if argv[i]~left(1) == "-", self~whole(argv[i]~substr(2)) then argv[i] = "-w" || argv[i]~substr(2); end
  o = self~read(argv, "sb", "w", "--width=w --spaces=s --bytes=b"); w = 80; if o~hasIndex("w") then w = o["w"]
  if \self~whole(w) | w = 0 then do; self~err(io, "fold: invalid number of columns: '" || w || "'"); return 1; end
  t = self~texts(exec, io, o["ops"], "fold"); st = self~bad; bytes = o~hasIndex("b"); atBlank = o~hasIndex("s")
  do f over t
    l = self~linesOf(f[2]); open = self~open; out = .mutableBuffer~new
    do i = 1 to l~items
      cur = ""; col = 0
      do c over l[i]~makeArray("")
        do forever
          to = self~next(col, c, bytes); if to <= w | cur == "" then leave
          k = 0; if atBlank then k = max(cur~lastPos(" "), cur~lastPos("09"x))
          if k = 0 then k = cur~length
          out~append(cur~left(k) || "0a"x); cur = cur~substr(k + 1); col = 0; do x over cur~makeArray(""); col = self~next(col, x, bytes); end
        end
        cur = cur || c; col = to
      end
      out~append(cur); if \(open & i = l~items) then out~append("0a"x)
    end
    self~out(io, out~string)
  end
  return st
::method next private
  use strict arg col, c, bytes
  if c == "09"x, \bytes then return col + 8 - col // 8
  if pos(c, "080d"x) > 0, \bytes then self~nm("fold", "a text with a backspace or a carriage return, which")
  return col + 1

::class CmdComm subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "123tn", "D", "--output-delimiter=D --total=t --nocheck-order=n"); ops = o["ops"]; nl = "0a"x
  if ops~items < 2 then do
    if ops~items = 0 then self~err(io, "comm: missing operand"); else self~err(io, "comm: missing operand after '" || ops[1] || "'")
    self~err(io, "Try 'comm --help' for more information."); return 1
  end
  if ops~items > 2 then do; self~err(io, "comm: extra operand '" || ops[3] || "'"); self~err(io, "Try 'comm --help' for more information."); return 1; end
  a = self~textOf(exec, io, ops[1], "comm"); if a == .nil then return 1; b = self~textOf(exec, io, ops[2], "comm"); if b == .nil then return 1
  l = .array~of(self~linesOf(a), self~linesOf(b)); d = "09"x; if o~hasIndex("D") then d = o["D"]
  show = .array~of(\o~hasIndex("1"), \o~hasIndex("2"), \o~hasIndex("3")); in2 = copies(d, show[1]); in3 = copies(d, show[1] + show[2])
  i = 1; j = 1; n = .array~of(0, 0, 0); alone = .false; out = .mutableBuffer~new; st = 0; said = .array~of(.false, .false)
  do while i <= l[1]~items | j <= l[2]~items
    select
      when i > l[1]~items then c = 1
      when j > l[2]~items then c = -1
      when l[1][i] == l[2][j] then c = 0
      when l[1][i] << l[2][j] then c = -1
      otherwise c = 1
    end
    if c = 0 then do; n[3] = n[3] + 1; if show[3] then out~append(in3 || l[1][i] || nl); i = i + 1; j = j + 1; end
    else if c < 0 then do; n[1] = n[1] + 1; alone = .true; if show[1] then out~append(l[1][i] || nl); i = i + 1; end
    else do; n[2] = n[2] + 1; alone = .true; if show[2] then out~append(in2 || l[2][j] || nl); j = j + 1; end
    if alone, \o~hasIndex("n") then do k = 1 to 2
      p = i; if k = 2 then p = j
      if \said[k], p > 1, p <= l[k]~items then if l[k][p] << l[k][p - 1] then do; self~err(io, "comm: file" k "is not in sorted order"); said[k] = .true; st = 1; end
    end
  end
  if o~hasIndex("t") then out~append(n[1] || d || n[2] || d || n[3] || d || "total" || nl)
  self~out(io, out~string); if st = 1 then self~err(io, "comm: input is not in sorted order")
  return st

::class CmdJoin subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "in", "t12javeo", "--ignore-case=i --nocheck-order=n"); ops = o["ops"]; nl = "0a"x
  if ops~items \= 2 then do; self~err(io, "join: missing operand"); self~err(io, "Try 'join --help' for more information."); return 1; end
  key = .array~of(1, 1); if o~hasIndex("j") then key = .array~of(o["j"], o["j"]); if o~hasIndex("1") then key[1] = o["1"]; if o~hasIndex("2") then key[2] = o["2"]
  do k over key; if \self~whole(k) | k = 0 then do; self~err(io, "join: invalid field number: '" || k || "'"); return 1; end; end
  sep = ""; if o~hasIndex("t") then do; sep = o["t"]; if sep == "\t" then self~nm("join", "-t \t"); if sep~length \= 1 then self~nm("join", "-t" sep); end
  show = .array~of(.false, .false, .true)
  do pair over .array~of("a", "v"); if o["more"]~hasIndex(pair) then do v over o["more"][pair]; if wordpos(v, "1 2") = 0 then do; self~err(io, "join: invalid file number: '" || v || "'"); return 1; end; show[v] = .true; if pair == "v" then show[3] = .false; end; end
  fill = ""; if o~hasIndex("e") then fill = o["e"]; form = .nil
  if o~hasIndex("o") then do
    if o["o"] == "auto" then self~nm("join", "-o auto"); form = .array~new
    do w over o["o"]~translate(" ", ",")~makeArray(" "); if w == "" then iterate; if w == "0" then do; form~append(.array~of(0, 0)); iterate; end; parse var w f "." x; if wordpos(f, "1 2") = 0 | \self~whole(x) then self~nm("join", "-o" w); form~append(.array~of(f, x)); end
  end
  rows = .array~new
  do k = 1 to 2
    t = self~textOf(exec, io, ops[k], "join"); if t == .nil then return 1; r = .array~new
    do l over self~linesOf(t)
      if sep \== "" then f = l~makeArray(sep); else f = l~translate(" ", "09"x)~space(1)~makeArray(" ")
      v = f~at(key[k]); if v == .nil then v = ""; if o~hasIndex("i") then v = v~lower; r~append(.array~of(v, f))
    end
    rows~append(r)
  end
  i = 1; j = 1; a = rows[1]; b = rows[2]; out = .mutableBuffer~new; st = 0; alone = .false; gap = sep; if gap == "" then gap = " "
  said = .array~of(.false, .false)
  do while i <= a~items | j <= b~items
    select
      when i > a~items then c = 1
      when j > b~items then c = -1
      when a[i][1] == b[j][1] then c = 0
      when a[i][1] << b[j][1] then c = -1
      otherwise c = 1
    end
    if c = 0 then do
      ei = i; do while ei < a~items; if a[ei + 1][1] \== a[i][1] then leave; ei = ei + 1; end
      ej = j; do while ej < b~items; if b[ej + 1][1] \== b[j][1] then leave; ej = ej + 1; end
      if show[3] then do p = i to ei; do q = j to ej; out~append(self~row(a[p][2], b[q][2], key, form, fill, gap) || nl); end; end
      i = ei + 1; j = ej + 1
    end
    else if c < 0 then do; alone = .true; if show[1] then out~append(self~row(a[i][2], .nil, key, form, fill, gap) || nl); i = i + 1; end
    else do; alone = .true; if show[2] then out~append(self~row(.nil, b[j][2], key, form, fill, gap) || nl); j = j + 1; end
    if alone, \o~hasIndex("n") then do k = 1 to 2
      p = i; if k = 2 then p = j
      if \said[k], p > 1, p <= rows[k]~items then if rows[k][p][1] << rows[k][p - 1][1] then do; self~err(io, "join:" ops[k] || ":" || p || ": is not sorted:" rows[k][p][2]~makeString("L", gap)); said[k] = .true; st = 1; end
    end
  end
  self~out(io, out~string); if st = 1 then self~err(io, "join: input is not in sorted order")
  return st
::method row private
  use strict arg a, b, key, form, fill, gap
  k = .nil; if a \== .nil then k = a~at(key[1]); else k = b~at(key[2]); if k == .nil then k = ""
  out = .array~new; both = .array~of(a, b)
  if form \== .nil then do f over form
    if f[1] = 0 then do; out~append(k); iterate; end
    v = .nil; if both[f[1]] \== .nil then v = both[f[1]]~at(f[2]); if v == .nil then v = ""; if v == "" then v = fill; out~append(v)
  end
  else do
    out~append(k)
    do s = 1 to 2; if both[s] == .nil then iterate; do x = 1 to both[s]~items; if x \= key[s] then do; v = both[s][x]; if v == "" then v = fill; out~append(v); end; end; end
  end
  return out~makeString("L", gap)

::class CmdBase64 subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "diD", "w", "--decode=d --ignore-garbage=i --wrap=w"); if o~hasIndex("D") then self~nm("base64", "-D"); ops = o["ops"]; f = "-"; if ops~items > 0 then f = ops[1]
  if ops~items > 1 then do; self~err(io, "base64: extra operand '" || ops[2] || "'"); self~err(io, "Try 'base64 --help' for more information."); return 1; end
  t = self~textOf(exec, io, f, "base64"); if t == .nil then return 1
  if \o~hasIndex("d") then do
    w = 76; if o~hasIndex("w") then w = o["w"]; if \self~whole(w) then do; self~err(io, "base64: invalid wrap size: '" || w || "'"); return 1; end
    t = t~encodeBase64; if w = 0 | t == "" then do; self~out(io, t); return 0; end
    out = .mutableBuffer~new; do i = 1 to t~length by w; out~append(t~substr(i, min(w, t~length - i + 1)) || "0a"x); end
    self~out(io, out~string); return 0
  end
  letters = xrange("A", "Z") || xrange("a", "z") || "0123456789+/"; t = t~changeStr("0a"x, ""); bad = .false
  if o~hasIndex("i") then do; r = .mutableBuffer~new; do c over t~makeArray(""); if pos(c, letters || "=") > 0 then r~append(c); end; t = r~string; end
  out = .mutableBuffer~new
  do i = 1 to t~length by 4
    q = t~substr(i, min(4, t~length - i + 1)); body = q~strip("T", "="); k = body~verify(letters); if k > 0 then do; body = body~left(k - 1); bad = .true; end
    if q~length < 4 then bad = .true
    bits = ""; do c over body~makeArray(""); bits = bits || x2b(d2x(pos(c, letters) - 1, 2))~right(6); end
    n = bits~length % 8; if n > 0 then out~append(x2c(b2x(bits~left(n * 8))))
    if bad then leave
    if body~length < 2 then do; bad = .true; leave; end
  end
  self~out(io, out~string); if bad then do; self~err(io, "base64: invalid input"); return 1; end
  return 0

/* ------------------------------------------------------------------ diff and cmp */
::class CmdDiff subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "file_comparer"
::method run
  expose o exec io typed ctx
  use strict arg exec, argv, io
  typed = argv; given = .array~new; given~append("diff"); ctx = 3
  do i = 2 to argv~items; if argv[i]~left(9) == "--unified" then do; given~append("-U" || (argv[i] || "=3")~substr(11)~makeArray("=")[1]); iterate; end; given~append(argv[i]); end
  o = self~read(given, "uqsrNiwbBa", "UL", "--unified=U --label=L --brief=q --report-identical-files=s --recursive=r --new-file=N --ignore-case=i --ignore-all-space=w --ignore-space-change=b --text=a --normal=.")
  if o~hasIndex("B") then self~nm("diff", "-B")
  if o~hasIndex("U") then do; if \self~whole(o["U"]) then self~nm("diff", "-U" o["U"]); ctx = o["U"] + 0; o["u"] = 1; end
  ops = o["ops"]; w = exec~world
  if ops~items \= 2 then do
    if ops~items < 2 then self~err(io, "diff: missing operand after '" || argv[argv~items] || "'"); else self~err(io, "diff: extra operand '" || ops[3] || "'")
    self~err(io, "diff: Try 'diff --help' for more information."); return 2
  end
  a = ops[1]; b = ops[2]; st = 0
  do f over ops; if f \== "-", f \== "/dev/null", w~node(f) == .nil then do; self~err(io, "diff:" f || ": No such file or directory"); st = 2; end; end
  if st = 2 then return 2
  da = self~folder(a); db = self~folder(b)
  if da, db then return self~folders(a, b)
  if da then a = a~strip("T", "/") || "/" || .ShellPath~baseOf(b); if db then b = b~strip("T", "/") || "/" || .ShellPath~baseOf(a)
  do f over .array~of(a, b); if f \== "-", f \== "/dev/null", w~node(f) == .nil then do; self~err(io, "diff:" f || ": No such file or directory"); return 2; end; end
  if a \== "-", b \== "-", a \== "/dev/null", b \== "/dev/null" then if w~node(a) == w~node(b) then do; if o~hasIndex("s") then self~out(io, "Files" a "and" b "are identical" || "0a"x); return 0; end     /* one file is not read */
  ta = self~textOf(exec, io, a, "diff"); tb = self~textOf(exec, io, b, "diff"); if ta == .nil | tb == .nil then return 2
  return self~files(a, b, ta, tb, "")
::method folder private
  expose exec
  use strict arg f
  if f == "-" | f == "/dev/null" then return .false
  return exec~world~isDir(f)
::method folders private
  expose o exec io typed
  use strict arg a, b
  w = exec~world; names = .set~new; names~putAll(w~children(a)); names~putAll(w~children(b)); st = 0; a = a~strip("T", "/"); b = b~strip("T", "/")
  do n over .ShellPath~sortC(names~makeArray)
    x = a || "/" || n; y = b || "/" || n; nx = w~node(x); ny = w~node(y)
    if nx == .nil | ny == .nil then do
      st = max(st, 1)
      if \o~hasIndex("N") then do; if ny == .nil then self~out(io, "Only in" a || ":" n || "0a"x); else self~out(io, "Only in" b || ":" n || "0a"x); iterate; end
      if nx == .nil then k = ny["type"]; else k = nx["type"]
      if k == "d" then self~nm("diff", "-N with a folder that is on one side alone, which")
    end
    if nx \== .nil, ny \== .nil then do
      if nx["type"] == "d", ny["type"] == "d" then do
        if o~hasIndex("r") then st = max(st, self~folders(x, y)); else self~out(io, "Common subdirectories:" x "and" y || "0a"x)
        iterate
      end
      if nx["type"] \== ny["type"] then do; self~out(io, "File" x "is a" self~kind(nx) "while file" y "is a" self~kind(ny) || "0a"x); st = max(st, 1); iterate; end
    end
    tx = ""; if nx \== .nil then tx = nx["data"]; ty = ""; if ny \== .nil then ty = ny["data"]
    head = "diff"; i = 2; do while i <= typed~items; if typed[i]~left(1) == "-" then do; head = head typed[i]; if wordpos(typed[i], "-U --label") > 0 then do; i = i + 1; head = head typed[i]; end; end; i = i + 1; end
    st = max(st, self~files(x, y, tx, ty, head x y || "0a"x))
  end
  return st
::method kind private
  use strict arg n
  if n["type"] == "d" then return "directory"
  if n["data"] == "" then return "regular empty file"
  return "regular file"
::method key private
  expose o
  use strict arg l
  if o~hasIndex("i") then l = l~lower
  if o~hasIndex("w") then return l~space(0, " ")~changeStr("09"x, "")
  if o~hasIndex("b") then return l~translate(" ", "09"x)~strip("T")~space(1) || (l~left(1) == " " | l~left(1) == "09"x)
  return l
::method moment private          /* the time of a file as diff -u writes it */
  expose exec
  use strict arg name
  w = exec~world; if \w~clock~runs then return "[no clock]"; t = w~clock~now; if name == "/dev/null" then t = 0; n = w~node(name); if n \== .nil, name \== "/dev/null" then t = w~clock~of(n); return .ShellTime~format("%F %T.000000000 +0000", t)
::method files private
  expose o io ctx
  use strict arg a, b, x, y, head
  nl = "0a"x
  if x == y then do; if o~hasIndex("s") then self~out(io, "Files" a "and" b "are identical" || nl); return 0; end
  if x~pos("00"x) + y~pos("00"x) > 0, \o~hasIndex("a") then do; if o~hasIndex("q") then self~out(io, "Files" a "and" b "differ" || nl); else self~out(io, "Binary files" a "and" b "differ" || nl); return 1 + (\o~hasIndex("q")); end
  l = self~linesOf(x); openX = self~open; r = self~linesOf(y); openY = self~open; loose = o~hasIndex("w") | o~hasIndex("b")
  kx = .array~new; do t over l; kx~append(self~key(t)); end; ky = .array~new; do t over r; ky~append(self~key(t)); end
  if openX, \loose then kx[kx~items] = kx[kx~items] || nl; if openY, \loose then ky[ky~items] = ky[ky~items] || nl
  rx = l~copy; if openX then rx[rx~items] = rx[rx~items] || nl; ry = r~copy; if openY then ry[ry~items] = ry[ry~items] || nl
  around = 0; if o~hasIndex("u") then around = ctx
  hunks = self~compare(kx, ky, rx, ry, around)
  if hunks~items = 0 then do; if o~hasIndex("s") then self~out(io, "Files" a "and" b "are identical" || nl); return 0; end
  if o~hasIndex("q") then do; self~out(io, "Files" a "and" b "differ" || nl); return 1; end
  out = .mutableBuffer~new; out~append(head); tail = nl || "\ No newline at end of file" || nl
  if \o~hasIndex("u") then do h over hunks                           /* h: first and last line on each side; last < first: none */
    parse var h i1 i2 j1 j2
    c = "c"; if i2 < i1 then c = "a"; else if j2 < j1 then c = "d"
    out~append(self~span(i1, i2) || c || self~span(j1, j2) || nl)
    do k = i1 to i2; out~append("<" l[k]); if k = l~items, openX then out~append(tail); else out~append(nl); end
    if c == "c" then out~append("---" || nl)
    do k = j1 to j2; out~append(">" r[k]); if k = r~items, openY then out~append(tail); else out~append(nl); end
  end
  else do
    lab = .array~of(a || "09"x || self~moment(a), b || "09"x || self~moment(b)); if o["more"]~hasIndex("L") then do k = 1 to min(2, o["more"]["L"]~items); lab[k] = o["more"]["L"][k]; end
    out~append("---" lab[1] || nl || "+++" lab[2] || nl); p = 1
    do while p <= hunks~items
      q = p; do while q < hunks~items; parse value hunks[q] with . e .; parse value hunks[q + 1] with s .; if s - e - 1 > 2 * ctx then leave; q = q + 1; end
      parse value hunks[p] with i1 . j1 .; parse value hunks[q] with . i2 . j2
      before = min(ctx, i1 - 1); after = min(ctx, l~items - i2); s1 = i1 - before; e1 = i2 + after; s2 = j1 - before; e2 = j2 + after
      out~append("@@ -" || self~range(s1, e1) "+" || self~range(s2, e2) "@@" || nl); k = s1
      do g = p to q
        parse value hunks[g] with g1 g2 h1 h2
        do k = k to g1 - 1; out~append(" " || l[k] || nl); end
        do k = g1 to g2; out~append("-" || l[k]); if k = l~items, openX then out~append(tail); else out~append(nl); end
        do m = h1 to h2; out~append("+" || r[m]); if m = r~items, openY then out~append(tail); else out~append(nl); end
        k = g2 + 1
      end
      do k = k to e1; out~append(" " || l[k]); if k = l~items, openX then out~append(tail); else out~append(nl); end
      p = q + 1
    end
  end
  self~out(io, out~string); return 1
::method span private
  use strict arg a, b
  if b < a then return b
  if a = b then return a
  return a || "," || b
::method range private
  use strict arg a, b
  if b < a then return b || ",0"
  if a = b then return a
  return a || "," || (b - a + 1)
/* the hunks "i1 i2 j1 j2". The choice among the shortest comparisons is that of GNU diff: lines without a partner are put aside
   first (setAside), then Myers' algorithm from both ends (within, middle), then each run of changes is moved (shift) */
::method compare private
  expose vx vy fd bd zero cost
  use strict arg allX, allY, rawX, rawY, around
  n = allX~items; m = allY~items; top = 0; cost = 0
  /* what is equal at both ends is cut off, but for the lines of the context; a run of changes never moves into it */
  do while top < n, top < m, rawX[top + 1] == rawY[top + 1]; top = top + 1; end; top = max(0, top - around)
  low = 0; do while low < n - top, low < m - top, rawX[n - low] == rawY[m - low]; low = low + 1; end; low = max(0, low - around)
  x = allX~section(top + 1, n - top - low); y = allY~section(top + 1, m - top - low); front = top; n = x~items; m = y~items; top = 0; low = 0
  cx = .array~new(n + 1); cy = .array~new(m + 1); do i = 1 to n + 1; cx[i] = 0; end; do j = 1 to m + 1; cy[j] = 0; end
  countX = .stem~new; countX[] = 0; countY = .stem~new; countY[] = 0
  do i = top + 1 to n - low; countX[x[i]] = countX[x[i]] + 1; end; do j = top + 1 to m - low; countY[y[j]] = countY[y[j]] + 1; end
  ix = self~setAside(x, top, n - low, countY, cx); iy = self~setAside(y, top, m - low, countX, cy)
  vx = .array~new; do i over ix; vx~append(x[i]); end; vy = .array~new; do j over iy; vy~append(y[j]); end
  zero = vy~items + 2; fd = .array~new(vx~items + vy~items + 4); bd = .array~new(vx~items + vy~items + 4)
  self~within(0, vx~items, 0, vy~items, ix, iy, cx, cy)
  self~shift(x, cx, cy); self~shift(y, cy, cx)
  out = .array~new; i = 1; j = 1
  do while i <= n | j <= m
    if cx[i] = 0, cy[j] = 0 then do; i = i + 1; j = j + 1; iterate; end
    i1 = i; j1 = j; do while i <= n, cx[i] = 1; i = i + 1; end; do while j <= m, cy[j] = 1; j = j + 1; end
    out~append(i1 + front i - 1 + front j1 + front j - 1 + front)
  end
  return out
/* -> the numbers of the lines that are compared; the others are marked as changed (discard_confusing_lines of analyze.c) */
::method setAside private
  use strict arg l, top, last, count, c
  len = last - top; many = 5; t = len % 64 % 4; do while t > 0; many = many * 2; t = t % 4; end
  d = .array~new(len + 1); do i = 1 to len; k = count[l[top + i]]; d[i] = 0; if k = 0 then d[i] = 1; else if k > many then d[i] = 2; end
  i = 1
  do while i <= len
    if d[i] = 2 then do; d[i] = 0; i = i + 1; iterate; end
    if d[i] = 0 then do; i = i + 1; iterate; end
    maybe = 0; do j = i to len; if d[j] = 0 then leave; if d[j] = 2 then maybe = maybe + 1; end
    do while j > i, d[max(1, j - 1)] = 2; j = j - 1; d[j] = 0; maybe = maybe - 1; end
    size = j - i
    if maybe * 4 > size then do; do while j > i; j = j - 1; if d[j] = 2 then d[j] = 0; end; i = i + 1; iterate; end
    least = 1; t = size % 4 % 4; do while t > 0; least = least * 2; t = t % 4; end; least = least + 1; run = 0; j = 0
    do while j < size
      if d[i + j] \= 2 then run = 0
      else do; run = run + 1; if run = least then j = j - run; else if run > least then d[i + j] = 0; end
      j = j + 1
    end
    run = 0; do j = 0 to size - 1; k = d[i + j]; if j >= 8, k = 1 then leave; if k = 2 then do; run = 0; d[i + j] = 0; end; else if k = 0 then run = 0; else run = run + 1; if run = 3 then leave; end
    i = i + size - 1
    run = 0; do j = 0 to size - 1; k = d[i - j]; if j >= 8, k = 1 then leave; if k = 2 then do; run = 0; d[i - j] = 0; end; else if k = 0 then run = 0; else run = run + 1; if run = 3 then leave; end
    i = i + 1
  end
  out = .array~new; do i = 1 to len; if d[i] = 0 then out~append(top + i); else c[top + i] = 1; end
  return out
/* compareseq of diffseq.h; the bounds count from 0, the upper one is not in */
::method within private
  expose vx vy
  use strict arg x0, x1, y0, y1, ix, iy, cx, cy
  do while x0 < x1, y0 < y1, vx[x0 + 1] == vy[y0 + 1]; x0 = x0 + 1; y0 = y0 + 1; end
  do while x0 < x1, y0 < y1, vx[x1] == vy[y1]; x1 = x1 - 1; y1 = y1 - 1; end
  select
    when x0 = x1 then do k = y0 + 1 to y1; cy[iy[k]] = 1; end
    when y0 = y1 then do k = x0 + 1 to x1; cx[ix[k]] = 1; end
    otherwise do
      parse value self~middle(x0, x1, y0, y1) with mx my
      self~within(x0, mx, y0, my, ix, iy, cx, cy); self~within(mx, x1, my, y1, ix, iy, cx, cy)
    end
  end
/* the middle of a shortest path: from both ends at the same time, until they meet */
::method middle private
  expose vx vy fd bd zero cost
  use strict arg x0, x1, y0, y1
  dmin = x0 - y1; dmax = x1 - y0; f = x0 - y0; b = x1 - y1; fmin = f; fmax = f; bmin = b; bmax = b; odd = (f - b) // 2 \= 0
  z = zero; fd[z + f] = x0; bd[z + b] = x1; far = 999999999
  do forever
    if fmin > dmin then do; fmin = fmin - 1; fd[z + fmin - 1] = -1; end; else fmin = fmin + 1
    if fmax < dmax then do; fmax = fmax + 1; fd[z + fmax + 1] = -1; end; else fmax = fmax - 1
    cost = cost + fmax - fmin + bmax - bmin; if cost > 3000000 then self~nm("diff", "the comparison of two files of this size that differ in so many lines, which")
    do d = fmax to fmin by -2
      lo = fd[z + d - 1]; hi = fd[z + d + 1]; if lo < hi then x = hi; else x = lo + 1; y = x - d
      do while x < x1, y < y1, vx[x + 1] == vy[y + 1]; x = x + 1; y = y + 1; end
      fd[z + d] = x
      if odd, bmin <= d, d <= bmax then if bd[z + d] <= x then return x y
    end
    if bmin > dmin then do; bmin = bmin - 1; bd[z + bmin - 1] = far; end; else bmin = bmin + 1
    if bmax < dmax then do; bmax = bmax + 1; bd[z + bmax + 1] = far; end; else bmax = bmax - 1
    do d = bmax to bmin by -2
      lo = bd[z + d - 1]; hi = bd[z + d + 1]; if lo < hi then x = lo; else x = hi - 1; y = x - d
      do while x > x0, y > y0, vx[x] == vy[y]; x = x - 1; y = y - 1; end
      bd[z + d] = x
      if \odd, fmin <= d, d <= fmax then if x <= fd[z + d] then return x y
    end
  end
/* shift_boundaries of GNU diff (analyze.c): a run of changed lines may be moved over lines that are the same */
::method shift private
  use strict arg l, c, other
  n = l~items; i = 1; j = 1
  do forever
    do while i <= n, c[i] = 0; do while other[j] = 1; j = j + 1; end; j = j + 1; i = i + 1; end
    if i > n then leave
    start = i; i = i + 1; do while i <= n, c[i] = 1; i = i + 1; end; do while other[j] = 1; j = j + 1; end
    do until size = i - start
      size = i - start
      do while start > 1, l[max(1, start - 1)] == l[i - 1]
        start = start - 1; c[start] = 1; i = i - 1; c[i] = 0
        do while start > 1, c[max(1, start - 1)] = 1; start = start - 1; end
        j = j - 1; do while j > 1, other[max(1, j - 1)] = 1, other[j] = 1; j = j - 1; end
        do while j > 0, other[max(1, j)] = 1; j = j - 1; end
      end
      match = n + 1; if j > 1 then if other[j - 1] = 1 then match = i
      do while i <= n, l[start] == l[min(i, n)]
        c[start] = 0; start = start + 1; c[i] = 1; i = i + 1
        do while i <= n, c[i] = 1; i = i + 1; end
        j = j + 1; if other[j] = 1 then do; match = i; do while other[j] = 1; j = j + 1; end; end
      end
    end
    do while match < i
      start = start - 1; c[start] = 1; i = i - 1; c[i] = 0
      j = j - 1; do while other[j] = 1; j = j - 1; end
    end
  end

::class CmdCmp subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "file_comparer"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "sl", "n", "--silent=s --quiet=s --verbose=l --bytes=n"); ops = o["ops"]; if ops~items = 1 then ops = .array~of(ops[1], "-")
  if ops~items \= 2 then do; self~err(io, "cmp: missing operand after 'cmp'"); self~err(io, "cmp: Try 'cmp --help' for more information."); return 2; end
  x = self~textOf(exec, io, ops[1], "cmp"); if x == .nil then return 2; y = self~textOf(exec, io, ops[2], "cmp"); if y == .nil then return 2
  /* the decision engine compares commands by what they do: this one looked at two files, and how it would speak */
  exec~world~effect("compare", ops[1] ops[2] copies("silent", o~hasIndex("s")))
  if o~hasIndex("n") then do; n = self~amount(o["n"]); if n == "" then self~nm("cmp", "-n" o["n"]); x = x~left(min(n, x~length)); y = y~left(min(n, y~length)); end
  if x == y then return 0; if o~hasIndex("s") then return 1
  short = min(x~length, y~length); nl = "0a"x
  if o~hasIndex("l") then do
    w = max(x~length, y~length)~length; do i = 1 to short; if x~subChar(i) \== y~subChar(i) then self~out(io, i~right(w) self~octal(x~subChar(i)) self~octal(y~subChar(i)) || nl); end
  end
  else do
    k = x~compare(y, "00"x); if k > 0, k <= short then do; unit = "byte"; do v over .array~of("LC_ALL", "LC_MESSAGES", "LANG"); loc = exec~world~env~at(v); if loc == .nil then iterate; if loc == "C" | loc == "POSIX" then unit = "char"; leave; end; self~out(io, ops[1] ops[2] "differ:" unit k || ", line" x~left(k - 1)~countStr(nl) + 1 || nl); return 1; end
  end
  if x~length \= y~length then do
    who = ops[1]; if y~length < x~length then who = ops[2]; t = "cmp: EOF on" who; if short = 0 then t = t "which is empty"; else do; t = t "after byte" short; if \o~hasIndex("l") then do; l = x~left(short)~countStr(nl); if x~subChar(short) == nl then t = t || ", line" l; else t = t || ", in line" l + 1; end; end
    self~err(io, t)
  end
  return 1
::method octal private
  use strict arg c
  v = c2d(c); return (v % 64 * 100 + v % 8 // 8 * 10 + v // 8)~right(3)

/* ------------------------------------------------------------------ bytes, columns, pieces */
::class CmdOd subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "cxbv", "AtwjN", "--address-radix=A --format=t --output-duplicates=v --width=w --skip-bytes=j --read-bytes=N"); base = "o"; if o~hasIndex("A") then base = o["A"]
  kinds = .array~new; if o["more"]~hasIndex("t") then kinds = o["more"]["t"]~copy; if o~hasIndex("c") then kinds~append("c"); if o~hasIndex("x") then kinds~append("x2"); if o~hasIndex("b") then kinds~append("o1"); if kinds~items = 0 then kinds~append("o2")
  do k over kinds; if wordpos(k, "c x1 x1z u1 d1 o1 o2 x2 x") = 0 then self~nm("od", "-t" k); end; if kinds~items > 1 then self~nm("od", "with more than one form")
  kind = kinds[1]; if kind == "x" then self~nm("od", "-t x"); z = kind == "x1z"; if z then kind = "x1"; w = 16; if o~hasIndex("w") then w = o["w"]; if \self~whole(w) | w = 0 | w // 2 then self~nm("od", "-w" w)
  if pos(base, "odxn") = 0 | base~length \= 1 then self~nm("od", "-A" base)
  t = ""; l = self~texts(exec, io, o["ops"], "od"); do f over l; t = t || f[2]; end; at = 0; if l~items = 0 then return self~bad
  if o~hasIndex("j") then do; at = self~amount(o["j"]); if at == "" then self~nm("od", "-j" o["j"]); t = t~substr(at + 1); end
  if o~hasIndex("N") then do; n = self~amount(o["N"]); if n == "" then self~nm("od", "-N" o["N"]); t = t~left(min(n, t~length)); end
  out = .mutableBuffer~new; last = .nil; star = .false; cell = 4; if kind == "x1" then cell = 3; if kind == "d1" | kind == "x2" then cell = 5; if kind == "o2" then cell = 7
  do i = 1 to t~length by w
    p = t~substr(i, min(w, t~length - i + 1))
    if last \== .nil, p == last, p~length = w, \o~hasIndex("v") then do; if \star then out~append("*" || "0a"x); star = .true; iterate; end
    star = .false; last = p; row = ""
    if kind == "o2" | kind == "x2" then do j = 1 to p~length by 2
      v = c2d(p~substr(j, 2, "00"x)~reverse); if kind == "x2" then row = row d2x(v, 4)~lower; else row = row self~octal(v, 6)
    end
    else do c over p~makeArray("")
      v = c2d(c)
      select case kind
        when "x1" then row = row c2x(c)~lower
        when "u1" then row = row v~right(3)
        when "d1" then do; if v > 127 then v = v - 256; row = row v~right(4); end
        when "o1" then row = row self~octal(v, 3)
        otherwise do; k = pos(c, "0007080a0b0c0d09"x); if k > 0 then c = "\" || "0abnvfrt"~subChar(k); else if v < 32 | v > 126 then c = self~octal(v, 3); row = row c~right(3); end
      end
    end
    if z then row = row~left(w * 3) || "  >" || p~translate(copies(".", 161), xrange("00"x, "1f"x) || xrange("7f"x, "ff"x)) || "<"
    out~append(self~address(base, at + i - 1) || row || "0a"x)
  end
  if base \== "n" then out~append(self~address(base, at + t~length) || "0a"x)
  self~out(io, out~string); return self~bad
::method octal private
  use strict arg v, wide
  s = ""; do wide; s = v // 8 || s; v = v % 8; end; return s
::method address private
  use strict arg base, n
  select case base
    when "o" then return self~octal(n, 7)
    when "d" then return n~right(7, "0")
    when "x" then return d2x(n, 6)~lower
    otherwise return ""
  end

::class CmdExpand subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  argv = argv~copy; do i = 2 to argv~items; if argv[i]~left(1) == "-", self~whole(argv[i]~substr(2)) then argv[i] = "-t" || argv[i]~substr(2); end
  o = self~read(argv, "i", "t", "--tabs=t --initial=i"); w = 8; if o~hasIndex("t") then w = o["t"]; if \self~whole(w) | w = 0 then self~nm("expand", "-t" w)
  t = self~texts(exec, io, o["ops"], "expand")
  do f over t
    l = self~linesOf(f[2]); open = self~open
    do i = 1 to l~items
      s = l[i]; r = ""; do while s~pos("09"x) > 0; parse var s a "09"x s; r = r || a; if o~hasIndex("i"), a~strip \== "" then do; r = r || "09"x || s; s = ""; leave; end; r = r || copies(" ", w - r~length // w); end
      self~out(io, r || s); if \(open & i = l~items) then self~out(io, "0a"x)
    end
  end
  return self~bad
::class CmdUnexpand subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "", "", "--first-only=."); t = self~texts(exec, io, o["ops"], "unexpand")
  do f over t
    l = self~linesOf(f[2]); open = self~open
    do i = 1 to l~items
      s = l[i]; k = s~verify(" " || "09"x); if k = 0 then k = s~length + 1; col = 0; do c over s~left(k - 1)~makeArray(""); if c == " " then col = col + 1; else col = col + 8 - col // 8; end
      self~out(io, copies("09"x, col % 8) || copies(" ", col // 8) || s~substr(k)); if \(open & i = l~items) then self~out(io, "0a"x)
    end
  end
  return self~bad

::class CmdSplit subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "file_writer"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "d", "lba", "--lines=l --bytes=b --suffix-length=a --numeric-suffixes=d"); ops = o["ops"]; f = "-"; if ops~items > 0 then f = ops[1]; head = "x"; if ops~items > 1 then head = ops[2]
  t = self~textOf(exec, io, f, "split"); if t == .nil then return 1
  w = 2; if o~hasIndex("a") then w = o["a"]; if \self~whole(w) | w = 0 then self~nm("split", "-a" w); parts = .array~new
  if o~hasIndex("b") then do; n = self~amount(o["b"]); if n == "" | n = 0 then self~nm("split", "-b" o["b"]); do i = 1 to t~length by n; parts~append(t~substr(i, min(n, t~length - i + 1))); end; end
  else do
    n = 1000; if o~hasIndex("l") then n = o["l"]; if \self~whole(n) | n = 0 then do; self~err(io, "split: invalid number of lines: '" || n || "'"); return 1; end
    do while t \== ""; k = 0; do n; k = t~pos("0a"x, k + 1); if k = 0 then do; k = t~length; leave; end; end; parts~append(t~left(k)); t = t~substr(k + 1); end
  end
  signs = xrange("a", "z"); if o~hasIndex("d") then signs = "0123456789"; if parts~items > signs~length ** w then do; self~err(io, "split: output file suffixes exhausted"); return 1; end
  if \exec~world~isDir(.ShellPath~parentOf(exec~world~abs(head || "aa"))) then do; self~err(io, "split:" head || copies(signs~left(1), w) || ": No such file or directory"); return 1; end
  do i = 1 to parts~items
    v = i - 1; s = ""; do w; s = signs~subChar(v // signs~length + 1) || s; v = v % signs~length; end
    why = exec~world~whyNot(head || s, "w"); if why \== "" then do; self~err(io, "split:" head || s || ":" why); return 1; end
    exec~world~file(head || s, parts[i])
  end
  return 0

::class CmdTruncate subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "file_writer"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "c", "s", "--size=s --no-create=c"); w = exec~world
  if \o~hasIndex("s") then do; self~err(io, "truncate: you must specify either '--size' or '--reference'"); self~err(io, "Try 'truncate --help' for more information."); return 1; end
  if o["ops"]~items = 0 then do; self~err(io, "truncate: missing file operand"); self~err(io, "Try 'truncate --help' for more information."); return 1; end
  v = o["s"]; sign = ""; if pos(v~left(1), "+-") > 0 then do; sign = v~left(1); v = v~substr(2); end; if pos(v~left(1), "<>/%") > 0 then self~nm("truncate", "-s" o["s"])
  n = self~amount(v); if n == "" then do; self~err(io, "truncate: Invalid number: '" || o["s"] || "'"); return 1; end
  st = 0
  do f over o["ops"]
    x = w~node(f); if x == .nil then do; if o~hasIndex("c") then iterate; if \w~isDir(.ShellPath~parentOf(w~abs(f))) then do; self~err(io, "truncate: cannot open '" || f || "' for writing: No such file or directory"); st = 1; iterate; end; if w~whyNot(f, "c") \== "" then do; self~err(io, "truncate: cannot open '" || f || "' for writing: Permission denied"); st = 1; iterate; end; x = w~file(f, ""); end
    if w~whyNot(f, "w") \== "" then do; self~err(io, "truncate: cannot open '" || f || "' for writing: Permission denied"); st = 1; iterate; end
    if x["type"] == "d" then do; self~err(io, "truncate: cannot open '" || f || "' for writing: Is a directory"); st = 1; iterate; end
    to = n; if sign == "+" then to = x["data"]~length + n; if sign == "-" then to = max(0, x["data"]~length - n); if to > 20000000 then self~nm("truncate", "a file of more than 20 MB, which"); x["data"] = x["data"]~left(to, "00"x)
  end
  return st

::class CmdMktemp subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "file_writer"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "duq", "p", "--directory=d --dry-run=u --quiet=q --tmpdir=p"); w = exec~world; t = "/tmp/tmp.XXXXXXXXXX"; if o["ops"]~items > 0 then t = o["ops"][1]
  if o~hasIndex("p") then if o["ops"]~items = 0 then t = o["p"] || "/tmp.XXXXXXXXXX"; else t = o["p"] || "/" || t
  k = t~length - t~strip("T", "X")~length; if k < 3 then do; self~err(io, "mktemp: too few X's in template '" || t || "'"); return 1; end
  if \w~isDir(.ShellPath~parentOf(w~abs(t))) then do; what = "file"; if o~hasIndex("d") then what = "directory"; self~err(io, "mktemp: failed to create" what "via template '" || t || "': No such file or directory"); return 1; end
  if w~whyNot(t, "c") \== "" then do; what = "file"; if o~hasIndex("d") then what = "directory"; self~err(io, "mktemp: failed to create" what "via template '" || t || "': Permission denied"); return 1; end
  letters = xrange("A", "Z") || xrange("a", "z") || "0123456789"
  do until \w~present(name); name = t~left(t~length - k); do k; name = name || letters~subChar(random(1, letters~length)); end; end
  if \o~hasIndex("u") then if o~hasIndex("d") then w~mkdir(name, "0700"); else w~file(name, "", "0600")
  self~out(io, name || "0a"x); return 0

::class CmdShuf subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "e", "ni", "--echo=e --head-count=n --input-range=i"); l = .array~new
  select
    when o~hasIndex("i") then do; parse value o["i"] with a "-" b; if \self~whole(a) | \self~whole(b) then do; self~err(io, "shuf: invalid input range: '" || o["i"] || "'"); return 1; end; if b - a > 200000 then self~nm("shuf", "more than 200000 numbers, which"); do i = a to b; l~append(i); end; end
    when o~hasIndex("e") then l = o["ops"]~copy
    otherwise do; f = "-"; if o["ops"]~items > 0 then f = o["ops"][1]; t = self~textOf(exec, io, f, "shuf"); if t == .nil then return 1; l = self~linesOf(t); end
  end
  do i = l~items to 2 by -1; k = random(1, min(i, 100000)); x = l[i]; l[i] = l[k]; l[k] = x; end
  n = l~items; if o~hasIndex("n") then n = min(n, o["n"]); do i = 1 to n; self~out(io, l[i] || "0a"x); end
  return 0

::class CmdFactor subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "number_maker"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "", "", ""); l = o["ops"]; if l~items = 0 then l = self~allOf(io)~translate("  ", "0a09"x)~space(1)~makeArray(" "); st = 0
  do n over l
    if n == "" then iterate
    if \self~whole(n) then do; self~err(io, "factor: '" || n || "' is not a valid positive integer"); st = 1; iterate; end
    if n > 1000000000000 then self~nm("factor", "a number of more than 12 digits, which")
    n = n + 0; row = n || ":"; d = 2; do while d * d <= n; do while n // d = 0; row = row d; n = n % d; end; d = d + 1 + (d > 2); end
    if n > 1 then row = row n; self~out(io, row || "0a"x)
  end
  return st

::class CmdSha1sum subclass CmdDigest public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant algorithm "SHA1"

::class CmdCksum subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "checksum_tool"
::method table private
  expose t
  numeric digits 12
  if var("t") then return t
  t = .array~new; poly = "04c11db7"x
  do i = 0 to 255; c = d2c(i, 4)~reverse~left(1) || "000000"x; do 8; top = c >>= "80000000"x; c = d2c(c2d(c) * 2 // 4294967296, 4); if top then c = c~bitXor(poly); end; t~append(c); end
  return t
::method run
  use strict arg exec, argv, io
  numeric digits 12
  o = self~read(argv, "", "", ""); l = self~texts(exec, io, o["ops"], "cksum"); t = self~table
  do f over l
    d = f[2]; if d~length > 300000 then self~nm("cksum", "a file of more than 300000 bytes, which"); n = d~length; do while n > 0; d = d || d2c(n // 256); n = n % 256; end
    c = "00000000"x; do b over d~makeArray(""); c = (c~substr(2) || "00"x)~bitXor(t[c2d(c~left(1)~bitXor(b)) + 1]); end
    self~out(io, strip(c2d(c~bitXor("ffffffff"x)) f[2]~length f[1]) || "0a"x)
  end
  return self~bad

/* ------------------------------------------------------------------ programs that start another one. The machines have no clock: the
   command of timeout is never cut off; nice and nohup change nothing that could be seen here */
::class CmdTimeout subclass SmallTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::constant does "starter"
::method run
  use strict arg exec, argv, io
  i = 2; do while i <= argv~items, argv[i]~left(1) == "-"; if wordpos(argv[i], "-s -k") > 0 then i = i + 1; else if wordpos(argv[i], "--foreground --preserve-status -v --verbose") = 0, argv[i]~left(9) \== "--signal=", argv[i]~left(13) \== "--kill-after=" then self~nm("timeout", argv[i]); i = i + 1; end
  if i + 1 > argv~items then do; self~err(io, "timeout: missing operand"); self~err(io, "Try 'timeout --help' for more information."); return 125; end
  t = argv[i]; if pos(t~right(1), "smhd") > 0 then t = t~left(t~length - 1); if \datatype(t, "N") then do; self~err(io, "timeout: invalid time interval '" || argv[i] || "'"); self~err(io, "Try 'timeout --help' for more information."); return 125; end
  return self~start(exec, argv, i + 1, io, "timeout")
::method start
  use strict arg exec, argv, i, io, tool
  run = .array~new; do k = i to argv~items; run~append(argv[k]); end
  return shellStart(exec, run, io, tool)
::class CmdNice subclass CmdTimeout public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  i = 2; if argv~items = 1 then do; self~out(io, "0" || "0a"x); return 0; end
  if argv[2] == "-n" then i = 4; else if argv[2]~left(2) == "-n" | datatype(argv[2], "W") | argv[2]~left(13) == "--adjustment=" then i = 3; else if argv[2]~left(1) == "-" then self~nm("nice", argv[2])
  if i > argv~items then self~nm("nice", "an adjustment without a command, which")
  return self~start(exec, argv, i, io, "nice")
::class CmdNohup subclass CmdTimeout public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  if argv~items = 1 then do; self~err(io, "nohup: missing operand"); self~err(io, "Try 'nohup --help' for more information."); return 125; end
  return self~start(exec, argv, 2, io, "nohup")
