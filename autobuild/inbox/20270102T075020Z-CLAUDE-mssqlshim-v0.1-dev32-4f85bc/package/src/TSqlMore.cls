/* TSqlMore.cls - more functions of T-SQL (v0.1-dev29): CONVERT with a style, FORMAT, TRY_CAST, QUOTENAME, PATINDEX, LOG, the operators & | ^ and others, and the functions
 * of texts that count characters, not bytes.  Measure: Microsoft's pages.  Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "TSqlText.cls"
::requires "TSqlFunctions.cls"
::requires "NoSQLServer.cls"
::requires "rxmath" LIBRARY
::options digits 40

::class TSqlMore public
::constant LIST "TSQLSUBSTRING:3:3 TSQLLEFT:2:2 TSQLRIGHT:2:2 TSQLUPPER:1:1 TSQLLOWER:1:1 TSQLLEN:1:1 TSQLREVERSE:1:1 TSQLREPLACE:3:3 TSQLCHARINDEX:2:3 TSQLSTUFF:4:4 TSQLDATALENGTH:2:2 TSQLCONVERT:4:4 TSQLTRY:4:4 TSQLAND:2:2 TSQLOR:2:2 TSQLXOR:2:2 TSQLROUND:2:3 PATINDEX:2:2 UNICODE:1:1 QUOTENAME:1:2 FORMAT:2:3 SQUARE:1:1 EXP:1:1 LOG:1:2 LOG10:1:1 PI:0:0 SIN:1:1 COS:1:1 TAN:1:1 ASIN:1:1 ACOS:1:1 ATAN:1:1 ATN2:2:2 COT:1:1 DEGREES:1:1 RADIANS:1:1 ISDATE:1:1 TRANSLATE:3:3 SOUNDEX:1:1 DIFFERENCE:2:2 STRING_ESCAPE:2:2 GREATEST:1:254 LEAST:1:254 PARSENAME:2:2 TSQLEOMONTH:1:2 DATETIMEFROMPARTS:7:7 TIMEFROMPARTS:5:5 TSQLNCHAR:1:1"
::method install class
  expose installed
  if installed == .true then return; installed = .true; me = self~new
  do f over self~LIST~makeArray(" "); parse var f n ":" least ":" most; if \.SQLFunctionRegistry~has(n) then call registered n, me, least, most; end
::method init
  expose old
  old = .TSqlFunctions~new
::method sqlFunction
  expose old
  use strict arg name, values, references
  n = values~size; a = .nil; b = .nil; if n > 0 then a = values[1]; if n > 1 then b = values[2]
  if name == "GREATEST" | name == "LEAST" then do; best = .nil; do v over values; if v == .nil then iterate; if best == .nil then do; best = v; iterate; end; if datatype(v, "N") & datatype(best, "N") then c = sign(v - best); else c = self~order(v, best); if name == "GREATEST" & c > 0 | name == "LEAST" & c < 0 then best = v; end; return best; end      /* NULL is passed over, as in SQL Server 2022 */
  if name == "TSQLTRY" then return self~tried(a, b, values[3], values[4]); if name == "ISDATE" then do; if a == .nil then return 0; if datatype(a, "N") & a~string~length \= 8 then return 0; return self~tried(a, "DATETIME", "", "") \== .nil; end
  if name == "STRING_ESCAPE" & b \== .nil then if b~string~lower \== "json" then call wrong 14001, "An invalid value was specified for argument 2."
  do i = 1 to n; if values[i] == .nil & \(name == "TSQLSTUFF" & i = 4) & \(name == "TSQLCHARINDEX" & i = 3) then return .nil; end
  s = ""; if n > 0 then s = a~string
  select case name
    when "TSQLSUBSTRING" then do; from = self~whole(b); l = self~whole(values[3]); if l < 0 then call wrong 537, "Invalid length parameter passed to the LEFT or SUBSTRING function."; to = from + l - 1; from = max(1, from); if to < from then return ""; return self~cut(s, from, to - from + 1); end
    when "TSQLLEFT" then do; l = self~whole(b); if l < 0 then call wrong 536, "Invalid length parameter passed to the left function."; return self~cut(s, 1, l); end
    when "TSQLRIGHT" then do; l = self~whole(b); if l < 0 then call wrong 536, "Invalid length parameter passed to the right function."; c = self~count(s); if l >= c then return s; return self~cut(s, c - l + 1, l); end
    when "TSQLUPPER" then return self~cased(s, .true)
    when "TSQLLOWER" then return self~cased(s, .false)
    when "TSQLLEN" then return self~count(s~strip("T"))
    when "TSQLREVERSE" then do; if plain(s) then return s~reverse; out = ""; do x over self~characters(s); out = x || out; end; return out; end
    when "TSQLREPLACE" then do; f = b~string; if f == "" then return s; if plain(f) then return s~caselessChangeStr(f, values[3]~string); return s~changeStr(f, values[3]~string); end
    when "TSQLCHARINDEX" then do; from = 1; if n > 2 then if values[3] \== .nil then from = max(1, self~whole(values[3])); x = self~cased(s, .true); t = self~cased(b~string, .true); if x == "" then return 0; if plain(t) then return t~pos(x, from); if from > 1 then do; p = self~cut(t, from, self~count(t))~pos(x); if p = 0 then return 0; return self~count(self~cut(t, from, self~count(t))~left(p - 1)) + from; end; p = t~pos(x); if p = 0 then return 0; return self~count(t~left(p - 1)) + 1; end
    when "TSQLSTUFF" then do; from = self~whole(b); l = self~whole(values[3]); c = self~count(s); if from < 1 | from > c | l < 0 then return .nil; new = ""; if values[4] \== .nil then new = values[4]~string; rest = ""; if from + l <= c then rest = self~cut(s, from + l, c); return self~cut(s, 1, from - 1) || new || rest; end
    when "TSQLDATALENGTH" then do; if b < 0 then return 0 - b; return self~count(s) * b; end      /* below 0: the size of a number or a date */
    when "TSQLCONVERT" then return self~styled(a, b~string, values[3]~string, values[4])
    when "TSQLAND" then return self~bits(a, b, "AND")
    when "TSQLOR" then return self~bits(a, b, "OR")
    when "TSQLXOR" then return self~bits(a, b, "XOR")
    when "TSQLROUND" then do; v = self~number(a); r = old~sqlFunction("ROUND", values, references); p = s~strip~pos("."); if p = 0 then return r; places = s~strip~length - p; if r~string~pos("E") > 0 then return r; return trunc(r, places); end      /* the places of the type stay: 1.255 to two is 1.260 */
    when "PATINDEX" then return self~pattern(s, b~string)
    when "UNICODE" then do; if s == "" then return .nil; return codeOf(self~cut(s, 1, 1)); end
    when "TSQLNCHAR" then do; c = self~whole(a); if c < 0 | c > 65535 then return .nil; return letterOf(c); end
    when "QUOTENAME" then do; q = "["; if n > 1 then q = b~string~left(1); if s~length > 128 then return .nil; select case q; when "[", "]" then return "[" || s~changeStr("]", "]]") || "]"; when "'", '"', "`" then return q || s~changeStr(q, q || q) || q; when "(", ")" then return "(" || s~changeStr(")", "))") || ")"; when "{", "}" then return "{" || s~changeStr("}", "}}") || "}"; when "<", ">" then return "<" || s~changeStr(">", ">>") || ">"; otherwise return .nil; end; end
    when "FORMAT" then do; if n > 2 then if wordPos(values[3]~string~lower, "en-us") = 0 then call wrong 50000, "Not supported by this server: FORMAT with the culture" values[3] || ". en-US is there."; return self~formatted(s~strip, b~string); end
    when "SQUARE" then do; x = self~number(a); return x * x; end
    when "EXP" then return rxcalcexp(self~number(a), 16) + 0
    when "LOG" then do; x = self~number(a); if x <= 0 then call wrong 3623, "An invalid floating point operation occurred."; if n > 1 then do; y = self~number(b); if y <= 0 | y = 1 then call wrong 3623, "An invalid floating point operation occurred."; return format(rxcalclog(x, 16) / rxcalclog(y, 16), , 14) + 0; end; return rxcalclog(x, 16) + 0; end
    when "LOG10" then do; x = self~number(a); if x <= 0 then call wrong 3623, "An invalid floating point operation occurred."; return rxcalclog10(x, 16) + 0; end
    when "PI" then return 3.14159265358979
    when "SIN" then return rxcalcsin(self~number(a), 16, "R") + 0
    when "COS" then return rxcalccos(self~number(a), 16, "R") + 0
    when "TAN" then return rxcalctan(self~number(a), 16, "R") + 0
    when "COT" then return rxcalccotan(self~number(a), 16, "R") + 0
    when "ASIN", "ACOS" then do; x = self~number(a); if abs(x) > 1 then call wrong 3623, "An invalid floating point operation occurred."; if name == "ASIN" then return rxcalcarcsin(x, 16, "R") + 0; return rxcalcarccos(x, 16, "R") + 0; end
    when "ATAN" then return rxcalcarctan(self~number(a), 16, "R") + 0
    when "ATN2" then do; y = self~number(a); x = self~number(b); pi = rxcalcpi(16); if x = 0 then do; if y = 0 then call wrong 3623, "An invalid floating point operation occurred."; return sign(y) * pi / 2; end; r = rxcalcarctan(y / x, 16, "R"); if x < 0 then if y < 0 then r -= pi; else r += pi; return r + 0; end
    when "DEGREES" then do; r = self~number(a) * 180 / rxcalcpi(16); if s~pos(".") = 0 then return trunc(r); return format(r, , 14) + 0; end
    when "RADIANS" then do; r = self~number(a) * rxcalcpi(16) / 180; if s~pos(".") = 0 then return trunc(r); return format(r, , 15) + 0; end
    when "TRANSLATE" then do; f = self~characters(b~string); t = self~characters(values[3]~string); if f~items \= t~items then call wrong 9828, "The second and third arguments of the TRANSLATE built-in function must contain an equal number of characters."; out = ""; do x over self~characters(s); u = self~cased(x, .true); do i = 1 to f~items; if self~cased(f[i], .true) == u then do; x = t[i]; leave; end; end; out = out || x; end; return out; end
    when "SOUNDEX" then return sounds(s)
    when "DIFFERENCE" then do; x = sounds(s); y = sounds(b~string); c = 0; do i = 1 to 4; c += x~subChar(i) == y~subChar(i); end; return c; end
    when "STRING_ESCAPE" then do; out = ""; do i = 1 to s~length; c = s~subChar(i); select; when c == '"' | c == "\" | c == "/" then out = out || "\" || c; when c << " " then do; k = c~c2d; select case k; when 8 then out = out || "\b"; when 9 then out = out || "\t"; when 10 then out = out || "\n"; when 12 then out = out || "\f"; when 13 then out = out || "\r"; otherwise out = out || "\u00" || c~c2x~lower; end; end; otherwise out = out || c; end; end; return out; end
    when "PARSENAME" then do; p = s~changeStr("[", "")~changeStr("]", "")~makeArray("."); k = self~whole(b); if p~items > 4 | k < 1 | k > 4 then return .nil; i = p~items - k + 1; if i < 1 then return .nil; if p[i] == "" then return .nil; return p[i]; end
    when "TSQLEOMONTH" then do; m = .TSqlFunctions~moment(s, "DATE"); if n = 1 then return old~sqlFunction("EOMONTH", .array~of(m), references); return old~sqlFunction("EOMONTH", .array~of(old~months(m~left(8) || "01", self~whole(b))), references); end
    when "DATETIMEFROMPARTS" then do; t = ""; do i = 1 to 7; if \datatype(values[i], "W") then call wrong 289, "Cannot construct data type datetime, some of the arguments have values which are not valid."; end; r = self~tried(right(a, 4, 0) || "-" || right(b, 2, 0) || "-" || right(values[3], 2, 0) right(values[4], 2, 0) || ":" || right(values[5], 2, 0) || ":" || right(values[6], 2, 0) || "." || right(values[7], 3, 0), "DATETIME", "", ""); if r == .nil then call wrong 289, "Cannot construct data type datetime, some of the arguments have values which are not valid."; return r; end
    when "TIMEFROMPARTS" then do; r = self~tried(right(a, 2, 0) || ":" || right(b, 2, 0) || ":" || right(values[3], 2, 0) || "." || right(values[4], values[5], 0)~left(7, "0"), "TIME", "", ""); if r == .nil then call wrong 289, "Cannot construct data type time, some of the arguments have values which are not valid."; return r; end
    otherwise call wrong 195, "'" || name || "' is not a recognized built-in function name."
  end
