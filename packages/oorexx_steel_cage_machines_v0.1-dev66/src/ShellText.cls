/* ShellText.cls -- the text tools of the virtual shells, as GNU has them: cat, head, tail, wc, grep, sort, uniq, cut, tr, sed.
 * Architecture: Tom Dyer (every command subclasses the exec class ShellCommand and says what it does in public constants).
 * Code: Claude (Opus 5.5), 2026-12-21 (the first form, in ShellCommands.cls); written again by Claude (Opus 5.6), 2027-01-01.
 * Compared with GNU coreutils 9.4, grep 3.11 and sed 4.9 in the locale C (tests/fixtures/sh_text.txt).
 * Every option is known or refused by name: until v0.1-dev61 an unknown option was passed over and the answer could be wrong.
 */
::requires "ShellCommands.cls"
::requires "ShellScript.cls"
::options digits 40

::class TextTool subclass ShellCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"

/* options: flags are single letters, valued take a value, longs "--name=letter ..." -> a Directory; the operands in ["ops"].
   An option given more than once is kept in order in ["all", letter] for the valued ones. */
::method read
  use strict arg argv, flags, valued, longs = "", digit = .false
  o = .directory~new; o["ops"] = .array~new; o["more"] = .directory~new; i = 2; ended = .false
  do while i <= argv~items
    a = argv[i]; i = i + 1
    if ended | a == "-" | a == "" | a~left(1) \== "-" then do; o["ops"]~append(a); iterate; end
    if a == "--" then do; ended = .true; iterate; end
    if a~left(2) == "--" then do
      parse var a n "=" v; k = ""
      do x over longs~makeArray(" "); parse var x ln "=" lk; if ln == n then k = lk; end
      if k == "" then self~nm(argv[1], a)
      if k == "." then iterate                                     /* known, and without effect here */
      if pos(k, valued) = 0 then do; o[k] = 1; iterate; end
      if a~pos("=") = 0 then do; if i > argv~items then self~nm(argv[1], a); v = argv[i]; i = i + 1; end
      self~given(o, k, v); iterate
    end
    if digit, datatype(a~substr(2), "W") then do; self~given(o, "n", a~substr(2)); iterate; end
    list = a~substr(2)
    do while list \== ""
      k = list~left(1); list = list~substr(2)
      if pos(k, flags) > 0 then do; o[k] = 1; iterate; end
      if pos(k, valued) = 0 then self~nm(argv[1], "-" || k)
      if list \== "" then do; v = list; list = ""; end
      else do; if i > argv~items then self~nm(argv[1], "-" || k "without a value"); v = argv[i]; i = i + 1; end
      self~given(o, k, v)
    end
  end
  return o
::method given private
  use strict arg o, k, v
  o[k] = v; if \o["more"]~hasIndex(k) then o["more"][k] = .array~new
  o["more"][k]~append(v)
::method nm
  use strict arg tool, what
  raise syntax 93.900 array("virtual shell:" tool || ": the option" what "is not modelled")

/* the texts to read -> Array of (name, text); what cannot be read is said, and st becomes 1 */
::method texts
  expose st
  use strict arg exec, io, ops, tool, silent = .false
  out = .array~new; st = 0
  if ops~items = 0 then do; out~append(.array~of("", self~allOf(io))); return out; end
  do f over ops
    if f == "-" then do; out~append(.array~of("-", self~allOf(io))); iterate; end
    n = exec~world~node(f)
    why = exec~world~whyNot(f, "r"); if n == .nil | why \== "" then do; if \silent then self~err(io, tool || self~cannot(f) || ":" why); st = 1; iterate; end
    if n["type"] == "d" then do; if \silent then self~err(io, tool || self~isFolder(f)); st = 1; iterate; end
    out~append(.array~of(f, n["data"]))
  end
  return out
::method cannot; use strict arg f; return ":" f
::method isFolder; use strict arg f; return ":" f || ": Is a directory"
::method bad; expose st; return st

/* ------------------------------------------------------------------ cat, head, tail, wc */
::class CmdCat subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "file_viewer"
::constant can "show_file=cat+FILE"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "nbsAETvetu", "", "--number=n --number-nonblank=b --squeeze-blank=s --show-all=A --show-ends=E --show-tabs=T --show-nonprinting=v")
  ins = self~texts(exec, io, o["ops"], "cat")
  ends = o~hasIndex("E") | o~hasIndex("A") | o~hasIndex("e"); tabs = o~hasIndex("T") | o~hasIndex("A") | o~hasIndex("t")
  marks = o~hasIndex("v") | o~hasIndex("A") | o~hasIndex("e") | o~hasIndex("t"); numbers = o~hasIndex("n") | o~hasIndex("b")
  if \(ends | tabs | marks | numbers | o~hasIndex("s")) then do; do x over ins; self~out(io, x[2]); end; return self~bad; end
  all = ""; do x over ins; all = all || x[2]; end
  n = 0; empty = 0; b = .mutableBuffer~new; ls = self~lines(all); last = (all~right(1) == "0a"x)
  do i = 1 to ls~items
    l = ls[i]
    if l == "" then empty = empty + 1; else empty = 0
    if o~hasIndex("s"), empty > 1 then iterate
    if numbers then if \(o~hasIndex("b") & l == "") then do; n = n + 1; b~append(n~right(max(6, n~length)) || "09"x); end
    if tabs then l = l~changeStr("09"x, "^I")
    if marks then l = self~visible(l)
    if ends, (i < ls~items | last) then l = l || "$"
    b~append(l); if i < ls~items | last then b~append("0a"x)
  end
  self~out(io, b~string)
  return self~bad
::method visible private
  use strict arg t
  out = .mutableBuffer~new
  do c over t~makeArray("")
    d = c2d(c); p = ""; if d >= 128 then do; p = "M-"; d = d - 128; end
    select
      when d = 9, p == "" then out~append(c)
      when d < 32 then out~append(p || "^" || d2c(d + 64))
      when d = 127 then out~append(p || "^?")
      otherwise out~append(p || d2c(d))
    end
  end
  return out~string

::class CmdLess subclass CmdCat public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "file_viewer"
::constant can "inspect_file=less+FILE"

::class CmdHead subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "file_viewer"
::constant can "first_lines=head+-n+N+FILE first_bytes=head+-c+N+FILE"
::method tool; return "head"
::method cannot; use strict arg f; return ": cannot open '" || f || "' for reading"
::method isFolder; use strict arg f; return ": error reading '" || f || "': Is a directory"
::method run
  use strict arg exec, argv, io
  tool = self~tool; flags = "qv"; if tool == "tail" then flags = "qvfF"
  o = self~read(argv, flags, "nc", "--lines=n --bytes=c --quiet=q --silent=q --verbose=v --follow=f", .true)
  cur = io~at("cursor"); before = 0; if cur \== .nil then before = cur~used
  unit = "n"; v = 10
  do k over .array~of("n", "c"); if o~hasIndex(k) then do; unit = k; v = o[k]; end; end
  sign = ""; if pos(v~left(1), "+-") > 0 then do; sign = v~left(1); v = v~substr(2); end
  size = self~amount(v)
  if size == "" then do; what = "lines"; if unit == "c" then what = "bytes"; self~err(io, tool || ": invalid number of" what || ": '" || sign || v || "'"); return 1; end
  ins = self~texts(exec, io, o["ops"], tool); titles = o~hasIndex("v") | (o["ops"]~items > 1 & \o~hasIndex("q")); first = .true
  do x over ins
    if titles then do
      name = x[1]; if name == "" | name == "-" then name = "standard input"
      t = "==>" name "<==" || "0a"x; if \first then t = "0a"x || t
      self~out(io, t); first = .false
    end
    s = self~part(x[2], unit, sign, size); self~out(io, s)
    if tool == "head", (x[1] == "-" | x[1] == ""), cur \== .nil then if cur~file then cur~used = before + s~length      /* of a file head leaves the rest for the next program */
  end
  return self~bad
