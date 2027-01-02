/* As400SqlScalar.cls - the scalar functions of Db2 for i that the database does not have: CAST, CHAR, DIGITS, ROUND, REPLACE, LOCATE, YEAR, DATE + 1 MONTH and others.
 * In the statement they get names that begin with ZQ9_, so that no word of the database is meant.  Measure: IBM's SQL reference for IBM i.  Since v0.1-dev93.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Columns.cls"
::requires "As400Core.cls"
::requires "NoSQLServer.cls"
::requires "rxmath" LIBRARY

::options digits 63
::class As400SqlScalars public
::constant LIST "DIFF:3:3 TIMESTAMPDIFF:2:2 ASSIGN:3:3 REPLACE:2:3 LOCATE:2:3 POSSTR:2:2 REPEAT:2:2 SPACE:1:1 TRANSLATE:1:4 ROUND:1:2 TRUNCATE:1:2 STRIP:3:3 MAX:2:254 MIN:2:254 INSERT:4:4 LPAD:2:3 RPAD:2:3 CAST:4:5 DIGITS:2:2 LENGTH:2:2 HEX:3:3 CHARDATE:2:2 YEAR:1:1 MONTH:1:1 DAY:1:1 DAYS:1:1 DATE:1:1 TIME:1:1 TIMESTAMP:1:2 HOUR:1:1 MINUTE:1:1 SECOND:1:1 DAYOFWEEK:1:1 DAYOFWEEK_ISO:1:1 DAYOFYEAR:1:1 WEEK:1:1 WEEK_ISO:1:1 QUARTER:1:1 DAYNAME:1:1 MONTHNAME:1:1 LAST_DAY:1:1 ADD_MONTHS:2:2 MIDNIGHT_SECONDS:1:1 DATEADD:3:3 NOW:1:1 VARCHAR_FORMAT:2:2 LN:1:1 LOG10:1:1 EXP:1:1 FLOAT:1:1"
::method install class
  expose installed
  if installed == .true then return; installed = .true; me = self~new
  do f over self~LIST~makeArray(" "); parse var f n ":" least ":" most; if \.SQLFunctionRegistry~has("ZQ9_"n) then call registered "ZQ9_"n, me, least, most; end
::method sqlFunction
  use strict arg name, values, references
  numeric digits 63; name = name~substr(5); n = values~size; a = values[1]; b = .nil; if n > 1 then b = values[2]
  do i = 1 to n; if values[i] == .nil then return .nil; end
  select case name
    when "REPLACE" then do; to = ""; if n > 2 then to = values[3]; if b~length = 0 then return a; return a~changeStr(b, to); end
    when "LOCATE" then do; s = 1; if n > 2 then s = self~whole(values[3]); if s < 1 then call wrong "SQL0138", "The third value of LOCATE is not in range."; if a == "" then return 1; return b~pos(a, s); end
    when "POSSTR" then do; if b == "" then return 1; return a~pos(b); end
    when "REPEAT" then do; c = self~whole(b); if c < 0 then call wrong "SQL0171", "REPEAT takes no number below zero."; return a~copies(c); end
    when "SPACE" then do; c = self~whole(a); if c < 0 then call wrong "SQL0171", "SPACE takes no number below zero."; return " "~copies(c); end
    when "TRANSLATE" then do; if n = 1 then return a~upper; pad = " "; if n > 3 then pad = values[4]; from = xrange(); if n > 2 then from = values[3]; return a~translate(b, from, pad~left(1)); end
    when "ROUND", "TRUNCATE" then return self~rounded(self~number(a), b, name == "ROUND")
    when "STRIP" then do; c = values[3]; if c~length \= 1 then call wrong "SQL0171", "One character is taken away at the ends."; return a~strip(b, c); end
    when "MAX", "MIN" then do; best = a; do i = 2 to n; v = values[i]; if v~datatype("N") & best~datatype("N") then c = sign(v - best); else c = (v~strip("T") >> best~strip("T")) - (v~strip("T") << best~strip("T")); if name == "MAX" & c > 0 | name == "MIN" & c < 0 then best = v; end; return best; end
    when "INSERT" then do; s = self~whole(b); l = self~whole(values[3]); if s < 1 | s > a~length + 1 | l < 0 then call wrong "SQL0171", "INSERT: the place or the length is not in range."; return a~left(s - 1) || values[4] || a~substr(s + l); end
    when "LPAD", "RPAD" then do; l = self~whole(b); p = " "; if n > 2 then p = values[3]; if l < 0 then call wrong "SQL0171", name "takes no length below zero."; if a~length >= l then return a~left(l); if p == "" then return a; f = p~copies((l - a~length) % p~length + 1)~left(l - a~length); if name == "LPAD" then return f || a; return a || f; end
    when "CAST" then do; d = .false; if n > 4 then do; d = values[5]~substr(2); if d == "" then d = -1; end;      /* a number, its decimals not known or none */ return self~cast(a, b, values[3], values[4], d); end
    when "DIGITS" then return self~digitsOf(a)~right(b, "0")
    when "LENGTH" then return b
    when "HEX" then do; l = values[3]; if b == "I" then return d2x(trunc(self~number(a)), l); t = self~digitsOf(a)~right(l, "0") || word("F D", 1 + (a < 0)); if t~length // 2 = 1 then t = "0"t; return t; end
    when "CHARDATE" then return self~shown(a, b)
    when "YEAR" then do; if a~datatype("N") then return self~part(a, 1); return self~date(a)[1] + 0; end      /* of a duration, a number, too (v0.1-dev97) */
    when "MONTH" then do; if a~datatype("N") then return self~part(a, 2); return self~date(a)[2] + 0; end
    when "DAY" then do; if a~datatype("N") then return self~part(a, 3); return self~date(a)[3] + 0; end
    when "DAYS" then return self~days(self~date(a)) + 1
    when "ASSIGN" then return self~assign(a, b, values[3])
    when "DIFF" then return self~difference(a, b, values[3])
    when "DATE" then return self~iso(self~date(a))
    when "TIME" then return self~time(a)[1]":"self~time(a)[2]":"self~time(a)[3]
    when "TIMESTAMP" then do; if n > 1 then do; t = self~time(b); return self~iso(self~date(a))"-"t[1]"."t[2]"."t[3]".000000"; end; return self~stamp(a); end
    when "HOUR" then do; if a~datatype("N") then return self~part(a, 4); return self~time(a)[1] + 0; end
    when "MINUTE" then do; if a~datatype("N") then return self~part(a, 5); return self~time(a)[2] + 0; end
    when "SECOND" then do; if a~datatype("N") then return self~part(a, 6); return self~time(a)[3] + 0; end
    when "TIMESTAMPDIFF" then return self~between(a, b)
    when "MIDNIGHT_SECONDS" then do; t = self~time(a); return t[1] * 3600 + t[2] * 60 + t[3]; end
    when "DAYOFWEEK" then return (self~days(self~date(a)) + 1) // 7 + 1
    when "DAYOFWEEK_ISO" then return self~days(self~date(a)) // 7 + 1
    when "DAYOFYEAR" then do; d = self~date(a); return self~days(d) - self~days(.array~of(d[1], "01", "01")) + 1; end
    when "WEEK" then do; d = self~date(a); f = self~days(.array~of(d[1], "01", "01")); return (self~days(d) - f + (f + 1) // 7) % 7 + 1; end
    when "WEEK_ISO" then do; x = self~days(self~date(a)); thursday = x - x // 7 + 3; y = self~fromDays(thursday)[1]; return (thursday - self~days(.array~of(y, "01", "01"))) % 7 + 1; end
    when "QUARTER" then return (self~date(a)[2] - 1) % 3 + 1
    when "DAYNAME" then return word("Monday Tuesday Wednesday Thursday Friday Saturday Sunday", self~days(self~date(a)) // 7 + 1)
    when "MONTHNAME" then return word("January February March April May June July August September October November December", self~date(a)[2])
    when "LAST_DAY" then do; d = self~date(a); d[3] = self~lastOf(d[1], d[2]); return self~iso(d); end
    when "ADD_MONTHS" then do; d = self~date(a); last = d[3] = self~lastOf(d[1], d[2]); d = self~months(d, self~whole(b)); if last then d[3] = self~lastOf(d[1], d[2]); return self~iso(d); end
    when "DATEADD" then return self~added(a, self~whole(b), values[3])
    when "NOW" then return a
    when "VARCHAR_FORMAT" then return self~formatted(a, b)
    when "LN", "LOG10" then do; a = self~number(a); if a <= 0 then call wrong "SQL0802", name "of a number that is not above zero."; if name == "LN" then return rxcalclog(a, 16) + 0; return rxcalclog10(a, 16) + 0; end
    when "EXP" then return rxcalcexp(self~number(a), 16) + 0
    when "FLOAT" then return self~number(a) + 0
    otherwise call wrong "SQL0204", name "is not modelled."
  end
::method number private
  use strict arg v
  v = v~strip; if \v~datatype("N") then call wrong "SQL0420", "'"v"' is no number."; if v~upper~pos("E") > 0 then return trunc(v, 30)~strip("T", "0")~strip("T", "."); return v
::method whole private
  use strict arg v
  return trunc(self~number(v))
::method digitsOf private                  /* without sign and point */
  use strict arg v
  return self~number(v)~changeStr(".", "")~changeStr("-", "")~changeStr("+", "")
::method rounded private                   /* away from zero; the number keeps its places */
  use strict arg a, places, round
  if places == .nil then places = 0; places = self~whole(places); p = a~pos("."); s = 0; if p > 0 then s = a~length - p; if places >= s then return a; f = 10 ** abs(places); if places < 0 then f = 1 / f
  x = abs(a) * f; if round then x = trunc(x + 0.5); else x = trunc(x); x = x / f; if a < 0 then x = -x; return trunc(x, s)
::method text private                      /* a number as CHAR and VARCHAR have it: .50 and -1.00 */
  use strict arg v
  v = self~number(v); sign = ""; if v~left(1) == "-" then do; sign = "-"; v = v~substr(2); end; if v~left(1) == "+" then v = v~substr(2); if v~pos(".") > 0 then do; v = v~strip("L", "0"); if v~right(1) == "." then v = v~left(v~length - 1); if v == "" then v = "0"; end; if v = 0 then sign = ""; return sign || v
/* a part of a duration: 1 years, 2 months, 3 days, 4 hours, 5 minutes, 6 seconds. That of two timestamps has six decimals, yyyymmddhhmmss.ffffff; of two dates yyyymmdd, of two times hhmmss */
::method part private
  use strict arg a, n
  numeric digits 31; v = trunc(a); if a~pos(".") > 0 then do; w = v % 1000000; v = v // 1000000; if n < 4 then v = w; end; else if n > 3 & abs(v) > 999999 then v = v // 1000000; select case n; when 1 then return v % 10000; when 2 then return v // 10000 % 100; when 4 then return v % 10000; when 5 then return v // 10000 % 100; otherwise return v // 100; end
/* TIMESTAMPDIFF(n, CHAR(a - b)): a year counts 365 days and a month 30, as IBM says */
::method between private
  use strict arg n, a
  numeric digits 31; a = a~strip~translate(".", ","); if \a~datatype("N") then call wrong "SQL0171", "TIMESTAMPDIFF takes the text of a difference of two timestamps, not '"a"'."; if a~pos(".") = 0 then a = a".0"; s = sign(a); a = abs(a); if a~pos(".") = 0 then a = a".0"; p = .array~new; do i = 1 to 6; p~append(self~part(a, i)); end
  m = p[1] * 12 + p[2]; d = p[1] * 365 + p[2] * 30 + p[3]; select case n + 0; when 256 then v = p[1]; when 128 then v = m % 3; when 64 then v = m; when 32 then v = d % 7; when 16 then v = d; when 8 then v = d * 24 + p[4]; when 4 then v = (d * 24 + p[4]) * 60 + p[5]; when 2 then v = ((d * 24 + p[4]) * 60 + p[5]) * 60 + p[6]
    when 1 then v = (((d * 24 + p[4]) * 60 + p[5]) * 60 + p[6]) * 1000000 + a~substr(a~pos(".") + 1)~left(6, 0); otherwise call wrong "SQL0171", "TIMESTAMPDIFF takes 1, 2, 4, 8, 16, 32, 64, 128 or 256, not" n"."; end; return s * v
/* date - date is a number yyyymmdd, time - time hhmmss, timestamp - timestamp yyyymmddhhmmss.ffffff, each of years, months, days ...: IBM's page "Datetime arithmetic" (v0.1-dev97) */
::method difference private
  use strict arg a, b, kind
  if kind == "T" then do; x = self~time(a); y = self~time(b); n = x[1] * 3600 + x[2] * 60 + x[3] - y[1] * 3600 - y[2] * 60 - y[3]; s = sign(n); n = abs(n); return s * (n % 3600 * 10000 + n // 3600 % 60 * 100 + n // 60); end
  x = self~date(a); y = self~date(b); p = .array~of("00", "00", "00", "000000"); q = p; if kind == "Z" then do; p = self~time(a); q = self~time(b); end; s = 1; if x~makeString("L", "") || p~makeString("L", "") << y~makeString("L", "") || q~makeString("L", "") then do; s = -1; t = x; x = y; y = t; t = p; p = q; q = t; end
  f = (p[1] * 3600 + p[2] * 60 + p[3] + p[4] / 1000000) - (q[1] * 3600 + q[2] * 60 + q[3] + q[4] / 1000000); d1 = y[3] + 0; if f < 0 then do; f += 86400; d1 += 1; end      /* a day is borrowed */
  m1 = y[2] + 0; y1 = y[1] + 0; d = x[3] - d1; if d < 0 then do; d += self~lastOf(y1, y[2] + 0); m1 += 1; end; m = x[2] - m1; if m < 0 then do; m += 12; y1 += 1; end; n = ((x[1] - y1) * 100 + m) * 100 + d; if kind \== "Z" then return s * n
  return format(s * (n * 1000000 + f % 3600 * 10000 + f // 3600 % 60 * 100 + f // 60), , 6)~strip
/* a value for a column: I INTEGER, S SMALLINT, J BIGINT, L DATE, T TIME, Z TIMESTAMP; limits, and the one form that the file keeps */
::method assign
  use strict arg v, kind, name
  if "ISJ"~pos(kind) > 0 then do
    v = v~strip; if \v~datatype("N") then call wrong "SQL0408", "The value '"v"' is no number, and column" name "is one."; n = trunc(v); most = word("2147483647 32767 9223372036854775807", "ISJ"~pos(kind)); if n > most | n < -most - 1 then call wrong "SQL0406", "Value out of range for column" name":" n", and the column is" word("INTEGER SMALLINT BIGINT", "ISJ"~pos(kind))"."; return n; end
  if v~datatype("N") then if \(kind == "T" & v~strip~pos(".") > 1) then call wrong "SQL0408", "The value" v~strip "is a number, and column" name "is" word("DATE TIME TIMESTAMP", "LTZ"~pos(kind))"."; if kind == "L" then return self~iso(self~date(v)); if kind == "T" then do; t = self~time(v); return t[1]":"t[2]":"t[3]; end; return self~stamp(v)
::method cast private
  use strict arg v, type, p, s, number
  d = 0; if number \== .false then do; d = number; number = .true; if d > 0 & v~datatype("N") & type~pos("CHAR") > 0 then v = format(v, , d)~strip; end      /* VARCHAR(COALESCE(D, 10)) of a DEC(9,2) is 10.00 (v0.1-dev94) */
  select case type
    when "INTEGER", "SMALLINT", "BIGINT" then do; n = trunc(self~number(v)); most = 2147483647; if type == "SMALLINT" then most = 32767; if type == "BIGINT" then most = 9223372036854775807; if n > most | n < -most - 1 then call wrong "SQL0802", v "does not fit" type"."; return n; end
    when "DECIMAL" then do; n = trunc(self~number(v), s); if abs(trunc(n))~length - (trunc(n) = 0) > p - s then call wrong "SQL0802", v "does not fit DECIMAL("p","s")."; if n = 0 then n = trunc(0, s); return n; end
    when "FLOAT" then return self~number(v) + 0
    when "CHAR" then do; if number then do; v = self~text(v); if v~length > p then call wrong "SQL0433", "The number" v "is longer than CHAR("p")."; end; return v~left(p); end
    when "VARCHAR" then do; if number then do; v = self~text(v); if v~length > p then call wrong "SQL0433", "The number" v "is longer than VARCHAR("p")."; end; if v~length > p then return v~left(p); return v; end
    when "DATE" then return self~iso(self~date(v))
    when "TIME" then do; t = self~time(v); return t[1]":"t[2]":"t[3]; end
    when "TIMESTAMP" then return self~stamp(v)
    otherwise call wrong "SQL0084", "CAST to" type "is not modelled."
  end
/* ---- dates: 2026-01-31, 01/31/2026, 31.01.2026, a timestamp, or a number of days.  -> .Array(year, month, day) with their zeros ---- */
::method date private
  use strict arg v
  v = v~strip; if v~datatype("W") & v~length < 8 then do; if v < 1 then call wrong "SQL0183", v "is no number of days."; return self~fromDays(v - 1); end
  select; when v~matchChar(5, "-") & v~matchChar(8, "-") then parse var v y "-" m "-" d 11 rest; when v~matchChar(3, "/") & v~matchChar(6, "/") then parse var v m "/" d "/" y 11 rest; when v~matchChar(3, ".") & v~matchChar(6, ".") & v~length >= 10 then parse var v d "." m "." y 11 rest; otherwise call wrong "SQL0180", "'"v"' is no date."; end
  if rest \== "" then if "- T"~pos(rest~left(1)) = 0 then call wrong "SQL0180", "'"v"' is no date."; if \(y~datatype("W") & m~datatype("W") & d~datatype("W")) | y~length \= 4 then call wrong "SQL0180", "'"v"' is no date."
  if y < 1 | m < 1 | m > 12 then call wrong "SQL0181", "'"v"' is a date that there is not."; if d < 1 | d > self~lastOf(y, m) then call wrong "SQL0181", "'"v"' is a date that there is not."; return .array~of(y, m~right(2, "0"), d~right(2, "0"))
::method lastOf private
  use strict arg y, m
  if m = 2 then return 28 + (y // 4 = 0 & (y // 100 \= 0 | y // 400 = 0)); return word("31 28 31 30 31 30 31 31 30 31 30 31", m + 0)
::method days private                      /* 0: 1 January 0001, a Monday */
  use strict arg d
  return date("B", d[1] || d[2] || d[3], "S")
::method fromDays private
  use strict arg n
  s = date("S", n, "B"); return .array~of(s~left(4), s~substr(5, 2), s~right(2))
::method iso private
  use strict arg d
  return d[1]~right(4, "0")"-"d[2]~right(2, "0")"-"d[3]~right(2, "0")
::method time private                      /* of a time or a timestamp -> .Array(hour, minute, second, microseconds) */
  use strict arg v
  v = v~strip; f = "000000"; if v~length >= 19 & v~matchChar(5, "-") then v = v~substr(12); if v~length = 10 & v~matchChar(5, "-") then return .array~of("00", "00", "00", f); w = v~upper; half = ""; if w~right(2) == "AM" | w~right(2) == "PM" then do; half = w~right(2); w = w~left(w~length - 2)~strip; end
  w = w~translate("::", ".,"); parse var w h ":" m ":" s ":" x; if s == "" then s = "00"; if x \== "" then f = x~left(6, "0"); if \(h~datatype("W") & m~datatype("W") & s~datatype("W")) then call wrong "SQL0180", "'"v"' is no time."; if half \== "" then do; h = h // 12; if half == "PM" then h += 12; end
  if h > 24 | m > 59 | s > 59 | h < 0 then call wrong "SQL0181", "'"v"' is a time that there is not."; return .array~of(h~right(2, "0"), m~right(2, "0"), s~right(2, "0"), f)
::method stamp private
  use strict arg v
  t = self~time(v); return self~iso(self~date(v))"-"t[1]"."t[2]"."t[3]"."t[4]
::method months private
  use strict arg d, n
  k = d[1] * 12 + d[2] - 1 + n; y = k % 12; m = k // 12 + 1; if y < 1 | y > 9999 then call wrong "SQL0183", "The result is no date."; return .array~of(y~right(4, "0"), m~right(2, "0"), min(d[3], self~lastOf(y, m))~right(2, "0"))
::method added private                     /* x + n DAYS, for a date, a time or a timestamp */
  use strict arg v, n, unit
  v = v~strip; time = v~length <= 8 & (v~matchChar(3, ":") | v~matchChar(3, ".")); stamp = v~length > 10; clock = wordPos(unit, "HOUR MINUTE SECOND MICROSECOND") > 0
  if time then do; if \clock then call wrong "SQL0182", "A time takes HOURS, MINUTES and SECONDS."; t = self~time(v); x = (t[1] * 3600 + t[2] * 60 + t[3] + n * word("3600 60 1", wordPos(unit, "HOUR MINUTE SECOND"))) // 86400; if x < 0 then x += 86400; h = x % 3600; m = x // 3600 % 60; s = x // 60; return h~right(2, "0")":"m~right(2, "0")":"s~right(2, "0"); end
  if clock & \stamp then call wrong "SQL0182", "A date takes YEARS, MONTHS and DAYS."; d = self~date(v); t = self~time(v)
  select case unit; when "YEAR" then d = self~months(d, n * 12); when "MONTH" then d = self~months(d, n); when "DAY" then d = self~shifted(d, n); otherwise
      x = (t[1] * 3600 + t[2] * 60 + t[3]) * 1000000 + t[4] + n * word("3600000000 60000000 1000000 1", wordPos(unit, "HOUR MINUTE SECOND MICROSECOND")); day = 86400000000; k = x % day; x = x // day; if x < 0 then do; x += day; k -= 1; end; d = self~shifted(d, k); s = x % 1000000
      t = .array~of((s % 3600)~right(2, "0"), (s // 3600 % 60)~right(2, "0"), (s // 60)~right(2, "0"), (x // 1000000)~right(6, "0")); end
  if stamp then return self~iso(d)"-"t[1]"."t[2]"."t[3]"."t[4]; return self~iso(d)
::method shifted private
  use strict arg d, n
  x = self~days(d) + n; if x < 0 | x > 3652058 then call wrong "SQL0183", "The result is no date."; return self~fromDays(x)
::method shown private                     /* CHAR(date, USA) */
  use strict arg v, how
  if v~strip~length <= 8 then do; t = self~time(v); if how == "USA" then do; h = t[1] // 12; if h = 0 then h = 12; return h~right(2, "0")":"t[2] word("AM PM", 1 + (t[1] >= 12 & t[1] < 24)); end; c = "."; if how == "JIS" then c = ":"; return t[1]c || t[2]c || t[3]; end
  d = self~date(v); select case how; when "ISO", "JIS" then return self~iso(d); when "USA" then return d[2]"/"d[3]"/"d[1]; when "EUR" then return d[3]"."d[2]"."d[1]; otherwise call wrong "SQL0084", "The format" how "is not modelled: ISO, USA, EUR, JIS."; end
::method formatted private                 /* VARCHAR_FORMAT(timestamp, 'YYYY-MM-DD HH24:MI:SS') */
  use strict arg v, f
  if v~datatype("N") then call wrong "SQL0084", "VARCHAR_FORMAT of a number is not modelled."; d = self~date(v); t = self~time(v); out = ""; u = f~upper; i = 1; day = self~days(d)
  do while i <= f~length
    hit = .false
    do w over .array~of("YYYY", "MONTH", "HH24", "HH12", "NNNNNN", "FF6", "MON", "DAY", "DDD", "YY", "MM", "DD", "DY", "HH", "MI", "SS", "AM", "PM", "Q")
      if u~substr(i, w~length) \== w then iterate; hit = .true; i += w~length; h = t[1] // 12; if h = 0 then h = 12; month = word("JANUARY FEBRUARY MARCH APRIL MAY JUNE JULY AUGUST SEPTEMBER OCTOBER NOVEMBER DECEMBER", d[2]); name = word("MONDAY TUESDAY WEDNESDAY THURSDAY FRIDAY SATURDAY SUNDAY", day // 7 + 1)
      select case w; when "YYYY" then out = out || d[1]; when "YY" then out = out || d[1]~right(2); when "MM" then out = out || d[2]; when "DD" then out = out || d[3]; when "DDD" then out = out || (day - self~days(.array~of(d[1], "01", "01")) + 1)~right(3, "0"); when "HH24" then out = out || t[1]; when "HH12", "HH" then out = out || h~right(2, "0"); when "MI" then out = out || t[2]; when "SS" then out = out || t[3]
        when "NNNNNN", "FF6" then out = out || t[4]; when "AM", "PM" then out = out || word("AM PM", 1 + (t[1] >= 12)); when "MON" then out = out || month~left(3); when "MONTH" then out = out || month; when "DY" then out = out || name~left(3); when "DAY" then out = out || name; otherwise out = out || ((d[2] - 1) % 3 + 1); end
      leave
    end
    if hit then iterate; c = f~subChar(i); if c~datatype("M") then call wrong "SQL0171", "VARCHAR_FORMAT: '"f"' has a letter that means nothing here."; out = out || c; i += 1
  end
  return out
/* the same for the rest of the platform.  tell: the message as an answer, "" when all is well */
::routine as400Assigned public
  use strict arg v, kind, name, tell = .false
  signal on syntax; x = .As400SqlScalars~new~assign(v~string, kind, name); if \tell then return x; if "LTZ"~pos(kind) > 0 & x \== v~string~strip("T") then return "SQL0180: '"v"' in column" name "has not the form that a file keeps."; return ""
syntax: c = condition("O"); t = c~message; if c~additional \== .nil then if c~additional~items > 0 then t = c~additional[1]~string; if t~left(3) \== "SQL" then t = "SQL0180: '"v"' does not fit column" name"."; if tell then return t; parse var t id ": " t; call as400Escape id, t
::routine wrong
  use strict arg id, text
  raise syntax 93.900 array(id":" text)
::routine registered
  use strict arg name, provider, least, most
  signal on syntax; .SQLFunctionRegistry~register(name, provider, least, most)
syntax: return

/* ---- the statement with the names of this file, before anything else reads it ---- */
::routine as400SqlScalarNames public
  use strict arg text
  verb = text~word(1)~upper; if wordPos(verb, "SELECT UPDATE DELETE INSERT WITH MERGE VALUES") = 0 then if \(verb == "CREATE" & as400SqlMasked(text)~wordPos("VIEW") > 0) then return text
  m = as400SqlMasked(text); any = .false; do w over "( CONCAT CURRENT + -"~makeArray(" "); if m~pos(w) > 0 then any = .true; end; if \any then return text; now = moment()                /* one time for the whole statement */
  text = eachWord(text, "CONCAT", "||", .false); text = eachWord(text, "CURRENT TIMESTAMP", now, .false); text = eachWord(text, "CURRENT_TIMESTAMP", now, .false); text = emptyCall(text, "NOW", now); text = emptyCall(text, "CURDATE", "CURRENT DATE"); text = emptyCall(text, "CURTIME", "CURRENT TIME")
  text = casts(text); text = withFrom(text)
  do x over "UCASE:UPPER LCASE:LOWER IFNULL:COALESCE VALUE:COALESCE NVL:COALESCE SUBSTRING:SUBSTR CHAR_LENGTH:LENGTH CHARACTER_LENGTH:LENGTH TRUNC:ZQ9_TRUNCATE TO_CHAR:ZQ9_VARCHAR_FORMAT DOUBLE:ZQ9_FLOAT DOUBLE_PRECISION:ZQ9_FLOAT REAL:ZQ9_FLOAT DECFLOAT:ZQ9_FLOAT GREATEST:ZQ9_MAX LEAST:ZQ9_MIN"~makeArray(" "); parse var x a ":" b; text = eachWord(text, a, b, .true); end
  do x over "TIMESTAMPDIFF REPLACE LOCATE POSSTR REPEAT SPACE TRANSLATE ROUND TRUNCATE INSERT LPAD RPAD YEAR MONTH DAY DAYS DATE TIME TIMESTAMP HOUR MINUTE SECOND DAYOFWEEK DAYOFWEEK_ISO DAYOFYEAR WEEK WEEK_ISO QUARTER DAYNAME MONTHNAME LAST_DAY ADD_MONTHS MIDNIGHT_SECONDS VARCHAR_FORMAT LN LOG10 EXP FLOAT"~makeArray(" "); text = eachWord(text, x, "ZQ9_" || x, .true); end
  return durations(calls(text))
::routine moment
  t = time("L"); return "ZQ9_NOW('"date("I")"-"t~left(8)~translate(".", ":")"."t~substr(10)"')"
::routine eachWord                         /* a word outside of quotes -> another; called: only before a bracket */
  use strict arg text, old, new, called
  at = 1
  do forever
    m = as400SqlMasked(text); p = m~pos(old, at); if p = 0 then return text; at = p + 1; e = p + old~length; if p > 1 then if letter(m~subChar(p - 1)) | m~subChar(p - 1) == "." then iterate; if letter(m~substr(e, 1)) | m~substr(e, 1) == "." then iterate
    if old == "CONCAT" then if m~substr(e)~strip("L")~left(1) == "(" then do; b = m~left(p - 1)~strip("T"); if b == "" | "(,+-*/=<>|"~pos(b~right(1)) > 0 | wordPos(b~word(max(1, b~words)), "SELECT DISTINCT ALL WHERE AND OR NOT WHEN THEN ELSE BY ON IN LIKE BETWEEN HAVING SET VALUES CONCAT") > 0 then iterate; end       /* CONCAT(a, b) */
    if called then if m~substr(e)~strip("L")~left(1) \== "(" then iterate; if called then do; b = m~left(p - 1)~strip("T"); if wordPos(b~word(max(1, b~words)), "FROM JOIN INTO TABLE UPDATE") > 0 then iterate; if old == "INSERT" & b~right(5) == " THEN" & m~word(1) == "MERGE" then iterate; end
    text = text~left(p - 1) || new || text~substr(e); at = p + new~length
  end
::routine emptyCall
  use strict arg text, name, new
  at = 1; do forever; m = as400SqlMasked(text); p = m~pos(name, at); if p = 0 then return text; at = p + 1; if p > 1 then if letter(m~subChar(p - 1)) then iterate; r = m~substr(p + name~length); k = r~strip("L"); if k~left(1) \== "(" then iterate; if k~substr(2)~strip("L")~left(1) \== ")" then iterate; e = m~pos(")", p); text = text~left(p - 1) || new || text~substr(e + 1); at = p + new~length; end
::routine letter
  use strict arg c
  return c \== "" & "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@"~pos(c) > 0
::routine closes                           /* the bracket that closes the one at a place */
  use strict arg m, p
  d = 0; do i = p to m~length; c = m~subChar(i); if c == "(" then d += 1; if c == ")" then do; d -= 1; if d = 0 then return i; end; end; call wrong "SQL0104", "A bracket has no end."
::routine callAt                           /* the place of NAME ( from a place on, or 0 */
  use strict arg m, name, at
  p = m~pos(name, at); do while p > 0; ok = \letter(m~substr(p + name~length, 1)); if p > 1 then if letter(m~subChar(p - 1)) | m~subChar(p - 1) == "." then ok = .false; if ok then if m~substr(p + name~length)~strip("L")~left(1) == "(" then return p; p = m~pos(name, p + 1); end; return 0
::routine casts                            /* CAST(x AS DEC(7, 2)) -> ZQ9_CAST(x, 'DECIMAL', 7, 2) */
  use strict arg text
  do forever
    m = as400SqlMasked(text); p = callAt(m, "CAST", 1); if p = 0 then return text; o = m~pos("(", p); e = closes(m, o); inner = m~substr(o + 1, e - o - 1); a = 0; d = 0; do i = 1 to inner~length; c = inner~subChar(i); if c == "(" then d += 1; if c == ")" then d -= 1; if d = 0 & inner~substr(i, 4) == " AS " then a = i; end
    if a = 0 then call wrong "SQL0104", "CAST(expression AS type)."; x = text~substr(o + 1, a - 1)~strip; t = inner~substr(a + 4)~strip; n = ""; s = ""; if t~pos("(") > 0 then do; parse var t t "(" n ")" more; if more~strip \== "" then call wrong "SQL0084", "CAST to" t more~strip "is not modelled."; parse var n n "," s; n = n~strip; s = s~strip; end; t = t~space
    select
      when wordPos(t, "INT INTEGER SMALLINT BIGINT") > 0 then do; if t == "INT" then t = "INTEGER"; n = 0; s = 0; end
      when wordPos(t, "DEC DECIMAL NUM NUMERIC") > 0 then do; t = "DECIMAL"; if n == "" then n = 5; if s == "" then s = 0; end
      when wordPos(t, "FLOAT REAL DOUBLE DECFLOAT") > 0 | t == "DOUBLE PRECISION" then do; t = "FLOAT"; n = 0; s = 0; end
      when t == "CHAR" | t == "CHARACTER" then do; t = "CHAR"; if n == "" then n = 1; s = 0; end
      when t == "VARCHAR" | t == "CHAR VARYING" | t == "CHARACTER VARYING" then do; t = "VARCHAR"; if n == "" then call wrong "SQL0604", "VARCHAR needs a length."; s = 0; end
      when wordPos(t, "DATE TIME TIMESTAMP") > 0 then do; n = 0; s = 0; end
      otherwise call wrong "SQL0084", "CAST to" t "is not modelled."
    end
    if \n~datatype("W") | \s~datatype("W") then call wrong "SQL0604", "The length of" t "is no number."; if t == "DECIMAL" then if n < 1 | n > 63 | s > n then call wrong "SQL0604", "DECIMAL("n","s")."; text = text~left(p - 1) || "ZQ9_CAST(" || x || ", '"t"'," n"," s")" || text~substr(e + 1)
  end
::routine withFrom                         /* SUBSTRING(x FROM 2 FOR 1), TRIM(LEADING '0' FROM x), EXTRACT(YEAR FROM x), POSITION(a IN b), STRIP(x, L, '0') */
  use strict arg text
  do name over .array~of("SUBSTRING", "TRIM", "EXTRACT", "POSITION", "STRIP"); at = 1
    do forever
      m = as400SqlMasked(text); p = callAt(m, name, at); if p = 0 then leave; at = p + 1; o = m~pos("(", p); e = closes(m, o); inner = m~substr(o + 1, e - o - 1); t = text~substr(o + 1, e - o - 1); f = as400ScalarWord(inner, "FROM"); new = ""
      select case name
        when "SUBSTRING" then if f > 0 then do; k = as400ScalarWord(inner, "FOR"); if k = 0 then new = "SUBSTR("t~left(f - 1)~strip"," t~substr(f + 4)~strip")"; else new = "SUBSTR("t~left(f - 1)~strip"," t~substr(f + 4, k - f - 4)~strip"," t~substr(k + 3)~strip")"; end
        when "EXTRACT" then do; if f = 0 then call wrong "SQL0104", "EXTRACT(YEAR FROM date)."; new = inner~left(f - 1)~strip"("t~substr(f + 4)~strip")"; end
        when "POSITION" then do; k = as400ScalarWord(inner, "IN"); if k = 0 then call wrong "SQL0104", "POSITION(text IN text)."; new = "LOCATE("t~left(k - 1)~strip"," t~substr(k + 2)~strip")"; end
        when "TRIM" then if f > 0 then do; l = t~left(f - 1)~strip; side = "B"; w = l~word(1)~upper; k = wordPos(w, "BOTH LEADING TRAILING B L T"); if k > 0 then do; side = word("B L T B L T", k); l = l~subWord(2); end; if l == "" then l = "' '"; new = "ZQ9_STRIP("t~substr(f + 4)~strip", '"side"'," l")"; end
        otherwise do; l = as400PartsOf(t); side = "B"; c = "' '"; if l~items > 1 then do; w = l[2]~strip~upper; k = wordPos(w, "BOTH LEADING TRAILING B L T"); if k = 0 then call wrong "SQL0104", "STRIP(text, B or L or T, 'character')."; side = word("B L T B L T", k); end; if l~items > 2 then c = l[3]~strip; new = "ZQ9_STRIP("l[1]~strip", '"side"'," c")"; end
      end
      if new \== "" then text = text~left(p - 1) || new || text~substr(e + 1)
    end
  end
  return text
::routine as400ScalarWord                  /* a word at the level of a text */
  use strict arg m, w
  d = 0; do i = 1 to m~length; c = m~subChar(i); if c == "(" then d += 1; else if c == ")" then d -= 1; else if d = 0 then if m~substr(i, w~length) == w then do; ok = \letter(m~substr(i + w~length, 1)); if i > 1 then if letter(m~subChar(i - 1)) then ok = .false; if ok then return i; end; end; return 0
::routine calls                            /* MAX(a, b), DECIMAL(x, 9, 2), CHAR(d, USA) */
  use strict arg text
  do name over .array~of("MAX", "MIN", "DECIMAL", "DEC", "ZONED", "CHAR", "VARCHAR", "SMALLINT"); at = 1
    do forever
      m = as400SqlMasked(text); p = callAt(m, name, at); if p = 0 then leave; at = p + 1; o = m~pos("(", p); e = closes(m, o); l = as400PartsOf(text~substr(o + 1, e - o - 1)); n = l~items; new = ""; if l[1]~strip~word(1)~upper == "SELECT" then iterate
      select
        when name == "MAX" | name == "MIN" then if n > 1 then new = "ZQ9_"name || text~substr(o, e - o + 1)
        when name == "SMALLINT" then new = "ZQ9_CAST("l[1]~strip", 'SMALLINT', 0, 0)"
        when wordPos(name, "DECIMAL DEC ZONED") > 0 then do; k = -1; s = 0; if n > 1 then k = l[2]~strip; if n > 2 then s = l[3]~strip; if \k~datatype("W") | \s~datatype("W") then call wrong "SQL0084", name "takes whole numbers for its length here."; new = "ZQ9_CAST("l[1]~strip", 'DECIMAL'," k"," s")"; end
        otherwise do; k = 0; if n > 1 then do; w = l[2]~strip~upper; if wordPos(w, "ISO USA EUR JIS") > 0 then do; text = text~left(p - 1) || "ZQ9_CHARDATE("l[1]~strip", '"w"')" || text~substr(e + 1); iterate; end; k = w; if \k~datatype("W") then call wrong "SQL0084", name "takes a whole number, ISO, USA, EUR or JIS here."; end; new = "ZQ9_CAST("l[1]~strip", '"name"'," k", 0)"; end
      end
      if new \== "" then text = text~left(p - 1) || new || text~substr(e + 1)
    end
  end
  return text
::routine durations                        /* x + 1 DAY, x - N MONTHS -> ZQ9_DATEADD(x, 1, 'DAY') */
  use strict arg text
  at = 1
  do forever
    m = as400SqlMasked(text); hit = 0; do u over "YEARS YEAR MONTHS MONTH DAYS DAY HOURS HOUR MINUTES MINUTE SECONDS SECOND MICROSECONDS MICROSECOND"~makeArray(" "); p = m~pos(u, at); do while p > 0; ok = p > 1 & \letter(m~substr(p + u~length, 1)) & m~substr(p + u~length)~strip("L")~left(1) \== "("; if ok then ok = \letter(m~subChar(p - 1)) & m~subChar(p - 1) \== "."; if ok then leave; p = m~pos(u, p + 1); end; if p > 0 & (hit = 0 | p < hit) then do; hit = p; unit = u; end; end
    if hit = 0 then return text; at = hit + 1; s = before(m, hit - 1); if s = 0 then iterate; b = m~left(s - 1)~strip("T"); sign = b~right(1); if sign \== "+" & sign \== "-" then iterate; z = before(m, b~length - 1); if z = 0 then iterate; n = text~substr(s, hit - s)~strip; if sign == "-" then n = "0 -" n
    new = "ZQ9_DATEADD("text~substr(z, b~length - z)~strip"," n", '"unit~strip("T", "S")"')"; text = text~left(z - 1) || new || text~substr(hit + unit~length); at = z + new~length
  end
::routine before                           /* where the operand begins that ends at or before a place */
  use strict arg m, e
  do while e > 0; if m~subChar(e) \== " " then leave; e -= 1; end; if e < 1 then return 0; s = e; c = m~subChar(s)
  if c == ")" then do; d = 0; do while s > 0; x = m~subChar(s); if x == ")" then d += 1; if x == "(" then do; d -= 1; if d = 0 then leave; end; s -= 1; end; if s < 1 then return 0; do while s > 1; if \letter(m~subChar(s - 1)) then leave; s -= 1; end; return s; end
  if c == "~" then do; do while s > 1; if m~subChar(s - 1) \== "~" then leave; s -= 1; end; return s; end
  if m~left(e)~right(12) == "CURRENT DATE" | m~left(e)~right(12) == "CURRENT TIME" then return e - 11
  do while s > 0; if \letter(m~subChar(s)) & m~subChar(s) \== "." then leave; s -= 1; end; if s = e then return 0; return s + 1

/* ---- what depends on the type of the argument: DIGITS, LENGTH, HEX, and CHAR of a number.  known: the columns of the files ---- */
::routine as400SqlScalarTypes public
  use strict arg text, known
  do name over .array~of("DIGITS", "LENGTH", "HEX", "ZQ9_CAST"); at = 1
    do forever
      m = as400SqlMasked(text); p = callAt(m, name, at); if p = 0 then leave; at = p + 1; o = m~pos("(", p); e = closes(m, o); l = as400PartsOf(text~substr(o + 1, e - o - 1)); x = l[1]~strip; new = ""; k = .nil; c = as400Columns("SELECT" x "FROM", known); if c \== .nil then if c~items = 1 then k = c[1]; t = "VARCHAR"; if k \== .nil then t = k~typeName
      whole = as400IsWhole(x, known); number = whole | wordPos(t, "SMALLINT INTEGER BIGINT DECIMAL NUMERIC") > 0; size = 11; if number then size = k~length; if x~datatype("N") then size = x~changeStr(".", "")~changeStr("-", "")~strip("L", "0")~length; if size = 0 then size = 1; if whole then size = word("5 19 10", 1 + (t == "BIGINT") + 2 * (t \== "SMALLINT" & t \== "BIGINT"))
      select case name
        when "DIGITS" then do; if \number then call wrong "SQL0171", "DIGITS takes a number."; new = "ZQ9_DIGITS(" || x"," size")"; end
        when "LENGTH" then if number then do; b = size % 2 + 1; if whole then b = word("2 8 4", 1 + (t == "BIGINT") + 2 * (t \== "SMALLINT" & t \== "BIGINT")); if t == "NUMERIC" & \whole then b = size; new = "ZQ9_LENGTH(" || x"," b")"; end
        when "HEX" then do; if \number | t == "NUMERIC" then call wrong "SQL0084", "HEX is modelled for integers and packed numbers: what it gives for a text depends on the characters of the machine."; if whole then new = "ZQ9_HEX(" || x", 'I'," word("4 16 8", 1 + (t == "BIGINT") + 2 * (t \== "SMALLINT" & t \== "BIGINT"))")"; else new = "ZQ9_HEX(" || x", 'P'," size")"; end
        otherwise do; if l~items > 4 then iterate; type = l[2]~strip~strip("B", "'"); n = l[3]~strip; s = l[4]~strip; if type == "DECIMAL" & n = -1 then do; n = 15; if whole then n = word("5 19 11", 1 + (t == "BIGINT") + 2 * (t \== "SMALLINT" & t \== "BIGINT")); end
          if (type == "CHAR" | type == "VARCHAR") & n = 0 then do; if number then do; n = size + 2; if whole then n = word("6 20 11", 1 + (t == "BIGINT") + 2 * (t \== "SMALLINT" & t \== "BIGINT")); end; else do; n = 0; if k \== .nil then n = k~length; if n = 0 then n = 256; if type == "CHAR" & (t == "VARCHAR" | n = 256) then type = "VARCHAR"; end; end
          new = "ZQ9_CAST(" || x", '"type"'," n"," s; if number then do; d = as400PlacesOf(x, known); new = new", 'N"word("x" d, 1 + (d > 0))~changeStr("x", "")"'"; end; new = new")"; if \number then do; at = p + 1; if new == text~substr(p, e - p + 1) then iterate; end; end
      end
      if new \== "" then do; text = text~left(p - 1) || new || text~substr(e + 1); at = p + 4; end
    end
  end
  return text