::method number private
  use strict arg v
  v = v~string~strip; if \datatype(v, "N") then call wrong 8114, "Error converting data type varchar to numeric."; return v
::method whole private
  use strict arg v
  return trunc(self~number(v))
::method order private
  use strict arg a, b
  x = self~cased(a~string, .true)~strip("T"); y = self~cased(b~string, .true)~strip("T"); return (x >> y) - (x << y)
/* ---- texts are UTF-8 here ---- */
::method count private
  use strict arg s
  if plain(s) then return s~length; return s~length - s~translate(copies("80"x, 64), xrange("80"x, "BF"x))~countStr("80"x)
::method characters private
  use strict arg s
  out = .array~new; i = 1; do while i <= s~length; e = i + 1; do while e <= s~length; c = s~subChar(e); if c << "80"x | c >> "BF"x then leave; e += 1; end; out~append(s~substr(i, e - i)); i = e; end; return out
::method cut private                       /* characters from a place on */
  use strict arg s, from, l
  if l <= 0 then return ""; if plain(s) then do; if from > s~length then return ""; return s~substr(from, min(l, s~length - from + 1)); end; c = self~characters(s); if from > c~items then return ""; return c~section(from, l)~makeString("L", "")
::method cased private
  use strict arg s, up
  if plain(s) then do; if up then return s~upper; return s~lower; end; out = .MutableBuffer~new
  do x over self~characters(s); if x~length = 1 then do; if up then out~append(x~upper); else out~append(x~lower); iterate; end; c = codeOf(x); d = otherCase(c, up); if d = c then out~append(x); else out~append(letterOf(d)); end; return out~string