::method amount
  use strict arg v
  k = v~verify("0123456789"); if k = 0 then return v
  if k = 1 then return ""
  f = wordpos(v~substr(k), "b kB K KiB MB M MiB"); if f = 0 then return ""
  return v~left(k - 1) * word("512 1000 1024 1024 1000000 1048576 1048576", f)
/* the place behind the nth line; the whole length when there are fewer */
::method behind
  use strict arg t, n
  at = 0
  do n
    k = t~pos("0a"x, at + 1); if k = 0 then return t~length
    at = k
  end
  return at
::method count
  use strict arg t
  n = t~countStr("0a"x); if t \== "", t~right(1) \== "0a"x then n = n + 1
  return n
::method part
  use strict arg t, unit, sign, n
  if unit == "c" then do; if sign == "-" then return t~left(max(0, t~length - n)); return t~left(min(n, t~length)); end
  if sign == "-" then n = max(0, self~count(t) - n)
  return t~left(self~behind(t, n))

::class CmdTail subclass CmdHead public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant can "last_lines=tail+-n+N+FILE last_bytes=tail+-c+N+FILE follow_file=tail+-f+FILE"
::method tool; return "tail"
::method part
  use strict arg t, unit, sign, n
  if unit == "c" then do; if sign == "+" then return t~substr(max(1, n)); return t~right(min(n, t~length)); end
  if sign == "+" then return t~substr(self~behind(t, max(0, n - 1)) + 1)
  return t~substr(self~behind(t, max(0, self~count(t) - n)) + 1)

::class CmdWc subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "count_lines=wc+-l+FILE count_bytes=wc+-c+FILE count_words=wc+-w+FILE"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "lwcmL", "", "--lines=l --words=w --bytes=c --chars=m --max-line-length=L")
  ins = self~texts(exec, io, o["ops"], "wc")
  want = ""; do k over .array~of("l", "w", "m", "c", "L"); if o~hasIndex(k) then want = want k; end
  if want == "" then want = "l w c"
  rows = .array~new; sum = .array~of(0, 0, 0, 0, 0); sizes = 0
  do x over ins
    d = x[2]; long = 0
    if o~hasIndex("L") then do l over self~lines(d); w = 0; do c over l~makeArray(""); if c == "09"x then w = w + 8 - w // 8; else if c >> "1f"x then w = w + 1; end; long = max(long, w); end
    r = .array~of(d~countStr("0a"x), d~translate("     ", "0a090b0c0d"x)~words, exec~world~charCount(d), d~length, long)
    do j = 1 to 4; sum[j] = sum[j] + r[j]; end; sum[5] = max(sum[5], long); sizes = sizes + d~length
    r[6] = x[1]; rows~append(r)
  end
  if o["ops"]~items > 1 then do; sum[6] = "total"; rows~append(sum); end
  /* the width: 1 for one number of one text; the digits of all bytes of the files; 7 when one of them is standard input */
  width = 1
  if want~words > 1 | o["ops"]~items > 1 then do
    width = sizes~length; file = .false; if io~at("cursor") \== .nil then file = io["cursor"]~file
    if (o["ops"]~items = 0 & \file) | o["ops"]~hasItem("-") then width = max(7, width)
  end
  do r over rows
    t = ""; do k over want~makeArray(" "); if k == "" then iterate; v = r[wordpos(k, "l w m c L")]; t = t v~right(max(width, v~length)); end
    t = t~substr(2); if r[6] \== "" then t = t r[6]
    self~out(io, t || "0a"x)
  end
  return self~bad

/* ------------------------------------------------------------------ grep */
::class CmdGrep subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "match_lines=grep+ARG+FILE match_literal=grep+-F+--+ARG+FILE count_matches=grep+-c+ARG+FILE number_matches=grep+-n+ARG+FILE invert_match=grep+-v+ARG+FILE quiet_match=grep+-q+ARG"
::method run
  expose pats fixed ere icase word whole
  use strict arg exec, argv, io
  w = exec~world
  o = self~read(argv, "EFGivxwclLnhHoqsrRaI", "efmABC", "--regexp=e --file=f --max-count=m --after-context=A --before-context=B --context=C --color=. --colour=. --extended-regexp=E --fixed-strings=F --ignore-case=i --invert-match=v --line-regexp=x --word-regexp=w --count=c --files-with-matches=l --files-without-match=L --line-number=n --no-filename=h --with-filename=H --only-matching=o --quiet=q --silent=q --no-messages=s --recursive=r --include=+ --exclude=~")
  do k over .array~of("+", "~"); if o~hasIndex(k) then self~nm("grep", "--include and --exclude"); end
  ops = o["ops"]; list = .array~new
  if o["more"]~hasIndex("e") then do p over o["more"]["e"]; list~appendAll(p~makeArray("0a"x)); if p == "" then list~append(""); end
  if o["more"]~hasIndex("f") then do f over o["more"]["f"]
    n = w~node(f); why = w~whyNot(f, "r"); if why \== "" then do; self~err(io, "grep:" f || ":" why); return 2; end
    list~appendAll(self~lines(n["data"]))
  end
  if \o["more"]~hasIndex("e"), \o["more"]~hasIndex("f") then do
    if ops~items = 0 then do; self~err(io, "Usage: grep [OPTION]... PATTERNS [FILE]..." || "0a"x || "Try 'grep --help' for more information."); return 2; end
    p = ops[1]; ops~delete(1); list~appendAll(p~makeArray("0a"x)); if p == "" then list~append("")
  end
  pats = list; fixed = o~hasIndex("F"); ere = o~hasIndex("E"); icase = o~hasIndex("i"); word = o~hasIndex("w"); whole = o~hasIndex("x")
  deep = o~hasIndex("r") | o~hasIndex("R"); st2 = 0
  signal on syntax name wrong
  do p over pats; if \fixed then ignore = .ShellRex~for(p, ere, icase); end
  if deep then do
    if ops~items = 0 then do; ops~append("."); bare = .true; end; else bare = .false
    files = .array~new
    do f over ops; self~below(w, f, files, bare); end
    ops = files
  end
  ins = self~texts(exec, io, ops, "grep", o~hasIndex("s")); if self~bad \= 0 then st2 = 2
  if deep, ops~items = 0 then ins = .array~new
  many = (ops~items > 1 | deep) & \o~hasIndex("h") | o~hasIndex("H")
  after = 0; prior = 0
  if o~hasIndex("C") then do; after = o["C"]; prior = o["C"]; end
  if o~hasIndex("A") then after = o["A"]; if o~hasIndex("B") then prior = o["B"]
  context = after + prior > 0; limit = -1; if o~hasIndex("m") then limit = o["m"]
  any = .false; apart = .false
  do x over ins
    name = x[1]; if name == "" | name == "-" then name = "(standard input)"
    ls = self~lines(x[2]); count = 0; shown = 0; left = 0
    do i = 1 to ls~items
      if limit >= 0, count >= limit, left = 0 then leave
      hit = .nil; if limit < 0 | count < limit then hit = self~look(ls[i], 1)
      ok = (hit \== .nil); if o~hasIndex("v") then ok = \ok
      if limit >= 0, count >= limit then ok = .false
      if \ok then do
        if left > 0 then do; left = left - 1; shown = i; if \(o~hasIndex("c") | o~hasIndex("l") | o~hasIndex("L") | o~hasIndex("q") | o~hasIndex("o")) then self~show(io, many, name, o~hasIndex("n"), i, "-", ls[i]); end
        iterate
      end
      count = count + 1; any = .true
      if o~hasIndex("q") then return 0
      if o~hasIndex("l") | o~hasIndex("L") then leave
      if o~hasIndex("c") then iterate
      if context then do
        from = max(shown + 1, i - prior)
        if apart, from > shown + 1 | shown = 0 then self~out(io, "--" || "0a"x)
        do j = from to i - 1; if \o~hasIndex("o") then self~show(io, many, name, o~hasIndex("n"), j, "-", ls[j]); end
      end
      if o~hasIndex("o") then do
        if \o~hasIndex("v") then do while hit \== .nil
          if hit[2] > hit[1] then self~show(io, many, name, o~hasIndex("n"), i, ":", ls[i]~substr(hit[1], hit[2] - hit[1]))
          at = max(hit[2], hit[1] + 1); if at > ls[i]~length then leave
          hit = self~look(ls[i], at)
        end
      end
      else self~show(io, many, name, o~hasIndex("n"), i, ":", ls[i])
      shown = i; left = after; apart = .true
    end
    if o~hasIndex("c"), \(o~hasIndex("l") | o~hasIndex("L")) then do; t = count; if many then t = name || ":" || t; self~out(io, t || "0a"x); end
    if o~hasIndex("l"), count > 0 then self~out(io, name || "0a"x)
    if o~hasIndex("L"), count = 0 then self~out(io, name || "0a"x)
  end
  if st2 = 2, \(any & o~hasIndex("q")) then return 2
  if any then return 0
  return 1
