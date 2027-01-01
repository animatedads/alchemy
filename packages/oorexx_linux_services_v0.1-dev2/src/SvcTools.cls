/* SvcTools.cls -- the tools that scripts use to change files: sed with -i, tee, date.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 * The sed of oorexx_steel_cage_machines compares commands for a decision engine and does not write in place. A script that
 * "changes a few lines" needs the real thing, so this one reads GNU sed: addresses (number, $, /re/, ranges, !), s with groups,
 * & and the flags g p i I N, d p q a i c = y, -n -e -E -r -i[SUFFIX]. What it does not know it refuses: it never half-edits.
 */
::requires "ShellCommands.cls"

/* ------------------------------------------------------------------ regular expressions with groups */
::class GroupRegex public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute caps      /* group number -> Array of (from, to): to is the position after */
::method init
  expose p i ere icase groups top
  use strict arg p, ere, icase = .false
  i = 1; groups = 0
  top = self~alts(0)
  if i <= p~length then raise syntax 93.900 array("SED:Unmatched ) or \)")

/* an alternation: Array of sequences; a sequence: Array of (kind, value, min, max) */
::method alts
  expose p i ere groups
  use strict arg depth
  out = .array~new; seq = .array~new
  do while i <= p~length
    c = p~subchar(i); two = p~substr(i, 2)
    if (ere & c == ")") | (\ere & two == "\)") then do
      if depth = 0 then do; if ere then do; seq~append(.array~of("ch", ")", 1, 1)); i = i + 1; iterate; end; raise syntax 93.900 array("SED:Unmatched ) or \)"); end
      leave
    end
    if (ere & c == "|") | (\ere & two == "\|") then do; out~append(seq); seq = .array~new; i = i + 1 + \ere; iterate; end
    a = self~atom(depth, seq~items = 0)
    /* quantifiers */
    do while i <= p~length
      c = p~subchar(i); two = p~substr(i, 2); lo = -1
      if a[1] == "bol" then leave
      select
        when c == "*" then do; lo = 0; hi = 99999; i = i + 1; end
        when (ere & c == "+") | (\ere & two == "\+") then do; lo = 1; hi = 99999; i = i + 1 + \ere; end
        when (ere & c == "?") | (\ere & two == "\?") then do; lo = 0; hi = 1; i = i + 1 + \ere; end
        when (ere & c == "{") | (\ere & two == "\{") then do
          e = p~pos("}", i); if e = 0 then raise syntax 93.900 array("SED:Unmatched { or \{")
          body = p~substr(i + 1 + \ere, e - i - 1 - 2 * \ere); parse var body lo "," hi; if body~pos(",") = 0 then hi = lo; else if hi == "" then hi = 99999
          if \lo~datatype("W") then raise syntax 93.900 array("SED:Invalid content of \{\}")
          i = e + 1
        end
        otherwise nop
      end
      if lo = -1 then leave
      a = .array~of("rep", a, lo, hi)
    end
    seq~append(a)
  end
  out~append(seq)
  return out

::method atom
  expose p i ere groups
  use strict arg depth, first
  c = p~subchar(i); two = p~substr(i, 2)
  if (ere & c == "(") | (\ere & two == "\(") then do
    groups = groups + 1; n = groups; i = i + 1 + \ere
    a = self~alts(depth + 1)
    if i > p~length then raise syntax 93.900 array("SED:Unmatched ( or \(")
    i = i + 1 + \ere
    return .array~of("group", a, n)
  end
  select
    when c == "^" & (first | ere) then do; i = i + 1; return .array~of("bol"); end
    when c == "$" then do
      last = (i = p~length); if \last then last = (p~substr(i + 1, 1 + \ere) == ")" | p~substr(i + 1, 2) == "\)" | (ere & wordPos(p~substr(i + 1, 1), "| )") > 0) | p~substr(i + 1, 2) == "\|")
      i = i + 1; if last | ere then return .array~of("eol"); return .array~of("ch", "$")
    end
    when c == "." then do; i = i + 1; return .array~of("any"); end
    when c == "[" then return self~set
    when c == "\" then do
      d = p~substr(i + 1, 1); i = i + 2; blanks = " " || "090a0b0c0d"x; word = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"
      select
        when d == "n" then return .array~of("ch", "0a"x)
        when d == "t" then return .array~of("ch", "09"x)
        when d == "s" then return .array~of("set", blanks, .false)
        when d == "S" then return .array~of("set", blanks, .true)
        when d == "w" then return .array~of("set", word, .false)
        when d == "W" then return .array~of("set", word, .true)
        when d == "b" | d == "<" | d == ">" then return .array~of("edge", word)
        when d~datatype("W") & d > 0 then return .array~of("back", d)
        otherwise return .array~of("ch", d)
      end
    end
    otherwise do; i = i + 1; return .array~of("ch", c); end
  end