::method bits private
  use strict arg a, b, how
  do v over .array~of(a, b); if \datatype(v, "W") then call wrong 402, "The data types are incompatible in the '" || word("& | ^", wordPos(how, "AND OR XOR")) || "' operator."; end
  x = d2x(a, 16); y = d2x(b, 16); select case how; when "AND" then r = bitand(x~x2c, y~x2c); when "OR" then r = bitor(x~x2c, y~x2c); otherwise r = bitxor(x~x2c, y~x2c); end; return r~c2d(8)
::method tried private                     /* NULL in place of an error */
  expose old
  use strict arg v, type, arguments, style
  if v == .nil then return .nil; signal on syntax; if style \== "" then return self~styled(v, type~string, arguments~string, style); return old~cast(v, type~string, arguments~string)
syntax: return .nil
/* ---- CONVERT(type, value, style) ---- */
::method styled private
  expose old
  use strict arg v, type, arguments, style
  if \datatype(style, "W") then call wrong 281, "'" || style || "' is not a valid style number."; t = v~string~strip; text = wordPos(type, "VARCHAR NVARCHAR CHAR NCHAR") > 0
  if text & isMoment(t) then do; r = self~dateText(t, style + 0); return old~cast(r, type, arguments); end
  if \text & wordPos(type, "DATE DATETIME DATETIME2 SMALLDATETIME") > 0 & \isMoment(t) then do
    d = .nil; select
      when wordPos(style + 0, "103 104 105 3 4 5") > 0 then do; p = t~translate("   ", "/.-"); if p~words >= 3 then d = .array~of(p~word(3), p~word(2), p~word(1)); end
      when wordPos(style + 0, "101 110 1 10") > 0 then do; p = t~translate("  ", "/-"); if p~words >= 3 then d = .array~of(p~word(3), p~word(1), p~word(2)); end
      when wordPos(style + 0, "102 111 2 11") > 0 then do; p = t~translate("  ", "/."); if p~words >= 3 then d = .array~of(p~word(1), p~word(2), p~word(3)); end
      otherwise nop; end
    if d \== .nil then do; do x over d; if \datatype(x, "W") then call wrong 241, "Conversion failed when converting date and/or time from character string."; end; if d[1]~length <= 2 then d[1] = d[1] + word("2000 1900", 1 + (d[1] > 49)); rest = ""; if p~words > 3 then rest = " " || p~subWord(4); t = right(d[1], 4, 0) || "-" || right(d[2], 2, 0) || "-" || right(d[3], 2, 0) || rest; end
    return old~cast(t, type, arguments); end
  if text & style = 1 & datatype(t, "N") & t~pos(".") > 0 then if t~length - t~pos(".") = 4 then return old~cast(grouped(format(t, , 2)~strip), type, arguments)        /* MONEY with commas */
  return old~cast(v, type, arguments)
