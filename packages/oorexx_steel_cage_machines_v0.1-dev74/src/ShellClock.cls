/* ShellClock.cls -- the time of a virtual machine: a clock that goes only when somebody moves it, the times of files, and GNU date.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * The clock of the computer is never read: two runs with the same lines give the same text. A clock that nobody has set says so, and then
 * nothing has a time, as before v0.1-dev74. All times are UTC, in seconds since 1 January 1970.
 * date is compared with GNU coreutils 9.4 (tests/fixtures/sh_date.txt).
 */
::requires "ShellBase.cls"
::options digits 20

::class ShellClock public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::attribute now get          /* seconds, or "" when nobody has set the clock */
::attribute start get        /* the first moment: a file without a time of its own is of then */
::attribute boot             /* when the machine was switched on */
::attribute off              /* the machine has no power: the time goes on and nothing is done */
::method init; expose now start; now = ""; start = ""; self~boot = ""; self~off = .false
::method set
  expose now start
  use strict arg seconds
  now = seconds; if start == "" then do; start = seconds; self~boot = seconds; end
::method runs; expose now; return now \== ""
::method time; expose now; return now          /* what PsShell asks its clock */
/* the time of a node of the file system */
::method of
  expose start
  use strict arg node
  t = node~at("mtime"); if t \== .nil then return t; t = node~at("age"); if t == .nil then return start; return start - t * 86400

/* a file, a folder or a link of a virtual file system. Whoever writes its data gives it the time of that moment */
::class ShellNode subclass Directory public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::attribute clock
::method init; use strict arg clock = .nil; forward class (super) continue arguments (.array~new); self~clock = clock
::method "[]="
  use strict arg value, name
  self~"[]=":super(value, name)
  if name == "data", self~clock \== .nil then if self~clock~runs then self~"[]=":super(self~clock~now, "mtime")
::method touched; if self~clock \== .nil then if self~clock~runs then self~"[]=":super(self~clock~now, "mtime")

/* ------------------------------------------------------------------ dates */
::class ShellTime public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant months "January February March April May June July August September October November December"
::constant days "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
/* days since 1970 of a date of the Gregorian calendar, and the other way */
::method dayOf class
  use strict arg y, m, d
  m = m + 0; if m <= 2 then y = y - 1; era = self~floor(y, 400); yoe = y - era * 400; mp = (m + 9) // 12; doy = (153 * mp + 2) % 5 + d - 1; return era * 146097 + yoe * 365 + yoe % 4 - yoe % 100 + doy - 719468
::method floor class; use strict arg a, b; q = a % b; if a // b < 0 then q = q - 1; return q
::method dateOf class          /* -> Array of year, month, day */
  use strict arg z
  z = z + 719468; era = self~floor(z, 146097); doe = z - era * 146097; yoe = (doe - doe % 1460 + doe % 36524 - doe % 146096) % 365; doy = doe - (365 * yoe + yoe % 4 - yoe % 100); mp = (5 * doy + 2) % 153; d = doy - (153 * mp + 2) % 5 + 1
  m = mp + 3; if m > 12 then m = m - 12; y = yoe + era * 400; if m <= 2 then y = y + 1; return .array~of(y, m, d)