::method set
  expose p i
  j = i + 1; neg = .false; set = ""
  if p~substr(j, 1) == "^" then do; neg = .true; j = j + 1; end
  first = .true
  do forever
    if j > p~length then raise syntax 93.900 array("SED:unterminated address regex")
    d = p~subchar(j); if d == "]", \first then leave
    first = .false
    if p~substr(j, 2) == "[:" then do
      e = p~pos(":]", j); n = p~substr(j + 2, e - j - 2); j = e + 2
      low = "abcdefghijklmnopqrstuvwxyz"; dig = "0123456789"
      select
        when n == "space" then set = set || " " || "090a0b0c0d"x; when n == "blank" then set = set || " " || "09"x
        when n == "digit" then set = set || dig; when n == "alpha" then set = set || low || low~upper; when n == "alnum" then set = set || low || low~upper || dig
        when n == "upper" then set = set || low~upper; when n == "lower" then set = set || low; when n == "punct" then set = set || "!#$%&()*+,-./:;<=>?@[\]^_`{|}~" || '"' || "'"
        otherwise raise syntax 93.900 array("SED:Invalid character class name")
      end
      iterate
    end
    if p~substr(j + 1, 1) == "-", p~substr(j + 2, 1) \== "]", p~substr(j + 2, 1) \== "" then do; set = set || xrange(d, p~substr(j + 2, 1)); j = j + 3; iterate; end
    if d == "\", p~substr(j + 1, 1) == "n" then do; set = set || "0a"x; j = j + 2; iterate; end
    if d == "\", p~substr(j + 1, 1) == "t" then do; set = set || "09"x; j = j + 2; iterate; end
    set = set || d; j = j + 1
  end
  i = j + 1
  return .array~of("set", set, neg)

/* the first match from position s on: Array of (from, to) or .nil */
::method find
  expose top icase caps line n seen
  use strict arg text, s = 1
  line = text; if icase then line = text~lower
  n = line~length; seen = 0
  do k = s to n + 1
    caps = .directory~new
    e = self~anyOf(top, k, .nil); if e > 0 then return .array~of(k, e)
  end
  return .nil
/* what comes next is a chain: Array of (Array of atoms, index, rest of the chain) */
::method anyOf
  use strict arg alts, at, next
  do s over alts; e = self~step(.array~of(s, 1, next), at); if e > 0 then return e; end
  return 0
::method step
  expose caps line n icase seen
  use strict arg chain, at
  seen = seen + 1; if seen > 400000 then raise syntax 93.900 array("SED:the expression is too heavy for this model")
  do while chain \== .nil
    if chain[2] <= chain[1]~items then leave
    chain = chain[3]
  end
  if chain == .nil then return at
  a = chain[1][chain[2]]; next = .array~of(chain[1], chain[2] + 1, chain[3])
  select
    when a[1] == "rep" then do
      x = a[2]
      if wordPos(x[1], "ch any set") > 0 then do
        m = 0; do while m < a[4]; if \self~one(x, at + m) then leave; m = m + 1; end
        do k = m to a[3] by -1; e = self~step(next, at + k); if e > 0 then return e; end
        return 0
      end
      if a[4] > 0 then do
        again = .array~of("rep", x, max(0, a[3] - 1), a[4] - 1, at)
        skip = .false; if a~items > 4 then skip = (a[5] = at & a[3] = 0)
        if \skip then do; kept = caps~copy; e = self~step(.array~of(.array~of(x, again), 1, next), at); if e > 0 then return e; caps = kept; end
      end
      if a[3] > 0 then return 0
      return self~step(next, at)
    end
    when a[1] == "group" then do
      do s over a[2]
        kept = caps~copy
        e = self~step(.array~of(s, 1, .array~of(.array~of(.array~of("close", a[3], at)), 1, next)), at)
        if e > 0 then return e
        caps = kept
      end
      return 0
    end
    when a[1] == "close" then do; old = caps~at(a[2]); caps[a[2]] = .array~of(a[3], at); e = self~step(next, at); if e = 0 then do; if old == .nil then caps~remove(a[2]); else caps[a[2]] = old; end; return e; end
    when a[1] == "bol" then do; if at = 1 then return self~step(next, at); return 0; end
    when a[1] == "eol" then do; if at = n + 1 then return self~step(next, at); return 0; end
    when a[1] == "edge" then do
      l = .false; if at > 1 then l = (pos(line~subchar(at - 1), a[2]) > 0); r = .false; if at <= n then r = (pos(line~subchar(at), a[2]) > 0)
      if l \= r then return self~step(next, at); return 0
    end
    when a[1] == "back" then do; c = caps~at(a[2]); if c == .nil then return 0; t = line~substr(c[1], c[2] - c[1]); if line~substr(at, t~length) == t & at + t~length <= n + 1 then return self~step(next, at + t~length); return 0; end
    otherwise do; if self~one(a, at) then return self~step(next, at + 1); return 0; end
  end