::method dateText private                  /* a date of this server in one of the styles */
  use strict arg t, style
  hms = ""; f = ""; onlyTime = t~subChar(3) == ":"; if onlyTime then do; date = "1900-01-01"; hms = t~left(8); f = t~substr(10); end; else do; date = t~left(10); if t~length > 10 then do; hms = t~substr(12, 8); f = t~substr(21); end; end
  parse var date y "-" m "-" d; old = hms == ""; if old then do; hms = "00:00:00"; end; if f == "" then ms = "000"; else ms = f; mon = word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", m); h = hms~left(2) + 0; h12 = h // 12; if h12 = 0 then h12 = 12; half = word("AM PM", 1 + (h > 11)); yy = y~right(2); day = (d + 0)~right(2); short = h12~right(2) || ":" || hms~substr(4, 2) || half; isDate = old & \onlyTime
  select case style
    when 0, 100 then do; if isDate then return mon day y; return mon day y short; end
    when 1 then return m || "/" || d || "/" || yy
    when 101 then return m || "/" || d || "/" || y
    when 2 then return yy || "." || m || "." || d
    when 102 then return y || "." || m || "." || d
    when 3 then return d || "/" || m || "/" || yy
    when 103 then return d || "/" || m || "/" || y
    when 4 then return d || "." || m || "." || yy
    when 104 then return d || "." || m || "." || y
    when 5 then return d || "-" || m || "-" || yy
    when 105 then return d || "-" || m || "-" || y
    when 6 then return d mon yy
    when 106 then return d mon y
    when 7 then return mon d || "," yy
    when 107 then return mon d || "," y
    when 8, 24, 108 then return hms
    when 9, 109 then return mon day y h12~right(2) || ":" || hms~substr(4) || ":" || ms || half
    when 10 then return m || "-" || d || "-" || yy
    when 110 then return m || "-" || d || "-" || y
    when 11 then return yy || "/" || m || "/" || d
    when 111 then return y || "/" || m || "/" || d
    when 12 then return yy || m || d
    when 112 then return y || m || d
    when 13, 113 then return d mon y hms || ":" || ms
    when 14, 114 then return hms || ":" || ms
    when 20, 120 then do; if isDate then return date; return date hms; end
    when 21, 25, 121 then do; if isDate then return date; return date hms || "." || ms; end
    when 23 then return date
    when 126, 127 then do; if isDate then return date; if f == "" | verify(f, "0") = 0 then return date || "T" || hms; return date || "T" || hms || "." || ms; end
    otherwise call wrong 281, style "is not a valid style number when converting from datetime to a character string."
  end