wrong:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if \said~abbrev("REGEX:") then raise propagate
  self~err(io, "grep:" said~substr(7))
  return 2
::method show private
  use strict arg io, many, name, numbered, n, mark, text
  t = ""; if many then t = name || mark; if numbered then t = t || n || mark
  self~out(io, t || text || "0a"x)
/* the files below a folder, in the order of their names */
::method below private
  use strict arg w, f, files, bare
  n = w~node(f); if n == .nil then do; files~append(f); return; end
  if n["type"] \== "d" then do; files~append(f); return; end
  if w~whyNot(f, "r") \== "" then do; files~append(f); return; end                 /* a folder that is closed is said as a file would be */
  do c over w~children(f)~sort
    p = f~strip("T", "/") || "/" || c; if bare then p = p~substr(3)
    self~below(w, p, files, .false)
  end
/* the first place in a line where one of the patterns fits; of those the leftmost, and then the longest */
::method look private
  expose pats fixed ere icase word whole
  use strict arg l, from
  best = .nil
  do p over pats
    at = from
    do forever
      if fixed then do
        if icase then k = l~lower~pos(p~lower, at); else k = l~pos(p, at)
        if p == "" then k = at
        if k = 0 then h = .nil; else h = .array~of(k, k + p~length)
      end
      else h = .ShellRex~for(p, ere, icase)~find(l, at)
      if h == .nil then leave
      if whole then do
        if h[1] = 1, h[2] = l~length + 1 then leave
        if fixed then do; h = .nil; leave; end
        if ere then q = "^(" || p || ")$"; else q = "^\(" || p || "\)$"
        h = .ShellRex~for(q, ere, icase)~find(l); leave
      end
      if \word then leave
      if \self~letter(l, h[1] - 1), \self~letter(l, h[2]) then leave
      at = h[1] + 1; if at > l~length then do; h = .nil; leave; end
    end
    if h == .nil then iterate
    if best == .nil then best = h
    else if h[1] < best[1] | (h[1] = best[1] & h[2] > best[2]) then best = h
  end
  return best
::method letter private
  use strict arg l, k
  if k < 1 | k > l~length then return .false
  c = l~subChar(k); return datatype(c, "A") | c == "_"

/* ------------------------------------------------------------------ sort */
::class CmdSort subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "sort_lines=sort+FILE sort_numeric=sort+-n+FILE sort_reverse=sort+-r+FILE sort_unique=sort+-u+FILE"
::method cannot; use strict arg f; return ": cannot read:" f
::method isFolder; use strict arg f; return ": read failed:" f || ": Is a directory"
::method run
  expose keys sep stable uniq reverse
  use strict arg exec, argv, io
  o = self~read(argv, "bdfghinrsucCV", "tko", "--numeric-sort=n --reverse=r --unique=u --ignore-case=f --field-separator=t --key=k --output=o --stable=s --check=c --human-numeric-sort=h --version-sort=V --general-numeric-sort=g --ignore-leading-blanks=b --dictionary-order=d")
  loc = exec~world~env~at("LC_ALL")
  if loc \== .nil then if loc \== "", wordpos(loc~upper, "C POSIX C.UTF-8 C.UTF8") = 0 then raise syntax 93.900 array("virtual shell: sort in the locale" loc "is not modelled")
  if o~hasIndex("i") then self~nm("sort", "-i")
  sep = ""; if o~hasIndex("t") then do; sep = o["t"]; if sep == "\0" then self~nm("sort", "-t '\0'"); if sep~length \= 1 then do; self~err(io, "sort: multi-character tab '" || sep || "'"); return 2; end; end
  stable = o~hasIndex("s"); uniq = o~hasIndex("u"); reverse = o~hasIndex("r")
  global = ""; do k over .array~of("b", "d", "f", "g", "h", "n", "r", "V"); if o~hasIndex(k) then global = global || k; end
  keys = .array~new
  if o["more"]~hasIndex("k") then do spec over o["more"]["k"]
    parse var spec a "," b; ka = self~place(a); if b == "" then kb = .array~of(0, 0, ""); else kb = self~place(b)
    if ka == .nil | kb == .nil then do; self~err(io, "sort: invalid number at field start: invalid count at start of '" || spec || "'"); return 2; end
    how = ka[3] || kb[3]; if how == "" then how = global
    if how~verify("bdfghnrV") > 0 then self~nm("sort", "-k" spec)
    keys~append(.array~of(ka[1], max(1, ka[2]), kb[1], kb[2], how, ka[3]~pos("b") > 0 | (ka[3] || kb[3] == "" & global~pos("b") > 0), kb[3]~pos("b") > 0 | (ka[3] || kb[3] == "" & global~pos("b") > 0)))
  end
  if keys~items = 0 then keys~append(.array~of(1, 1, 0, 0, global, global~pos("b") > 0, .false))
  ins = self~texts(exec, io, o["ops"], "sort"); if self~bad \= 0 then return 2
  list = .array~new
  do x over ins; do l over self~lines(x[2])
    v = .array~of(l); do k over keys; v~append(self~keyOf(l, k)); end; list~append(v)
  end; end
  if o~hasIndex("c") | o~hasIndex("C") then do
    do i = 2 to list~items
      c = self~compare(list[i - 1], list[i]); if c > 0 | (uniq & c = 0) then do
        name = ins[1][1]; if name == "" then name = "-"
        if \o~hasIndex("C") then self~err(io, "sort:" name || ":" || i || ": disorder:" list[i][1]); return 1
      end
    end
    return 0
  end
  list = self~merge(list); b = .mutableBuffer~new; last = .nil
  do v over list
    if uniq, last \== .nil then if self~compare(last, v) = 0 then iterate
    b~append(v[1] || "0a"x); last = v
  end
  if o~hasIndex("o") then do; s = exec~openFile(o["o"], .false); if s~isA(.String) then do; self~err(io, "sort: open failed:" s); return 2; end; s~write(b~string); return 0; end
  self~out(io, b~string)
  return 0
::method place private                     /* "2.3nr" -> field, letter, options */
  use strict arg t
  k = t~verify("0123456789"); if k = 1 then return .nil
  if k = 0 then return .array~of(t + 0, 0, "")
  f = t~left(k - 1) + 0; r = t~substr(k); c = 0
  if r~left(1) == "." then do; r = r~substr(2); k = r~verify("0123456789"); if k = 1 then return .nil; if k = 0 then do; c = r; r = ""; end; else do; c = r~left(k - 1); r = r~substr(k); end; end
  if f = 0 then return .nil
  return .array~of(f, c + 0, r)