::method one
  expose line n icase
  use strict arg a, at
  if at > n then return .false
  c = line~subchar(at)
  select
    when a[1] == "any" then return .true
    when a[1] == "ch" then do; if icase then return c == a[2]~lower; return c == a[2]; end
    otherwise do; in = (pos(c, a[2]) > 0); if icase, \in then in = (pos(c~upper, a[2]) > 0); if a[3] then return \in; return in; end
  end

/* ------------------------------------------------------------------ sed */
::class SvcSed subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::method run
  expose ere
  use strict arg exec, argv, io
  w = exec~world; quiet = .false; ere = .false; inPlace = .false; suffix = ""; script = ""; have = .false; files = .array~new; i = 2; ended = .false
  do while i <= argv~items
    a = argv[i]
    select
      when ended | a~left(1) \== "-" | a == "-" then files~append(a)
      when a == "--" then ended = .true
      when a == "-e" | a == "--expression" then do; i = i + 1; if have then script = script || "0a"x; script = script || argv[i]; have = .true; end
      when a~left(13) == "--expression=" then do; if have then script = script || "0a"x; script = script || a~substr(14); have = .true; end
      when a == "--in-place" then inPlace = .true
      when a~left(11) == "--in-place=" then do; inPlace = .true; suffix = a~substr(12); end
      when a == "--quiet" | a == "--silent" then quiet = .true
      when a == "--regexp-extended" then ere = .true
      when a~left(2) == "--" then return self~notModelled(exec, argv, io, "command")
      otherwise do j = 2 to a~length
        c = a~subchar(j)
        select
          when c == "n" then quiet = .true; when c == "E" | c == "r" then ere = .true; when c == "s" | c == "u" then nop
          when c == "i" then do; inPlace = .true; suffix = a~substr(j + 1); leave j; end
          when c == "e" then do; i = i + 1; if have then script = script || "0a"x; script = script || argv[i]; have = .true; end
          otherwise return self~notModelled(exec, argv, io, "command")
        end
      end
    end
    i = i + 1
  end
  if \have then do; if files~items = 0 then do; self~err(io, "Usage: sed [OPTION]... {script-only-if-no-other-script} [input-file]..."); return 1; end; script = files[1]; files~delete(1); end
  signal on syntax name bad
  cmds = self~commandsOf(script)
  signal off syntax
  st = 0
  if \inPlace then do
    text = ""
    if files~items = 0 then text = io["in"]
    do f over files
      if f == "-" then do; text = text || io["in"]; iterate; end
      n = w~node(f); if n == .nil then do; self~err(io, "sed: can't read" f || ": No such file or directory"); st = 2; iterate; end
      if \.FileRights~reads(w, f) then do; self~err(io, "sed: can't read" f || ": Permission denied"); st = 2; iterate; end
      if n["type"] == "d" then do; self~err(io, "sed: couldn't edit" f || ": not a regular file"); st = 2; iterate; end
      if text \== "", text~right(1) \== "0a"x then text = text || "0a"x
      text = text || n["data"]
    end
    self~out(io, self~edit(text, cmds, quiet, io)); return st
  end
  if files~items = 0 then do; self~err(io, "sed: no input files"); return 1; end
  do f over files
    n = w~node(f); if n == .nil then do; self~err(io, "sed: can't read" f || ": No such file or directory"); st = 2; iterate; end
    if n["type"] == "d" then do; self~err(io, "sed: couldn't edit" f || ": not a regular file"); st = 4; iterate; end
    if \.FileRights~may(w, .ShellPath~parentOf(w~abs(f))) then do; self~err(io, "sed: couldn't open temporary file" .SvcSed~folder(f) || "sedXXXXXX: Permission denied"); st = 4; iterate; end
    new = self~edit(n["data"], cmds, quiet, io)
    if suffix \== "" then do; b = w~file(f || suffix, n["data"], n["mode"]); b["mode"] = n["mode"]; b["owner"] = n["owner"]; b["group"] = n["group"]; end
    /* sed -i writes a new file and puts it in the place of the old one: a link becomes a file */
    if w~isLink(f) then do; mode = n["mode"]; w~remove(f); n = w~file(f, "", mode); n["mode"] = mode; n["owner"] = w~user; n["group"] = w~user; end
    n["data"] = new
  end
  return st