/* ---- PATINDEX: % _ [abc] [a-c] [^a], without case ---- */
::method pattern private
  use strict arg p, t
  t = self~characters(self~cased(t, .true)); p = self~cased(p, .true); free = p~left(1) == "%"; if free then p = p~strip("L", "%"); parts = self~patternParts(p); last = 1; if free then last = t~items + 1
  do i = 1 to last; if self~fits(parts, 1, t, i) then return min(i, max(1, t~items)) * (t~items > 0 | parts~items = 0); end; return 0
::method patternParts private
  use strict arg p
  out = .array~new; c = self~characters(p); i = 1
  do while i <= c~items
    if c[i] == "[" then do; e = i + 1; do while e <= c~items; if c[e] == "]" & e > i + 1 then leave; e += 1; end; if e > c~items then do; out~append("=["); i += 1; iterate; end; out~append(c~section(i, e - i)~makeString("L", "")); i = e + 1; iterate; end
    if c[i] == "%" | c[i] == "_" then out~append(c[i]); else out~append("=" || c[i]); i += 1
  end
  return out
::method fits private
  use strict arg parts, k, t, i
  do while k <= parts~items
    x = parts[k]; if x == "%" then do; if k = parts~items then return .true; do j = i to t~items + 1; if self~fits(parts, k + 1, t, j) then return .true; end; return .false; end
    if i > t~items then return .false; c = t[i]
    select; when x == "_" then nop; when x~left(1) == "=" then if x~substr(2) \== c then return .false; otherwise do; set = self~characters(x~substr(2)); no = set~items > 0; if no then no = set[1] == "^"; if no then set = set~section(2); hit = .false; j = 1; do while j <= set~items; if j + 2 <= set~items then if set[j + 1] == "-" then do; if c >>= set[j] & c <<= set[j + 2] then hit = .true; j += 3; iterate; end; if set[j] == c then hit = .true; j += 1; end; if hit = no then return .false; end; end
    k += 1; i += 1
  end
  return i > t~items