::method weekday class; use strict arg z; return ((z + 4) // 7 + 7) // 7          /* 0 is Sunday */
/* seconds -> Directory y m d H M S days wd yd */
::method parts class
  use strict arg t
  o = .directory~new; z = self~floor(t, 86400); s = t - z * 86400; a = self~dateOf(z); o["y"] = a[1]; o["m"] = a[2]; o["d"] = a[3]; o["H"] = s % 3600; o["Min"] = s // 3600 % 60; o["S"] = s // 60; o["days"] = z; o["wd"] = self~weekday(z); o["yd"] = z - self~dayOf(a[1], 1, 1) + 1; return o
::method seconds class; use strict arg y, m, d, h = 0, mi = 0, s = 0; return self~dayOf(y, m, d) * 86400 + h * 3600 + mi * 60 + s
::method two class; use strict arg n; return n~right(2, 0)
/* the words of strftime in the locale C, with the flags - 0 _ ^ # and a width */
::method format class
  use strict arg f, t
  p = self~parts(t); out = .mutableBuffer~new; i = 1
  do while i <= f~length
    c = f~subChar(i); if c \== "%" then do; out~append(c); i = i + 1; iterate; end
    from = i; i = i + 1; flag = ""; upper = .false; swap = .false
    do while i <= f~length, pos(f~subChar(i), "-0_^#+") > 0; k = f~subChar(i); if k == "^" then upper = .true; else if k == "#" then swap = .true; else flag = k; i = i + 1; end
    wide = ""; do while i <= f~length, f~subChar(i)~datatype("W"), f~subChar(i) \== " "; wide = wide || f~subChar(i); i = i + 1; end
    colons = 0; do while f~subChar(i) == ":"; colons = colons + 1; i = i + 1; end
    if i > f~length then do; out~append(f~substr(from)); leave; end
    k = f~subChar(i); i = i + 1; v = .nil; w = 2; pad = "0"; h12 = (p["H"] + 11) // 12 + 1
    select
      when k == "Y" then do; v = p["y"]; w = 4; end; when k == "C" then v = p["y"] % 100; when k == "y" then v = p["y"] // 100; when k == "m" then v = p["m"]; when k == "d" then v = p["d"]
      when k == "e" then do; v = p["d"]; pad = " "; end; when k == "j" then do; v = p["yd"]; w = 3; end; when k == "H" then v = p["H"]; when k == "k" then do; v = p["H"]; pad = " "; end; when k == "I" then v = h12; when k == "l" then do; v = h12; pad = " "; end
      when k == "M" then v = p["Min"]; when k == "S" then v = p["S"]; when k == "s" then do; v = t; w = 1; end; when k == "u" then do; v = (p["wd"] + 6) // 7 + 1; w = 1; end; when k == "w" then do; v = p["wd"]; w = 1; end; when k == "q" then do; v = (p["m"] + 2) % 3; w = 1; end
      when k == "U" then v = (p["yd"] + 6 - p["wd"]) % 7; when k == "W" then v = (p["yd"] + 6 - (p["wd"] + 6) // 7) % 7
      when k == "V" | k == "G" | k == "g" then do; th = p["days"] - (p["wd"] + 6) // 7 + 3; q = self~dateOf(th); if k == "V" then v = (th - self~dayOf(q[1], 1, 1)) % 7 + 1; if k == "G" then do; v = q[1]; w = 4; end; if k == "g" then v = q[1] // 100; end
      when k == "N" then do; n = copies("0", 9); if wide \== "" then n = n~left(wide, "0"); wide = ""; v = n; w = 1; if flag == "-" then v = 0; end
      otherwise nop
    end
    if v \== .nil then do
      if flag == "-" then pad = ""; if flag == "_" then pad = " "; if flag == "0" then pad = "0"; if wide \== "" then w = wide; s = v; if pad \== "" then if s~length < w then s = s~right(w, pad); out~append(s); iterate
    end
    select
      when k == "%" then s = "%"; when k == "n" then s = "0a"x; when k == "t" then s = "09"x
      when k == "a" then s = self~days~word(p["wd"] + 1)~left(3); when k == "A" then s = self~days~word(p["wd"] + 1); when k == "b" | k == "h" then s = self~months~word(p["m"])~left(3); when k == "B" then s = self~months~word(p["m"])
      when k == "p" then do; s = word("AM PM", 1 + (p["H"] >= 12)); if swap then s = s~lower; end; when k == "P" then s = word("am pm", 1 + (p["H"] >= 12)); when k == "Z" then do; s = "UTC"; if swap then s = "utc"; end; when k == "z" then s = word("+0000 +00:00 +00:00:00 +00", 1 + colons)
      when k == "F" then s = self~format("%Y-%m-%d", t); when k == "T" | k == "X" then s = self~format("%H:%M:%S", t); when k == "R" then s = self~format("%H:%M", t); when k == "D" | k == "x" then s = self~format("%m/%d/%y", t)
      when k == "c" then s = self~format("%a %b %e %H:%M:%S %Y", t); when k == "r" then s = self~format("%I:%M:%S %p", t)
      otherwise s = f~substr(from, i - from)
    end
    if upper then s = s~upper; if swap, wordpos(k, "a A b B h") > 0 then s = s~upper; if wide \== "", s~length < wide then s = s~right(wide, word("  0", 1 + (flag == "0"))~left(1)); out~append(s)
  end
  return out~string
/* the texts of date -d that people write -> seconds, or "" when it is not one of them */
::method read class
  use strict arg text, now
  t = text~lower~strip; if t == "" then do; p = self~parts(now); return now - p["H"] * 3600 - p["Min"] * 60 - p["S"]; end
  if t~left(1) == "@" then do; n = t~substr(2); if n~verify("0123456789", , 2 - (n~left(1) \== "-")) > 0 | n == "" | n == "-" then return ""; return n + 0; end
  p = self~parts(now); y = p["y"]; mo = p["m"]; d = p["d"]; clockSeen = .false; dateSeen = .false; h = 0; mi = 0; s = 0; addM = 0; addD = 0; addS = 0; wday = ""; rel = .false
  if t~pos("t") = 11, t~datatype("N") = 0, t~left(4)~datatype("W") then t = t~left(10) t~substr(12)
  w = t~changeStr(",", " ")~makeArray(" "); q = .array~new; do x over w; if x \== "" then q~append(x); end; i = 1
  do while i <= q~items
    justClock = i > 1 & clockSeen; if justClock then justClock = q[i - 1]~pos(":") > 0; x = q[i]; i = i + 1; next = ""; if i <= q~items then next = q[i]
    if x~right(1) == "z", x~pos(":") > 0 then x = x~left(x~length - 1)
    select
      when x == "utc" | x == "gmt" | x == "z" | x == "+0000" | x == "+00:00" | x == "at" | x == "on" then nop
      when x == "now" then rel = .true
      when x == "today" then rel = .true
      /* after a time of day, +1 is a zone and not a number of units: "23:59:59 +1 second" is 22:59:59 and one second */
      when justClock, pos(x~left(1), "+-") > 0, x~substr(2)~verify("0123456789") = 0, x~length > 1 then do; n = x~substr(2); if n~length <= 2 then n = n * 3600; else n = n~left(n~length - 2) * 3600 + n~right(2) * 60; if x~left(1) == "+" then addS = addS - n; else addS = addS + n; end
      when self~hourWord(x) >= 0 then do; h = self~hourWord(x); clockSeen = .true; end
      when x~datatype("W"), x~verify("0123456789") = 0, next == "", x~length < 8 then do
        if x~length = 4, dateSeen then y = x; else if x~length <= 2 then do; h = x + 0; clockSeen = .true; end; else if x~length <= 4 then do; h = x~left(x~length - 2); mi = x~right(2); clockSeen = .true; end; else return ""
      end
      when x == "yesterday" then do; addD = addD - 1; rel = .true; end; when x == "tomorrow" then do; addD = addD + 1; rel = .true; end
      when x~translate("nnnnnnnnnn", "0123456789") == "nnnn-nn-nn" then do; parse var x y "-" mo "-" d; dateSeen = .true; end
      when x~translate("nnnnnnnnnn", "0123456789") == "nnnnnnnn", x~length = 8 then do; y = x~left(4); mo = x~substr(5, 2); d = x~right(2); dateSeen = .true; end
      when x~verify("0123456789/") = 0, x~countStr("/") = 2 then do; parse var x a "/" b "/" c; if a~length = 4 then do; y = a; mo = b; d = c; end; else do; mo = a; d = b; y = c; if y~length = 2 then y = y + 2000 - 100 * (y > 68); end; dateSeen = .true; end
      when x~verify("0123456789:.") = 0, x~pos(":") > 0 then do; parse var x h ":" mi ":" s; parse var s s "."; if s == "" then s = 0; clockSeen = .true; if next == "am" | next == "pm" then do; if h < 1 | h > 12 then return ""; h = h // 12; if next == "pm" then h = h + 12; i = i + 1; end; end
      when self~monthOf(x) > 0 then do; mo = self~monthOf(x); dateSeen = .true; if next~datatype("W") & next~length <= 2 then do; d = next; i = i + 1; if i <= q~items then if q[i]~length = 4, q[i]~datatype("W") then do; y = q[i]; i = i + 1; end; end; end
      when self~dayName(x) >= 0 then wday = self~dayName(x) "0"
      when x~datatype("W"), self~monthOf(next) > 0 then do; d = x; mo = self~monthOf(next); dateSeen = .true; i = i + 1; if i <= q~items then if q[i]~length = 4, q[i]~datatype("W") then do; y = q[i]; i = i + 1; end; end
      otherwise do
        /* +3 days, 2 weeks ago, next month, last monday */
        n = ""; unit = ""
        if wordpos(x, self~ordinals) > 0 then n = wordpos(x, self~ordinals); else if x == "next" then n = 1; else if x == "last" then n = -1; else if x == "this" then n = 0
        else do; k = x~verify("0123456789", , 1 + (pos(x~left(1), "+-") > 0)); if k = 0 then n = x + 0; else do; n = x~left(k - 1); unit = x~substr(k); if n == "" then n = 1; else if \n~datatype("W") then return ""; n = n + 0; end; end
        if unit == "" then do; if next == "" then return ""; unit = next; i = i + 1; end; if n == "+" then n = 1; if n == "-" then n = -1
        if self~dayName(unit) >= 0, wordpos(x, "next last this") > 0 then do; wday = self~dayName(unit) n; iterate; end
        if i <= q~items then if q[i] == "ago" then do; n = -n; i = i + 1; end
        rel = .true; if unit~right(1) == "s", unit \== "s" then unit = unit~left(unit~length - 1)
        select
          when wordpos(unit, "sec second") > 0 then addS = addS + n; when wordpos(unit, "min minute") > 0 then addS = addS + 60 * n; when unit == "hour" then addS = addS + 3600 * n
          when unit == "day" then addD = addD + n; when unit == "week" then addD = addD + 7 * n; when unit == "fortnight" then addD = addD + 14 * n; when unit == "month" then addM = addM + n; when unit == "year" then addM = addM + 12 * n
          otherwise return ""
        end
      end
    end
  end
  if mo < 1 | mo > 12 | d < 1 | d > 31 | h > 23 | mi > 59 | s > 60 then return ""; if dateSeen then do; z = self~dayOf(y, mo, d); a = self~dateOf(z); if a[3] \= d then return ""; end
  if \clockSeen, \dateSeen, wday == "" then do; h = p["H"]; mi = p["Min"]; s = p["S"]; end
  if addM \= 0 then do; m0 = y * 12 + mo - 1 + addM; y = self~floor(m0, 12); mo = m0 - y * 12 + 1; end
  z = self~dayOf(y, mo, 1) + d - 1 + addD
  if wday \== "" then do; parse var wday wd n; ahead = (wd - self~weekday(z) + 7) // 7; if n > 0, ahead = 0 then ahead = 7; else if n < 0 then ahead = ahead - 7; z = z + ahead; end
  return z * 86400 + h * 3600 + mi * 60 + s + addS
::method monthOf class
  use strict arg x
  if x~length < 3 then return 0; x = x~strip("T", ".")~lower; if x == "sept" then return 9; do k = 1 to 12; m = self~months~word(k)~lower; if x == m | x == m~left(3) then return k; end; return 0
::method dayName class
  use strict arg x
  if x~length < 3 then return -1; x = x~strip("T", ".")~lower; if wordpos(x, "tues wednes thur thurs") > 0 then return word("2 3 4 4", wordpos(x, "tues wednes thur thurs")); do k = 1 to 7; m = self~days~word(k)~lower; if x == m | x == m~left(3) then return k - 1; end; return -1
::constant ordinals "first . third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth"
::method hourWord class          /* 3pm */
  use strict arg x
  k = x~right(2); if k \== "am", k \== "pm" then return -1; n = x~left(x~length - 2); if n == "" | n~verify("0123456789") > 0 then return -1; if n < 1 | n > 12 then return -1; n = n // 12; if k == "pm" then n = n + 12; return n
/* as ls -l writes the time of a file */
::method forList class
  use strict arg t, now
  if t > now | t < now - 15778476 then return self~format("%b %e  %Y", t); return self~format("%b %e %H:%M", t)