::method fieldsOf private                  /* -> Array of (start, behind the end) */
  expose sep
  use strict arg l
  out = .array~new; n = l~length
  if sep \== "" then do
    at = 1
    do forever; k = l~pos(sep, at); if k = 0 then leave; out~append(.array~of(at, k)); at = k + 1; end
    out~append(.array~of(at, n + 1)); return out
  end
  at = 1                                   /* a field begins with the blanks before it */
  do while at <= n
    k = at; do while k <= n, pos(l~subChar(k), "2009"x) > 0; k = k + 1; end
    do while k <= n, pos(l~subChar(k), "2009"x) = 0; k = k + 1; end
    out~append(.array~of(at, k)); at = k
  end
  return out
::method keyOf private
  use strict arg l, k
  if k[1] = 1, k[2] = 1, k[3] = 0 then t = l
  else do
    f = self~fieldsOf(l); n = l~length
    if k[1] > f~items then a = n + 1
    else do; a = f[k[1]][1]; if k[6] then do while a <= n, pos(l~subChar(a), "2009"x) > 0; a = a + 1; end; a = min(a + k[2] - 1, n + 1); end
    if k[3] = 0 | k[3] > f~items then e = n + 1
    else if k[4] = 0 then e = f[k[3]][2]
    else do; e = f[k[3]][1]; if k[7] then do while e <= n, pos(l~subChar(e), "2009"x) > 0; e = e + 1; end; e = min(e + k[4], n + 1); end
    if e <= a then t = ""; else t = l~substr(a, e - a)
  end
  how = k[5]
  if how~pos("b") > 0 then t = t~strip("L", " ")~strip("L", "09"x)
  select
    when how~pos("n") > 0 then return .CmdSort~leadNum(t)
    when how~pos("g") > 0 then do; h = .ShellRex~for("^[ 	]*[-+]?([0-9]+\.?[0-9]*|\.[0-9]+)([eE][-+]?[0-9]+)?")~find(t); if h == .nil then return -1e100; return t~left(h[2] - 1)~strip + 0; end
    when how~pos("h") > 0 then do
      v = .CmdSort~leadNum(t); h = .ShellRex~for("^ *-?[0-9.]*[KMGTPEkR]")~find(t); u = 0; if h \== .nil then u = pos(t~subChar(h[2] - 1)~upper, "KMGTPE")
      if v = 0 then return 0; return sign(v) * (u + 1) * 1e40 + v
    end
    otherwise nop
  end
  if how~pos("d") > 0 then do; s = ""; do c over t~makeArray(""); if datatype(c, "A") | c == " " | c == "09"x then s = s || c; end; t = s; end
  if how~pos("f") > 0 then t = t~upper
  return t
::method leadNum class
  use strict arg s
  t = s~strip("L")~strip("L", "09"x); h = .ShellRex~for("^-?[0-9]*(\.[0-9]*)?")~find(t)
  v = t~left(h[2] - 1); if v == "" | v == "-" | v == "." | v == "-." then return 0
  return v + 0
::method compare private
  expose keys stable uniq reverse
  use strict arg a, b
  do i = 1 to keys~items
    how = keys[i][5]; x = a[i + 1]; y = b[i + 1]
    if how~pos("n") > 0 | how~pos("g") > 0 | how~pos("h") > 0 then c = (x > y) - (x < y)
    else if how~pos("V") > 0 then c = self~versions(x, y)
    else c = (x >> y) - (x << y)
    if c \= 0 then do; if how~pos("r") > 0 then return -c; return c; end
  end
  if stable | uniq then return 0
  c = (a[1] >> b[1]) - (a[1] << b[1]); if reverse then return -c
  return c
::method versions private                  /* a1.9 before a1.10 */
  use strict arg a, b
  do while a \== "" | b \== ""
    k = a~verify("0123456789", "M"); if k = 0 then k = a~length + 1; m = b~verify("0123456789", "M"); if m = 0 then m = b~length + 1
    x = a~left(k - 1); y = b~left(m - 1); if x \== y then return (x >> y) - (x << y)
    a = a~substr(k); b = b~substr(m)
    k = a~verify("0123456789"); if k = 0 then k = a~length + 1; m = b~verify("0123456789"); if m = 0 then m = b~length + 1
    x = a~left(k - 1); y = b~left(m - 1); if x == "" then x = -1; if y == "" then y = -1
    if x \= y then return (x > y) - (x < y)
    a = a~substr(k); b = b~substr(m)
  end
  return 0
::method merge private                     /* stable */
  use strict arg l
  n = l~items; if n < 2 then return l
  m = n % 2; a = self~merge(l~section(1, m)); b = self~merge(l~section(m + 1)); out = .array~new(n); i = 1; j = 1; p = a~items; q = b~items
  do while i <= p, j <= q
    if self~compare(a[i], b[j]) <= 0 then do; out~append(a[i]); i = i + 1; end; else do; out~append(b[j]); j = j + 1; end
  end
  do i = i to p; out~append(a[i]); end; do j = j to q; out~append(b[j]); end
  return out

/* ------------------------------------------------------------------ uniq, cut, tr */
::class CmdUniq subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "drop_adjacent_duplicates=uniq+FILE count_adjacent=uniq+-c+FILE"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "cduiD", "fsw", "--count=c --repeated=d --unique=u --ignore-case=i --skip-fields=f --skip-chars=s --check-chars=w")
  ops = o["ops"]; ins = self~texts(exec, io, ops~section(1, min(1, ops~items)), "uniq"); if self~bad \= 0 then return 1
  groups = .array~new
  do l over self~lines(ins[1][2])
    k = l
    if o~hasIndex("f") then do o["f"]; j = k~verify("2009"x); if j = 0 then do; k = ""; leave; end; k = k~substr(j); j = k~verify("2009"x, "M"); if j = 0 then do; k = ""; leave; end; k = k~substr(j); end
    if o~hasIndex("s") then k = k~substr(o["s"] + 1)
    if o~hasIndex("w") then k = k~left(min(o["w"], k~length))
    if o~hasIndex("i") then k = k~lower
    if groups~items > 0 then if groups[groups~items][1] == k then do; groups[groups~items][2] = groups[groups~items][2] + 1; groups[groups~items][4]~append(l); iterate; end
    groups~append(.array~of(k, 1, l, .array~of(l)))
  end
  b = .mutableBuffer~new
  do g over groups
    if (o~hasIndex("d") | o~hasIndex("D")), g[2] = 1 then iterate
    if o~hasIndex("u"), g[2] > 1 then iterate
    if o~hasIndex("D") then do; do l over g[4]; b~append(l || "0a"x); end; iterate; end
    if o~hasIndex("c") then b~append(g[2]~right(max(7, g[2]~length)) || " ")
    b~append(g[3] || "0a"x)
  end
  if ops~items > 1 then if ops[2] \== "-" then do; s = exec~openFile(ops[2], .false); if s~isA(.String) then do; self~err(io, "uniq:" s); return 1; end; s~write(b~string); return 0; end
  self~out(io, b~string)
  return 0