/* ---- FORMAT, in en-US ---- */
::method formatted private
  use strict arg t, f
  if f == "" then return t; if isMoment(t) then return self~dateFormat(t, f); if \datatype(t, "N") then call wrong 8116, "Argument data type varchar is invalid for argument 1 of format function."; k = f~left(1)~upper; n = f~substr(2)
  if f~length <= 3 & k~datatype("U") & (n == "" | datatype(n, "W")) then select case k
    when "N", "F", "C" then do; if n == "" then n = 2; r = format(abs(t), , n)~strip; if k \== "F" then r = grouped(r); minus = t < 0 & r~translate("000000000", "123456789") \== r; if k == "C" then do; if minus then return "-$" || r; return "$" || r; end; if minus then return "-" || r; return r; end
    when "P" then do; if n == "" then n = 2; r = grouped(format(abs(t) * 100, , n)~strip); if t < 0 then r = "-" || r; return r || "%"; end
    when "D" then do; if \datatype(t, "W") then return .nil; if n == "" then n = 0; r = (abs(t) + 0)~string; if r~length < n then r = r~right(n, "0"); if t < 0 then r = "-" || r; return r; end
    when "X" then do; if \datatype(t, "W") then return .nil; if t < 0 then r = d2x(t, 8); else r = d2x(t); if n \== "" then if r~length < n then r = r~right(n, "0"); if f~left(1) == "x" then r = r~lower; return r; end
    when "G" then return t + 0
    otherwise call wrong 50000, "Not supported by this server: FORMAT with" f || "."
  end
  parse var f plus ";" minus ";" zero; if zero \== "" & t = 0 then return self~custom(0, zero); if minus \== "" & t < 0 then return self~custom(abs(t), minus); if t < 0 then return "-" || self~custom(abs(t), plus); return self~custom(t, plus)
