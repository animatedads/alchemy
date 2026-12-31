/* ---- how it is read ---- */
::method where class private unguarded             /* the line of a zone, by name */
  expose at
  use strict arg n
  if \var("at") then do
    at = .directory~new
    do i = 1 to self~parts; do l over self~send("part" || i)~makeArray(";"); parse var l who "@" rest; do w over who~makeArray(","); at[w] = rest; end; end; end
  end
  return at[n]
::method known class unguarded
  use strict arg n
  return self~where(n) \== .nil
::method all class unguarded
  expose at
  self~where(""); return at~allIndexes~sort
::method b36 class unguarded
  use strict arg s
  numeric digits 20; if s == "" then return 0; m = 1; if s~left(1) == "-" then do; m = -1; s = s~substr(2); end
  n = 0; do i = 1 to s~length; n = n * 36 + "0123456789abcdefghijklmnopqrstuvwxyz"~pos(s~subchar(i)) - 1; end; return n * m
::method secs class private unguarded              /* minutes, and seconds behind a ' */
  use strict arg s
  parse var s a "'" b; return self~b36(a) * 60 + self~b36(b)
::method dayOf class unguarded                     /* the day since 1970 of a change: month.week.weekday, Jn or n */
  use strict arg y, r
  if r~left(1) == "M" then r = r~substr(2)
  if r~countStr(".") = 2 then do
    parse var r m "." w "." d; f = self~days(y, m, 1); k = (d - (f + 4) // 7 + 7) // 7; n = f + k + 7 * (w - 1); last = self~days(y + m % 12, m // 12 + 1, 1)
    do while n >= last; n = n - 7; end; return n
  end
  if r~left(1) == "J" then do; n = r~substr(2) - 1; if (y // 4 = 0 & (y // 100 \= 0 | y // 400 = 0)) & n >= 59 then n = n + 1; return self~days(y, 1, 1) + n; end
  return self~days(y, 1, 1) + r
::method days class unguarded
  use strict arg y, m, d
  if m <= 2 then y = y - 1; e = y % 400; yoe = y - e * 400; mp = m - 3; if m <= 2 then mp = m + 9
  return e * 146097 + yoe * 365 + yoe % 4 - yoe % 100 + (153 * mp + 2) % 5 + d - 1 - 719468
::method opened class private unguarded            /* [names, first [offset, summer], changes [time, offset, summer], all in seconds, rule or .nil] */
  expose open
  use strict arg n
  numeric digits 20; if \var("open") then open = .directory~new; if open~hasIndex(n) then return open[n]
  parse value self~where(n) with names "@" text "|" std tail; parse var text w text; s = w~right(1) == "*"; o = self~secs(w~strip("T", "*")); first = .array~of(o, s); l = .array~new; p = 0
  do w over text~makeArray(" ")
    if w == "" then iterate
    if w~left(1) == "=" then do                            /* years of one rule */
      back = w~right(1) == "-"; parse value w~substr(2)~strip("T", "-") with y "." k "." r; r = self~rules~makeArray(";")[r]; parse var r a b f fm g gm; a = self~b36(a) * 60; b = self~b36(b) * 60
      do i = y + 1900 to y + 1899 + k
        p = self~dayOf(i, f) * 86400 + fm * 60 - a; l~append(.array~of(p, b, \back)); j = i; if g~word(1)~makeArray(".")[1] < f~makeArray(".")[1] then j = i + 1
        p = self~dayOf(j, g) * 86400 + gm * 60 - b; l~append(.array~of(p, a, back))
      end
      iterate
    end
    parse var w t ":" o; s = o~right(1) == "*"; p = p + self~secs(t); l~append(.array~of(p, self~secs(o~strip("T", "*")), s))
  end
  rule = .nil; if tail~strip \== "" then do; parse var tail b f fm g gm from; rule = .array~of(self~b36(std) * 60, self~b36(b) * 60, f, fm * 60, g, gm * 60, self~b36(from) * 60); end
  open[n] = .array~of(names, first, l, rule); return open[n]
::method yearOf class private unguarded
  use strict arg secs
  numeric digits 20; return 1970 + (secs / 31556952)~floor
/* the changes near a time, in order: [time, offset, summer] */
::method near class private unguarded
  use strict arg z, m
  l = z[3]; if z[4] == .nil then return l; r = z[4]; if m < r[7] - 31622400 then return l
  l = l~copy; y = self~yearOf(m)
  do i = y - 1 to y + 1
    e = .array~of(.array~of(self~dayOf(i, r[3]) * 86400 + r[4] - r[1], r[2], .true), .array~of(self~dayOf(i, r[5]) * 86400 + r[6] - r[2], r[1], .false)); if e[1][1] > e[2][1] then e = .array~of(e[2], e[1])
    do x over e; if x[1] >= r[7] then l~append(x); end
  end
  return l
/* [seconds from GMT, summer, short name, long name] at a time; names are "" where they are only the offset */
::method at class unguarded
  use strict arg n, secs
  numeric digits 20; z = self~opened(n); m = secs; c = z[2]
  l = self~near(z, m); lo = 0; hi = l~items; do while lo < hi; k = (lo + hi + 1) % 2; if l[k][1] <= m then lo = k; else hi = k - 1; end
  if lo > 0 then c = .array~of(l[lo][2], l[lo][3])
  parse value z[1] with a "." b "." d "." e; if c[2] then do; a = d; b = e; end; if b \== "" then b = self~names~makeArray(";")[self~b36(b)]
  return .array~of(c[1], c[2], a, b)
/* the next change of the clocks after a time, or "" */
::method nextAfter class unguarded
  use strict arg n, secs
  numeric digits 20; z = self~opened(n); m = secs; do x over self~near(z, m); if x[1] > m then return x[1]; end; return ""