bad:
  co = condition("O"); msg = ""; if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~items > 0 then msg = co["ADDITIONAL"][1]~string
  if msg~left(4) \== "SED:" then raise propagate
  self~err(io, "sed: -e expression #1, char" script~length || ":" msg~substr(5)); return 1

::method folder class; use strict arg f; if f~pos("/") = 0 then return "./"; return f~left(f~lastPos("/"))
/* script -> Array of Directory: a1 a2 no op arg ... ; { } are flattened as nested arrays */
::method commandsOf
  expose t k
  use strict arg t
  k = 1
  c = self~list(.false)
  return c
::method list
  expose t k
  use strict arg inner
  out = .array~new
  do forever
    do while k <= t~length, pos(t~subchar(k), " ;" || "090a"x) > 0; k = k + 1; end
    if k > t~length then do; if inner then raise syntax 93.900 array("SED:unmatched `{'"); return out; end
    if t~subchar(k) == "}" then do; if \inner then raise syntax 93.900 array("SED:unexpected `}'"); k = k + 1; return out; end
    if t~subchar(k) == "#" then do; e = t~pos("0a"x, k); if e = 0 then k = t~length + 1; else k = e; iterate; end
    d = .directory~new; d["a1"] = self~addr; d["a2"] = .nil; d["no"] = .false; d["in"] = .false
    if d["a1"] \== .nil, t~substr(k, 1) == "," then do; k = k + 1; d["a2"] = self~addr; if d["a2"] == .nil then raise syntax 93.900 array("SED:unexpected `,'"); end
    do while k <= t~length, t~subchar(k) == " "; k = k + 1; end
    if t~substr(k, 1) == "!" then do; d["no"] = .true; k = k + 1; end
    op = t~substr(k, 1); k = k + 1; d["op"] = op
    select
      when op == "{" then d["arg"] = self~list(.true)
      when pos(op, "dpqP=NDGHhgx") > 0 & op \== " " then do; if pos(op, "dpq=") = 0 then raise syntax 93.900 array("virtual sed: the command" op "is not modelled"); end
      when op == "s" then self~subst(d)
      when op == "y" then do; sep = t~substr(k, 1); a = self~upTo(k + 1, sep); b = self~upTo(k, sep); if a~length \= b~length then raise syntax 93.900 array("SED:strings for `y' command are different lengths"); d["from"] = a; d["to"] = b; end
      when pos(op, "aic") > 0 then do
        do while k <= t~length, t~subchar(k) == " "; k = k + 1; end
        if t~substr(k, 1) == "\" then do; k = k + 1; do while t~substr(k, 1) == " "; k = k + 1; end; if t~substr(k, 1) == "0a"x then k = k + 1; end
        text = ""
        do while k <= t~length
          c = t~subchar(k); if c == "0a"x then leave
          if c == "\" then do; k = k + 1; c = t~substr(k, 1); if c == "n" then c = "0a"x; if c == "t" then c = "09"x; end
          text = text || c; k = k + 1
        end
        if text == "" then raise syntax 93.900 array("SED:expected \ after `a', `c' or `i'")
        d["arg"] = text
      end
      when op == "" then raise syntax 93.900 array("SED:missing command")
      otherwise do; if pos(op, "bt:rwlnzFeW") > 0 then raise syntax 93.900 array("virtual sed: the command" op "is not modelled"); raise syntax 93.900 array("SED:unknown command: `" || op || "'"); end
    end
    if op \== "{", pos(op, "aic") = 0 then do
      do while k <= t~length, t~subchar(k) == " "; k = k + 1; end
      if k <= t~length, pos(t~subchar(k), ";}" || "0a"x || "#") = 0 then raise syntax 93.900 array("SED:extra characters after command")
    end
    out~append(d)
  end