::method custom private                    /* 0 # , . % and words */
  use strict arg v, f
  clean = ""; i = 1; marks = ""; before = ""; after = ""; seen = .false; do while i <= f~length; c = f~subChar(i); if c == "'" | c == '"' then do; e = f~pos(c, i + 1); if e = 0 then e = f~length + 1; x = f~substr(i + 1, e - i - 1); if seen then after = after || x; else before = before || x; i = e + 1; iterate; end; if c == "\" then do; x = f~substr(i + 1, 1); if seen then after = after || x; else before = before || x; i += 2; iterate; end
    if "0#.,"~pos(c) > 0 then do; if after \== "" then call wrong 50000, "Not supported by this server: FORMAT with" f || "."; clean = clean || c; seen = .true; end; else do; if c == "%" then marks = "%"; if seen then after = after || c; else before = before || c; end; i += 1; end
  if clean == "" then return before || after; if marks == "%" then v = v * 100; parse var clean w "." d; d = d~changeStr(",", ""); commas = w~pos(",") > 0; w = w~changeStr(",", ""); r = format(v, , d~length)~strip; parse var r rw "." rd; do while rd~length > 0; if d~subChar(rd~length) \== "#" | rd~right(1) \== "0" then leave; rd = rd~left(rd~length - 1); end
  least = 0; if w~pos("0") > 0 then least = w~length - w~pos("0") + 1; if rw = 0 then rw = ""; if rw~length < least then rw = rw~right(least, "0"); if commas then rw = grouped(rw); r = rw; if rd \== "" then r = r || "." || rd; return before || r || after
