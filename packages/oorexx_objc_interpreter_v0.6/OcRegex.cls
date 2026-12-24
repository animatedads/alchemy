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
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute groups get
::method init
  expose p at fold lines dotAll groups tree tries
  use strict arg p, fold = .false, lines = .false, dotAll = .false
  at = 1; groups = 0; tree = self~either
  if at <= p~length then self~bad("a ) too many")
::method bad private
  use strict arg what
  raise syntax 98.900 array("OCREGEX" what)
::method here private
  expose p at
  use strict arg n = 1
  return p~substr(at, n)
::method either private                 /* alternatives: each a list of nodes */
  expose p at
  r = .array~of(self~series)
  do while at <= p~length & self~here == "|"; at = at + 1; r~append(self~series); end
  return r
::method series private
  expose p at
  r = .array~new
  do while at <= p~length
    c = self~here
    if c == "|" | c == ")" then leave
    n = self~atom; min = 1; max = 1
    c = self~here
    select
      when at > p~length then nop
      when c == "*" then do; min = 0; max = -1; at = at + 1; end
      when c == "+" then do; max = -1; at = at + 1; end
      when c == "?" then do; min = 0; at = at + 1; end
      when c == "{" then do
        e = p~pos("}", at); if e = 0 then self~bad("a { without }")
        parse value p~substr(at + 1, e - at - 1) with a "," z; if \a~datatype("W") | (z \== "" & \z~datatype("W")) then self~bad("the repeat {" || a || "}")
        min = a; max = a; if p~substr(at, e - at)~pos(",") > 0 then do; max = -1; if z \== "" then max = z; end; at = e + 1
      end
      otherwise nop
    end
    if min \= 1 | max \= 1 then do
      greedy = .true; if self~here == "?" & at <= p~length then do; greedy = .false; at = at + 1; end
      else if self~here == "+" & at <= p~length then self~bad("possessive repeats")
      n = .array~of("rep", n, min, max, greedy)
    end
    r~append(n)
  end
  return r
::method atom private
  expose p at groups fold lines dotAll
  c = self~here; at = at + 1
  select case c
    when "(" then do
      k = 0; look = ""
      if self~here(2) == "?:" then at = at + 2
      else if self~here(2) == "?=" then do; look = "ahead"; at = at + 2; end
      else if self~here(2) == "?!" then do; look = "not"; at = at + 2; end
      else if self~here == "?" then self~bad("the group (" || self~here(3))
      else do; groups = groups + 1; k = groups; end
      e = self~either; if self~here \== ")" then self~bad("a ( is not closed"); at = at + 1
      if look \== "" then return .array~of(look, e)
      return .array~of("group", e, k)
    end
    when "[" then return self~set
    when "." then do; if dotAll then return .array~of("any"); return .array~of("out", "0a0d"x); end
    when "^" then return .array~of("start")
    when "$" then return .array~of("end")
    when "\" then return self~escaped
    when "*", "+", "?", "{" then self~bad("a" c "with nothing before it")
    otherwise return self~char(c)
  end
::method char private
  expose fold
  use strict arg c
  if fold then return .array~of("in", c~upper || c~lower)
  return .array~of("in", c)
::method classOf private
  use strict arg c
  l = "abcdefghijklmnopqrstuvwxyz"
  select case c~lower
    when "d" then return "0123456789"
    when "w" then return l || l~upper || "0123456789_"
    when "s" then return " " || "090a0b0c0d"x
    otherwise return ""
  end