::method addr
  expose t k ere
  c = t~substr(k, 1)
  if c == "$" then do; k = k + 1; return .array~of("last"); end
  if c == "+" then raise syntax 93.900 array("virtual sed: the address +N is not modelled")
  if c \== "", c~datatype("W") then do; e = t~verify("0123456789", "N", k); if e = 0 then e = t~length + 1; n = t~substr(k, e - k); k = e; if t~substr(k, 1) == "~" then raise syntax 93.900 array("virtual sed: the address N~M is not modelled"); return .array~of("n", n); end
  if c == "/" | c == "\" then do
    sep = "/"; k = k + 1; if c == "\" then do; sep = t~substr(k, 1); k = k + 1; end
    r = self~upTo(k, sep); ic = .false; if t~substr(k, 1) == "I" then do; ic = .true; k = k + 1; end
    return .array~of("re", .GroupRegex~new(r, ere, ic))
  end
  return .nil
/* the text up to the separator; \sep is the separator itself; k goes behind it */
::method upTo
  expose t k
  use strict arg from, sep
  k = from; out = ""; set = .false
  do forever
    if k > t~length then raise syntax 93.900 array("SED:unterminated `s' command")
    c = t~subchar(k)
    if c == "\" then do; d = t~substr(k + 1, 1); if d == sep then out = out || d; else out = out || "\" || d; k = k + 2; iterate; end
    if c == sep then do; k = k + 1; return out; end
    out = out || c; k = k + 1
  end
::method subst
  expose t k ere
  use strict arg d
  sep = t~substr(k, 1); re = self~upTo(k + 1, sep); d["to"] = self~upTo(k, sep); d["g"] = .false; d["p"] = .false; d["nth"] = 1; ic = .false
  do while k <= t~length
    c = t~subchar(k)
    select
      when c == "g" then d["g"] = .true; when c == "p" then d["p"] = .true; when c == "i" | c == "I" then ic = .true
      when c~datatype("W") then d["nth"] = c
      when c == "w" | c == "e" | c == "m" | c == "M" then raise syntax 93.900 array("virtual sed: the flag" c "of s is not modelled")
      otherwise leave
    end
    k = k + 1
  end
  d["re"] = .GroupRegex~new(re, ere, ic)

::method edit
  expose quit
  use strict arg text, cmds, quiet, io
  ended = (text == "" | text~right(1) == "0a"x); l = text~makeArray("0a"x); out = .mutableBuffer~new; quit = .false
  do i = 1 to l~items
    st = .directory~new; st["line"] = l[i]; st["gone"] = .false; st["after"] = ""; st["before"] = ""; st["extra"] = ""
    self~apply(cmds, st, i, l~items)
    out~append(st["before"]); out~append(st["extra"])
    if \st["gone"], \quiet then do; out~append(st["line"]); if i < l~items | ended | st["after"] \== "" then out~append("0a"x); end
    out~append(st["after"])
    if quit then leave
  end
  return out~string
::method apply
  expose quit
  use strict arg cmds, st, i, last
  do c over cmds
    if st["gone"] | quit then return
    hit = self~hits(c, st["line"], i, last); if c["no"] then hit = \hit
    if \hit then iterate
    op = c["op"]; nl = "0a"x
    select
      when op == "{" then self~apply(c["arg"], st, i, last)
      when op == "d" then st["gone"] = .true
      when op == "p" then st["extra"] = st["extra"] || st["line"] || nl
      when op == "q" then quit = .true
      when op == "=" then st["extra"] = st["extra"] || i || nl
      when op == "a" then st["after"] = st["after"] || c["arg"] || nl
      when op == "i" then st["before"] = st["before"] || c["arg"] || nl
      when op == "c" then do; st["gone"] = .true; if c["a2"] == .nil | \c["in"] then st["before"] = st["before"] || c["arg"] || nl; end
      when op == "y" then st["line"] = st["line"]~translate(c["to"], c["from"])
      when op == "s" then do; parse value self~replace(c, st["line"]) with done 2 line; if done then do; st["line"] = line; if c["p"] then st["extra"] = st["extra"] || line || nl; end; end
      otherwise nop
    end
  end
::method hits
  use strict arg c, line, i, last
  if c["a1"] == .nil then return .true
  if c["a2"] == .nil then return self~at(c["a1"], line, i, last)
  if c["in"] then do
    if c["a2"][1] == "n" then do; if i >= c["a2"][2] then c["in"] = .false; return i <= c["a2"][2]; end
    if self~at(c["a2"], line, i, last) then c["in"] = .false
    return .true
  end
  if \self~at(c["a1"], line, i, last) then return .false
  c["in"] = .true
  if c["a2"][1] == "n" then if c["a2"][2] <= i then c["in"] = .false
  if c["a2"][1] == "last", i = last then c["in"] = .false
  return .true