::class CmdCut subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "cut_field=cut+-d+ARG+-f+N"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "sn!", "dfcbO", "--delimiter=d --fields=f --characters=c --bytes=b --only-delimited=s --complement=! --output-delimiter=O")
  kinds = o~hasIndex("f") + o~hasIndex("c") + o~hasIndex("b"); help = "0a"x || "Try 'cut --help' for more information."
  if kinds = 0 then do; self~err(io, "cut: you must specify a list of bytes, characters, or fields" || help); return 1; end
  if kinds > 1 then do; self~err(io, "cut: only one list may be specified" || help); return 1; end
  by = "f"; if o~hasIndex("c") then by = "c"; if o~hasIndex("b") then by = "b"
  ranges = .array~new
  do part over o[by]~translate(",", " ")~makeArray(",")
    what = "byte/character"; if by == "f" then what = "field"
    parse var part lo "-" hi; if part~pos("-") = 0 then hi = lo; else do; if lo == "" then lo = 1; if hi == "" then hi = 1e15; if part == "-" then lo = "x"; end
    if \datatype(lo, "W") | \datatype(hi, "N") then do; self~err(io, "cut: invalid" what "value '" || part || "'" || help); return 1; end
    if lo = 0 then do; w = "fields"; if by \== "f" then w = "byte/character positions"; self~err(io, "cut:" w "are numbered from 1" || help); return 1; end
    if hi < lo then do; self~err(io, "cut: invalid decreasing range" || help); return 1; end
    ranges~append(.array~of(lo, hi))
  end
  d = "09"x; if o~hasIndex("d") then do; d = o["d"]; if d == "" then d = "00"x; if d~length > 1 then do; self~err(io, "cut: the delimiter must be a single character" || help); return 1; end; end
  /* ranges that overlap are one */
  again = .true
  do while again
    again = .false
    do a = 1 to ranges~items; do z = a + 1 to ranges~items
      if ranges[z][1] <= ranges[a][2], ranges[a][1] <= ranges[z][2] then do; ranges[a] = .array~of(min(ranges[a][1], ranges[z][1]), max(ranges[a][2], ranges[z][2])); ranges~delete(z); again = .true; leave a; end
    end; end
  end
  glue = d; if by \== "f" then glue = ""; if o~hasIndex("O") then glue = o["O"]
  ins = self~texts(exec, io, o["ops"], "cut"); b = .mutableBuffer~new; flip = o~hasIndex("!")
  do x over ins; do l over self~lines(x[2])
    if by == "f" then do
      if l~pos(d) = 0 then do; if \o~hasIndex("s") then b~append(l || "0a"x); iterate; end
      items = .array~new; at = 1; do forever; k = l~pos(d, at); if k = 0 then leave; items~append(l~substr(at, k - at)); at = k + 1; end; items~append(l~substr(at))
    end
    else items = l~makeArray("")
    first = .true; before = 0
    do i = 1 to items~items
      hit = .false; which = 0; do q = 1 to ranges~items; r = ranges[q]; if i >= r[1], i <= r[2] then do; hit = .true; which = q; end; end
      if flip then do; hit = \hit; if hit then which = -1; end
      if \hit then do; before = 0; iterate; end
      if \first, by == "f" | before \= which then b~append(glue)
      b~append(items[i]); first = .false; before = which
    end
    b~append("0a"x)
  end; end
  self~out(io, b~string)
  return self~bad

::class CmdTr subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  o = self~read(argv, "dscCt", "", "--delete=d --squeeze-repeats=s --complement=c --truncate-set1=t")
  ops = o["ops"]; del = o~hasIndex("d"); sq = o~hasIndex("s"); help = "0a"x || "Try 'tr --help' for more information."
  if ops~items = 0 then do; self~err(io, "tr: missing operand" || help); return 1; end
  if ops~items = 1, \del, \sq then do; self~err(io, "tr: missing operand after '" || ops[1] || "'" || "0a"x || "Two strings must be given when translating." || help); return 1; end
  if ops~items = 1, del, sq then do; self~err(io, "tr: missing operand after '" || ops[1] || "'" || "0a"x || "Two strings must be given when both deleting and squeezing repeats." || help); return 1; end
  if ops~items > 2 | (ops~items = 2 & del & \sq) then do; self~err(io, "tr: extra operand '" || ops[ops~items] || "'" || help); return 1; end
  signal on syntax name wrong
  s1 = .CmdTr~expand(ops[1]); s2 = ""; if ops~items > 1 then s2 = .CmdTr~expand(ops[2], s1~length)
  if o~hasIndex("c") | o~hasIndex("C") then do; t = ""; do c over xrange()~makeArray(""); if s1~pos(c) = 0 then t = t || c; end; s1 = t; if ops~items > 1, \del, s2~length < s1~length, s2 \== "" then s2 = s2 || copies(s2~right(1), s1~length - s2~length); end
  signal off syntax
  data = self~allOf(io)
  if del then do; data = self~without(data, s1); if sq then data = self~squeezed(data, s2); self~out(io, data); return 0; end
  if ops~items = 1 then do; self~out(io, self~squeezed(data, s1)); return 0; end
  if s2 == "" then do; self~err(io, "tr: when not truncating set1, string2 must be non-empty"); return 1; end
  if o~hasIndex("t") then s1 = s1~left(min(s1~length, s2~length))
  if s2~length < s1~length then s2 = s2 || copies(s2~right(1), s1~length - s2~length)
  /* a letter twice in the first set: the last one counts, and translate takes the first */
  a = ""; z = ""; do i = s1~length to 1 by -1; c = s1~subChar(i); if a~pos(c) = 0 then do; a = a || c; z = z || s2~subChar(i); end; end
  data = data~translate(z, a); if sq then data = self~squeezed(data, s2)
  self~out(io, data)
  return 0
wrong:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if \said~abbrev("TR:") then raise propagate
  self~err(io, "tr:" said~substr(4))
  return 1
::method without private
  use strict arg t, set
  b = .mutableBuffer~new; at = 1
  do forever
    k = t~verify(set, "M", at); if k = 0 then leave
    b~append(t~substr(at, k - at)); at = k + 1
  end
  b~append(t~substr(at))
  return b~string
::method squeezed private
  use strict arg t, set
  b = .mutableBuffer~new; last = ""
  do c over t~makeArray(""); if c == last, set~pos(c) > 0 then iterate; b~append(c); last = c; end
  return b~string
::method expand class
  use strict arg s, width = 0
  out = ""; i = 1; n = s~length; fill = .nil
  do while i <= n
    if s~substr(i, 2) == "[:" then do
      e = s~pos(":]", i + 2)
      if e > 0 then do
        name = s~substr(i + 2, e - i - 2); w = .ShellPath~lettersOf(name); if w == .nil then raise syntax 93.900 array("TR:invalid character class '" || name || "'")
        if name == "space" then w = "090a0b0c0d20"x; if name == "alpha" then w = xrange("A", "Z") || xrange("a", "z"); if name == "alnum" then w = "0123456789" || xrange("A", "Z") || xrange("a", "z")
        out = out || w; i = e + 2; iterate
      end
    end
    if s~subChar(i) == "[", s~subChar(i + 2) == "*" then do                  /* [x*] and [x*3] */
      e = s~pos("]", i + 3)
      if e > 0 then do; m = s~substr(i + 3, e - i - 3); if m == "" then do; fill = .array~of(out~length, s~subChar(i + 1)); i = e + 1; iterate; end; if datatype(m, "W") then do; out = out || copies(s~subChar(i + 1), m); i = e + 1; iterate; end; end
    end
    c = self~one(s, i); i = c[2]
    if s~subChar(i) == "-", i < n then do
      d = self~one(s, i + 1)
      if d[1] << c[1] then raise syntax 93.900 array("TR:range-endpoints of '" || c[1] || "-" || d[1] || "' are in reverse collating sequence order")
      out = out || xrange(c[1], d[1]); i = d[2]; iterate
    end
    out = out || c[1]
  end
  if fill \== .nil then out = out~left(fill[1]) || copies(fill[2], max(0, width - out~length)) || out~substr(fill[1] + 1)
  return out
