/* OcRegex.cls -- regular expressions by going back and trying again: the
 *  everyday part of what NSRegularExpression (ICU) takes. What it does not
 *  know it refuses. Positions count from 1.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *  r = .OcRegex~new(pattern, ignoreCase, anchorsAtLines, dotAll)
 *  r~find(text, from, last) answers .nil or an array: [start, length] of the
 *  whole, then of each group, .nil for one that took no part.
 */
::options digits 60
::class OcRegex public
::constant module_version "0.34"
::constant module_lastChanged "2026-12-26"
::attribute groups get unguarded
::method named unguarded                           /* the number of a group with a name, or 0 */
  expose names
  use strict arg n
  if names~hasIndex(n) then return names[n]; return 0
::method init unguarded
  expose p at fold lines dotAll groups tree tries names high ends held open seen
  use strict arg p, fold = .false, lines = .false, dotAll = .false, unix = .false
  held = .false; open = .false; seen = .false; ends = "0a0b0c0d"x; if unix then ends = "0a"x
  i = p~pos("\Q")
  do while i > 0                                   /* \Q a.b \E is a\.b */
    k = i - 1; do while k > 0; if p~subchar(k) \== "\" then leave; k = k - 1; end
    if (i - 1 - k) // 2 = 1 then do; i = p~pos("\Q", i + 1); iterate; end
    e = p~pos("\E", i); if e = 0 then e = p~length + 1; q = self~class~literally(p~substr(i + 2, max(0, e - i - 2)))
    p = p~left(i - 1) || q || p~substr(e + 2); i = p~pos("\Q", i + q~length)
  end
  at = 1; groups = 0; names = .directory~new; high = 0; tree = self~either
  if at <= p~length then self~bad("a ) too many")
  if high > groups then self~bad("a \" || high "without such a group")
::method look unguarded                            /* held: only where the search begins; open: its edges are no ^ and $; seen: \b and looking round see past them */
  expose held open seen
  use strict arg held = .false, open = .false, seen = .false
::method bad private unguarded
  use strict arg what
  raise syntax 98.900 array("OCREGEX" what)
::method literally class unguarded
  use strict arg q
  r = ""; do i = 1 to q~length; if "\^$.|+()[]{}*?&-"~pos(q~subchar(i)) > 0 then r = r || "\"; r = r || q~subchar(i); end; return r
::method lacks private unguarded                   /* right in ICU, not here */
  use strict arg what
  raise syntax 98.900 array("OCREGEX_LACK" what)
::method here private unguarded
  expose p at
  use strict arg n = 1
  return p~substr(at, n)
::method either private unguarded                 /* alternatives: each a list of nodes */
  expose p at fold lines dotAll
  f = fold; l = lines; d = dotAll; r = .array~of(self~series)
  do while at <= p~length & self~here == "|"; at = at + 1; r~append(self~series); end
  fold = f; lines = l; dotAll = d; return r
::method series private unguarded
  expose p at
  r = .array~new
  do while at <= p~length
    c = self~here
    if c == "|" | c == ")" then leave
    n = self~atom; if n == .nil then iterate; min = 1; max = 1
    c = self~here
    select
      when at > p~length then nop
      when c == "*" then do; min = 0; max = -1; at = at + 1; end
      when c == "+" then do; max = -1; at = at + 1; end
      when c == "?" then do; min = 0; at = at + 1; end
      when c == "{" then do
        e = p~pos("}", at); if e = 0 then self~bad("a { without }")
        parse value p~substr(at + 1, e - at - 1) with a "," z; if \a~datatype("W") | (z \== "" & \z~datatype("W")) then self~bad("the repeat {" || a || "}")
        min = a; max = a; if p~substr(at, e - at)~pos(",") > 0 then do; max = -1; if z \== "" then max = z; end; at = e + 1; if max >= 0 then if max < min then self~bad("the repeat {" || a || "," || z || "}")
      end
      otherwise nop
    end
    if min \= 1 | max \= 1 then do
      greedy = .true; own = .false; if self~here == "?" & at <= p~length then do; greedy = .false; at = at + 1; end
      else if self~here == "+" & at <= p~length then do; own = .true; at = at + 1; end
      n = .array~of("rep", n, min, max, greedy); if own then n = .array~of("alone", .array~of(.array~of(n)))
    end
    r~append(n)
  end
  return r
::method atom private unguarded
  expose p at groups fold lines dotAll names ends
  c = self~here; at = at + 1
  select case c
    when "(" then do
      k = 0; look = ""
      if self~here(2) == "?:" then at = at + 2
      else if self~here(2) == "?=" then do; look = "ahead"; at = at + 2; end
      else if self~here(2) == "?!" then do; look = "not"; at = at + 2; end
      else if self~here(3) == "?<=" then do; look = "behind"; at = at + 3; end
      else if self~here(3) == "?<!" then do; look = "unbehind"; at = at + 3; end
      else if self~here(2) == "?>" then do; look = "alone"; at = at + 2; end
      else if self~here(2) == "?<" then do
        e = p~pos(">", at); if e = 0 then self~bad("a group's name without >"); n = p~substr(at + 2, e - at - 2)
        if \n~datatype("A") | n~left(1)~datatype("W") then self~bad("the group's name" n); if names~hasIndex(n) then self~bad("two groups named" n)
        at = e + 1; groups = groups + 1; k = groups; names[n] = k
      end
      else if self~here(2) == "?#" then do; e = p~pos(")", at); if e = 0 then self~bad("a ( is not closed"); at = e + 1; return .nil; end
      else if self~here == "?" then do                                     /* (?i) and (?i: ) */
        f = fold; l = lines; d = dotAll; on = .true; at = at + 1
        do forever
          c = self~here; at = at + 1
          select case c
            when "i" then f = on
            when "m" then l = on
            when "s" then d = on
            when "-" then on = .false
            when ")" then do; fold = f; lines = l; dotAll = d; return .nil; end
            when ":" then leave
            when "x", "w", "u" then self~lacks("(?" || c || ")")
            otherwise self~bad("the group (?" || c)
          end
        end
        f2 = fold; l2 = lines; d2 = dotAll; fold = f; lines = l; dotAll = d; e = self~either; fold = f2; lines = l2; dotAll = d2
        if self~here \== ")" then self~bad("a ( is not closed"); at = at + 1; return .array~of("group", e, 0)
      end
      else do; groups = groups + 1; k = groups; end
      e = self~either; if self~here \== ")" then self~bad("a ( is not closed"); at = at + 1
      if look \== "" then return .array~of(look, e)
      return .array~of("group", e, k)
    end
    when "[" then return self~set
    when "." then do; if dotAll then return .array~of("any"); return .array~of("out", ends); end
    when "^" then return .array~of("start", lines)
    when "$" then return .array~of("end", lines)
    when "\" then return self~escaped
    when "*", "+", "?", "{" then self~bad("a" c "with nothing before it")
    otherwise return self~char(c)
  end
::method char private unguarded
  expose fold
  use strict arg c
  if fold then return .array~of("in", c~upper || c~lower)
  return .array~of("in", c)
::method classOf private unguarded
  use strict arg c
  l = "abcdefghijklmnopqrstuvwxyz"
  select case c~lower
    when "d" then return "0123456789"
    when "w" then return l || l~upper || "0123456789_"
    when "s" then return " " || "090a0b0c0d"x
    otherwise return ""
  end
::method plainOf private unguarded
  expose p at
  use strict arg c
  i = "ntrfe"~pos(c); if i > 0 then return "0a090d0c1b"x~subchar(i)
  if c == "" then self~bad("a \ at the end"); if c == "a" then return "07"x
  if c == "x" | c == "u" then do
    n = 2; if c == "u" then n = 4; if c == "x" & self~here == "{" then do; e = p~pos("}", at); if e = 0 then self~bad("a { without }"); h = p~substr(at + 1, e - at - 1); at = e + 1; end
    else do; h = p~substr(at, n); at = at + n; end
    if h~strip == "" | \h~datatype("X") | h~pos(" ") > 0 then self~bad("the escape \" || c || h)
    if x2d(h) > 127 then self~lacks("the escape \" || c || h); return d2c(x2d(h))
  end
  if c == "c" & at > p~length then self~bad("the escape \c at the end")
  if "cGhHNRUvVXkQ0"~pos(c) > 0 then self~lacks("the escape \" || c)
  if c~datatype("A") then self~bad("the escape \" || c)
  return c
::method escaped private unguarded
  expose p at groups names fold high
  if at > p~length then self~bad("a \ at the end"); c = self~here; at = at + 1; s = self~kindOf(c)
  if s \== .nil then return .array~of("in", s)
  if c == "E" then return .nil
  if c == "k" & self~here == "<" then do; e = p~pos(">", at); if e = 0 then self~bad("a group's name without >"); n = p~substr(at + 1, e - at - 1); at = e + 1; if \names~hasIndex(n) then self~bad("no group is named" n); return .array~of("back", names[n], fold); end
  if c == "b" then if self~here(1) == "{" then self~lacks("\b{"); if c == "b" then return .array~of("word", .true); if c == "B" then return .array~of("word", .false)
  if c == "A" then return .array~of("first"); if c == "z" | c == "Z" then do; if c == "z" then return .array~of("last"); return .array~of("end", .false); end
  if c~datatype("W") then if c \== "0" then high = max(high, c)
  if c~datatype("W") & c \== "0" & c \== "" then return .array~of("back", c, fold)
  return self~char(self~plainOf(c))
::method set private unguarded
  expose fold
  s = self~inside
  return .array~of("in", s)
/* what a [ ] holds, its [ passed; one in another and && too */
::method inside private unguarded
  expose p at fold
  out = .false; s = ""; if self~here == "^" then do; out = .true; at = at + 1; end
  first = .true; all = xrange("00"x, "ff"x); both = .nil
  do forever
    if at > p~length then self~bad("a [ is not closed")
    c = self~here; at = at + 1
    if c == "]" then if \first then leave
    first = .false
    if c == "[" then do
      if self~here == ":" then do
        e = p~pos(":]", at); if e = 0 then self~bad("a [: without :]"); n = p~substr(at + 1, e - at - 1); at = e + 2
        if n~left(1) == "^" then s = s || self~without(all, self~property(n~substr(2))); else s = s || self~property(n)
      end
      else s = s || self~inside
      iterate
    end
    if c == "&" then if self~here == "&" then do; at = at + 1; if both \== .nil then s = self~common(both, s); both = s; s = ""; iterate; end
    if c == "-" then if self~here(2) == "-[" then self~lacks("-- in a set")
    if c == "\" then do
      c = self~here; at = at + 1; k = self~kindOf(c)
      if k \== .nil then do; s = s || k; iterate; end
      if c == "b" then self~bad("the escape \b in a set"); if c == "k" then self~bad("the escape \k in a set"); c = self~plainOf(c)
    end
    if self~here == "-" & p~substr(at + 1, 1) \== "]" & at < p~length then do
      if p~substr(at + 1, 1) == "[" then self~lacks("a set taken from a set")
      at = at + 1; e = self~here; at = at + 1; if e == "\" then do; e = self~here; at = at + 1; e = self~plainOf(e); end
      if e < c then self~bad("the range" c || "-" || e); s = s || xrange(c, e)
    end
    else s = s || c
  end
  if both \== .nil then s = self~common(both, s); if fold then s = s || s~upper || s~lower
  if out then s = self~without(all, s); return s
::method without private unguarded
  use strict arg a, b
  r = ""; do i = 1 to a~length; if b~pos(a~subchar(i)) = 0 then r = r || a~subchar(i); end; return r
::method common private unguarded
  use strict arg a, b
  r = ""; do i = 1 to a~length; if b~pos(a~subchar(i)) > 0 then r = r || a~subchar(i); end; return r
/* \d \W \p{Lu} and their kind: the characters, or .nil for another escape */
::method kindOf private unguarded
  expose p at
  use strict arg c
  if c == "p" | c == "P" then do
    if self~here \== "{" then self~bad("\" || c "without {"); e = p~pos("}", at); if e = 0 then self~bad("a { without }")
    s = self~property(p~substr(at + 1, e - at - 1)); at = e + 1
  end
  else s = self~classOf(c)
  if s == "" then return .nil
  if c~datatype("U") then return self~without(xrange("00"x, "ff"x), s); return s
::method property private unguarded
  use strict arg n
  u = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"; l = u~lower; d = "0123456789"; q = "!" || '"' || "#%&'()*,-./:;?@[\]_{}"; y = "$+<=>^`|~"
  select case n~lower
    when "l", "letter", "alpha", "alphabetic" then return u || l
    when "lu", "upper", "uppercase" then return u
    when "ll", "lower", "lowercase" then return l
    when "n", "nd", "digit" then return d
    when "alnum" then return u || l || d
    when "p", "punct", "punctuation" then return q
    when "s", "symbol" then return y
    when "space", "whitespace" then return self~classOf("s")
    when "blank" then return " " || "09"x
    when "xdigit" then return d || "ABCDEFabcdef"
    when "cntrl", "cc" then return xrange("00"x, "1f"x) || "7f"x
    when "word" then return self~classOf("w")
    otherwise self~lacks("the property" n)
  end

::method find unguarded
  expose text last from tree caps tries groups held open seen low high first beyond pairs
  use strict arg text, start, last, from = (start)
  tries = 0; pairs = text~pos("0d0a"x) > 0; low = from; high = last; first = from; beyond = last + 1; if seen then do; low = 1; high = text~length; end; if open then do; first = 1; beyond = text~length + 1; end
  stop = last + 1; if held then stop = start
  do i = start to stop
    caps = .array~new; e = self~either2(tree, 1, i)
    if e > 0 then do; r = .array~of(.array~of(i, e - i)); do k = 1 to groups; if caps~hasIndex(k) then r~append(caps[k]); else r~append(.nil); end; return r; end
  end
  return .nil
/* rest: 1, or what must still match: [list, index, rest] and marks */
::method either2 private unguarded
  use strict arg alts, rest, i
  do a over alts; e = self~run(a, 1, rest, i); if e > 0 then return e; end
  return 0
::method onward private unguarded
  use strict arg rest, i
  if \rest~isA(.array) then return i
  select case rest[1]
    when "at" then do; if i = rest[2] then return i; return 0; end
    when "list" then return self~run(rest[2], rest[3], rest[4], i)
    when "close" then return self~closing(rest[2], rest[3], rest[4], i)
    when "again" then do; if i = rest[4] then return self~onward(rest[5], i); return self~repeat(rest[2], rest[3], rest[5], i); end
    otherwise return i
  end
::method closing private unguarded
  expose caps
  use strict arg k, start, rest, i
  old = .nil; if caps~hasIndex(k) then old = caps[k]
  caps[k] = .array~of(start, i - start); e = self~onward(rest, i)
  if e = 0 then if old == .nil then caps~remove(k); else caps[k] = old
  return e
::method repeat private unguarded
  use strict arg n, done, rest, i
  max = n[4]; more = max < 0 | done < max
  if done < n[3] then return self~one(n[2], .array~of("again", n, done + 1, -1, rest), i)
  if n[5] then do
    if more then do; e = self~one(n[2], .array~of("again", n, done + 1, i, rest), i); if e > 0 then return e; end
    return self~onward(rest, i)
  end
  e = self~onward(rest, i); if e > 0 then return e
  if more then return self~one(n[2], .array~of("again", n, done + 1, i, rest), i)
  return 0
::method run private unguarded
  use strict arg list, k, rest, i
  do j = k to list~items
    n = list[j]
    if n[1] == "in" | n[1] == "out" | n[1] == "any" then do; if \self~fits(n, i) then return 0; i = i + 1; if n[1] == "any" then i = i + self~paired(i); iterate; end
    if j < list~items then r = .array~of("list", list, j + 1, rest); else r = rest
    if n[1] == "rep" then return self~looped(n, r, i)
    return self~one(n, r, i)
  end
  return self~onward(rest, i)
/* one character over and over needs no going down */
::method paired private unguarded                         /* a dot for everything takes CR and LF as one */
  expose text pairs last
  use strict arg i
  if \pairs | i > last then return 0; return text~substr(i - 1, 2) == "0d0a"x
::method looped private unguarded
  expose last pairs
  use strict arg n, rest, i
  c = n[2]
  if wordpos(c[1], "in out any") = 0 | (c[1] == "any" & pairs) then return self~repeat(n, 0, rest, i)
  max = n[4]; if max < 0 then max = last - i + 1; got = 0
  if n[5] then do
    do while got < max; if \self~fits(c, i + got) then leave; got = got + 1; end
    do g = got to n[3] by -1; e = self~onward(rest, i + g); if e > 0 then return e; end
    return 0
  end
  do forever
    if got >= n[3] then do; e = self~onward(rest, i + got); if e > 0 then return e; end
    if got >= max then return 0; if \self~fits(c, i + got) then return 0; got = got + 1
  end
::method fits private unguarded
  expose text last tries
  use strict arg n, i
  tries = tries + 1; if tries > 500000 then self~lacks("too many ways to be tried")
  if i > last then return .false
  if n[1] == "any" then return .true
  if n[1] == "in" then return n[2]~pos(text~subchar(i)) > 0
  return n[2]~pos(text~subchar(i)) = 0
::method one private unguarded                    /* a node and then the rest */
  expose text last from caps ends low high first beyond held
  use strict arg n, rest, i
  select case n[1]
    when "in", "out", "any" then do; if \self~fits(n, i) then return 0; if n[1] == "any" then i = i + self~paired(i + 1); return self~onward(rest, i + 1); end
    when "group" then do; if n[3] > 0 then rest = .array~of("close", n[3], i, rest); return self~either2(n[2], rest, i); end
    when "ahead" then do; k = caps~copy; was = last; last = high; e = self~either2(n[2], 1, i); last = was; if e > 0 then do; e = self~onward(rest, i); if e > 0 then return e; end; caps = k; return 0; end
    when "not" then do; k = caps~copy; was = last; last = high; ok = self~either2(n[2], 1, i) = 0; last = was; caps = k; if \ok then return 0; return self~onward(rest, i); end
    when "alone" then do; k = caps~copy; e = self~either2(n[2], 1, i); if e > 0 then e = self~onward(rest, e); if e = 0 then caps = k; return e; end
    when "behind", "unbehind" then do
      k = caps~copy; ok = .false; do j = i to 1 by -1; if self~either2(n[2], .array~of("at", i), j) > 0 then do; ok = .true; leave; end; end
      if n[1] == "unbehind" then do; ok = \ok; caps = k; end
      if ok then do; e = self~onward(rest, i); if e > 0 then return e; end
      caps = k; return 0
    end
    when "start" then do
      ok = i = first; if n[2] & i > 1 & \ok & (i < beyond | ends~length = 1) then if i > first then if ends~pos(text~subchar(i - 1)) > 0 then ok = held | ends~length = 1 | text~substr(i - 1, 2) \== "0d0a"x
    end
    when "first" then ok = i = first
    when "last" then ok = i = beyond
    when "end" then do
      ok = i = beyond
      if \ok & i < beyond then if ends~pos(text~subchar(i)) > 0 then do; pair = ends~length > 1 & text~subchar(i) == "0d"x & i + 1 < beyond & text~substr(i + 1, 1) == "0a"x
        ok = n[2] | i + 1 + pair = beyond; if ok & ends~length > 1 & text~subchar(i) == "0a"x & i > first then if text~subchar(i - 1) == "0d"x then ok = .false; end
    end
    when "word" then do
      w = self~classOf("w"); a = .false; b = .false; if i > low then a = w~pos(text~subchar(i - 1)) > 0; if i <= high then b = w~pos(text~subchar(i)) > 0
      ok = (a \= b) = n[2]
    end
    when "back" then do
      if \caps~hasIndex(n[2]) then return 0
      s = text~substr(caps[n[2]][1], caps[n[2]][2]); t = text~substr(i, s~length); if n[3] then do; s = s~lower; t = t~lower; end
      if s \== t | i + s~length - 1 > last then return 0; return self~onward(rest, i + s~length)
    end
  end
  if ok then return self~onward(rest, i)
  return 0

/* every one, from left to right */
::method all unguarded
  expose held
  use strict arg text, from, last, most = 0
  if held then most = 1
  r = .array~new; i = from
  do while i <= last + 1
    m = self~find(text, i, last, from); if m == .nil then leave
    r~append(m); if most > 0 then if r~items = most then leave
    i = m[1][1] + m[1][2]; if m[1][2] = 0 then i = i + 1
  end
  return r
/* the text, and how many were replaced; $1 is a group */
::method replace unguarded
  use strict arg text, from, last, t
  out = text~left(from - 1); i = from; n = 0
  do m over self~all(text, from, last)
    out = out || text~substr(i, m[1][1] - i); k = 1
    do while k <= t~length
      c = t~subchar(k)
      if c == "\" & k < t~length then do; out = out || t~subchar(k + 1); k = k + 2; iterate; end
      if c == "$" & t~substr(k + 1, 1)~datatype("W") & t~substr(k + 1, 1) \== " " then do
        g = t~subchar(k + 1) + 1; if g > m~items then self~lacks("the template asks for group" g - 1); if m[g] \== .nil then out = out || text~substr(m[g][1], m[g][2]); k = k + 2; iterate
      end
      if c == "$" & t~substr(k + 1, 1) == "{" then do; e = t~pos("}", k); g = 0; if e > 0 then g = self~named(t~substr(k + 2, e - k - 2)); if g = 0 then self~lacks("the template" t); if m[g + 1] \== .nil then out = out || text~substr(m[g + 1][1], m[g + 1][2]); k = e + 1; iterate; end
      out = out || c; k = k + 1
    end
    i = m[1][1] + m[1][2]; n = n + 1
  end
  return .array~of(out || text~substr(i), n)