::method at
  use strict arg a, line, i, last
  select
    when a[1] == "last" then return i = last
    when a[1] == "n" then return i = a[2]
    otherwise return a[2]~find(line) \== .nil
  end
::method replace
  use strict arg c, line
  out = ""; s = 1; n = 0; done = .false; re = c["re"]; last = 0
  do while s <= line~length + 1
    m = re~find(line, s); if m == .nil then leave
    /* an empty match right behind the match before it does not count */
    if m[2] = m[1], m[1] = last then do; out = out || line~substr(s, 1, max(0, min(1, line~length - s + 1))); s = s + 1; last = 0; iterate; end
    last = m[2]
    n = n + 1; hit = line~substr(m[1], m[2] - m[1]); out = out || line~substr(s, m[1] - s)
    if n >= c["nth"] & (c["g"] | n = c["nth"]) then do; out = out || self~fill(c["to"], hit, line, re~caps); done = .true; end
    else out = out || hit
    if m[2] = m[1] then do; if m[1] <= line~length then out = out || line~subchar(m[1]); s = m[1] + 1; end; else s = m[2]
    if done, \c["g"] then leave
  end
  if s <= line~length then out = out || line~substr(s)
  return done || out
::method fill
  use strict arg to, hit, line, caps
  out = ""; i = 1
  do while i <= to~length
    c = to~subchar(i)
    if c == "&" then do; out = out || hit; i = i + 1; iterate; end
    if c == "\" then do
      d = to~substr(i + 1, 1); i = i + 2
      select
        when d \== "", d~datatype("W") then do; g = caps~at(d); if d = 0 then out = out || hit; else if g \== .nil then out = out || line~substr(g[1], g[2] - g[1]); end
        when d == "n" then out = out || "0a"x; when d == "t" then out = out || "09"x
        otherwise out = out || d
      end
      iterate
    end
    out = out || c; i = i + 1
  end
  return out

/* ------------------------------------------------------------------ who may read and write what */
::class FileRights public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method may class; use strict arg w, path; return self~can(w, path, "2367")
::method reads class; use strict arg w, path; return self~can(w, path, "4567")
/* digits: the values of a digit of the mode that give the right */
::method can class
  use strict arg w, path, digits
  if w~user == "root" then return .true
  p = w~abs(path); n = w~node(path)
  if n == .nil then do
    if digits == "4567" then return .true              /* what is not there is refused with other words */
    return self~can(w, .ShellPath~parentOf(p), digits)
  end
  if p == "/tmp" | p == "/var/tmp" then return .true
  m = n["mode"]~right(3, "0")
  if n["owner"] == w~user then return pos(m~left(1), digits) > 0
  if n["owner"] == "user", p~left(w~user~length + 6) == "/home/" || w~user then return .true        /* the shell makes homes without an owner */
  if self~inGroup(w, n["group"]) then return pos(m~substr(2, 1), digits) > 0
  return pos(m~right(1), digits) > 0
::method inGroup class
  use strict arg w, group
  if group == w~user then return .true
  g = w~node("/etc/group"); if g == .nil then return .false
  do l over g["data"]~makeArray("0a"x); parse var l k ":" . ":" . ":" m; if k == group then return wordPos(w~user, m~translate(" ", ",")) > 0; end
  return .false
/* a name can be taken out of its folder by who may write there; in /tmp by its owner only */
::method removes class
  use strict arg w, path
  if w~user == "root" then return .true
  d = .ShellPath~parentOf(w~abs(path)); n = w~lnode(path)
  if d == "/tmp" | d == "/var/tmp" then do; if n == .nil then return .true; return n["owner"] == w~user; end
  return self~may(w, d)
::method owns class; use strict arg w, path; if w~user == "root" then return .true; n = w~node(path); if n == .nil then return .true; return n["owner"] == w~user

/* the server of a world, for commands of this file, which is read before the server is known */
::class WorldServer public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method of class
  expose table
  use strict arg world, server = .nil
  if \var("TABLE") then table = .identityTable~new
  if server \== .nil then table[world] = server
  return table~at(world)

/* The commands of the shell for files do not ask who runs them. These do, with the words of GNU coreutils (tests/real/rights.txt),
   and hand what is allowed on to the command of the shell. */