::method dateFormat private
  use strict arg t, f
  if t~subChar(3) == ":" then t = "1900-01-01" t; date = t~left(10); parse var date y "-" m "-" d; hms = "00:00:00"; fr = "0000000"; if t~length > 10 then do; hms = t~substr(12, 8); fr = t~substr(21)~left(7, "0"); end; h = hms~left(2); h12 = h // 12; if h12 = 0 then h12 = 12; mi = hms~substr(4, 2); s = hms~right(2)
  month = word("January February March April May June July August September October November December", m); day = word("Monday Tuesday Wednesday Thursday Friday Saturday Sunday", .DateTime~new(y + 0, m + 0, d + 0)~baseDate // 7 + 1); half = word("AM PM", 1 + (h > 11)); out = ""
  if f~length = 1 then select case f; when "d" then f = "M/d/yyyy"; when "D" then f = "dddd, MMMM d, yyyy"; when "t" then f = "h:mm tt"; when "T" then f = "h:mm:ss tt"; when "g" then f = "M/d/yyyy h:mm tt"; when "G" then f = "M/d/yyyy h:mm:ss tt"; when "s" then f = "yyyy'-'MM'-'dd'T'HH':'mm':'ss"; when "u" then f = "yyyy-MM-dd HH:mm:ss'Z'"; when "M", "m" then f = "MMMM d"; when "Y", "y" then f = "MMMM yyyy"; otherwise call wrong 50000, "Not supported by this server: FORMAT with" f || "."; end
  i = 1; do while i <= f~length
    c = f~subChar(i); if c == "'" | c == '"' then do; e = f~pos(c, i + 1); if e = 0 then e = f~length + 1; out = out || f~substr(i + 1, e - i - 1); i = e + 1; iterate; end; if c == "\" then do; out = out || f~substr(i + 1, 1); i += 2; iterate; end
    k = 1; do while f~substr(i + k, 1) == c; k += 1; end; two = 1 + (k > 1)
    select case c
      when "y" then if k >= 3 then out = out || y; else if k = 2 then out = out || y~right(2); else out = out || (y~right(2) + 0)
      when "M" then select case k; when 1 then out = out || (m + 0); when 2 then out = out || m; when 3 then out = out || month~left(3); otherwise out = out || month; end
      when "d" then select case k; when 1 then out = out || (d + 0); when 2 then out = out || d; when 3 then out = out || day~left(3); otherwise out = out || day; end
      when "H" then if k = 1 then out = out || (h + 0); else out = out || h
      when "h" then if k = 1 then out = out || h12; else out = out || h12~right(2, "0")
      when "m" then if k = 1 then out = out || (mi + 0); else out = out || mi
      when "s" then if k = 1 then out = out || (s + 0); else out = out || s
      when "f" then out = out || fr~left(min(k, 7))
      when "t" then if k = 1 then out = out || half~left(1); else out = out || half
      otherwise do; if c~datatype("M") then call wrong 50000, "Not supported by this server: the letter" c "in FORMAT."; out = out || c~copies(k); end
    end
    i += k
  end
  return out
::routine plain                            /* nothing but ASCII? */
  use strict arg s
  return s~verify(xrange("80"x, "FF"x), "M") = 0
::routine isMoment
  use strict arg t
  if t~matchChar(3, ":") & t~matchChar(6, ":") then return .true; return t~length >= 10 & t~matchChar(5, "-") & t~matchChar(8, "-") & datatype(t~left(4), "W") & datatype(t~substr(6, 2), "W") & (t~length = 10 | (t~matchChar(11, " ") & t~matchChar(14, ":")))
::routine grouped
  use strict arg r
  parse var r w "." d; minus = ""; if w~left(1) == "-" then do; minus = "-"; w = w~substr(2); end; out = ""; do while w~length > 3; out = "," || w~right(3) || out; w = w~left(w~length - 3); end; out = minus || w || out; if d \== "" then out = out || "." || d; return out
::routine codeOf                           /* of one character of UTF-8 */
  use strict arg x
  n = x~length; if n = 1 then return x~c2d; c = x~subChar(1)~c2d; if n = 2 then return (c - 192) * 64 + x~subChar(2)~c2d - 128; if n = 3 then return ((c - 224) * 64 + x~subChar(2)~c2d - 128) * 64 + x~subChar(3)~c2d - 128
  return (((c - 240) * 64 + x~subChar(2)~c2d - 128) * 64 + x~subChar(3)~c2d - 128) * 64 + x~subChar(4)~c2d - 128
::routine letterOf
  use strict arg c
  if c < 128 then return d2c(c); if c < 2048 then return d2c(192 + c % 64) || d2c(128 + c // 64); return d2c(224 + c % 4096) || d2c(128 + c // 4096 % 64) || d2c(128 + c // 64)
::routine otherCase                        /* Latin, Greek and Cyrillic letters */
  use strict arg c, up
  select
    when up & (c >= 224 & c <= 254 & c \= 247 | c >= 945 & c <= 969 & c \= 962 | c >= 1072 & c <= 1103) then return c - 32
    when \up & (c >= 192 & c <= 222 & c \= 215 | c >= 913 & c <= 937 & c \= 930 | c >= 1040 & c <= 1071) then return c + 32
    when up & c = 962 then return 931
    when up & c = 255 then return 376
    when \up & c = 376 then return 255
    when up & c >= 1104 & c <= 1119 then return c - 80
    when \up & c >= 1024 & c <= 1039 then return c + 80
    when c >= 256 & c <= 311 & c \= 304 & c \= 305 | c >= 330 & c <= 375 then if up then return c - c // 2; else return c + (c // 2 = 0)
    when c >= 313 & c <= 328 | c >= 377 & c <= 382 then if up then return c - (c // 2 = 0); else return c + c // 2
    when up & wordPos(c, "940 941 942 943 972 973 974") > 0 then return word("902 904 905 906 908 910 911", wordPos(c, "940 941 942 943 972 973 974"))
    when \up & wordPos(c, "902 904 905 906 908 910 911") > 0 then return word("940 941 942 943 972 973 974", wordPos(c, "902 904 905 906 908 910 911"))
    otherwise return c
  end
::routine sounds
  use strict arg s
  s = s~upper; i = s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "M"); if i \= 1 then return "0000"; out = s~left(1); last = codeIn(out); do k = 2 to s~length while out~length < 4; c = s~subChar(k); if \c~datatype("U") then leave; n = codeIn(c); if n \== "0" & n \== "." & n \== last then out = out || n; if n \== "." then last = n; end; return out~left(4, "0")
::routine codeIn
  use strict arg c
  return c~translate("0123012.02245501262301.202", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
::routine wrong
  use strict arg number, text
  raise syntax 93.900 array(.TSqlFault~new(number, 16, text)~string)
::routine registered
  use strict arg name, provider, least, most
  signal on syntax; .SQLFunctionRegistry~register(name, provider, least, most)
syntax: return