::method plainOf private
  use strict arg c
  i = "ntrfe"~pos(c); if i > 0 then return "0a090d0c1b"x~subchar(i)
  if c~datatype("A") then self~bad("the escape \" || c)
  return c
::method escaped private
  expose at
  c = self~here; at = at + 1; s = self~classOf(c)
  if s \== "" then do; if c~datatype("U") then return .array~of("out", s); return .array~of("in", s); end
  if c == "b" then return .array~of("word", .true); if c == "B" then return .array~of("word", .false)
  if c == "A" then return .array~of("first"); if c == "z" | c == "Z" then return .array~of("last")
  if c~datatype("W") & c \== "0" & c \== "" then return .array~of("back", c)
  return self~char(self~plainOf(c))
::method set private
  expose p at fold
  out = .false; s = ""; if self~here == "^" then do; out = .true; at = at + 1; end
  first = .true
  do forever
    if at > p~length then self~bad("a [ is not closed")
    c = self~here; at = at + 1
    if c == "]" & \first then leave
    first = .false
    if c == "[" & self~here == ":" then self~bad("[: :] classes"); if c == "&" & self~here == "&" then self~bad("&& in a set")
    if c == "\" then do
      c = self~here; at = at + 1; k = self~classOf(c)
      if k \== "" then do; if c~datatype("U") then self~bad("\" || c "in a set"); s = s || k; iterate; end
      c = self~plainOf(c)
    end
    if self~here == "-" & p~substr(at + 1, 1) \== "]" & at < p~length then do
      at = at + 1; e = self~here; at = at + 1; if e == "\" then do; e = self~plainOf(self~here); at = at + 1; end
      if e < c then self~bad("the range" c || "-" || e); s = s || xrange(c, e)
    end
    else s = s || c
  end
  if fold then s = s || s~upper || s~lower
  k = "in"; if out then k = "out"
  return .array~of(k, s)

::method find
  expose text last from tree caps tries groups
  use strict arg text, start, last, from = (start)
  tries = 0
  do i = start to last + 1
    caps = .array~new; e = self~either2(tree, 1, i)
    if e > 0 then do; r = .array~of(.array~of(i, e - i)); do k = 1 to groups; if caps~hasIndex(k) then r~append(caps[k]); else r~append(.nil); end; return r; end
  end
  return .nil
/* rest: 1, or what must still match: [list, index, rest] and marks */
::method either2 private
  use strict arg alts, rest, i
  do a over alts; e = self~run(a, 1, rest, i); if e > 0 then return e; end
  return 0
::method onward private
  use strict arg rest, i
  if \rest~isA(.array) then return i
  select case rest[1]
    when "list" then return self~run(rest[2], rest[3], rest[4], i)
    when "close" then return self~closing(rest[2], rest[3], rest[4], i)
    when "again" then do; if i = rest[4] then return self~onward(rest[5], i); return self~repeat(rest[2], rest[3], rest[5], i); end
    otherwise return i
  end
::method closing private
  expose caps
  use strict arg k, start, rest, i
  old = .nil; if caps~hasIndex(k) then old = caps[k]
  caps[k] = .array~of(start, i - start); e = self~onward(rest, i)
  if e = 0 then if old == .nil then caps~remove(k); else caps[k] = old
  return e
::method repeat private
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
::method run private
  use strict arg list, k, rest, i
  do j = k to list~items
    n = list[j]
    if n[1] == "in" | n[1] == "out" | n[1] == "any" then do; if \self~fits(n, i) then return 0; i = i + 1; iterate; end
    if j < list~items then r = .array~of("list", list, j + 1, rest); else r = rest
    if n[1] == "rep" then return self~looped(n, r, i)
    return self~one(n, r, i)
  end
  return self~onward(rest, i)
/* one character over and over needs no going down */
::method looped private
  expose last
  use strict arg n, rest, i
  c = n[2]
  if wordpos(c[1], "in out any") = 0 then return self~repeat(n, 0, rest, i)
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
::method fits private
  expose text last tries
  use strict arg n, i
  tries = tries + 1; if tries > 500000 then self~bad("the pattern tries too many ways")
  if i > last then return .false
  if n[1] == "any" then return .true
  if n[1] == "in" then return n[2]~pos(text~subchar(i)) > 0
  return n[2]~pos(text~subchar(i)) = 0
::method one private                    /* a node and then the rest */
  expose text last from lines caps fold
  use strict arg n, rest, i
  select case n[1]
    when "in", "out", "any" then do; if self~fits(n, i) then return self~onward(rest, i + 1); return 0; end
    when "group" then do; if n[3] > 0 then rest = .array~of("close", n[3], i, rest); return self~either2(n[2], rest, i); end
    when "ahead" then do; if self~either2(n[2], 1, i) > 0 then return self~onward(rest, i); return 0; end
    when "not" then do; if self~either2(n[2], 1, i) > 0 then return 0; return self~onward(rest, i); end
    when "start" then do; ok = i = from; if lines & i > 1 then if text~subchar(i - 1) == "0a"x then ok = .true; end
    when "first" then ok = i = from
    when "last" then ok = i = last + 1
    when "end" then do; ok = i = last + 1; if i = last & text~substr(i, 1) == "0a"x then ok = .true; if lines & i <= last then if text~subchar(i) == "0a"x then ok = .true; end
    when "word" then do
      w = self~classOf("w"); a = .false; b = .false; if i > 1 then a = w~pos(text~subchar(i - 1)) > 0; if i <= text~length then b = w~pos(text~subchar(i)) > 0
      ok = (a \= b) = n[2]
    end
    when "back" then do
      if \caps~hasIndex(n[2]) then return 0
      s = text~substr(caps[n[2]][1], caps[n[2]][2]); t = text~substr(i, s~length); if fold then do; s = s~lower; t = t~lower; end
      if s \== t | i + s~length - 1 > last then return 0; return self~onward(rest, i + s~length)
    end
  end
  if ok then return self~onward(rest, i)
  return 0

/* every one, from left to right */
::method all
  use strict arg text, from, last, most = 0
  r = .array~new; i = from
  do while i <= last + 1
    m = self~find(text, i, last, from); if m == .nil then leave
    r~append(m); if most > 0 then if r~items = most then leave
    i = m[1][1] + m[1][2]; if m[1][2] = 0 then i = i + 1
  end
  return r
/* the text, and how many were replaced; $1 is a group */
::method replace
  use strict arg text, from, last, t
  out = text~left(from - 1); i = from; n = 0
  do m over self~all(text, from, last)
    out = out || text~substr(i, m[1][1] - i); k = 1
    do while k <= t~length
      c = t~subchar(k)
      if c == "\" & k < t~length then do; out = out || t~subchar(k + 1); k = k + 2; iterate; end
      if c == "$" & t~substr(k + 1, 1)~datatype("W") & t~substr(k + 1, 1) \== " " then do
        g = t~subchar(k + 1) + 1; if g > m~items then self~bad("the template asks for group" g - 1); if m[g] \== .nil then out = out || text~substr(m[g][1], m[g][2]); k = k + 2; iterate
      end
      out = out || c; k = k + 1
    end
    i = m[1][1] + m[1][2]; n = n + 1
  end
  return .array~of(out || text~substr(i), n)