::class RightsGate mixinclass Object public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* Array of (argv without what is refused, how many were refused, are there operands left) */
::method sift
  use strict arg exec, argv, io, first = 1, valued = ""
  w = exec~world; if w~user == "root" then return .array~of(argv, 0, .true)
  keep = .array~of(argv[1]); ops = .array~new; i = 2; ended = .false
  do while i <= argv~items
    a = argv[i]
    if \ended, a == "--" then do; ended = .true; keep~append(a); i = i + 1; iterate; end
    if \ended, a~left(1) == "-", a \== "-" then do; keep~append(a); if a~length = 2, pos(a~right(1), valued) > 0, i < argv~items then do; i = i + 1; keep~append(argv[i]); end; i = i + 1; iterate; end
    ops~append(a); i = i + 1
  end
  bad = 0; left = 0; last = ""; if ops~items > 0 then last = ops[ops~items]
  do k = 1 to ops~items
    if k < first then do; keep~append(ops[k]); iterate; end
    why = self~refusal(w, ops[k], last, k = ops~items, argv)
    if why == "" then do; keep~append(ops[k]); left = left + 1; end
    else do; self~err(io, why); bad = bad + 1; end
  end
  return .array~of(keep, bad, left > 0)
/* into a folder: the name there */
::method goal
  use strict arg w, from, to
  if w~isDir(to) then return to~strip("T", "/") || "/" || .ShellPath~baseOf(w~abs(from))
  return to

::class SvcCp subclass CmdCp public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if isLast then return ""
  if \.FileRights~reads(w, x), w~isFile(x) then return "cp: cannot open '" || x || "' for reading: Permission denied"
  g = self~goal(w, x, to); if \.FileRights~may(w, g), w~exists(x), w~isDir(.ShellPath~parentOf(w~abs(g))) then return "cp: cannot create regular file '" || g || "': Permission denied"
  return ""
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 3 then return 1
  /* a new file gets the mode of the old one, and with -p or -a its owner too */
  w = exec~world; p = self~options(s[1]); o = p["ops"]; made = .array~new
  do k = 1 to o~items - 1; g = self~goal(w, o[k], o[o~items]); if w~isFile(o[k]), \w~exists(g) then made~append(.array~of(o[k], g)); end
  st = self~run:super(exec, s[1], io)
  do m over made
    a = w~node(m[1]); b = w~node(m[2]); if a == .nil | b == .nil then iterate; if a == b | b["type"] \== "f" then iterate
    b["mode"] = a["mode"]
    if p["opts"]~hasIndex("p") | p["opts"]~hasIndex("a"), w~user == "root" then do; b["owner"] = a["owner"]; b["group"] = a["group"]; end
  end
  if s[2] > 0 then return 1
  return st
::class SvcMv subclass CmdMv public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if isLast | \w~present(x) then return ""
  g = self~goal(w, x, to); if \.FileRights~removes(w, x) | \.FileRights~removes(w, g) then return "mv: cannot move '" || x || "' to '" || g || "': Permission denied"
  return ""
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 3 then return 1
  /* a file takes its SELinux label with it */
  x = .nil; sv = .WorldServer~of(exec~world); if sv \== .nil then x = sv~subsystems~at("selinux")
  if x \== .nil then do i = 2 to argv~items; if argv[i]~left(1) == "-" | \exec~world~present(argv[i]) then iterate; do q over exec~world~walk(argv[i]); l = x~labelOf(q); if l \== "" then exec~world~lnode(q)["label"] = l; end; end
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcRm subclass CmdRm public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if \w~present(x) then return ""
  n = w~lnode(x); if n["type"] \== "d" then do; if .FileRights~removes(w, x) then return ""; return "rm: cannot remove '" || x || "': Permission denied"; end
  /* a folder: what stands in folders where he may not write stays, and so does the folder */
  out = ""; base = w~abs(x)
  do q over w~walk(x); if q == base then iterate; m = w~lnode(q); if m["type"] == "d" then iterate; if \.FileRights~removes(w, q) then out = out || "0a"x || "rm: cannot remove '" || x || q~substr(base~length + 1) || "': Permission denied"; end
  if out \== "" then return out~substr(2)
  if \.FileRights~removes(w, x) then return "rm: cannot remove '" || x || "': Permission denied"
  return ""
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcMkdir subclass CmdMkdir public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if w~present(x) then return ""
  /* mkdir -p: the first folder that is not there is the one that is refused */
  p = x; do forever; u = .ShellPath~parentOf(w~abs(p)); if w~exists(u) | p~pos("/") = 0 then leave; p = p~left(p~lastPos("/") - 1); end
  if \w~isDir(.ShellPath~parentOf(w~abs(p))) then return ""
  if .FileRights~may(w, .ShellPath~parentOf(w~abs(p))) then return ""
  return "mkdir: cannot create directory '" || p || "': Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, "m"); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcTouch subclass CmdTouch public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~may(w, x) | \w~isDir(.ShellPath~parentOf(w~abs(x))) then return ""
  return "touch: cannot touch '" || x || "': Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcLn subclass CmdLn public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if \isLast then return ""
  if w~isDir(.ShellPath~parentOf(w~abs(x))), \.FileRights~may(w, .ShellPath~parentOf(w~abs(x))) then do
    what = "link"; do a over argv; if a~left(1) == "-", a~pos("s") > 0 then what = "symbolic link"; end
    return "ln: failed to create" what "'" || x || "': Permission denied"
  end
  return ""
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 3 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcChmod subclass CmdChmod public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~owns(w, x) then return ""
  return "chmod: changing permissions of '" || x || "': Operation not permitted"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 2, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcChown subclass CmdChown public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if w~user == "root" | \w~exists(x) then return ""
  return "chown: changing ownership of '" || x || "': Operation not permitted"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 2, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcChgrp subclass CmdChgrp public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if \w~exists(x) then return ""
  if .FileRights~owns(w, x), .FileRights~inGroup(w, argv[2]) then return ""
  return "chgrp: changing group of '" || x || "': Operation not permitted"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 2, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcCat subclass CmdCat public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~reads(w, x) | w~isDir(x) then return ""
  return "cat:" x || ": Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcGrep subclass CmdGrep public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~reads(w, x) | w~isDir(x) then return ""
  return "grep:" x || ": Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 2, "eABCm"); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 2
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 2
  return st