::method one class private                 /* a letter, or \n and its like -> (letter, the next place) */
  use strict arg s, i
  c = s~subChar(i); if c \== "\" | i = s~length then return .array~of(c, i + 1)
  d = s~subChar(i + 1); k = pos(d, "abfnrtv\"); if k > 0 then return .array~of("07080c0a0d090b5c"x~subChar(k), i + 2)
  if pos(d, "01234567") = 0 then return .array~of(d, i + 2)
  v = 0; j = i + 1; do while j <= i + 3, j <= s~length, pos(s~subChar(j), "01234567") > 0; v = v * 8 + s~subChar(j); j = j + 1; end
  return .array~of(d2c(v // 256), j)

/* ------------------------------------------------------------------ sed */
/* Not modelled, and said: the commands e, l and W, the flags e and M of s, and what only other seds have. */
::class CmdSed subclass TextTool public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "print_line_n=sed+-n+'Np'+FILE edit_in_place=sed+-i+'s/ARG/ARG2/g'+FILE"
::method cannot; use strict arg f; return ": can't read" f
::method isFolder; use strict arg f; return ": couldn't edit" f || ": not a regular file"
::method run
  expose s i n ere cmds exec io outs
  use strict arg exec, argv, io
  w = exec~world; place = .nil; mine = .array~of("sed")
  do k = 2 to argv~items                                        /* -i, -i.bak: its value stands at it only */
    a = argv[k]
    if a == "--in-place" | a~abbrev("--in-place=") then do; place = a~substr(12); iterate; end
    if a~left(1) == "-", a~left(2) \== "--", a~pos("i") > 0, a~substr(2)~verify("nErsuz") = a~pos("i") - 1 then do; place = a~substr(a~pos("i") + 1); a = a~left(a~pos("i") - 1); if a == "-" then iterate; end
    mine~append(a)
  end
  o = self~read(mine, "nErsu", "ef", "--quiet=n --silent=n --expression=e --file=f --regexp-extended=E --separate=s --unbuffered=u")
  ops = o["ops"]; ere = o~hasIndex("E") | o~hasIndex("r"); text = ""
  if o["more"]~hasIndex("e") | o["more"]~hasIndex("f") then do
    /* in the order in which they stand */
    ne = 0; nf = 0; seen = .false; k = 2
    do k = 2 to mine~items
      a = mine[k]; if a~left(1) \== "-" | a == "-" then iterate
      if a~left(2) == "--" then do; kind = ""; if a~abbrev("--exp") then kind = "e"; if a~abbrev("--file") then kind = "f"; if kind \== "", a~pos("=") = 0 then k = k + 1; end
      else do; p = a~verify("ef", "M"); kind = ""; if p > 0 then do; kind = a~subChar(p); if p = a~length then k = k + 1; end; end
      if kind == "e" then do; ne = ne + 1; t = o["more"]["e"][ne]; end
      else if kind == "f" then do; nf = nf + 1; f = o["more"]["f"][nf]; x = w~node(f); why = w~whyNot(f, "r"); if why \== "" then do; self~err(io, "sed: couldn't open file" f || ":" why); return 1; end; t = x["data"]~strip("T", "0a"x); end
      else iterate
      if seen then text = text || "0a"x; text = text || t; seen = .true
    end
  end
  else do
    if ops~items = 0 then do; self~err(io, "Usage: sed [OPTION]... {script-only-if-no-other-script} [input-file]..."); return 1; end
    text = ops[1]; ops~delete(1)
  end
  if text~left(3) == "#n" || "0a"x | text == "#n" then o["n"] = 1
  signal on syntax name wrong
  s = text; i = 1; n = s~length; cmds = .array~new; outs = .directory~new
  self~parse
  signal off syntax
  signal on syntax name wrongRun
  ins = self~texts(exec, io, ops, "sed"); st = self~bad * 2
  if place == .nil, \o~hasIndex("s") then do
    r = self~edit(ins, o~hasIndex("n"), io[1]); if r \= 0 then st = r
  end
  else do x over ins
    if place == .nil then sink = io[1]; else sink = io[1]~class~new("pipe", "sed", w)
    if place \== .nil, x[1] \== "" then if w~whyNot(.ShellPath~parentOf(w~abs(x[1])) || "/sedXXXXXX", "c") \== "" then do; self~err(io, "sed: couldn't open temporary file" .ShellPath~parentOf(x[1]) || "/sedXXXXXX: Permission denied"); return 4; end
    r = self~edit(.array~of(x), o~hasIndex("n"), sink); if r \= 0 then st = r
    if place \== .nil, x[1] \== "" then do
      if place \== "" then do; to = x[1] || place; if place~pos("*") > 0 then to = place~changeStr("*", x[1]); ignore = w~file(w~abs(to), x[2]); end
      w~node(x[1])["data"] = sink~buf~string
      d = .directory~new; d["class"] = "modify"; d["path"] = w~abs(x[1]); w~effect("file", d)
    end
    if r \= 0 then leave
  end
  return st
wrong:
wrongRun:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if said~abbrev("REGEX:") then said = "SED:-e expression #1, char" min(i - 1, n) || ":" said~substr(7)
  if said~abbrev("SED4:") then do; self~err(io, "sed:" said~substr(6)); return 4; end
  if \said~abbrev("SED:") then raise propagate
  self~err(io, "sed:" said~substr(5))
  return 1

/* ---- the script -> cmds: Array of Directories */
::method fail private
  expose i n
  use strict arg why
  raise syntax 93.900 array("SED:-e expression #1, char" min(i, n) || ":" why)
::method unmodelled private
  use strict arg what
  raise syntax 93.900 array("virtual shell: sed:" what "is not modelled")
::method blanks private
  expose s i n
  do while i <= n, pos(s~subChar(i), "2009"x) > 0; i = i + 1; end
::method parse private
  expose s i n cmds labels
  labels = .directory~new; open = .array~new
  do forever
    do while i <= n, pos(s~subChar(i), "20090a3b"x) > 0; i = i + 1; end
    if i > n then leave
    c = .directory~new; c["a"] = self~address; c["b"] = .nil; c["not"] = .false; c["on"] = .false
    if c["a"] \== .nil then do
      self~blanks
      if s~subChar(i) == "," then do; i = i + 1; self~blanks; c["b"] = self~address(.true); if c["b"] == .nil then self~fail("unexpected `,'"); self~blanks; end
    end
    self~blanks
    do while s~subChar(i) == "!"; c["not"] = .true; i = i + 1; self~blanks; end
    if i > n then self~fail("missing command")
    k = s~subChar(i); i = i + 1; c["cmd"] = k
    select
      when k == "#" then do; if c["a"] \== .nil then self~fail("comments don't accept any addresses"); self~toLine; iterate; end
      when k == "{" then do; open~append(c); cmds~append(c); iterate; end
      when k == "}" then do
        if open~items = 0 then self~fail("unexpected `}'")
        if c["a"] \== .nil then self~fail("} doesn't want any addresses")
        open[open~items]["end"] = cmds~items; open~delete(open~items); self~ends; iterate
      end
      when k == ":" then do
        if c["a"] \== .nil then self~fail(": doesn't want any addresses")
        self~blanks; l = self~toEnd("0a3b"x)~strip; if l == "" then self~fail('":" lacks a label'); labels[l] = cmds~items; iterate
      end
      when pos(k, "btT") > 0 then do; self~blanks; c["label"] = self~toEnd("0a3b7d"x)~strip; end
      when pos(k, "aic") > 0 then do
        self~blanks
        if i > n then self~fail("expected \ after `a', `c' or `i'")
        if s~subChar(i) == "\" then do                        /* a\ and the text on the next line; or a\  text, whose blanks are kept */
          i = i + 1; here = i; self~blanks; if s~subChar(i) == "0a"x then i = i + 1; else i = here
        end
        t = ""
        do while i <= n
          d = s~subChar(i)
          if d == "\" then do; t = t || s~subChar(i + 1); i = i + 2; iterate; end
          if d == "0a"x then leave
          t = t || d; i = i + 1
        end
        c["text"] = t || "0a"x
      end
      when pos(k, "rwRW") > 0 then do
        if k == "W" | k == "R" then self~unmodelled("the command" k)
        self~blanks; c["file"] = self~toEnd("0a"x); if c["file"] == "" then self~fail("missing filename in r/R/w/W commands")
        if k == "w" then self~opened(c["file"])
      end
      when k == "s" then self~substitution(c)
      when k == "y" then do
        sep = s~subChar(i); i = i + 1; a = self~until(sep, .false); b = self~until(sep, .false)
        a = self~plain(a); b = self~plain(b); if a~length \= b~length then self~fail("strings for `y' command are different lengths")
        c["from"] = a; c["to"] = b; self~ends
      end
      when k == "q" | k == "Q" then do; self~blanks; t = ""; do while datatype(s~subChar(i), "W"); t = t || s~subChar(i); i = i + 1; end; if t == "" then t = 0; c["code"] = t; self~ends; end
      when pos(k, "=dDgGhHnNpPxzF") > 0 then self~ends
      when pos(k, "el") > 0 then self~unmodelled("the command" k)
      otherwise self~fail("unknown command: `" || k || "'")
    end
    cmds~append(c)
  end
  if open~items > 0 then do; i = 0; self~fail("unmatched `{'"); end
  do c over cmds
    if c~hasIndex("label") then do; if c["label"] == "" then c["to"] = cmds~items + 1; else do; if \labels~hasIndex(c["label"]) then raise syntax 93.900 array("SED4:-e expression #1, char" n || ": can't find label for jump to `" || c["label"] || "'"); c["to"] = labels[c["label"]] + 1; end; end
  end
::method toLine private
  expose s i n
  do while i <= n, s~subChar(i) \== "0a"x; i = i + 1; end
::method toEnd private
  expose s i n
  use strict arg stops
  k = i; do while k <= n, pos(s~subChar(k), stops) = 0; k = k + 1; end
  t = s~substr(i, k - i); i = k
  return t
::method ends private                      /* after a command: blanks, then ; } # or a new line */
  expose s i n
  self~blanks
  if i > n | pos(s~subChar(i), "0a3b7d23"x) > 0 then return
  self~fail("extra characters after command")
::method opened private
  expose exec io outs
  use strict arg f
  if f == "/dev/stdout" then do; outs[f] = io[1]; return; end
  if f == "/dev/stderr" then do; outs[f] = io[2]; return; end
  if outs~hasIndex(f) then return
  x = exec~openFile(f, .false); if x~isA(.String) then raise syntax 93.900 array("SED4:couldn't open file" x)
  outs[f] = x

/* -> Array(kind, value ...) or .nil: line N | last | re REX | step FIRST STEP | plus N | multiple N */
::method address private
  expose s i n ere
  use strict arg second = .false
  c = s~subChar(i)
  if datatype(c, "W"), c \== "" then do
    t = self~number
    if s~subChar(i) == "~" then do; i = i + 1; return .array~of("step", t, self~number); end
    return .array~of("line", t)
  end
  if c == "$" then do; i = i + 1; return .array~of("last"); end
  if second, c == "+" | c == "~" then do; i = i + 1; return .array~of(word("plus multiple", 1 + (c == "~")), self~number); end
  if c == "/" | c == "\" then do
    if c == "\" then do; i = i + 1; c = s~subChar(i); end
    i = i + 1; re = self~until(c, .true); icase = .false
    do while pos(s~subChar(i), "IM") > 0, i <= n; if s~subChar(i) == "M" then self~unmodelled("the flag M"); icase = .true; i = i + 1; end
    return .array~of("re", self~rex(re, icase))
  end
  return .nil
::method number private
  expose s i
  t = ""; do while datatype(s~subChar(i), "W"), s~subChar(i) \== ""; t = t || s~subChar(i); i = i + 1; end
  if t == "" then self~fail("expected a number")
  return t + 0
/* up to the next separator, which is passed over; \SEP is the separator itself. In a regular expression [...] may hold it. */
::method until private
  expose s i n
  use strict arg sep, regex
  t = ""; set = .false
  do forever
    if i > n then self~fail("unterminated `s' command")
    c = s~subChar(i)
    if c == "\" then do
      d = s~subChar(i + 1); i = i + 2
      if d == sep then do; if regex, pos(d, ".*[]^$+?(){}|") > 0 then t = t || "\" || d; else t = t || d; end
      else if d == "n", regex then t = t || "0a"x
      else t = t || "\" || d
      iterate
    end
    if c == sep, \set then leave
    if c == "0a"x, regex then self~fail("unterminated address regex")
    if regex then do; if c == "[", \set then do; set = .true; t = t || c; i = i + 1; if s~subChar(i) == "^" then do; t = t || "^"; i = i + 1; end; if s~subChar(i) == "]" then do; t = t || "]"; i = i + 1; end; iterate; end; if c == "]" then set = .false; end
    t = t || c; i = i + 1
  end
  i = i + 1
  return t
::method rex private                       /* "" is the last one that was used */
  expose ere
  use strict arg re, icase
  if re == "" then return .nil
  return .ShellRex~for(re, ere, icase)
::method plain private
  use strict arg t
  return t~changeStr("\\", "00"x)~changeStr("\n", "0a"x)~changeStr("\t", "09"x)~changeStr("00"x, "\")
::method substitution private
  expose s i n
  use strict arg c
  sep = s~subChar(i); i = i + 1; if sep == "" | sep == "0a"x | sep == "\" then self~fail("unterminated `s' command")
  re = self~until(sep, .true); to = self~until(sep, .false); nth = 0; icase = .false; c["all"] = .false; c["print"] = .false; c["file"] = .nil
  do while i <= n
    d = s~subChar(i)
    select
      when d == "g" then c["all"] = .true
      when d == "p" then c["print"] = .true
      when d == "i" | d == "I" then icase = .true
      when d == "w" then do; i = i + 1; self~blanks; c["file"] = self~toEnd("0a"x); self~opened(c["file"]); leave; end
      when d == "m" | d == "M" | d == "e" then self~unmodelled("the flag" d "of s")
      when datatype(d, "W") then do; nth = self~number; if nth = 0 then self~fail("number option to `s' command may not be zero"); i = i - 1; end
      when pos(d, "20090a3b7d23"x) > 0 then leave
      otherwise self~fail("unknown option to `s'")
    end
    i = i + 1
  end
  self~ends; c["re"] = self~rex(re, icase); c["nth"] = max(1, nth)
  /* the replacement: pieces of text, groups, and changes of case */
  parts = .array~new; lit = ""; k = 1
  do while k <= to~length
    d = to~subChar(k)
    if d == "&" then do; if lit \== "" then parts~append(lit); lit = ""; parts~append(.array~of("g", 0)); k = k + 1; iterate; end
    if d == "\" then do
      e = to~subChar(k + 1); k = k + 2
      if datatype(e, "W"), e \== "" then do; if c["re"] \== .nil then if e > c["re"]~groupCount then self~fail("invalid reference \" || e || " on `s' command's RHS"); if lit \== "" then parts~append(lit); lit = ""; parts~append(.array~of("g", e)); iterate; end
      if pos(e, "ULElu") > 0, e \== "" then do; if lit \== "" then parts~append(lit); lit = ""; parts~append(.array~of("case", e)); iterate; end
      q = pos(e, "ntrfvab"); if q > 0, e \== "" then lit = lit || "0a090d0c0b0708"x~subChar(q); else lit = lit || e
      iterate
    end
    lit = lit || d; k = k + 1
  end
  if lit \== "" then parts~append(lit)
  c["parts"] = parts

/* ---- the run: -> the status */
::method edit private
  expose cmds outs used exec lacks
  use strict arg ins, quiet, sink
  ls = .array~new; last = .true; names = .array~new
  do x over ins; do l over self~lines(x[2]); ls~append(l); names~append(x[1]); end; if x[2] \== "" then last = (x[2]~right(1) == "0a"x); end
  lacks = .false; total = ls~items; hold = ""; k = 0; used = .nil; code = -1; again = .false; steps = 0
  do c over cmds; c["on"] = .false; end
  do while k < total | again
    if \again then do; k = k + 1; p = ls[k]; end
    again = .false; changed = .false; queue = .array~new; dead = .false; j = 1; m = cmds~items
    do while j <= m
      steps = steps + 1; if steps > 1000000 then raise syntax 93.900 array("virtual shell: sed: a script this long-running is not modelled")
      c = cmds[j]; j = j + 1; hit = self~chosen(c, k, total, p); if c["not"] then hit = \hit
      y = c["cmd"]
      if \hit then do; if y == "{" then j = c["end"] + 1; iterate; end
      select
        when y == "{" then nop
        when y == "p" then self~line(sink, p, k, total, last)
        when y == "d" then do; dead = .true; leave; end
        when y == "D" then do; a = p~pos("0a"x); dead = .true; if a > 0 then do; p = p~substr(a + 1); again = .true; end; leave; end
        when y == "s" then do
          r = self~swap(c, p); if r == .nil then iterate
          p = r; changed = .true
          if c["print"] then self~line(sink, p, k, total, last)
          if c["file"] \== .nil then outs[c["file"]]~write(p || "0a"x)
        end
        when y == "y" then p = p~translate(c["to"], c["from"])
        when y == "=" then self~put(sink, k || "0a"x)
        when y == "a" then queue~append(c["text"])
        when y == "i" then self~put(sink, c["text"])
        when y == "c" then do; if c["b"] == .nil | c["not"] | \c["on"] then self~put(sink, c["text"]); dead = .true; leave; end
        when y == "g" then p = hold
        when y == "G" then p = p || "0a"x || hold
        when y == "h" then hold = p
        when y == "H" then hold = hold || "0a"x || p
        when y == "x" then do; q = p; p = hold; hold = q; end
        when y == "z" then p = ""
        when y == "F" then do; q = names[k]; if q == "" then q = "-"; self~put(sink, q || "0a"x); end
        when y == "P" then do; a = p~pos("0a"x); q = p; if a > 0 then q = p~left(a - 1); self~put(sink, q || "0a"x); end
        when y == "n" then do
          if k = total then do; if quiet then dead = .true; leave; end
          if \quiet then self~line(sink, p, k, total, last)
          do q over queue; self~put(sink, q); end; queue = .array~new; k = k + 1; p = ls[k]
        end
        when y == "N" then do
          if k = total then leave                                 /* GNU prints what it has */
          do q over queue; self~put(sink, q); end; queue = .array~new; k = k + 1; p = p || "0a"x || ls[k]
        end
        when y == "r" then do; f = exec~world~node(c["file"]); if f \== .nil then queue~append(f["data"]); end
        when y == "w" then outs[c["file"]]~write(p || "0a"x)
        when y == "b" then j = c["to"]
        when y == "t" then if changed then do; changed = .false; j = c["to"]; end
        when y == "T" then do; if \changed then j = c["to"]; changed = .false; end
        when y == "q" then do; code = c["code"]; leave; end
        when y == "Q" then do; code = c["code"]; dead = .true; queue = .array~new; leave; end
        otherwise self~unmodelled("the command" y)
      end
    end
    if \dead, \quiet then self~line(sink, p, k, total, last)
    do q over queue; self~put(sink, q); end
    if code >= 0 then return code
  end
  return 0
::method line private                      /* the last line of a text without a new line at its end keeps none */
  expose lacks
  use strict arg sink, p, k, total, last
  self~put(sink, p); if k = total, \last then lacks = .true; else sink~write("0a"x)
::method put private
  expose lacks
  use strict arg sink, t
  if lacks, t \== "" then do; sink~write("0a"x); lacks = .false; end
  sink~write(t)
::method chosen private
  use strict arg c, k, total, p
  if c["a"] == .nil then return .true
  if c["b"] == .nil then return self~fits(c["a"], k, total, p)
  b = c["b"]
  if c["on"] then do
    select
      when b[1] == "line" then do; if k >= b[2] then c["on"] = .false; if k > b[2] then return self~opens(c, k, total, p); end
      when b[1] == "plus" | b[1] == "multiple" then if k >= c["until"] then c["on"] = .false
      otherwise if self~fits(b, k, total, p) then c["on"] = .false
    end
    return .true
  end
  return self~opens(c, k, total, p)
::method opens private
  use strict arg c, k, total, p
  a = c["a"]; b = c["b"]
  if a[1] == "line", a[2] = 0 then do                             /* 0,/re/: the end may be the first line */
    if k > 1 then return .false
    c["on"] = \self~fits(b, k, total, p); return .true
  end
  if \self~fits(a, k, total, p) then return .false
  select
    when b[1] == "line" then c["on"] = (b[2] > k)
    when b[1] == "plus" then do; c["until"] = k + b[2]; c["on"] = (b[2] > 0); end
    when b[1] == "multiple" then do; c["until"] = k; if b[2] > 0 then c["until"] = (k + b[2] - 1) % b[2] * b[2]; c["on"] = (c["until"] > k); end
    when b[1] == "last" then c["on"] = (k < total)
    otherwise c["on"] = .true
  end
  return .true
::method fits private
  expose used
  use strict arg a, k, total, p
  select
    when a[1] == "line" then return k = a[2]
    when a[1] == "last" then return k = total
    when a[1] == "step" then do; if a[3] = 0 then return k = a[2]; return k >= a[2] & (k - a[2]) // a[3] = 0; end
    otherwise do
      r = a[2]; if r == .nil then r = used; if r == .nil then raise syntax 93.900 array("SED:-e expression #1, char 0: no previous regular expression")
      used = r
      return r~find(p) \== .nil
    end
  end
/* s on one text -> the new one, or .nil when nothing fits */
::method swap private
  expose used
  use strict arg c, t
  r = c["re"]; if r == .nil then r = used; if r == .nil then raise syntax 93.900 array("SED:-e expression #1, char 0: no previous regular expression")
  used = r; b = .mutableBuffer~new; at = 1; n = t~length; count = 0; behind = 0; done = .false
  do while at <= n + 1
    h = r~find(t, at); if h == .nil then leave
    if h[1] = h[2], h[1] = behind then do; if at > n then leave; b~append(t~subChar(at)); at = at + 1; behind = 0; iterate; end
    count = count + 1; b~append(t~substr(at, h[1] - at))
    if count >= c["nth"] then do; b~append(self~made(c["parts"], t, h)); done = .true; end; else b~append(t~substr(h[1], h[2] - h[1]))
    at = h[2]; behind = h[2]
    if count >= c["nth"], \c["all"] then leave
    if h[1] = h[2] then do; if at > n then do; at = at + 1; leave; end; b~append(t~subChar(at)); at = at + 1; behind = 0; end
  end
  if \done then return .nil
  if at <= n then b~append(t~substr(at))
  return b~string
::method made private
  use strict arg parts, t, h
  out = ""; mode = "E"; next = ""
  do x over parts
    if x~isA(.String) then v = x
    else if x[1] == "case" then do; if x[2] == "u" | x[2] == "l" then next = x[2]; else do; mode = x[2]; next = ""; end; iterate; end
    else if x[2] = 0 then v = t~substr(h[1], h[2] - h[1])
    else do; v = ""; if h[3]~hasIndex(x[2] + 0) then v = t~substr(h[3][x[2]][1], h[3][x[2]][2] - h[3][x[2]][1]); end
    if v == "" then iterate
    if mode == "U" then v = v~upper; if mode == "L" then v = v~lower
    if next == "u" then v = v~left(1)~upper || v~substr(2); if next == "l" then v = v~left(1)~lower || v~substr(2)
    next = ""; out = out || v
  end
  return out