::class SvcHead subclass CmdHead public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~reads(w, x) | w~isDir(x) then return ""
  return "head: cannot open '" || x || "' for reading: Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, "nc"); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcTail subclass CmdTail public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~reads(w, x) | w~isDir(x) then return ""
  return "tail: cannot open '" || x || "' for reading: Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, "nc"); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcWc subclass CmdWc public inherit RightsGate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method refusal
  use strict arg w, x, to, isLast, argv
  if .FileRights~reads(w, x) | w~isDir(x) then return ""
  return "wc:" x || ": Permission denied"
::method run
  use strict arg exec, argv, io
  s = self~sift(exec, argv, io, 1, ""); if s[2] > 0 then if \s[3] | s[1]~items < 1 then return 1
  st = self~run:super(exec, s[1], io); if s[2] > 0 then return 1
  return st
::class SvcTee subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  w = exec~world; add = .false; st = 0; names = .array~new
  do i = 2 to argv~items
    if argv[i] == "-a" | argv[i] == "--append" then do; add = .true; iterate; end
    if argv[i]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
    names~append(argv[i])
  end
  do f over names
    if f == "/dev/null" then iterate
    if \w~isDir(.ShellPath~parentOf(w~abs(f))) then do; self~err(io, "tee:" f || ": No such file or directory"); st = 1; iterate; end
    if \.FileRights~may(w, f) then do; self~err(io, "tee:" f || ": Permission denied"); st = 1; iterate; end
    n = w~node(f); if n == .nil then do; n = w~file(f, ""); n["owner"] = w~user; n["group"] = w~user; end
    if add then n["data"] = n["data"] || io["in"]; else n["data"] = io["in"]
  end
  self~out(io, io["in"])
  return st

/* date [+FORMAT]: the clock of the machine that runs the model */
::class SvcDate subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "clock"
::method run
  use strict arg exec, argv, io
  if argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  f = argv[2]; if f~left(1) \== "+" then return self~notModelled(exec, argv, io, "command")
  d = date("S"); t = time("N"); out = ""; i = 2
  do while i <= f~length
    c = f~subchar(i); if c \== "%" then do; out = out || c; i = i + 1; iterate; end
    k = f~substr(i + 1, 1); i = i + 2
    select
      when k == "Y" then out = out || d~left(4); when k == "m" then out = out || d~substr(5, 2); when k == "d" then out = out || d~right(2); when k == "y" then out = out || d~substr(3, 2)
      when k == "F" then out = out || d~left(4) || "-" || d~substr(5, 2) || "-" || d~right(2); when k == "T" then out = out || t
      when k == "H" then out = out || t~left(2); when k == "M" then out = out || t~substr(4, 2); when k == "S" then out = out || t~right(2); when k == "%" then out = out || "%"
      when k == "s" then out = out || (date("B") - date("B", "19700101", "S")) * 86400 + time("S")
      otherwise return self~notModelled(exec, argv, io, "command")
    end
  end
  self~out(io, out || "0a"x); return 0
