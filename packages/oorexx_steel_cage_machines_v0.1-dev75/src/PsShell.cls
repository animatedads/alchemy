/* PsShell.cls -- SLAM's virtual Windows PC and its PowerShell.
 * Architecture: Tom Dyer (a virtual Windows machine, C:\ paths and all, with
 *   PowerShell, so that PowerShell can be validated instead of trusted).
 * Coding: Claude (Fable 5.2), 2026-12-21.
 *
 * WinPC is the machine: a case-insensitive, case-preserving file system
 * under C:\, environment, services and processes. Nothing real is touched.
 * PsShell runs a PowerShell script on it. Two dialects:
 *   ps7   PowerShell 7 (checked against real PowerShell 7.4.6, bin/ps_oracle.rex)
 *   ps51  Windows PowerShell 5.1, the one Windows ships: no && and ||, no
 *         ternary; Out-File and > write UTF-16; .Split("ab") splits on each
 *         character; sc and curl are aliases
 * Values: a string is an ooRexx String; a number a PsN; $true, $false and
 * $null are the classes PsTrue, PsFalse and PsNull themselves; an array is an
 * ooRexx Array; a hashtable, file, service or other object is a PsObj; a
 * script block a PsBlock.
 * Errors raised as ooRexx syntax conditions, told apart by their prefix:
 *   PSERR:    an error PowerShell reports; the statement ends, the script goes on
 *   PSTHROW:  throw: the script ends
 *   PSPARSE:  the script does not parse; nothing runs
 *   "virtual PowerShell: ... is not modelled": this model does not know; SLAM hangs on
 */
::requires "PsParse.cls"
::options digits 30          /* as in PsParse.cls: no number is rounded to nine digits (found by lane virtual-ad, REQ-00018689) */
::requires "ShellBase.cls"
::requires "rxregexp.cls"

::class PsNull public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
/* what an empty pipeline gives: $null everywhere, but @() of it is empty */
::class PsVoid public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::class PsTrue public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::class PsFalse public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"

::class PsBlock public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::attribute stmts
::attribute source     /* the text between the braces, as written: the Command column of a job */
::method init
  expose stmts source
  use strict arg stmts, source = ""

/* an object with named properties: hashtable, ordered, custom, item, service,
   process, measure, pathinfo, version */
::class PsObj public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::attribute type
::attribute columns  /* the names of the properties that the console shows of it, as a table; .nil: the rule for its type. A module sets it. */
::attribute label    /* what GetType says when it is not the word for the type; otherwise "" */
::attribute keys
::attribute vals
::method init
  expose type keys vals
  use strict arg type
  keys = .array~new; vals = .directory~new; self~label = ""; self~columns = .nil
::method set
  expose keys vals
  use strict arg k, v
  if \vals~hasIndex(k~lower) then keys~append(k)
  vals[k~lower] = v
::method get
  expose vals
  use strict arg k
  return vals~at(k~lower)
::method has
  expose vals
  use strict arg k
  return vals~hasIndex(k~lower)
::method drop
  expose keys vals
  use strict arg k
  if \vals~hasIndex(k~lower) then return
  vals~remove(k~lower)
  new = .array~new
  do x over keys
    if x~lower \== k~lower then new~append(x)
  end
  keys = new

/* a date and a time of day. seconds: since 1 January 1970, as the clock of the machine counts them. The texts are those of
   PowerShell 7.4.6 without a country (InvariantGlobalization), compared on 2027-01-01. Parts of a second are not kept. */
::class PsDate public subclass PsObj
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute seconds get
::attribute utc          /* .true: the text it came from ended in Z */
::attribute exact get    /* with its part of a second, to 100 ns; no text shows the part */
::method init
  expose seconds dt exact
  use strict arg seconds
  numeric digits 30
  self~init:super("datetime"); self~utc = .false
  exact = (seconds * 10000000)~floor / 10000000
  seconds = seconds~floor
  dt = .DateTime~fromStandardDate("19700101")~addSeconds(seconds)
  self~set("Year", .PsN~new(dt~year)); self~set("Month", .PsN~new(dt~month)); self~set("Day", .PsN~new(dt~day))
  self~set("Hour", .PsN~new(dt~hours)); self~set("Minute", .PsN~new(dt~minutes)); self~set("Second", .PsN~new(dt~seconds))
  self~set("DayOfWeek", word("Monday Tuesday Wednesday Thursday Friday Saturday Sunday", dt~weekDay)); self~set("DayOfYear", .PsN~new(dt~yearDay))
::method of class                       /* from the parts -> a PsDate, or .nil when there is no such day or time */
  use strict arg year, month, day, hour = 0, minute = 0, second = 0
  numeric digits 20
  do x over .array~of(year, month, day, hour, minute, second); if \x~datatype("W") then return .nil; end
  if year < 1 | year > 9999 | month < 1 | month > 12 | day < 1 | hour < 0 | hour > 23 | minute < 0 | minute > 59 | second < 0 | second > 59 then return .nil
  if day > self~daysIn(year, month) then return .nil
  d = .DateTime~new(year + 0, month + 0, day + 0, hour + 0, minute + 0, second + 0)
  return self~new((d~baseDate - .DateTime~fromStandardDate("19700101")~baseDate) * 86400 + d~daySeconds)
::method daysIn class
  use strict arg year, month
  if month = 2 then return 28 + ((year // 4 = 0 & year // 100 \= 0) | year // 400 = 0)
  return word("31 28 31 30 31 30 31 31 30 31 30 31", month)
::method parse class                    /* the texts that are read: yyyy-MM-dd and MM/dd/yyyy, each with a time or without; otherwise .nil */
  use strict arg text
  parse value text~strip~translate(" ", "T") with day time rest
  if rest \== "" then return .nil
  if time == "" then time = "0:0:0"
  parse var time h ":" m ":" sec; if sec == "" then sec = 0
  if day~pos("-") > 0 then parse var day y "-" mo "-" d
  else parse var day mo "/" d "/" y
  if y~length \= 4 then return .nil
  return self~of(y, mo, d, h, m, sec)
::method midnight
  expose seconds
  numeric digits 20
  return self~class~new(seconds - seconds // 86400 - 86400 * (seconds // 86400 < 0))
::method plusMonths
  expose dt
  use strict arg n
  numeric digits 30
  k = dt~year * 12 + dt~month - 1 + n; y = k % 12; m = k // 12 + 1
  d = self~class~of(y, m, min(dt~day, self~class~daysIn(y, m)), dt~hours, dt~minutes, dt~seconds)
  if d == .nil | self~exact = self~seconds then return d
  return self~class~new(d~seconds + self~exact - self~seconds)
/* by the letters of .NET -> the text; .nil, with what is not modelled in missing[1] */
::method format
  expose dt
  use strict arg f, missing = (.array~new)
  if f == "" then f = "G"
  if f~length = 1 then do
    full = self~standard(f)
    if full == "" then do; missing[1] = "the date format" f; return .nil; end
    f = full
  end
  out = ""; i = 1
  months = "January February March April May June July August September October November December"
  do while i <= f~length
    c = f~subChar(i)
    if c == "'" | c == '"' then do
      k = f~pos(c, i + 1)
      if k = 0 then do; missing[1] = "a date format with an open quote"; return .nil; end
      out = out || f~substr(i + 1, k - i - 1); i = k + 1; iterate
    end
    if c == "\" then do; out = out || f~substr(i + 1, 1); i = i + 2; iterate; end
    if c == "%" then do; i = i + 1; iterate; end
    if pos(c, "fFzKg") > 0 then do; missing[1] = "the letter" c "in a date format"; return .nil; end
    if pos(c, "yMdHhmst") = 0 then do; out = out || c; i = i + 1; iterate; end
    n = 1; do while f~substr(i + n, 1) == c; n = n + 1; end
    select
      when c == "y" then do
        if n <= 2 then do; t = dt~year // 100; if n = 2 then t = t~right(2, "0"); end
        else t = dt~year~right(max(n, dt~year~length), "0")
      end
      when c == "M", n > 2 then do; t = months~word(dt~month); if n = 3 then t = t~left(3); end
      when c == "d", n > 2 then do; t = self~get("DayOfWeek"); if n = 3 then t = t~left(3); end
      when c == "t" then do; t = "AM"; if dt~hours >= 12 then t = "PM"; if n = 1 then t = t~left(1); end
      otherwise do
        select case c
          when "M" then t = dt~month
          when "d" then t = dt~day
          when "H" then t = dt~hours
          when "h" then do; t = dt~hours // 12; if t = 0 then t = 12; end
          when "m" then t = dt~minutes
          otherwise t = dt~seconds
        end
        if n > 1 then t = t~right(2, "0")
      end
    end
    out = out || t; i = i + n
  end
  return out
::method standard private
  use strict arg c
  select case c
    when "d" then return "MM/dd/yyyy"
    when "D" then return "dddd, dd MMMM yyyy"
    when "t" then return "HH:mm"
    when "T" then return "HH:mm:ss"
    when "g" then return "MM/dd/yyyy HH:mm"
    when "G" then return "MM/dd/yyyy HH:mm:ss"
    when "f" then return "dddd, dd MMMM yyyy HH:mm"
    when "F" then return "dddd, dd MMMM yyyy HH:mm:ss"
    when "s" then return "yyyy-MM-dd'T'HH:mm:ss"
    when "u" then return "yyyy-MM-dd HH:mm:ss'Z'"
    when "m", "M" then return "MMMM dd"
    when "y", "Y" then return "yyyy MMMM"
    otherwise return ""
  end

/* a length of time in whole seconds: what New-TimeSpan gives and a date less a date (v0.1-dev75, compared with 7.4.6) */
::class PsSpan public subclass PsObj
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::attribute seconds get
::method init
  expose seconds
  use strict arg seconds
  numeric digits 30
  self~init:super("timespan"); a = seconds~abs; g = 1; if seconds < 0 then g = -1
  self~set("Days", .PsN~new(a % 86400 * g)); self~set("Hours", .PsN~new(a // 86400 % 3600 * g)); self~set("Minutes", .PsN~new(a // 3600 % 60 * g)); self~set("Seconds", .PsN~new(a // 60 * g)); self~set("Milliseconds", .PsN~new(0))
  self~set("Ticks", .PsN~new(seconds * 10000000))
  do u over .array~of("TotalDays 86400", "TotalHours 3600", "TotalMinutes 60", "TotalSeconds 1"); self~set(u~word(1), .PsN~new(seconds / u~word(2), .true)); end; self~set("TotalMilliseconds", .PsN~new(seconds * 1000, .true))
::method text
  expose seconds
  numeric digits 30
  a = seconds~abs; t = (a // 86400 % 3600)~right(2, 0) || ":" || (a // 3600 % 60)~right(2, 0) || ":" || (a // 60)~right(2, 0)
  if a >= 86400 then t = a % 86400 || "." || t; if seconds < 0 then t = "-" || t; return t
::method parse class          /* [-][d.]hh:mm[:ss], or a number of days; otherwise .nil */
  use strict arg t
  t = t~strip; g = 1; if t~left(1) == "-" then do; g = -1; t = t~substr(2); end; d = 0
  if t \== "", t~verify("0123456789") = 0 then return self~new(t * 86400 * g)
  if t~pos(".") > 0, t~pos(".") < t~pos(":") then parse var t d "." t
  parse var t h ":" m ":" s; if s == "" then s = 0; do x over .array~of(d, h, m, s); if x == "" then return .nil; if x~verify("0123456789") > 0 then return .nil; end
  if h > 23 | m > 59 | s > 59 then return .nil; return self~new((d * 86400 + h * 3600 + m * 60 + s) * g)

/* JSON as PowerShell reads and writes it (v0.1-dev63). Read from 7.4.6, whose reader takes more than the standard: single quotation
   marks, names without marks, a comma at the end, comments. A text that is a day with a time becomes a date. What a fault in the
   text is called, and its place, is not modelled: the message says so. */
::class PsJson public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method init
  expose shell s i n table old
  use strict arg shell, old = .false
  table = .false
::attribute table     /* -AsHashtable */
/* -> the value, or .nil when the text is no JSON (and then self~why says what is known) */
::attribute why
::method blank private
  expose s i n
  do while i <= n
    c = s~subChar(i)
    select
      when c == " " | c == "0a"x | c == "0d"x | c == "09"x then i = i + 1
      when c == "/", s~subChar(i + 1) == "/" then do; k = s~pos("0a"x, i); if k = 0 then i = n + 1; else i = k + 1; end
      when c == "/", s~subChar(i + 1) == "*" then do; k = s~pos("*/", i + 2); if k = 0 then self~fault; i = k + 2; end
      otherwise return
    end
  end
::method fault private
  raise syntax 93.900 array("PSJSON")
::method parsed          /* the door for the shell: read, with every fault as .nil */
  use strict arg text
  signal on syntax name noValue
  return self~readAll(text)
noValue:
  c = condition("O"); t = ""; if c~additional \== .nil then if c~additional~items > 0 then t = c~additional[1]~string
  if t == "PSJSON" then return .nil
  raise propagate
::method readAll private
  expose s i n
  use strict arg text
  s = text; i = 1; n = s~length; self~why = ""
  self~blank; if i > n then self~fault
  v = self~value; self~blank
  if i <= n then self~fault
  return v
::method value private
  expose s i n shell table
  c = s~subChar(i)
  select
    when c == "{" then do
      i = i + 1; o = .PsObj~new("custom"); if table then do; o = .PsObj~new("ordered"); o~label = "OrderedHashtable"; end
      do forever
        self~blank; c = s~subChar(i)
        if c == "}" then do; i = i + 1; return o; end
        if c == '"' | c == "'" then k = self~text
        else do; e = s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$", , i); if e <= i then self~fault; k = s~substr(i, e - i); i = e; end
        self~blank; if s~subChar(i) \== ":" then self~fault
        i = i + 1; self~blank; v = self~value
        if k == "" then shell~nm("JSON with an empty name")
        if o~has(k) then do w over o~keys
          if w \== k, w~caselessEquals(k) then do
            if table then shell~nm("-AsHashtable with two names that differ in large and small letters alone")
            self~why = "Cannot convert the JSON string because it contains keys with different casing. Please use the -AsHashTable switch instead. The key that was attempted to be added to the existing key '" || w || "' was '" || k || "'."
            self~fault
          end
        end
        o~set(k, v); self~blank
        if s~subChar(i) == "," then do; i = i + 1; iterate; end
        if s~subChar(i) \== "}" then self~fault
      end
    end
    when c == "[" then do
      i = i + 1; a = .array~new
      do forever
        self~blank
        if s~subChar(i) == "]" then do; i = i + 1; return a; end
        a~append(self~value); self~blank
        if s~subChar(i) == "," then do; i = i + 1; iterate; end
        if s~subChar(i) \== "]" then self~fault
      end
    end
    when c == '"' | c == "'" then do
      t = self~text
      /* 2026-12-28T09:00:00, with a part of a second or Z behind it, is a date */
      if t~length >= 19, t~subChar(5) == "-", t~subChar(8) == "-", t~subChar(11) == "T", t~subChar(14) == ":", t~subChar(17) == ":" then do
        rest = t~substr(20); d = .PsDate~parse(t~left(19)); if d == .nil then return t
        if rest == "" then return d
        if rest == "Z" then do; d~utc = .true; return d; end
        if rest~verify("0123456789.Z+-:") = 0 then shell~nm("a date in JSON with a part of a second or with the hours of a zone")
      end
      return t
    end
    otherwise
      e = s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-.", , i); if e = 0 then e = n + 1
      if e <= i then self~fault
      w = s~substr(i, e - i); i = e
      if w == "true" then return .PsTrue; if w == "false" then return .PsFalse; if w == "null" then return .PsNull
      t = w; minus = t~left(1) == "-"; if minus then t = t~substr(2)
      if \datatype(t~left(1), "W") | \datatype(t, "N") then self~fault
      numeric digits 40
      if t~verify("0123456789") = 0 then do
        if t > 9223372036854775807 then shell~nm("a whole number in JSON of more than 64 bits")
        if minus then t = -t; return .PsN~new(t + 0)
      end
      v = .PsParser~number(t); if v == .nil then shell~nm("the number" w "in JSON"); v = .PsN~new(v~v, .true); if minus then v = v~negated
      return v
  end
::method text private
  expose s i n
  q = s~subChar(i); i = i + 1; out = ""
  do forever
    e = s~verify(q || "\", "M", i); if e = 0 then self~fault
    out = out || s~substr(i, e - i); i = e + 1
    if s~subChar(e) == q then return out
    c = s~subChar(i); i = i + 1; k = pos(c, "bfnrt")
    select
      when k > 0 then out = out || "080c0a0d09"x~subChar(k)
      when c == "u" then do
        u = self~four
        if u >= 55296, u <= 56319, s~substr(i, 2) == "\u" then do; i = i + 2; u = 65536 + (u - 55296) * 1024 + self~four - 56320; end
        out = out || psUtf8(u)
      end
      when c \== "", pos(c, '"\/''') > 0 then out = out || c
      otherwise self~fault
    end
  end
::method four private
  expose s i
  h = s~substr(i, 4); if h~verify("0123456789abcdefABCDEF") > 0 then self~fault
  i = i + 4; return x2d(h)
/* a value as JSON. The layout of Windows PowerShell 5.1 (two blanks after the colon, each level under its bracket) is from general
   knowledge; that of 7 was read from runs */
::attribute cut get
::method write
  expose cut
  use strict arg v, depth, compress
  cut = .false
  return self~out(v, depth, compress, 0)
::method out private
  expose shell old cut
  use strict arg v, left, compress, at
  kind = psKind(v)
  select
    when kind == "null" then return "null"
    when kind == "bool" then return word("false true", 1 + (v == .PsTrue))
    when kind == "str" then return self~quoted(v)
    when kind == "num" then do
      t = psNumText(v); if v~dbl, v~shown == "", t~verify(".E", "M") = 0 then t = t || ".0"
      return t
    end
    when kind == "arr" then nop
    when kind == "obj" then do
      if v~type == "datetime" then do
        if old then shell~nm("ConvertTo-Json of a date in Windows PowerShell 5.1")
        if v~exact \= v~seconds then shell~nm("ConvertTo-Json of a date with a part of a second")
        t = v~format("yyyy-MM-ddTHH:mm:ss"); if v~utc then t = t || "Z"; return '"' || t || '"'
      end
      if wordpos(v~type, "custom hashtable ordered") = 0 then shell~nm("ConvertTo-Json of an object of the type" v~type "(Select-Object with the names of the properties makes one that can be written)")
    end
    otherwise shell~nm("ConvertTo-Json of this value")
  end
  if left < 0 then do
    cut = .true
    if kind == "obj", v~type == "hashtable" then return '"System.Collections.Hashtable"'
    if kind == "obj", v~type == "ordered" then return '"System.Collections.Specialized.OrderedDictionary"'
    return self~quoted(shell~str(v))
  end
  nl = "0a"x; step = 2; gap = " "; if old then do; step = 4; gap = "  "; nl = "0d0a"x; end
  if compress then do; nl = ""; step = 0; gap = ""; end
  in = at + step; pad = nl; if \compress then pad = nl || copies(" ", in)
  parts = ""; open = "["; shut = "]"
  if kind == "arr" then do x over v
    if parts \== "" then parts = parts || ","
    parts = parts || pad || self~out(x, left - 1, compress, in)
  end
  else do
    open = "{"; shut = "}"
    do k over v~keys
      if parts \== "" then parts = parts || ","
      name = self~quoted(k) || ":" || gap; to = in; if old, \compress then to = in + name~length
      parts = parts || pad || name || self~out(v~get(k), left - 1, compress, to)
    end
  end
  if parts == "" then do; if old, \compress then return open || nl || nl || copies(" ", at) || shut; return open || shut; end
  if compress then return open || parts || shut
  return open || parts || nl || copies(" ", at) || shut
::method quoted private
  expose old
  use strict arg t
  if t~verify(xrange("00"x, "1f"x) || '"\' || "7f"x || "<>&'" || "c2"x || "e2"x, "M") = 0 then return '"' || t || '"'
  t = t~changeStr("\", "\\")~changeStr('"', '\"')
  do k = 0 to 31
    c = d2c(k); if t~pos(c) = 0 then iterate
    w = wordpos(k, "8 9 10 12 13"); if w > 0 then to = "\" || "btnfr"~subChar(w); else to = "\u00" || d2x(k, 2)~lower
    t = t~changeStr(c, to)
  end
  t = t~changeStr("c285"x, "\u0085")~changeStr("e280a8"x, "\u2028")~changeStr("e280a9"x, "\u2029")
  if old then t = t~changeStr("<", "\u003c")~changeStr(">", "\u003e")~changeStr("&", "\u0026")~changeStr("'", "\u0027")
  return '"' || t || '"'

/* the names at the head of a CSV file that is added to, and whose they are */
::class PsHead subclass Array
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute of

/* an object of somebody else: of the .NET classes that lane rexxmas-dotnet models, for one. door is who knows it (pc~objects);
   thing is what the door has for it. The door answers: get(shell, o, name), put(shell, o, name, value), call(shell, o, name, args),
   item(shell, o, index), putItem(shell, o, index, value), each(shell, o) -> an Array or .nil when it is one thing, text(shell, o). */
::class PsForeign public subclass PsObj
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute door get
::attribute thing get
::method init
  expose door thing
  use strict arg door, thing, type
  self~init:super(type)

::class PsResult public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::attribute out
::attribute err
::attribute status
::attribute effects

/* ------------------------------------------------------------------ routines */
::routine psKind public
  use strict arg v
  if v~isA(.String) then return "str"
  if v~isA(.PsN) then return "num"
  if v~isA(.Array) then return "arr"
  if v~isA(.PsObj) then return "obj"
  if v~isA(.PsBlock) then return "block"
  if v == .PsNull | v == .PsVoid then return "null"
  return "bool"

::routine psB public
  use strict arg flag
  if flag then return .PsTrue
  return .PsFalse

/* the places that a text takes on the screen: bytes of UTF-8 that only go on are not counted */
::routine psWide public
  use strict arg t
  if t~verify(xrange("80"x, "ff"x), "M") = 0 then return t~length
  return t~length - psMore(t)
::routine psMore
  use strict arg t
  n = 0; do c over t~makeArray(""); if c >>= "80"x, c <<= "bf"x then n = n + 1; end
  return n

::routine psTruthy public
  use strict arg v
  k = psKind(v)
  select
    when k == "null" then return .false
    when k == "bool" then return v == .PsTrue
    when k == "num" then return v~v \= 0
    when k == "str" then return v \== ""
    when k == "arr" then do
      if v~items = 0 then return .false
      if v~items = 1 then return psTruthy(v[1])
      return .true
    end
    otherwise return .true
  end

::routine psNumText public
  use strict arg n
  numeric digits 20
  if n~shown \== "" then return n~shown                  /* a decimal keeps its zeros: 10.50 */
  v = n~v
  if \n~dbl then do
    if v = v~trunc then return v~trunc
  end
  t = v / 1
  if n~dbl then do                     /* from 1E+15 on, and below 0.0001, .NET writes a double with an exponent */
    parse var t m "E" x; if x == "" then x = 0; sign = ""; if m~left(1) == "-" then do; sign = "-"; m = m~substr(2); end
    parse var m whole "." part; d = whole || part; x = x + whole~length - 1; k = d~verify("0"); if k = 0 then return 0
    d = d~substr(k)~strip("T", "0"); x = x - k + 1
    if x >= 15 | x < -5 + 1 then do
      if d~length > 15 then raise syntax 93.900 array("virtual PowerShell: a double with more than 15 digits is not modelled")
      t = sign || d~left(1); if d~length > 1 then t = t || "." || d~substr(2)
      if x < 0 then return t || "E-" || (-x)~right(max(2, (-x)~length), "0")
      return t || "E+" || x~right(max(2, x~length), "0")
    end
  end
  if t~pos("E") > 0 then raise syntax 93.900 array("virtual PowerShell: a number in exponent form is not modelled")
  if t~pos(".") > 0 then t = t~strip("T", "0")~strip("T", ".")
  d = t~changestr("-", "")~changestr(".", "")~strip("L", "0")
  if d~length > 15 then raise syntax 93.900 array("virtual PowerShell: a double with more than 15 digits is not modelled")
  if t == "" | t == "-" then return 0
  return t

/* round half to even, as .NET's Math.Round and [int] do */
::routine psRound public
  use strict arg v, d = 0
  numeric digits 20
  s = v * (10 ** d)
  f = s~trunc
  if s < 0, s \= f then f = f - 1
  diff = s - f
  select
    when diff < 0.5 then r = f
    when diff > 0.5 then r = f + 1
    otherwise do
      /* a tie in decimal: the double itself must be that exact value, or
         its binary form, a hair above or below, decides */
      if \psExact(v) then raise syntax 93.900 array("virtual PowerShell: rounding" v "at a tie that binary floating point decides is not modelled")
      if f // 2 = 0 then r = f
      else r = f + 1
    end
  end
  return r / (10 ** d)

/* is a decimal value held exactly by a binary double? (its fraction is a
   sum of halves, quarters, ...) */
::routine psExact public
  use strict arg v
  numeric digits 30
  f = abs(v) - abs(v)~trunc
  do 52
    if f = 0 then return .true
    f = f * 2
    f = f - f~trunc
  end
  return f = 0

/* run one statement; an error PowerShell reports ends that statement only */
::routine psStmt public
  use strict arg interp, stmt
  signal on syntax name oops
  return interp~execStmt(stmt)
oops:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(6) == "PSERR:" then do
    if interp~trying > 0 then raise propagate          /* inside try: the error ends the block and goes to catch */
    interp~fail(msg~substr(7))
    return ""
  end
  /* at the prompt of a machine: what is not modelled ends this statement and no other, and what was printed before it stays (v0.1-dev73).
     Elsewhere the decision engine must see it */
  if msg~pos("is not modelled") > 0, interp~keep, interp~pc~net \== .nil then do; interp~notHere(msg); return ""; end
  raise propagate

/* parse, or the parse error's message as a String */
::routine psParse public
  use strict arg script, dialect
  signal on syntax name oops
  return .PsParser~new(script, dialect)~parseScript
oops:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(8) == "PSPARSE:" then return msg~substr(9)
  raise propagate

/* run a script block that came from another machine; a throw ends it and is reported */
::routine psRemote public
  use strict arg interp, stmts
  signal on syntax name oops
  return interp~collect(stmts)
oops:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(8) == "PSTHROW:" then do; interp~fail(msg~substr(9)); return .array~new; end
  if msg~left(6) == "PSERR:" then do; interp~fail(msg~substr(7)); return .array~new; end
  raise propagate

/* THE PROGRAM DOOR OF A WINDOWS MACHINE (v0.1-dev25). A file typed by its path comes here: C:\tools\app.exe, .\app.exe one two,
   & 'C:\tools\app.exe' one two. This door runs nothing and says so. A package that has a processor makes a subclass, answers
   binary, and puts an object of it on the machine:   pc~programs = itsDoor   (for a CageMachine: machine~world~programs = itsDoor).
     binary(shell, path, node, words, info)
       shell   the PsShell that typed it: shell~pc is the WinPC (files, registry, environment), shell~exitOf(n) sets $LASTEXITCODE
       path    the full path, as C:\tools\app.exe;  node["data"] is the bytes of the file
       words   an Array of the arguments, as words
       info    what kindOf read from the header (below)
       return  an Array of what the program wrote, a String a line; they go down the pipeline
   The Linux, Apple and AIX machines have the same door with the same idea: ShellProgramDoor in ShellAix.cls, world~programs. */
::class WinProgramDoor public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-30"

/* The door of every Windows machine that has none of its own (pc~programs == .nil): a class. A package that has a processor can
   make its door the standard with one line, .WinProgramDoor~standard = .ItsDoor, and every Windows machine of the process has it:
   so a drawing of a cage that names the class file of that package ("uses ...") gets the processor in all its Windows machines. */
::method standard class
  expose standard
  if \var("STANDARD") then standard = .WinProgramDoor
  return standard
::method "standard=" class
  expose standard
  use strict arg cls
  if \cls~isA(.Class) then raise syntax 93.900 array("WinProgramDoor: the standard is a class")
  if \cls~isSubclassOf(.WinProgramDoor) & cls \== .WinProgramDoor then raise syntax 93.900 array("WinProgramDoor: the standard is WinProgramDoor or a subclass of it")
  standard = cls

/* What a file is, read from its bytes and its name -> a Directory:
     kind      "pe" (a program or library of Windows), "ps1", "batch", "other"
   and for "pe", from the header:
     machine   "x86", "x64", "arm64" or "other";  bits 32 or 64
     dotnet    .true when the header has a CLR part: a program for .NET
     console   .true for a console program, .false for one with windows
     library   .true for a DLL */
::method kindOf class
  use strict arg data, path = ""
  d = .directory~new; d["kind"] = "other"
  ext = ""; if path~lastPos(".") > 0 then ext = path~substr(path~lastPos("."))~lower
  if ext == ".ps1" then d["kind"] = "ps1"
  if ext == ".bat" | ext == ".cmd" then d["kind"] = "batch"
  if data~left(2) \== "MZ" | data~length < 64 then return d
  at = self~le(data, 60, 4)
  if at + 24 > data~length then return d
  if data~substr(at + 1, 4) \== "PE" || "0000"x then return d
  d["kind"] = "pe"
  m = self~le(data, at + 4, 2)~d2x(4)
  select
    when m == "014C" then d["machine"] = "x86"
    when m == "8664" then d["machine"] = "x64"
    when m == "AA64" then d["machine"] = "arm64"
    otherwise d["machine"] = "other"
  end
  d["library"] = (self~le(data, at + 22, 2)~d2x(4)~x2b~substr(3, 1) == "1")        /* IMAGE_FILE_DLL, 0x2000 */
  opt = at + 24; magic = self~le(data, opt, 2)~d2x(4)
  d["bits"] = 32; dirs = opt + 96
  if magic == "020B" then do; d["bits"] = 64; dirs = opt + 112; end
  d["console"] = .true; d["dotnet"] = .false
  if opt + 70 <= data~length then d["console"] = (self~le(data, opt + 68, 2) = 3)
  clr = dirs + 14 * 8                                                              /* data directory 14: the CLR header */
  if clr + 8 <= data~length then d["dotnet"] = (self~le(data, clr, 4) \= 0 & self~le(data, clr + 4, 4) \= 0)
  return d

/* a number of n bytes, lowest byte first, at an offset counted from 0 */
::method le class
  use strict arg data, offset, n
  return data~substr(offset + 1, n)~reverse~c2d

/* in words, for a person: "PE x64, .NET" */
::method words class
  use strict arg info
  if info["kind"] \== "pe" then return info["kind"]
  s = "PE" info["machine"]
  if info["dotnet"] then s = s || ", .NET"; else s = s || ", native"
  if info["library"] then s = s || ", a library"
  return s

::method run
  use strict arg shell, path, node, words
  info = self~class~kindOf(node["data"], path)
  select
    when info["kind"] == "pe" then return self~binary(shell, path, node, words, info)
    when info["kind"] == "ps1" then shell~nm("running the script" path "through the program door (the shell runs a script itself: PsShell~runScript)")
    when info["kind"] == "batch" then shell~nm("running the batch file" path "through the program door (the shell hands it to WinCmd)")
    otherwise shell~nm("opening" path "with the program that Windows keeps for such a file")
  end

::method binary
  use strict arg shell, path, node, words, info
  shell~nm("running" path || ": it is a program for a processor (" || self~class~words(info) || "), and no processor is plugged into this machine. Nothing was done; this")

/* ------------------------------------------------------------------ cmd.exe and batch files */
/* WinCmd -- a small cmd.exe (v0.1-dev31): what a batch file of an administrator does. It runs a .bat or .cmd file, and one
   line for "cmd /c LINE". It has an environment of its own (a copy of the machine's), as a cmd process has.
   Modelled: @, rem, ::, labels, echo (on, off, text, echo.), set NAME=value, %NAME% %1..%9 %* %0 %~dp0 %~f0 %~n0 %~nx0
   %ERRORLEVEL% %CD% %%, if [/i] [not] "a"=="b" | exist PATH | defined NAME | errorlevel N, with ( ) else ( ) on one line,
   goto LABEL and goto :eof, call FILE.bat, exit [/b] [n], cd [/d], type, mkdir, del, copy, title, cls, setlocal, endlocal,
   & && ||, > >> and nul, and programs: a file by its path, in the current folder or in PATH, through the program door.
   What is not modelled says so in one line and ends the batch: for, set /a, set /p, call :label, a block in ( ) over several
   lines, pipes, <, delayed expansion, pause.
   The words of cmd.exe are from general knowledge of Windows; nothing was compared with a run. */
::class WinCmd public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-31"
::attribute errorlevel
::attribute out
::attribute env
::attribute ended           /* exit without /b: every batch that called this one ends too */
::attribute errsNul         /* .true while a command with 2>nul runs */
::attribute echoOn          /* echo on or off: one state for the whole cmd process, also in a batch file that is called */
::method init
  expose shell pc steps
  use strict arg shell
  pc = shell~pc; self~echoOn = .true; self~errsNul = .false; steps = 0
  self~errorlevel = 0; self~out = .array~new; self~ended = .false
  self~env = .directory~new
  do k over pc~env~allIndexes; self~env[k~upper] = pc~env[k]; end

::method nm
  use strict arg what
  raise syntax 93.900 array("virtual cmd.exe:" what "is not modelled")

/* run a batch file with its words -> the lines it wrote (the exit code is self~errorlevel) */
::method runFile
  expose shell pc echoOn file args lines labels
  use strict arg file, args
  node = pc~node(file)
  text = node["data"]~changeStr("0d0a"x, "0a"x)
  if text~left(3) == "EFBBBF"x then text = text~substr(4)
  lines = self~logicalLines(text~makeArray("0a"x), file); labels = .directory~new
  do i = 1 to lines~items
    l = lines[i]
    if l~left(1) == ":", l~left(2) \== "::" then labels[l~substr(2)~word(1)~lower] = i
  end
  at = 1
  do while at <= lines~items
    line = lines[at]~strip; at = at + 1
    if line == "" | line~left(1) == ":" then iterate
    go = self~runLine(line, .true)
    if go == "END" then leave
    if go~left(5) == "GOTO " then do
      lab = go~substr(6)~lower; if lab~left(1) == ":" then lab = lab~substr(2)
      if lab == "eof" then leave
      if \labels~hasIndex(lab) then do
        self~out~append("The system cannot find the batch label specified -" go~substr(6)~strip("L", ":")); self~errorlevel = 1; leave
      end
      at = labels[lab] + 1
    end
  end
  return self~out

/* The lines of a file as cmd.exe takes them: an if, a for or a line that ends with ( takes all lines to the closing
   bracket as one. Inside it the commands are parted by a line feed. %NAME% in it is read once, when the block is reached. */
::method logicalLines
  use strict arg raw, file
  lines = .array~new; i = 1
  do while i <= raw~items
    l = raw[i]~strip("B", " " || "09"x); i = i + 1
    bare = l~strip("L", "@")~strip("L"); low = bare~lower
    if l~left(1) == ":" | low == "rem" | low~abbrev("rem ") then do; lines~append(l); iterate; end
    depth = self~depthOf(l)
    opener = low~abbrev("if ") | low~abbrev("for ") | low~left(1) == "(" | l~right(1) == "("
    if depth <= 0 | \opener then do
      if depth > 0, \low~abbrev("echo ") then self~nm("this block in ( ) (line" (i - 1) "of" file || ")")
      lines~append(l); iterate
    end
    from = i - 1
    do while depth > 0
      if i > raw~items then self~nm("a block in ( ) that is not closed (line" from "of" file || ")")
      m = raw[i]~strip("B", " " || "09"x); i = i + 1
      low = m~strip("L", "@")~lower
      if m == "" | low == "rem" | low~abbrev("rem ") | low~left(2) == "::" then iterate
      if m~left(1) == ":" then self~nm("a label inside a block in ( ) (line" (i - 1) "of" file || ")")
      l = l || "0a"x || m
      depth = depth + self~depthOf(m)
    end
    lines~append(l)
  end
  return lines

/* how many brackets a line opens (less those it closes), outside quotes */
::method depthOf
  use strict arg line
  q = .false; depth = 0
  do i = 1 to line~length
    c = line~subChar(i)
    if c == '"' then q = \q
    if q then iterate
    if c == "(" then depth = depth + 1
    if c == ")" then depth = depth - 1
  end
  return depth

/* one line -> "" to go on, "END" to end the batch, "GOTO label" */
::method runLine
  expose shell pc echoOn steps
  use strict arg line, inFile = .false
  steps = steps + 1
  if steps > 20000 then self~nm("a batch file that does not come to an end (20000 lines were run)")
  quiet = .false
  if line~left(1) == "@" then do; quiet = .true; line = line~substr(2)~strip("L"); end
  if line == "" then return ""
  low = line~lower
  if low~abbrev("rem ") | low == "rem" | low~left(2) == "::" then return ""
  if inFile, echoOn, \quiet then do
    if line~pos("0a"x) > 0 | low~abbrev("for ") then self~nm("a block or a for with echo on (put @echo off first)")
    self~out~append(""); self~out~append(pc~cwd || ">" || line)
  end
  line = self~expand(line)
  return self~chain(line)

/* a & b, a && b, a || b; an if takes the rest of its line */
::method chain
  use strict arg line
  line = line~strip("B", " " || "09"x || "0a"x)
  /* the commands of a block stand on lines of their own */
  q = .false; depth = 0
  do i = 1 to line~length
    c = line~subChar(i)
    if c == '"' then q = \q
    if c == "0a"x then q = .false
    if q then iterate
    if c == "(" then depth = depth + 1
    if c == ")" then depth = depth - 1
    if c == "0a"x, depth <= 0 then do
      go = self~chain(line~left(i - 1))
      if go \== "" then return go
      return self~chain(line~substr(i + 1))
    end
  end
  if line~left(1) == "@" then line = line~substr(2)~strip("L")
  if line == "" then return ""
  if line~caselessAbbrev("for ") then return self~doFor(line~substr(5)~strip("L"))
  if line~caselessAbbrev("if ") then return self~doIf(line~substr(4)~strip("L"))
  if line~left(1) == "(" then do
    k = self~closing(line, 1)
    if k = 0 then self~nm("a block in ( ) over several lines")
    go = self~chain(line~substr(2, k - 2))
    if go \== "" then return go
    return self~chain(line~substr(k + 1))
  end
  /* the first separator outside quotes and brackets */
  q = .false; depth = 0
  do i = 1 to line~length
    c = line~subChar(i)
    if c == '"' then q = \q
    if q then iterate
    if c == "(" then depth = depth + 1
    if c == ")" then depth = depth - 1
    if depth > 0 then iterate
    if c == "|" , line~subChar(i + 1) \== "|" then self~nm("a pipe between programs (|)")
    if c == "&" | c == "|" then do
      if i > 1, line~subChar(i - 1) == ">" then iterate          /* 2>&1 */
      two = line~substr(i, 2)
      first = line~left(i - 1); n = 1; if two == "&&" | two == "||" then n = 2
      rest = line~substr(i + n)
      go = self~simple(first)
      if go \== "" then return go
      if two == "&&", self~errorlevel \= 0 then return ""
      if two == "||", self~errorlevel = 0 then return ""
      return self~chain(rest)
    end
  end
  return self~simple(line)

/* the place of the bracket that closes the one at k, or 0 */
::method closing
  use strict arg line, k
  q = .false; depth = 0
  do i = k to line~length
    c = line~subChar(i)
    if c == '"' then q = \q
    if q then iterate
    if c == "(" then depth = depth + 1
    if c == ")" then do; depth = depth - 1; if depth = 0 then return i; end
  end
  return 0

::method doIf
  expose pc
  use strict arg rest
  ci = .false; not = .false
  if rest~caselessAbbrev("/i ") then do; ci = .true; rest = rest~substr(4)~strip("L"); end
  if rest~caselessAbbrev("not ") then do; not = .true; rest = rest~substr(5)~strip("L"); end
  select
    when rest~caselessAbbrev("exist ") then do
      parse value self~takeWord(rest~substr(7)~strip("L")) with "01"x p "01"x rest
      yes = pc~node(pc~norm(p)) \== .nil
    end
    when rest~caselessAbbrev("defined ") then do
      rest = rest~substr(9)~strip("L"); parse var rest name rest
      yes = self~env~hasIndex(name~upper)
    end
    when rest~caselessAbbrev("errorlevel ") then do
      rest = rest~substr(12)~strip("L"); parse var rest n rest
      if \n~datatype("W") then self~nm("if errorlevel with" n)
      yes = self~errorlevel >= n
    end
    otherwise do
      k = rest~pos("==")
      if k = 0 then self~nm("this form of if (" || rest~left(30) || ")")
      a = rest~left(k - 1)~strip
      parse value self~takeWord(rest~substr(k + 2)~strip("L")) with "01"x b "01"x rest
      if a~left(1) == '"', a~right(1) == '"', a~length >= 2 then a = a~substr(2, a~length - 2)
      if ci then yes = a~caselessEquals(b); else yes = (a == b)
    end
  end
  if not then yes = \yes
  rest = rest~strip
  then = rest; else = ""
  if rest~left(1) == "(" then do
    k = self~closing(rest, 1)
    if k = 0 then self~nm("a block in ( ) over several lines")
    then = rest~substr(2, k - 2); tail = rest~substr(k + 1)~strip
    if tail~caselessAbbrev("else") then do
      else = tail~substr(5)~strip
      if else~left(1) == "(" then do
        k = self~closing(else, 1); if k = 0 then self~nm("a block in ( ) over several lines")
        else = else~substr(2, k - 2)
      end
    end
    else if tail \== "" then self~nm("what stands behind the ) of an if (" || tail~left(20) || ")")
  end
  if yes then return self~chain(then)
  if else \== "" then return self~chain(else)
  return ""

/* for %f in (a b c) do command   and   for /L %i in (start,step,end) do command.  In a file the name is written %%f;
   the line has been read once by then, so it stands here as %f. */
::method doFor
  expose steps
  use strict arg rest
  counting = .false
  if rest~caselessAbbrev("/l ") then do; counting = .true; rest = rest~substr(4)~strip("L"); end
  else if rest~left(1) == "/" then self~nm("for" rest~word(1))
  parse var rest name tail
  if name~length \= 2 | name~left(1) \== "%" | \name~right(1)~datatype("M") then self~nm("this form of for (" || rest~left(30) || ")")
  tail = tail~strip
  if \tail~caselessAbbrev("in ") then self~nm("a for without in")
  tail = tail~substr(4)~strip("L")
  if tail~left(1) \== "(" then self~nm("a for without ( ) after in")
  k = self~closing(tail, 1)
  if k = 0 then self~nm("a for whose ( ) is not closed")
  set = tail~substr(2, k - 2)~translate(" ", "0a"x); body = tail~substr(k + 1)~strip("L")
  if \body~caselessAbbrev("do ") then self~nm("a for without do")
  body = body~substr(4)~strip("L")
  if body~pos("%~") > 0 then self~nm("the parts of a for variable (%~)")
  if counting then do
    n = set~translate("   ", ",;=")
    if n~words \= 3 | \n~word(1)~datatype("W") | \n~word(2)~datatype("W") | \n~word(3)~datatype("W") then self~nm("for /L with (" || set || ")")
    start = n~word(1); step = n~word(2); last = n~word(3)
    if step = 0 then self~nm("for /L with a step of 0 (it does not end)")
    value = start
    do while (step > 0 & value <= last) | (step < 0 & value >= last)
      steps = steps + 1
      if steps > 20000 then self~nm("a for that does not come to an end (20000 times)")
      go = self~chain(body~changeStr(name, value))
      if go \== "" then return go
      value = value + step
    end
    return ""
  end
  items = .array~new; word = ""; q = .false
  do i = 1 to set~length
    c = set~subChar(i)
    if c == '"' then q = \q
    if \q, " ,;="~pos(c) > 0 then do; if word \== "" then items~append(word); word = ""; end
    else word = word || c
  end
  if word \== "" then items~append(word)
  do w over items
    if w~left(1) \== '"', w~verify("*?", "M") > 0 then self~nm("a for over a pattern of files (" || w || ")")
    steps = steps + 1
    if steps > 20000 then self~nm("a for that does not come to an end (20000 times)")
    go = self~chain(body~changeStr(name, w))
    if go \== "" then return go
  end
  return ""

/* set /a NAME=expression  (and += -= *= /=) with + - * / on whole numbers. In a file it says nothing; at cmd /c it
   writes the value. */
::method arithmetic
  expose file
  use strict arg text
  text = text~strip
  if text~left(1) == '"', text~right(1) == '"', text~length >= 2 then text = text~substr(2, text~length - 2)
  k = text~pos("=")
  if k < 2 then self~nm("set /a without =")
  name = text~left(k - 1)~strip; expr = text~substr(k + 1); op = ""
  if "+-*/"~pos(name~right(1)) > 0 then do; op = name~right(1); name = name~left(name~length - 1)~strip; end
  if \self~isName(name) then self~nm("set /a to the name" name)
  /* the words of the expression */
  toks = .array~new; i = 1; n = expr~length
  do while i <= n
    c = expr~subChar(i)
    if c == " " | c == "09"x then do; i = i + 1; iterate; end
    if "+-*/"~pos(c) > 0 then do; toks~append(c); i = i + 1; iterate; end
    j = i
    do while j <= n, expr~subChar(j)~datatype("A") | expr~subChar(j) == "_"; j = j + 1; end
    if j = i then self~nm("set /a with" c)
    toks~append(expr~substr(i, j - i)); i = j
  end
  /* a sum of products */
  at = 1; sum = 0; sign = 1
  do forever
    prod = self~factor(toks, at); at = at + prod[2]; value = prod[1]
    do while at <= toks~items, (toks[at] == "*" | toks[at] == "/")
      o = toks[at]; f = self~factor(toks, at + 1); at = at + 1 + f[2]
      if o == "*" then value = value * f[1]
      else do
        if f[1] = 0 then self~nm("set /a: a division by 0")
        value = value % f[1]
      end
      self~inRange(value)
    end
    sum = sum + sign * value
    self~inRange(sum)
    if at > toks~items then leave
    if toks[at] == "+" then sign = 1; else if toks[at] == "-" then sign = -1; else self~nm("set /a with" toks[at])
    at = at + 1
  end
  if op \== "" then do
    old = self~numberOf(name)
    select
      when op == "+" then sum = old + sum
      when op == "-" then sum = old - sum
      when op == "*" then sum = old * sum
      otherwise do
        if sum = 0 then self~nm("set /a: a division by 0")
        sum = old % sum
      end
    end
    self~inRange(sum)
  end
  self~env[name~upper] = sum
  if \var("FILE") then self~out~append(sum)
  return ""

/* a number or a name, with - before it -> (value, words used) */
::method factor
  use strict arg toks, at
  sign = 1; used = 0
  do while at + used <= toks~items
    t = toks[at + used]
    if t == "-" then sign = -sign; else if t \== "+" then leave
    used = used + 1
  end
  if at + used > toks~items then self~nm("set /a: an expression that stops too soon")
  t = toks[at + used]; used = used + 1
  if "+-*/"~pos(t) > 0 then self~nm("set /a with" t)
  if t~left(1)~datatype("W") then do
    if \t~datatype("W") | (t~length > 1 & t~left(1) == "0") then self~nm("set /a with the number" t || " (octal and hexadecimal)")
    self~inRange(t)
    return .array~of(sign * t, used)
  end
  return .array~of(sign * self~numberOf(t), used)

::method numberOf
  use strict arg name
  v = self~env~at(name~upper)
  if v == .nil then return 0
  if \v~datatype("W") then self~nm("set /a with the variable" name "that holds" v)
  return v

::method isName
  use strict arg name
  if name == "" then return .false
  if name~left(1)~datatype("W") then return .false
  plain = name~changeStr("_", "")
  return plain == "" | plain~datatype("A")

::method inRange
  use strict arg v
  if v > 2147483647 | v < -2147483648 then self~nm("set /a: a number that does not fit in 32 bits")
  return

/* the first word of a text, with or without quotes -> 01 word 01 rest */
::method takeWord
  use strict arg t
  /* quotation marks may also stand inside of a word: /fullname:"Ann Smith" */
  w = ""; i = 1; t = t~strip("L")
  do forever
    k = t~verify(' "' || "09"x, "M", i); if k = 0 then do; w = w || t~substr(i); rest = ""; leave; end
    w = w || t~substr(i, k - i)
    if t~subChar(k) \== '"' then do; rest = t~substr(k + 1); leave; end
    e = t~pos('"', k + 1); if e = 0 then e = t~length + 1
    w = w || t~substr(k + 1, e - k - 1); i = e + 1
    if i > t~length then do; rest = ""; leave; end
  end
  return "01"x || w || "01"x || rest

/* %DATE% and %TIME% in the form of an American Windows: Mon 01/04/2027 and  8:05:00.00 */
::method moment private
  expose pc
  use strict arg up
  d = .PsDate~new(pc~clock~time); if up == "DATE" then return d~format("ddd MM/dd/yyyy"); return self~hour(d~format("HH")) || d~format(":mm:ss") || ".00"
::method hour private; use strict arg h; return (h + 0)~right(2)
/* %NAME:~from,length% and %NAME:old=new%; .nil: there is no such variable */
::method partOf private
  expose pc
  use strict arg text
  parse var text name ":" what; up = name~upper
  select
    when self~env~hasIndex(up) then v = self~env[up]; when up == "CD" then v = pc~cwd; when (up == "DATE" | up == "TIME"), pc~clock \== .nil then v = self~moment(up)
    when wordpos(up, "DATE TIME RANDOM CMDCMDLINE ERRORLEVEL") > 0 then self~nm("the variable %" || text || "%"); otherwise return .nil
  end
  if what~left(1) \== "~" then do
    p = what~pos("="); if p < 2 | what~left(1) == "*" then self~nm("the variable %" || text || "%"); return v~caselessChangeStr(what~left(p - 1), what~substr(p + 1)); end
  parse var what "~" from "," n; if from == "" then from = 0; if \from~datatype("W") | (n \== "" & \n~datatype("W")) then self~nm("the variable %" || text || "%")
  if from < 0 then from = max(0, v~length + from); v = v~substr(from + 1); if what~pos(",") = 0 then return v
  if n < 0 then return v~left(max(0, v~length + n)); return v~left(min(n, v~length))

/* %NAME%, %1, %*, %~dp0, %% */
::method expand
  expose pc file args
  use strict arg line
  if line~pos("%") = 0 then return line
  if line~pos("!") > 0, self~env~hasIndex("__DELAYED") then self~nm("delayed expansion (!NAME!)")
  r = .mutableBuffer~new; i = 1; n = line~length
  inFile = var("FILE")
  do while i <= n
    c = line~subChar(i)
    if c \== "%" then do; r~append(c); i = i + 1; iterate; end
    nx = line~subChar(i + 1)
    select
      when nx == "%" then do; r~append("%"); i = i + 2; end
      when nx == "*" then do; if inFile then r~append(args~makeString("L", " ")); i = i + 2; end
      when nx~datatype("W"), nx \== "", nx \== " " then do
        if inFile then do
          if nx = 0 then r~append(file); else if nx <= args~items then r~append(args[nx])
        end
        i = i + 2
      end
      when nx == "~" then do
        k = i + 2
        do while k <= n, line~subChar(k)~datatype("M"); k = k + 1; end
        mods = line~substr(i + 2, k - i - 2)~lower; d = line~subChar(k)
        if \inFile | d \== "0" | wordpos(mods, "dp f n nx x d p") = 0 then self~nm("the variable" line~substr(i, k - i + 1))
        slash = file~lastPos("\"); leaf = file~substr(slash + 1); dot = leaf~lastPos(".")
        stem = leaf; ext = ""; if dot > 1 then do; stem = leaf~left(dot - 1); ext = leaf~substr(dot); end
        select
          when mods == "dp" then r~append(file~left(slash))
          when mods == "f" then r~append(file)
          when mods == "n" then r~append(stem)
          when mods == "nx" then r~append(leaf)
          when mods == "x" then r~append(ext)
          when mods == "d" then r~append(file~left(2))
          otherwise r~append(file~substr(3, slash - 2))
        end
        i = k + 1
      end
      otherwise do
        k = line~pos("%", i + 1)
        if k = 0 then do; r~append(c); i = i + 1; iterate; end
        name = line~substr(i + 1, k - i - 1)
        if name~pos(":") > 1 then do; part = self~partOf(name); if part == .nil then r~append("%" || name || "%"); else r~append(part); i = k + 1; iterate; end
        up = name~upper
        select
          when up == "ERRORLEVEL" then r~append(self~errorlevel)
          when up == "CD" then r~append(pc~cwd)
          when self~env~hasIndex(up) then r~append(self~env[up])
          when (up == "DATE" | up == "TIME"), pc~clock \== .nil then r~append(self~moment(up))
          when wordpos(up, "DATE TIME RANDOM CMDCMDLINE") > 0 then self~nm("the variable %" || name || "%")
          otherwise if \inFile then r~append("%" || name || "%")         /* at a prompt an unknown name stays; in a file it is nothing */
        end
        i = k + 1
      end
    end
  end
  return r~string

/* one command with its redirection */
::method simple
  expose shell pc echoOn
  use strict arg line
  line = line~strip
  if line == "" then return ""
  /* redirection, outside quotes */
  target = ""; append = .false; q = .false; cut = .mutableBuffer~new; i = 1; noErrs = .false
  do while i <= line~length
    c = line~subChar(i)
    if c == '"' then q = \q
    if \q, c == "<" then self~nm("input from a file (<)")
    if \q, c == ">" then do
      before = ""; if cut~length > 0 then before = cut~string~right(1)
      errs = (before == "2"); if errs then cut~delete(cut~length)
      if \errs, before == "1" , cut~length > 1, cut~string~subChar(cut~length - 1) == " " then cut~delete(cut~length)
      i = i + 1
      more = (line~subChar(i) == ">"); if more then i = i + 1
      if line~subChar(i) == "&" then do; i = i + 2; iterate; end          /* 2>&1: the errors go where the output goes */
      rest = line~substr(i)~strip("L")
      parse value self~takeWord(rest) with "01"x t "01"x rest
      line = cut~string || " " || rest; cut = .mutableBuffer~new(line~left(cut~length + 1)); i = cut~length + 1
      if \errs then do; target = t; append = more; end
      else if \t~caselessEquals("nul") then self~nm("the errors of a command to a file (2>)")
      else noErrs = .true
      iterate
    end
    cut~append(c); i = i + 1
  end
  line = cut~string~strip
  if line == "" then return ""
  /* cmd.exe opens the file first: where that is refused, the command does not run */
  if target \== "", \target~caselessEquals("nul") then if \shell~mayChange("file", pc~norm(target)) then do; self~out~append("Access is denied."); self~errorlevel = 1; return ""; end
  mark = self~out~items
  wasNul = self~errsNul; if noErrs then self~errsNul = .true
  go = self~command(line)
  self~errsNul = wasNul
  if target \== "" then do
    made = .array~new
    do while self~out~items > mark; made~insert(self~out[self~out~items], .nil); self~out~delete(self~out~items); end
    if \target~caselessEquals("nul") then do
      full = pc~norm(target); text = ""
      if append then do; n = pc~node(full); if n \== .nil then text = n["data"]; end
      do l over made; text = text || l || "0d0a"x; end
      pc~file(full, text)
    end
  end
  return go

::method command
  expose shell pc echoOn file
  use strict arg line
  parse var line name rest
  low = name~lower; rest = rest~strip
  /* echo. and echo( and cd.. stand without a blank */
  if low~abbrev("echo.") | low~abbrev("echo(") then do
    t = line~substr(6); self~out~append(t); return ""
  end
  if low == "cd.." then do; low = "cd"; rest = ".."; end
  select
    when low == "echo" then do
      if rest == "" then do; if echoOn then self~out~append("ECHO is on."); else self~out~append("ECHO is off."); end
      else if rest~caselessEquals("off") then echoOn = .false
      else if rest~caselessEquals("on") then echoOn = .true
      else self~out~append(line~substr(6))
      return ""
    end
    when low == "set" then do
      if rest == "" then self~nm("set without a name (the list of the environment)")
      if rest~caselessAbbrev("/a ") then return self~arithmetic(rest~substr(4))
      if rest~left(1) == "/" then self~nm("set" rest~word(1))
      if rest~left(1) == '"', rest~right(1) == '"' then rest = rest~substr(2, rest~length - 2)
      k = rest~pos("=")
      if k = 0 then self~nm("set" rest "without = (the list of the variables that begin so)")
      n = rest~left(k - 1)~upper; v = rest~substr(k + 1)
      if v == "" then self~env~remove(n); else self~env[n] = v
      return ""
    end
    when low == "goto" then return "GOTO" rest~word(1)
    when low == "exit" then do
      if rest~caselessAbbrev("/b") then rest = rest~substr(3)~strip; else self~ended = .true
      if rest \== "" then do
        if \rest~word(1)~datatype("W") then self~nm("exit with" rest)
        self~errorlevel = rest~word(1)
      end
      return "END"
    end
    when low == "call" then do
      if rest~left(1) == ":" then self~nm("call of a label (call" rest~word(1) || ")")
      return self~program(rest, .true)
    end
    when low == "cd" | low == "chdir" then do
      if rest~caselessAbbrev("/d ") then rest = rest~substr(4)~strip
      if rest == "" then do; self~out~append(pc~cwd); return ""; end
      if rest~left(1) == '"' then parse value self~takeWord(rest) with "01"x rest "01"x .
      to = pc~norm(rest); n = pc~node(to)
      if n == .nil then do; self~out~append("The system cannot find the path specified."); self~errorlevel = 1; return ""; end
      if n["type"] \== "d" then do; self~out~append("The directory name is invalid."); self~errorlevel = 1; return ""; end
      pc~cwd = to; return ""
    end
    when (low == "date" | low == "time"), rest~strip~lower == "/t", pc~clock \== .nil then do
      if low == "date" then self~out~append(self~moment("DATE") || " "); else self~out~append(.PsDate~new(pc~clock~time)~format("hh:mm tt")); return ""; end
    when low == "type" then do
      parse value self~takeWord(rest) with "01"x p "01"x .
      n = pc~node(pc~norm(p))
      if n == .nil then do; self~out~append("The system cannot find the file specified."); self~errorlevel = 1; return ""; end
      if n["type"] == "d" then do; self~out~append("Access is denied."); self~errorlevel = 1; return ""; end
      t = n["data"]~changeStr("0d0a"x, "0a"x); if t~right(1) == "0a"x then t = t~left(t~length - 1)
      do l over t~makeArray("0a"x); self~out~append(l); end
      self~errorlevel = 0; return ""
    end
    when low == "mkdir" | low == "md" then do
      parse value self~takeWord(rest) with "01"x p "01"x .
      if p == "" then do; self~out~append("The syntax of the command is incorrect."); self~errorlevel = 1; return ""; end
      if pc~node(pc~norm(p)) \== .nil then do; self~out~append("A subdirectory or file" p "already exists."); self~errorlevel = 1; return ""; end
      if \shell~mayChange("file", pc~norm(p)) then do; self~out~append("Access is denied."); self~errorlevel = 1; return ""; end; pc~mkdir(pc~norm(p)); self~errorlevel = 0; return ""
    end
    when low == "del" | low == "erase" then do
      if rest~left(1) == "/" then self~nm(low rest~word(1))
      parse value self~takeWord(rest) with "01"x p "01"x .
      if p~verify("*?", "M") > 0 then self~nm(low "with a pattern")
      full = pc~norm(p); n = pc~node(full)
      if n == .nil then do; self~out~append("Could Not Find" full); return ""; end
      if n["type"] == "d" then self~nm(low "of a folder (it asks first)")
      if \shell~mayChange("file", full) then do; self~out~append(full); self~out~append("Access is denied."); return ""; end
      pc~remove(full); return ""
    end
    when low == "copy" then do
      if rest~left(1) == "/" then self~nm("copy" rest~word(1))
      parse value self~takeWord(rest) with "01"x a "01"x more
      parse value self~takeWord(more~strip) with "01"x b "01"x .
      if a~verify("*?+", "M") > 0 | b == "" then self~nm("this form of copy")
      n = pc~node(pc~norm(a))
      if n == .nil then do; self~out~append("The system cannot find the file specified."); self~errorlevel = 1; return ""; end
      if n["type"] == "d" then self~nm("copy of a folder")
      to = pc~norm(b); tn = pc~node(to)
      if tn \== .nil then if tn["type"] == "d" then to = to~strip("T", "\") || "\" || pc~norm(a)~substr(pc~norm(a)~lastPos("\") + 1)
      if \shell~mayChange("file", to) then do; self~out~append("Access is denied."); self~out~append("        0 file(s) copied."); self~errorlevel = 1; return ""; end
      pc~file(to, n["data"]); self~out~append("        1 file(s) copied."); self~errorlevel = 0; return ""
    end
    when wordpos(low, "title cls setlocal endlocal") > 0 then do
      if low == "setlocal", rest~caselessPos("enabledelayedexpansion") > 0 then self~env["__DELAYED"] = 1
      return ""
    end
    when wordpos(low, "pause timeout choice dir ren rename move rmdir rd xcopy robocopy start shift pushd popd ver vol date time color chcp assoc ftype path prompt mklink more sort find findstr where taskkill reg") > 0 then
      self~nm("the command" low "of cmd.exe")
    otherwise return self~program(line, .false)
  end

/* a program or another batch file. Without call, another batch file takes over and this one does not go on. */
::method program
  expose shell pc file
  use strict arg line, called
  parse value self~takeWord(line) with "01"x name "01"x rest
  words = .array~new; rest = rest~strip
  do while rest \== ""
    parse value self~takeWord(rest) with "01"x w "01"x rest
    words~append(w); rest = rest~strip
  end
  full = self~find(name)
  if full == "" then do
    exe = name~lower; if exe~right(4) == ".exe" then exe = exe~left(exe~length - 4)
    /* a program that the shell or a module of it answers (v0.1-dev63): ping, ipconfig, net user, virtual AD's own */
    nat = shell~nativeFor(exe)
    if nat \== .nil | wordpos(exe, "whoami tasklist sc net") > 0 then do
      keep = shell~exitSave; mark = shell~errMark; shell~exitOf(0)
      if nat \== .nil then got = nat~runNative(shell, exe, words)
      else do; parts = .array~new; do w over words; parts~append(.array~of("pos", .array~of("str", w))); end; got = shell~ownProgram(exe, parts); end
      if got == .nil then self~nm("the program" name "with these words from cmd.exe")
      return self~leftBy(got, keep, mark)
    end
    if wordpos(exe, shell~knownPrograms) > 0 then self~nm("the program" name "from cmd.exe")
    self~out~append("'" || name || "' is not recognized as an internal or external command,")
    self~out~append("operable program or batch file.")
    self~errorlevel = 9009; return ""
  end
  ext = full~substr(full~lastPos("."))~lower
  if ext == ".bat" | ext == ".cmd" then do
    inner = .WinCmd~new(shell); inner~env = self~env; inner~out = self~out; inner~errorlevel = self~errorlevel
    inner~echoOn = self~echoOn
    inner~runFile(full, words)
    self~errorlevel = inner~errorlevel; self~echoOn = inner~echoOn
    if inner~ended then do; self~ended = .true; return "END"; end
    if \called, var("FILE") then return "END"
    return ""
  end
  node = pc~node(full)
  info = .WinProgramDoor~kindOf(node["data"], full)
  if info["kind"] \== "pe" then self~nm("starting" full "from cmd.exe (Windows opens it with the program that it keeps for such a file)")
  door = pc~programs; if door == .nil then door = .WinProgramDoor~standard~new
  keep = shell~exitSave; mark = shell~errMark
  shell~exitOf(0)
  got = door~run(shell, full, node, words)
  return self~leftBy(got, keep, mark)

/* what a program left behind: its lines, its exit code, and what it wrote to the error stream */
::method leftBy private
  expose shell
  use strict arg got, keep, mark
  code = shell~exitSave[1]
  self~errorlevel = 0; if code \== .nil then self~errorlevel = shell~str(code)
  shell~exitRestore(keep)
  do x over shell~enum(got); self~out~append(shell~str(x)); end
  /* what the program wrote to its error stream comes after its lines, unless the command says 2>nul */
  said = shell~errTake(mark)
  if said \== "", \self~errsNul then do l over said~strip("T", "0a"x)~makeArray("0a"x); self~out~append(l); end
  return ""

/* cmd.exe looks in the current folder first, then in PATH; a name without an ending tries .com .exe .bat .cmd */
::method find
  expose pc
  use strict arg name
  ends = .array~of("")
  leaf = name~substr(name~lastPos("\") + 1)
  if leaf~pos(".") = 0 then ends = .array~of(".com", ".exe", ".bat", ".cmd")
  dirs = .array~new
  if name~pos("\") > 0 | name~pos("/") > 0 | name~pos(":") > 0 then dirs~append("")
  else do
    dirs~append(pc~cwd)
    p = self~env~at("PATH"); if p \== .nil then do d over p~makeArray(";"); if d~strip \== "" then dirs~append(d~strip); end
  end
  do d over dirs
    do e over ends
      if d == "" then full = pc~norm(name || e); else full = pc~norm(d~strip("T", "\") || "\" || name || e)
      n = pc~node(full)
      if n \== .nil then if n["type"] \== "d" then return full
    end
  end
  return ""

/* run the script; a throw ends it */
::routine psTop public
  use strict arg interp, ast
  signal on syntax name oops
  return interp~execStmts(ast)
oops:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(8) == "PSTHROW:" then do
    interp~fail(msg~substr(9))
    return "THROW"
  end
  raise propagate

/* the statements of a job: -> "" when it ran to its end (or left by exit), else the message of what it threw */
::routine psJob
  use strict arg interp, stmts
  signal on syntax name oops
  sig = interp~execStmts(stmts)
  return ""
oops:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(8) == "PSTHROW:" then return msg~substr(9)
  if msg~left(6) == "PSERR:" then return msg~substr(7)
  raise propagate

/* the variables of the shell that started a job, for $using:name inside it */
::class PsOuter
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-31"
::method init
  expose scopes
  use strict arg scopes
::method getVar
  expose scopes
  use strict arg name
  low = name~lower
  do i = scopes~items to 1 by -1
    v = scopes[i]~at(low)
    if v \== .nil then return v
  end
  raise syntax 93.900 array("PSERR:The value of the using variable '$using:" || name || "' cannot be retrieved because it has not been set in the local session.")

/* ------------------------------------------------------------------ the machine */
/* a file or a folder of a Windows machine. When the machine has a clock, whoever writes its data gives it the time (v0.1-dev75) */
::class WinNode public subclass Directory
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::attribute pc
::method init; use strict arg pc = .nil; forward class (super) continue arguments (.array~new); self~pc = pc; if self~moment \== "" then self["ctime"] = self~moment
::method "[]="
  use strict arg value, name
  self~"[]=":super(value, name); if name == "data" then self~touched
::method touched; t = self~moment; if t \== "" then self~"[]=":super(t, "mtime")
::method moment private; if self~pc == .nil then return ""; if self~pc~clock == .nil then return ""; t = self~pc~clock~time; if \t~datatype("N") then return ""; return t~trunc
::class WinPC public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"
::attribute fs
::attribute cwd
::attribute env
::attribute services
::attribute procs
::attribute effects
::attribute dialect
::attribute home
::attribute net        /* the network door of the machine; .nil: no network */
::attribute programs   /* the program door of a Windows machine: what runs a file that is typed by its path. .nil: a WinProgramDoor, which
                          runs nothing and says so. A package that has a processor (oorexx_asm_machine, with .NET) puts a subclass here. */
::attribute policies   /* the execution policies by scope: machinepolicy, userpolicy, currentuser, localmachine -> a name such as
                          RemoteSigned. A scope that is not there is Undefined. The scope Process is the shell's own. */
::attribute registry   /* the registry: a Directory "HKLM\Software\...\Name" -> an Array of (type, value). A key is there when an index begins with it;
                          an empty key is the index "HKLM\...\Key\" with ("Key", ""). Others may write into it (oorexx_virtual_ad does). */

::attribute accounts   /* the accounts of this machine itself: a .PsAccounts (PsLocal.cls), made when it is first asked for; .nil before that */
::attribute clock      /* the clock of the machine: an object whose method "time" gives the seconds since 1 January 1970. .nil: it has none,
                          and Get-Date says so (asked for by lane virtual-ad, REQ-00018405). A copy of the machine shares it. */
::method tasks         /* the scheduled tasks: an Array (CagePsTasks.cls) */
  expose tasks
  if \var("TASKS") then tasks = .array~new; return tasks
::attribute objects    /* who makes the objects of .NET for New-Object and [type]::new: knows(typeName), make(shell, typeName, args), and the
                          methods named at class PsForeign. .nil: nobody, and the types are refused by name. */
::attribute signatures /* who judges a script under the policy AllSigned: an object with refuses(shell, name, path, text) -> "" when the script
                          may run, else the words of the refusal. .nil: nobody, and no script runs (REQ-00017457). */

::method init
  expose fs cwd env services procs effects dialect home
  self~accounts = .nil; self~clock = .nil; self~signatures = .nil; self~objects = .nil
  self~net = .nil; self~registry = .directory~new; self~programs = .nil
  self~policies = .directory~new; self~policies["localmachine"] = "Restricted"       /* a new Windows of a desk; a server: RemoteSigned */
  fs = .directory~new; env = .directory~new; services = .directory~new
  procs = .array~new; effects = .array~new; dialect = "ps7"
  home = "C:\Users\user"; cwd = home
  do d over .array~of("C:\", "C:\Windows", "C:\Windows\System32", "C:\Windows\Temp", "C:\Program Files", -
      "C:\Program Files (x86)", "C:\ProgramData", "C:\Users", "C:\Users\Public", home, home || "\Desktop", -
      home || "\Documents", home || "\Downloads", home || "\AppData", home || "\AppData\Local", -
      home || "\AppData\Local\Temp", home || "\AppData\Roaming")
    self~mkdir(d)
  end
  env["USERPROFILE"] = home; env["USERNAME"] = "user"; env["COMPUTERNAME"] = "PC"
  env["TEMP"] = home || "\AppData\Local\Temp"; env["TMP"] = env["TEMP"]; env["OS"] = "Windows_NT"
  env["SYSTEMROOT"] = "C:\Windows"; env["WINDIR"] = "C:\Windows"; env["HOMEDRIVE"] = "C:"
  env["HOMEPATH"] = "\Users\user"; env["APPDATA"] = home || "\AppData\Roaming"
  env["LOCALAPPDATA"] = home || "\AppData\Local"; env["PROGRAMFILES"] = "C:\Program Files"
  env["PATH"] = "C:\Windows\System32;C:\Windows"
  self~service("Spooler", "Print Spooler", "Running")
  self~service("wuauserv", "Windows Update", "Stopped")
  self~service("W32Time", "Windows Time", "Stopped")
  self~service("WinRM", "Windows Remote Management (WS-Management)", "Stopped")
  procs~append(.array~of("explorer", 4120)); procs~append(.array~of("svchost", 912))
  procs~append(.array~of("notepad", 5544))

::method service
  expose services
  use strict arg name, display, status
  o = .PsObj~new("service")
  o~set("Status", status); o~set("Name", name); o~set("DisplayName", display); o~set("StartType", "Manual")
  services[name~lower] = o

::method copy
  expose fs cwd env services procs effects dialect home
  w = self~class~new
  f = .directory~new
  do k over fs~allIndexes; f[k] = fs[k]~copy; end
  w~fs = f; if self~tasks~items > 0 then do t over self~tasks; w~tasks~append(t~copy); end; w~cwd = cwd; w~env = env~copy; w~dialect = dialect; w~home = home
  sv = .directory~new
  do k over services~allIndexes
    o = .PsObj~new("service")
    do key over services[k]~keys; o~set(key, services[k]~get(key)); end
    sv[k] = o
  end
  w~services = sv; w~procs = procs~copy; w~effects = effects~copy; w~net = self~net
  rg = .directory~new; do k over self~registry~allIndexes; rg[k] = self~registry[k]~copy; end; w~registry = rg
  if self~accounts \== .nil then w~accounts = self~accounts~copy
  w~programs = self~programs; w~policies = self~policies~copy; w~clock = self~clock; w~signatures = self~signatures; w~objects = self~objects
  return w

::method effect
  expose effects
  use strict arg text
  effects~append(text)

/* the full path: drive, backslashes, no . or .. */
::method norm
  expose cwd home
  use strict arg p
  p = p~changestr("/", "\")
  if p == "~" then p = home
  else if p~left(2) == "~\" then p = home || p~substr(2)
  select
    when p~subChar(2) == ":" then do
      drive = p~left(1)~upper || ":"; rest = p~substr(3)
      if rest~left(1) \== "\", rest \== "" then rest = "\" || rest
    end
    when p~left(1) == "\" then do; drive = cwd~left(2); rest = p; end
    otherwise do; drive = cwd~left(2); rest = cwd~substr(3) || "\" || p; end
  end
  parts = .array~new
  do seg over rest~makeArray("\")
    if seg == "" | seg == "." then iterate
    if seg == ".." then do
      if parts~items > 0 then parts~delete(parts~items)
      iterate
    end
    parts~append(seg)
  end
  if parts~items = 0 then return drive || "\"
  return drive || "\" || parts~makeString("L", "\")

::method node
  expose fs
  use strict arg p
  return fs~at(self~norm(p)~lower)

::method exists
  use strict arg p
  return self~node(p) \== .nil

::method isDir
  use strict arg p
  n = self~node(p)
  if n == .nil then return .false
  return n["type"] == "d"

::method parentOf class
  use strict arg full
  k = full~lastPos("\")
  if k <= 3 then return full~left(3)
  return full~left(k - 1)

::method leafOf class
  use strict arg full
  if full~length <= 3 then return full
  return full~substr(full~lastPos("\") + 1)

::method mkdir
  expose fs
  use strict arg p
  full = self~norm(p)
  if fs~hasIndex(full~lower) then return fs[full~lower]
  if full~length > 3 then self~mkdir(.WinPC~parentOf(full))
  n = .WinNode~new(self)
  n["type"] = "d"; n["path"] = full; n["data"] = ""
  fs[full~lower] = n; self~stamp(full)
  return n

::method file
  expose fs
  use strict arg p, data
  full = self~norm(p)
  n = fs~at(full~lower)
  if n == .nil then do
    self~mkdir(.WinPC~parentOf(full))
    n = .WinNode~new(self)
    n["type"] = "f"; n["path"] = full; n["enc"] = "utf8"
    fs[full~lower] = n; self~stamp(full)
  end
  n["data"] = data
  return n

/* remove a file, or a directory with all in it */
::method stamp private          /* the folder in which something came or went */
  expose fs
  use strict arg full
  n = fs~at(.WinPC~parentOf(full)~lower); if n \== .nil then if n~hasMethod("TOUCHED") then n~touched
/* when a file was written ("mtime") or made ("ctime"): seconds, or "" when the machine does not know */
::method timeOf
  use strict arg n, which = "mtime"
  t = n~at(which); if t \== .nil then return t; if self~clock == .nil then return ""; if self~clock~hasMethod("START") then return self~clock~start; return ""
::method remove
  expose fs
  use strict arg p
  key = self~norm(p)~lower; self~stamp(self~norm(p))
  do k over fs~allIndexes
    if k == key | k~left(key~length + 1) == key || "\" then fs~remove(k)
  end

/* the nodes directly inside a directory: directories first, each by name */
::method children
  expose fs
  use strict arg p
  key = self~norm(p)~lower
  if key~right(1) \== "\" then key = key || "\"
  dirs = .array~new; files = .array~new
  do k over fs~allIndexes~sort
    if k~length <= key~length | k~left(key~length) \== key then iterate
    if k~substr(key~length + 1)~pos("\") > 0 then iterate
    if fs[k]["type"] == "d" then dirs~append(fs[k])
    else files~append(fs[k])
  end
  do f over files; dirs~append(f); end
  return dirs

/* a path whose last part may hold * ? [ ]: the full paths that match */
::method glob
  use strict arg p
  full = self~norm(p)
  leaf = .WinPC~leafOf(full)
  if leaf~verify("*?[", "M") = 0 then return .array~of(full)
  out = .array~new
  do n over self~children(.WinPC~parentOf(full))
    if .ShellPath~match(leaf~lower, .WinPC~leafOf(n["path"])~lower) then out~append(n["path"])
  end
  return out

/* a file's lines: split at line ends, without them */
::method lines class
  use strict arg data
  out = .array~new
  if data == "" then return out
  if data~right(1) == "0a"x then data = data~left(data~length - 1)
  do while data~pos("0a"x) > 0
    k = data~pos("0a"x)
    out~append(data~left(k - 1)~strip("T", "0d"x))
    data = data~substr(k + 1)
  end
  out~append(data~strip("T", "0d"x))
  return out

/* everything that tells two machines apart */
::method snapshot
  expose fs cwd services procs effects
  s = .array~new
  do k over fs~allIndexes~sort
    n = fs[k]
    s~append(n["path"] n["type"] n~at("enc")~string c2x(n["data"]))
  end
  do k over services~allIndexes~sort
    s~append("service" k services[k]~get("Status") services[k]~get("StartType"))
  end
  do p over procs; s~append("process" p[1] p[2]); end
  do k over self~registry~allIndexes~sort; s~append("registry" k self~registry[k][1] c2x(self~registry[k][2])); end
  do t over self~tasks; s~append("task" t~text); end
  do e over effects; s~append("effect" e); end
  return "cwd" cwd || "0a"x || s~makeString("L", "0a"x)

/* a machine from a context's sentences */
::method fromContext class
  use strict arg text
  w = self~new
  low = " " || text~lower || " "
  if low~pos("powershell 5") > 0 | low~pos("windows powershell") > 0 then w~dialect = "ps51"
  rest = text
  do while rest \== ""
    k = rest~pos(". ")
    if k = 0 then do; sentence = rest; rest = ""; end
    else do; sentence = rest~left(k - 1); rest = rest~substr(k + 2); end
    w~readSentence(sentence~strip~strip("T", "."))
  end
  if low~pos("windows server") > 0 then w~policies["localmachine"] = "RemoteSigned"
  return w

::method readSentence
  expose cwd services procs
  use strict arg s
  low = s~lower
  paths = .array~new
  do t over s~space(1)~makeArray(" ")
    t = t~strip("T", ",")~strip("T", ";")
    if t~length >= 3, t~subChar(2) == ":", t~subChar(3) == "\" then paths~append(t)
  end
  select
    when (low~pos("current directory") > 0 | low~pos("working directory") > 0 | low~pos("current location") > 0), paths~items > 0 then do
      self~mkdir(paths[1]); cwd = self~norm(paths[1])
    end
    when paths~items > 0, low~pos(" contains ") > 0, low~pos("on its own line") > 0 | low~pos("one per line") > 0 then do
      parse var s . " contains " list
      k = list~lastPos(",")
      if k > 0 then list = list~left(k - 1)
      data = ""
      do item over list~makeArray(",")
        item = item~strip
        if item~left(4) == "and " then item = item~substr(5)
        data = data || item || "0d0a"x
      end
      self~file(paths[1], data)
    end
    when paths~items > 0, low~pos(" contains the text ") > 0 then do
      parse var s . " contains the text " t
      self~file(paths[1], t~strip || "0d0a"x)
    end
    when paths~items > 0, low~pos("is an empty file") > 0 | low~pos("is empty") > 0 then do
      if low~pos("directory") > 0 | low~pos("folder") > 0 then self~mkdir(paths[1])
      else self~file(paths[1], "")
    end
    when paths~items > 0, low~pos("does not exist") > 0 then nop
    when paths~items > 0, low~pos("exist") > 0 | low~pos(" is a ") > 0 | low~pos(" are ") > 0 then do
      do p over paths
        leaf = .WinPC~leafOf(p)
        if low~pos("directory") > 0 | low~pos("folder") > 0 | leaf~pos(".") = 0 then self~mkdir(p)
        else if \self~exists(p) then self~file(p, "content of" leaf || "0d0a"x)
      end
    end
    when low~pos("service") > 0, low~pos("running") > 0 | low~pos("stopped") > 0 then do
      st = "Running"; if low~pos("stopped") > 0 | low~pos("not running") > 0 then st = "Stopped"
      ws = s~space(1)~makeArray(" ")
      do i = 1 to ws~items - 1
        if ws[i]~lower == "service" then do
          name = ws[i + 1]~strip("T", ",")
          if wordpos(name~lower, "is was named called") > 0 then iterate
          if services~hasIndex(name~lower) then services[name~lower]~set("Status", st)
          else self~service(name, name, st)
          leave
        end
      end
    end
    when low~pos("process") > 0, low~pos("running") > 0 then do
      ws = s~space(1)~makeArray(" ")
      do i = 1 to ws~items - 1
        if ws[i]~lower == "process" then do
          name = ws[i + 1]~strip("T", ",")
          if wordpos(name~lower, "is was named called") = 0 then procs~append(.array~of(name, 6000 + procs~items))
          leave
        end
      end
    end
    otherwise nop
  end

/* ------------------------------------------------------------------ regex */
/* PowerShell's -match, -replace and -split take .NET regular expressions.
   A pattern with no special character is plain text. The rest go to ooRexx's
   own RegularExpression class, rewritten into its dialect (\d \w \s become
   sets; "." becomes its "?"); ^ and $ are handled here; the ? quantifier,
   which that class lacks, is refused. What that class cannot do (groups in the replacement,
   lookaround, lazy quantifiers, \b) is refused. */
::class PsRegex public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::attribute plain
::method init
  expose plain text cs re head tail
  use strict arg pat, cs
  head = .false; tail = .false; re = .nil
  plain = (pat~verify("\.*+?|()[]{}^$", "M") = 0)
  text = pat
  if plain then return
  if pat~pos("(?") > 0 | pat~pos("*?") > 0 | pat~pos("+?") > 0 | pat~pos("??") > 0 then
    raise syntax 93.900 array("virtual PowerShell: the regular expression" pat "is not modelled")
  if pat~left(1) == "^" then do; head = .true; pat = pat~substr(2); end
  if pat~right(1) == "$", pat~right(2) \== "\$" then do; tail = .true; pat = pat~left(pat~length - 1); end
  out = .mutableBuffer~new
  i = 1
  do while i <= pat~length
    c = pat~subChar(i)
    if c == "\" then do
      e = pat~subChar(i + 1)
      select
        when e == "d" then out~append("[0-9]")
        when e == "w" then out~append("[a-zA-Z0-9_]")
        when e == "s" then out~append("[ " || "09"x || "]")
        when e == "t" then out~append("09"x)
        when e == "n" then out~append("0a"x)
        when e == "." then out~append(".")     /* ooRexx: a dot is a plain character */
        when e \== "", pos(e, "\*+?|()[]{}^$-/") > 0 then out~append("\" || e)
        otherwise raise syntax 93.900 array("virtual PowerShell: the regular expression escape \" || e "is not modelled")
      end
      i = i + 2; iterate
    end
    if c == "^" | c == "$" then do
      if pat~subChar(i - 1) \== "[" then raise syntax 93.900 array("virtual PowerShell: an anchor inside a regular expression is not modelled")
    end
    select
      when c == "." then out~append("?")        /* ooRexx writes "any character" as ? */
      when c == "?" then raise syntax 93.900 array("virtual PowerShell: the ? quantifier in a regular expression is not modelled")
      when cs then out~append(c)
      otherwise out~append(c~lower)
    end
    i = i + 1
  end
  if out~length = 0 then do; plain = .true; text = ""; return; end
  re = .RegularExpression~new(out~string)

/* the first match at or after start: (position, length), or .nil */
::method find
  expose plain text cs re head tail
  use strict arg s, start = 1
  hay = s; if \cs then hay = s~lower
  if plain then do
    needle = text; if \cs then needle = text~lower
    if needle == "" then return .nil
    k = hay~pos(needle, start)
    if k = 0 then return .nil
    return .array~of(k, needle~length)
  end
  if head, start > 1 then return .nil
  last = hay~length
  if head then last = 1
  do k = start to last
    sub = hay~substr(k)
    if tail then do
      /* the match must reach the end */
      if head then do
        if re~match(sub) then return .array~of(k, sub~length)
        return .nil
      end
      if re~match(sub) then return .array~of(k, sub~length)
      iterate
    end
    p = re~pos(sub)
    if p = 0 then return .nil
    if head, p \= 1 then return .nil
    len = re~position - p + 1
    if len < 1 then raise syntax 93.900 array("virtual PowerShell: a regular expression that matches nothing is not modelled")
    return .array~of(k + p - 1, len)
  end
  return .nil

/* ------------------------------------------------------------------ PowerShell */
::class PsShell public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute pc
::attribute loose      /* objects with no modelled display print as <type> instead of refusing */

::attribute keep       /* .true: variables and functions stay from one run to the next (a session at a prompt) */

::method init
  expose pc out err scopes funcs lastOk exitCode collectors failed loose quiet steps modules
  use strict arg pc
  loose = .false; quiet = .false; steps = 0; modules = .array~new
  self~keep = .false; self~processPolicy = ""; self~stdin = .nil

/* A module adds cmdlets, and programs, from outside this file (the network
   tools of a machine, the Active Directory cmdlets of oorexx_virtual_ad).
   It answers:
     cmdlets                   Directory: cmdlet name in lower case -> parameter list, in the form of ~cmdlets below
     run(shell, name, b)       b: the bound arguments (pos, named, name, input); returns an Array of values
     display(shell, obj)       the default display text of one of its own objects, else .nil
     text(shell, obj)          one of its own objects as a string, else .nil
   and, if it has programs (ping.exe and the like), also:
     natives                   their names in lower case, as words
     runNative(shell, exe, words)   returns an Array of output lines; shell~exitOf(n) sets $LASTEXITCODE
     runPiped(shell, exe, words, input)   optional, in its place: input is .nil without a pipe, else the Array of the objects */
/* Run the statements of a script block here, for a shell on another machine (Invoke-Command -ComputerName).
   The block sees this machine and this shell's own variables, not those of the caller. -> Array of (the objects, the error text) */
::method runBlock
  expose pc out err scopes funcs lastOk exitCode collectors failed steps fmtBuf fmtShape fmtStarted fmtWidths fmtList
  use strict arg stmts, args
  out = .mutableBuffer~new; err = .mutableBuffer~new; steps = 0
  if \self~keep | \var("SCOPES") then do; scopes = .array~of(.directory~new); funcs = .directory~new; end
  lastOk = .true; exitCode = .nil; collectors = .array~new; failed = .false; self~trying = 0
  fmtBuf = .array~new; fmtShape = ""; fmtStarted = .false; fmtList = .false; fmtWidths = .nil; self~commandRows = 0
  top = scopes[scopes~items]; old = top~at("args"); top["args"] = args
  list = psRemote(self, stmts)
  if old == .nil then top~remove("args"); else top["args"] = old
  return .array~of(list, err~string)

::method addModule
  expose modules
  use strict arg module
  modules~append(module)

::method modules
  expose modules
  return modules

::method moduleFor
  expose modules
  use strict arg low
  /* a module may step back for another one that has the same cmdlet: yields(low) (Invoke-WebRequest: virtual AD has its own) */
  second = .nil
  do m over modules
    if \m~cmdlets~hasIndex(low) then iterate
    if m~hasMethod("YIELDS") then if m~yields(low) then do; if second == .nil then second = m; iterate; end
    return m
  end
  return second

/* may this person change something of the whole machine? A module with the method mayChange(shell, kind, name) is asked; one .false is a
   no; without such a module everybody may (v0.1-dev66). kind: "service" (its name), "registry" (a key of HKLM; what is in HKCU belongs to
   the person and is not asked), "file" (the full path, for write, create, delete, move, rename and the target of a copy) */
::method mayChange
  expose modules
  use strict arg kind, name
  if kind == "registry", \(name || "\")~caselessAbbrev("HKLM\") then return .true
  do m over modules; if m~hasMethod("MAYCHANGE") then if \m~mayChange(self, kind, name) then return .false; end
  return .true

/* net user and net localgroup for the accounts of this machine itself: words as they were typed, without "net". -> the lines, or
   .nil when no module has accounts or the word is another one. For a module whose own program net asks a domain (v0.1-dev63). */
::method localAccounts
  expose modules
  use strict arg words
  do m over modules; if m~hasMethod("LOCALACCOUNTS") then return m~localAccounts(self, words); end
  return .nil

/* an argument for a program: MON,THU as it is typed stays one word; the elements of an array in a variable are words (read from 7.4.6) */
::method argWords
  use strict arg words, e
  if e[1] == "arr" then do; t = .array~new; do x over e[2]; t~append(self~str(self~eval(x))); end; words~append(t~makeString("L", ",")); return; end
  do x over self~enum(self~eval(e)); words~append(self~str(x)); end
/* -> the lines, or .nil for a form that is not modelled here */
::method ownProgram
  expose pc
  use strict arg exe, parts
  words = .array~new
  do a over parts
    if a[1] == "pos" then self~argWords(words, a[2])
    else do; words~append("-" || a[2]); if a[3] \== .nil then words~append(self~str(self~eval(a[3]))); end
  end
  select
    when exe == "whoami", words~items = 0 then do
      self~exitOf(0); return .array~of(pc~env["COMPUTERNAME"]~lower || "\" || pc~env["USERNAME"]~lower)
    end
    when exe == "tasklist", words~items = 0 then do
      /* a name and a number are what a process has here; the session and the memory are left empty */
      list = .array~of("", "Image Name                     PID Session Name        Session#    Mem Usage", "========================= ======== ================ =========== ============")
      do p over pc~procs; list~append((p[1] || ".exe")~left(25) p[2]~right(8)); end
      self~exitOf(0); return list
    end
    when exe == "net", words~items = 0 then return .nil
    when exe == "net", words[1]~lower \== "start" then return self~localAccounts(words)
    when exe == "net", words~items = 1 then do
      list = .array~of("These Windows services are started:", "")
      do k over pc~services~allIndexes~sort
        o = pc~services[k]; if self~str(o~get("Status")) == "Running" then list~append("   " || self~str(o~get("DisplayName")))
      end
      list~append(""); list~append("The command completed successfully."); list~append("")
      self~exitOf(0); return list
    end
    when exe == "sc", words~items = 2 then do
      /* sc query NAME: the name and the state are what a service has here; type and exit codes are not made up */
      if words[1]~lower \== "query" then return .nil
      o = pc~services~at(words[2]~lower)
      if o == .nil then do
        self~exitOf(1060)
        return .array~of("[SC] EnumQueryServicesStatus:OpenService FAILED 1060:", "", "The specified service does not exist as an installed service.", "")
      end
      state = "1  STOPPED"; if self~str(o~get("Status")) == "Running" then state = "4  RUNNING"
      self~exitOf(0)
      return .array~of("", "SERVICE_NAME:" words[2], "        STATE              :" state, "")
    end
    otherwise return .nil
  end

::method nativeFor
  expose modules
  use strict arg exe
  do m over modules
    if \m~hasMethod("natives") then iterate
    if wordpos(exe, m~natives) > 0 then return m
  end
  return .nil

/* what a program ended with: $LASTEXITCODE, and $? */
::method exitOf
  expose scopes lastOk failed
  use strict arg n
  scopes[1]["lastexitcode"] = .PsN~new(n)
  lastOk = (n = 0)
  if n \= 0 then failed = .true          /* the statement that ran the program ends with $? False, as in PowerShell */

/* a program writes to the error stream; the statement goes on */
::method warningsGone private        /* 3>$null: the warnings that came after the mark */
  expose err
  use strict arg mark
  text = err~substr(mark + 1); err~delete(mark + 1)
  do while text \== ""; parse var text l "0a"x text; if l~left(9) \== "WARNING: " then err~append(l || "0a"x); end
::method said
  expose err
  use strict arg text
  err~append(text)

/* what a program wrote to the error stream since a mark: errMark before it runs, errTake(mark) after takes the text out */
::method errMark
  expose err
  return err~length
::method errTake
  expose err
  use strict arg mark
  said = err~substr(mark + 1); err~delete(mark + 1)
  return said

/* the exit code and $? as they are, to put them back after a program that must not touch them */
::method exitSave
  expose scopes lastOk failed
  return .array~of(scopes[1]~at("lastexitcode"), lastOk, failed)
::method exitRestore
  expose scopes lastOk failed
  use strict arg s
  if s[1] == .nil then scopes[1]~remove("lastexitcode"); else scopes[1]["lastexitcode"] = s[1]
  lastOk = s[2]; failed = s[3]

::method nm
  use strict arg what
  raise syntax 93.900 array("virtual PowerShell:" what "is not modelled")

::attribute trying     /* how many try blocks are being run, one inside the other */
::attribute commandRows     /* rows of the table of Get-Command written in this run: the head comes once */
::attribute processPolicy   /* the execution policy of the scope Process: "" is Undefined */
::attribute scriptExit /* what the last script file ended with by exit; .nil when it ended without (for the program powershell.exe) */
::attribute stdin      /* while a program of the program door runs: what was piped to it, an Array of lines; .nil when nothing was */

::method perr
  use strict arg msg
  raise syntax 93.900 array("PSERR:" || msg)

/* said even under -ErrorAction SilentlyContinue: it is this model that speaks, and not Windows */
::method notHere
  expose err lastOk failed
  use strict arg msg
  lastOk = .false; failed = .true; err~append(msg || "0a"x)
/* the machine was restarted: no variable, no function and no job of the shell is left */
::method forget
  expose scopes funcs
  scopes = .array~of(.directory~new); funcs = .directory~new; self~forgetJobs
::method fail
  expose err lastOk failed quiet
  use strict arg msg
  lastOk = .false; failed = .true
  if \quiet then err~append(msg || "0a"x)

::method tick
  expose steps
  steps = steps + 1
  if steps > 200000 then self~nm("a script this long-running")

::method run
  expose pc out err scopes funcs lastOk exitCode collectors failed steps fmtBuf fmtShape fmtStarted fmtWidths fmtList
  use strict arg script
  out = .mutableBuffer~new; err = .mutableBuffer~new
  fresh = .true
  if self~keep then do
    steps = 0
    if var("SCOPES") then fresh = .false
  end
  if fresh then do; scopes = .array~of(.directory~new); funcs = .directory~new; self~forgetJobs; end
  lastOk = .true; exitCode = .nil; collectors = .array~new; failed = .false; self~trying = 0
  r = .PsResult~new
  ast = psParse(script, pc~dialect)
  if ast~isA(.String) then do
    r~out = ""; r~err = "ParserError: " || ast || "0a"x; r~status = 1; r~effects = pc~effects
    return r
  end
  fmtBuf = .array~new; fmtShape = ""; fmtStarted = .false; fmtList = .false; fmtWidths = .nil; self~commandRows = 0
  sig = psTop(self, ast)
  self~fmtFlush
  if fmtStarted, \fmtList then out~append("0a"x)               /* a list has its empty line already */
  if self~commandRows > 0 then out~append("0a"x)
  r~out = out~string; r~err = err~string; r~effects = pc~effects
  select
    when exitCode \== .nil then r~status = exitCode
    when sig == "THROW" then r~status = 1
    when lastOk then r~status = 0
    otherwise r~status = 1
  end
  return r

/* ---------------------------------------------------------------- conversions */
::method str
  expose pc modules
  use strict arg v
  k = psKind(v)
  if k == "obj" then do
    if v~isA(.PsForeign) then return v~door~text(self, v)
    if v~type == "matchinfo" then return v~get("Line")
    if v~type == "formatted" then return v~get("Text")
    if v~type == "errorrecord" | v~type == "exception" then return v~get("Message")
    if v~isA(.PsDate) then return v~format("G"); if v~isA(.PsSpan) then return v~text
  end
  if k == "obj" then do m over modules
    t = m~text(self, v)
    if t \== .nil then return t
  end
  select
    when k == "str" then return v
    when k == "num" then return psNumText(v)
    when k == "null" then return ""
    when k == "bool" then do
      if v == .PsTrue then return "True"
      return "False"
    end
    when k == "arr" then do
      t = .array~new
      do x over v; if psKind(x) == "arr" then t~append("System.Object[]"); else t~append(self~str(x)); end
      return t~makeString("L", " ")
    end
    when k == "block" then self~nm("a script block as text")
    otherwise do
      select
        when v~type == "hashtable" then return "System.Collections.Hashtable"
        when v~type == "ordered" then return "System.Collections.Specialized.OrderedDictionary"
        when v~type == "pathinfo" then return v~get("Path")
        when v~type == "runtimetype" then do                 /* in a text PowerShell writes its short name of a type, where it has one */
          kt = wordpos(v~get("FullName"), "System.Int32 System.Int64 System.String System.Double System.Boolean System.Decimal System.DateTime System.Collections.Hashtable System.Management.Automation.ScriptBlock System.Management.Automation.PSCustomObject System.Collections.Specialized.OrderedDictionary")
          if kt > 0 then return word("int long string double bool decimal datetime hashtable scriptblock PSCustomObject ordered", kt)
          return v~get("FullName")
        end
        when v~type == "version" then return v~get("Text")
        when v~type == "item" then do
          if pc~dialect == "ps51" then self~nm("a file object as text in Windows PowerShell 5.1")
          return v~get("FullName")
        end
        when v~type == "custom" then do
          /* a custom object in a string: @{Name=bob; Age=41} */
          parts = .array~new
          do key over v~keys; parts~append(key || "=" || self~str(v~get(key))); end
          return "@{" || parts~makeString("L", "; ") || "}"
        end
        otherwise self~nm("a" v~type "object as text")
      end
    end
  end

::method num
  use strict arg v
  k = psKind(v)
  select
    when k == "num" then return v
    when k == "null" then return .PsN~new(0)
    when k == "bool" then return .PsN~new(v == .PsTrue)
    when k == "str" then do
      t = v~strip
      n = .PsParser~number(t~strip("L", "-")~strip("L", "+"))
      if n == .nil | t == "" then self~perr('Cannot convert value "' || v || '" to type "System.Int32". Error: "The input string ''' || v || ''' was not in a correct format."')
      if t~left(1) == "-" then return n~negated
      return n
    end
    otherwise self~perr("Cannot convert the value to a number.")
  end

::method enum
  use strict arg v
  if psKind(v) == "arr" then return v~copy
  if \v~isA(.String) then if v == .PsVoid then return .array~new
  if v~isA(.PsForeign) then do
    parts = v~door~each(self, v)
    if parts \== .nil then return parts
  end
  return .array~of(v)

::method collapse
  use strict arg list
  if list~items = 0 then return .PsVoid
  if list~items = 1 then return list[1]
  return list

/* -eq on two single values */
::method eq
  use strict arg l, r, cs
  k = psKind(l); kr = psKind(r)
  select
    when k == "null" then return kr == "null"
    when kr == "null" then return .false
    when k == "obj", l~isA(.PsDate) then return l~exact = self~toDate(r)~exact
    when k == "obj", l~isA(.PsSpan) then return l~seconds = self~toSpan(r)~seconds
    when k == "obj", l~isA(.PsForeign) then do
      if \r~isA(.PsForeign) then self~nm("comparing a .NET object of the type" l~door~text(self, l) "with a value of another kind")
      return l~door~same(l, r)
    end
    when k == "bool" then return psTruthy(r) == (l == .PsTrue)
    when k == "num" then do
      if kr == "num" then return l~v = r~v
      if kr == "bool" then return l~v = (r == .PsTrue)
      if kr == "str" then do
        n = .PsParser~number(r~strip~strip("L", "-"))
        if n == .nil then return .false
        if r~strip~left(1) == "-" then return l~v = -n~v
        return l~v = n~v
      end
      return .false
    end
    when k == "str" then do
      if kr == "arr" | kr == "obj" | kr == "block" then return .false
      rs = self~str(r)
      if cs then return l == rs
      return l~caselessEquals(rs)
    end
    otherwise return .false
  end

/* -1, 0, 1: the left value's type decides */
::method cmp
  use strict arg l, r, cs
  if psKind(l) == "num" then do
    n = self~num(r)
    if l~v < n~v then return -1
    if l~v > n~v then return 1
    return 0
  end
  if l~isA(.PsDate) then do
    numeric digits 20
    return (l~exact - self~toDate(r)~exact)~sign
  end
  if l~isA(.PsSpan) then do; numeric digits 20; return (l~seconds - self~toSpan(r)~seconds)~sign; end
  ls = self~str(l); rs = self~str(r)
  if cs then return ls~compareTo(rs)
  return ls~caselessCompareTo(rs)

/* one comparison operator on single values */
::method test
  use strict arg op, l, r, cs
  select
    when op == "eq" then return self~eq(l, r, cs)
    when op == "ne" then return \self~eq(l, r, cs)
    when op == "gt" then return self~cmp(l, r, cs) > 0
    when op == "ge" then return self~cmp(l, r, cs) >= 0
    when op == "lt" then return self~cmp(l, r, cs) < 0
    when op == "le" then return self~cmp(l, r, cs) <= 0
    when op == "like" | op == "notlike" then do
      a = self~str(l); p = self~str(r)
      if \cs then do; a = a~lower; p = p~lower; end
      hit = .ShellPath~match(p, a)
      if op == "like" then return hit
      return \hit
    end
    when op == "match" | op == "notmatch" then do
      m = .PsRegex~new(self~str(r), cs)~find(self~str(l))
      if op == "match" then return m \== .nil
      return m == .nil
    end
    otherwise self~nm("the operator -" || op)
  end

::method arith
  use strict arg op, a, b
  numeric digits 20
  dbl = a~dbl | b~dbl
  if a~shown \== "" | b~shown \== "" then do                /* System.Decimal: + and - have the longer fraction, * both */
    numeric digits 30
    if dbl then self~nm("a decimal with a double in one calculation")
    sa = self~fraction(a); sb = self~fraction(b)
    select case op
      when "+" then do; r = a~v + b~v; k = max(sa, sb); end
      when "-" then do; r = a~v - b~v; k = max(sa, sb); end
      when "*" then do; r = a~v * b~v; k = sa + sb; end
      otherwise self~nm("the operator" op "on a decimal")
    end
    r = r~format( , k)~strip
    return .PsN~new(r + 0, .false, r)
  end
  select
    when op == "+" then r = a~v + b~v
    when op == "-" then r = a~v - b~v
    when op == "*" then r = a~v * b~v
    when op == "/" then do
      if b~v = 0 then self~perr("Attempted to divide by zero.")
      r = a~v / b~v
      if r \= r~trunc then dbl = .true
      else if \dbl then r = r~trunc
    end
    when op == "%" then do
      if b~v = 0 then self~perr("Attempted to divide by zero.")
      r = a~v // b~v
    end
    otherwise self~nm("the operator" op)
  end
  /* a sum of two ints that no int holds is a double in PowerShell, and so is one of longs that no long holds */
  if \dbl then do
    int = a~v >= -2147483648 & a~v <= 2147483647 & b~v >= -2147483648 & b~v <= 2147483647
    if int then dbl = r < -2147483648 | r > 2147483647
    else dbl = r < -9223372036854775808 | r > 9223372036854775807
  end
  return .PsN~new(r, dbl)

::method fraction
  use strict arg n
  t = n~shown; if t == "" then t = n~v
  if t~pos(".") = 0 then return 0
  return t~length - t~pos(".")

::method binop
  expose pc
  use strict arg op, l, r, cs
  k = psKind(l)
  select
    when wordpos(op, "eq ne gt ge lt le like notlike match notmatch") > 0 then do
      if k == "arr" then do
        out = .array~new
        do x over l
          if self~test(op, x, r, cs) then out~append(x)
        end
        return out
      end
      hit = self~test(op, l, r, cs)
      if op == "match", hit then do
        m = .PsRegex~new(self~str(r), cs)~find(self~str(l))
        h = .PsObj~new("hashtable")
        h~set("0", self~str(l)~substr(m[1], m[2]))
        self~setVar("matches", h)
      end
      return psB(hit)
    end
    when op == "contains" | op == "notcontains" | op == "in" | op == "notin" then do
      if op == "in" | op == "notin" then do; set = r; item = l; end
      else do; set = l; item = r; end
      hit = .false
      do x over self~enum(set)
        if self~eq(x, item, cs) then do; hit = .true; leave; end
      end
      if op == "notcontains" | op == "notin" then hit = \hit
      return psB(hit)
    end
    when op == "replace" then do
      args = self~enum(r)
      pat = self~str(args[1]); to = ""
      if args~items > 1 then to = self~str(args[2])
      if to~pos("$") > 0 then self~nm("a group reference in a -replace replacement")
      rx = .PsRegex~new(pat, cs)
      if k == "arr" then do
        out = .array~new
        do x over l; out~append(self~replace(self~str(x), rx, to)); end
        return out
      end
      return self~replace(self~str(l), rx, to)
    end
    when op == "split" then do
      args = self~enum(r)
      rx = .PsRegex~new(self~str(args[1]), cs)
      max = 0
      if args~items > 1 then max = self~num(args[2])~v
      out = .array~new
      do x over self~enum(l)
        do piece over self~split(self~str(x), rx, max); out~append(piece); end
      end
      return out
    end
    when op == "join" then do
      t = .array~new
      do x over self~enum(l); t~append(self~str(x)); end
      return t~makeString("L", self~str(r))
    end
    when op == ".." then do
      a = self~num(l)~v; b = self~num(r)~v
      if abs(a - b) > 100000 then self~nm("a range this long")
      out = .array~new
      if a <= b then do i = a to b; out~append(.PsN~new(i)); end
      else do i = a to b by -1; out~append(.PsN~new(i)); end
      return out
    end
    when op == "f" then return self~format(self~str(l), self~enum(r))
    when op == "+" then do
      select
        when k == "arr" then do
          out = l~copy
          do x over self~enum(r); out~append(x); end
          return out
        end
        when k == "str" then return l || self~str(r)
        when k == "null" then return r
        when k == "num" then do
          if psKind(r) == "arr" then self~perr('Method invocation failed because [System.Object[]] does not contain a method named ''op_Addition''.')
          return self~arith("+", l, self~num(r))
        end
        when k == "bool" then return self~arith("+", self~num(l), self~num(r))
        when k == "obj", l~type == "hashtable", psKind(r) == "obj" then do
          h = .PsObj~new("hashtable")
          do key over l~keys; h~set(key, l~get(key)); end
          do key over r~keys
            if h~has(key) then self~perr("Item has already been added. Key in dictionary: '" || key || "'  Key being added: '" || key || "'")
            h~set(key, r~get(key))
          end
          return h
        end
        when k == "obj", l~isA(.PsDate), r~isA(.PsSpan) then do; numeric digits 30; return .PsDate~new(l~exact + r~seconds); end
        when k == "obj", l~isA(.PsSpan) then do; numeric digits 30; return .PsSpan~new(l~seconds + self~toSpan(r)~seconds); end
        otherwise self~nm("+ on this kind of value")
      end
    end
    when op == "*" then do
      if k == "str" then do
        c = self~num(r)~v
        if c < 0 | c > 100000 then self~nm("a string repeated that many times")
        return l~copies(c)
      end
      if k == "arr" then do
        out = .array~new
        do self~num(r)~v
          do x over l; out~append(x); end
        end
        return out
      end
      return self~arith("*", self~num(l), self~num(r))
    end
    when op == "-" | op == "/" | op == "%" then do
      if k == "obj", l~isA(.PsDate) | l~isA(.PsSpan) then do
        numeric digits 30
        if op \== "-" then self~nm("the operator" op "on a date or a length of time")
        if l~isA(.PsSpan) then return .PsSpan~new(l~seconds - self~toSpan(r)~seconds)
        if r~isA(.PsSpan) then return .PsDate~new(l~exact - r~seconds)
        return .PsSpan~new(((l~exact - self~toDate(r)~exact))~trunc)
      end
      if k == "arr" then self~perr("Method invocation failed because [System.Object[]] does not contain a method named 'op_Subtraction'.")
      return self~arith(op, self~num(l), self~num(r))
    end
    otherwise self~nm("the operator -" || op)
  end

::method replace
  use strict arg s, rx, to
  out = .mutableBuffer~new
  at = 1
  do forever
    m = rx~find(s, at)
    if m == .nil then leave
    out~append(s~substr(at, m[1] - at)); out~append(to)
    at = m[1] + m[2]
    if at > s~length then leave
  end
  if at <= s~length then out~append(s~substr(at))
  return out~string

::method split
  use strict arg s, rx, max = 0
  out = .array~new
  at = 1
  do forever
    if max > 0, out~items = max - 1 then leave
    m = rx~find(s, at)
    if m == .nil then leave
    out~append(s~substr(at, m[1] - at))
    at = m[1] + m[2]
  end
  if at <= s~length then out~append(s~substr(at))
  else out~append("")
  return out

/* the -f operator: {0}, {0,8}, {0:N2}, {0:F1}, {0:D3}, {0:X}, {0:0.00} */
::method format
  use strict arg f, args
  out = .mutableBuffer~new
  i = 1
  do while i <= f~length
    c = f~subChar(i)
    if c == "{", f~subChar(i + 1) == "{" then do; out~append("{"); i = i + 2; iterate; end
    if c == "}", f~subChar(i + 1) == "}" then do; out~append("}"); i = i + 2; iterate; end
    if c \== "{" then do; out~append(c); i = i + 1; iterate; end
    k = f~pos("}", i)
    if k = 0 then self~perr("Error formatting a string: Input string was not in a correct format.")
    item = f~substr(i + 1, k - i - 1)
    i = k + 1
    parse var item idx ":" spec
    parse var idx idx "," width
    if \datatype(idx~strip, "W") then self~perr("Error formatting a string: Input string was not in a correct format.")
    if idx + 1 > args~items then self~perr("Error formatting a string: Index (zero based) must be greater than or equal to zero and less than the size of the argument list.")
    t = self~spec(args[idx + 1], spec)
    width = width~strip
    if width \== "" then do
      if width < 0 then t = t~left(max(-width, t~length))
      else t = t~right(max(width, t~length))
    end
    out~append(t)
  end
  return out~string

/* a number to d decimals as .NET formats it: PowerShell 7 rounds a tie to
   even, Windows PowerShell 5.1 away from zero */
::method fixed
  expose pc
  use strict arg x, d
  numeric digits 20
  if pc~dialect == "ps51" then return format(x, , d)
  return format(psRound(x, d), , d)

/* one value under a .NET format specifier */
::method spec
  use strict arg v, spec
  if spec == "" | psKind(v) \== "num" then return self~str(v)
  numeric digits 20
  letter = spec~left(1)~upper; d = spec~substr(2)
  select
    when (letter == "N" | letter == "F"), d == "" | datatype(d, "W") then do
      if d == "" then d = 2
      t = self~fixed(abs(v~v), d)
      if letter == "N" then do
        parse var t whole "." frac
        g = ""
        do while whole~length > 3
          g = "," || whole~right(3) || g; whole = whole~left(whole~length - 3)
        end
        t = whole || g
        if d > 0 then t = t || "." || frac
      end
      if v~v < 0, t~verify("0.,") > 0 then t = "-" || t
      return t
    end
    when letter == "D", d == "" | datatype(d, "W") then do
      if v~dbl then self~perr("Error formatting a string: Format specifier was invalid.")
      t = abs(v~v)~trunc
      if d \== "" then t = t~right(max(d, t~length), "0")
      if v~v < 0 then t = "-" || t
      return t
    end
    when letter == "X", d == "" | datatype(d, "W") then do
      if v~dbl | v~v < 0 then self~nm("hexadecimal format of this number")
      t = d2x(v~v)
      if spec~left(1) == "x" then t = t~lower
      if d \== "" then t = t~right(max(d, t~length), "0")
      return t
    end
    when spec~verify("0.") = 0, spec~countStr(".") <= 1 then do
      parse var spec w "." fr
      t = self~fixed(abs(v~v), fr~length)
      parse var t whole "." frac
      whole = whole~right(max(w~length, whole~length), "0")
      t = whole
      if fr~length > 0 then t = t || "." || frac
      if v~v < 0, t~verify("0.") > 0 then t = "-" || t
      return t
    end
    otherwise self~nm("the format" spec)
  end

/* ---------------------------------------------------------------- variables */
::method getVar
  expose pc scopes lastOk exitCode
  use strict arg name
  low = name~lower
  select
    when low == "true" then return .PsTrue
    when low == "false" then return .PsFalse
    when low == "null" then return .PsNull
    when low == "psitem" then low = "_"
    when low == "?" then return psB(lastOk)
    when low == "home" then return pc~home
    when low == "pwd" then do
      o = .PsObj~new("pathinfo"); o~set("Path", pc~cwd)
      return o
    end
    when low == "psversiontable" then do
      v = .PsObj~new("version")
      if pc~dialect == "ps51" then do; v~set("Major", .PsN~new(5)); v~set("Minor", .PsN~new(1)); v~set("Text", "5.1.22621.4391"); end
      else do; v~set("Major", .PsN~new(7)); v~set("Minor", .PsN~new(4)); v~set("Text", "7.4.6"); end
      t = .PsObj~new("custom")
      t~set("PSVersion", v)
      if pc~dialect == "ps51" then t~set("PSEdition", "Desktop"); else t~set("PSEdition", "Core")
      return t
    end
    when low~left(4) == "env:" then do
      v = pc~env~at(low~substr(5)~upper)
      if v == .nil then return .PsNull
      return v
    end
    when low == "input" then do                 /* what was piped to the function or the script file that is running */
      do i = scopes~items to 1 by -1
        v = scopes[i]~at(low)
        if v \== .nil then return v
      end
      self~nm("the variable $input outside a function or a script file")
    end
    when low == "psscriptroot" | low == "pscommandpath" then do          /* set while a script file runs; at the prompt they are empty */
      do i = scopes~items to 1 by -1
        v = scopes[i]~at(low)
        if v \== .nil then return v
      end
      return ""
    end
    when wordpos(low, "error host myinvocation pid psboundparameters executioncontext profile") > 0 then self~nm("the variable $" || name)
    otherwise nop
  end
  k = low~pos(":")
  if k > 0 then do
    scope = low~left(k - 1); low = low~substr(k + 1)
    if wordpos(scope, "global script") > 0 then do
      v = scopes[1]~at(low)
      if v == .nil then return .PsNull
      return v
    end
    if scope == "using" then do
      /* $using:name in a block that runs at another machine: the value of the shell that sent the block */
      from = .local~psUsingShell
      if from == .nil | from == self then self~perr("A Using variable cannot be retrieved. A Using variable can be used only with Invoke-Command, Start-Job, or InlineScript in the script workflow. When it is used with Invoke-Command, the Using variable is valid only if the script block is invoked on a remote computer.")
      return from~getVar(low)
    end
    if wordpos(scope, "local private") = 0 then self~nm("the variable $" || name)
  end
  do i = scopes~items to 1 by -1
    v = scopes[i]~at(low)
    if v \== .nil then return v
  end
  return .PsNull

::method setVar
  expose pc scopes
  use strict arg name, v
  low = name~lower
  if wordpos(low, "true false null") > 0 then self~perr("Cannot overwrite variable" low "because it is read-only or constant.")
  if low == "psitem" then low = "_"
  if low~left(4) == "env:" then do
    pc~env[low~substr(5)~upper] = self~str(v)
    return
  end
  k = low~pos(":")
  if k > 0 then do
    scope = low~left(k - 1); low = low~substr(k + 1)
    if wordpos(scope, "global script") > 0 then do; scopes[1][low] = v; return; end
  end
  scopes[scopes~items][low] = v

/* ---------------------------------------------------------------- members */
::method getMember
  use strict arg o, name
  low = name~lower
  k = psKind(o)
  select
    when k == "null" then do
      if low == "count" | low == "length" then return .PsN~new(0)
      return .PsNull
    end
    when k == "str" then do
      if low == "length" then return .PsN~new(o~length)
      if low == "count" then return .PsN~new(1)
      return .PsNull
    end
    when k == "arr" then do
      if low == "count" | low == "length" then return .PsN~new(o~items)
      out = .array~new
      do x over o
        v = self~getMember(x, name)
        if psKind(v) \== "null" then do y over self~enum(v); out~append(y); end
      end
      return self~collapse(out)
    end
    when k == "obj", o~isA(.PsForeign) then return o~door~get(self, o, name)
    when k == "obj" then do
      if o~type == "hashtable" | o~type == "ordered" then do
        if o~has(name) then return o~get(name)
        if low == "count" then return .PsN~new(o~keys~items)
        if low == "keys" | low == "values" then do
          if o~type == "hashtable", o~keys~items > 1 then self~nm("the order of a hashtable's keys")
          out = .array~new
          do key over o~keys
            if low == "keys" then out~append(key); else out~append(o~get(key))
          end
          return out
        end
        return .PsNull
      end
      if o~has(name) then return o~get(name)
      if low == "count" | low == "length" then return .PsN~new(1)
      if o~isA(.PsDate) then do
        if low == "date" then return o~midnight
        if wordpos(low, "ticks kind millisecond microsecond nanosecond timeofday displayhint datetime") > 0 then self~nm("the property" name "of a date")
      end
      return .PsNull
    end
    otherwise do
      if low == "count" | low == "length" then return .PsN~new(1)
      return .PsNull
    end
  end

::method callMethod
  expose pc
  use strict arg o, name, args
  low = name~lower
  k = psKind(o)
  if k == "null" then self~perr("You cannot call a method on a null-valued expression.")
  if low == "tostring", args~items = 0 then return self~str(o)
  if k == "obj" then if o~isA(.PsForeign) then return o~door~call(self, o, name, args)
  if low == "gettype", args~items = 0 then do
    t = ""
    select
      when k == "str" then t = "System.String"
      when k == "bool" then t = "System.Boolean"
      when k == "arr" then t = "System.Object[]"
      when k == "num" then do
        numeric digits 30
        if o~shown \== "" then t = "System.Decimal"
        else if o~dbl then t = "System.Double"
        else if o~v >= -2147483648, o~v <= 2147483647 then t = "System.Int32"
        else t = "System.Int64"
        /* a small number that was made a [long] is not told from an [int] here: the model does not keep it */
      end
      when k == "obj" then do
        if o~type == "hashtable" then t = "System.Collections.Hashtable"
        if o~type == "ordered" then t = "System.Collections.Specialized.OrderedDictionary"
        if o~label \== "" then t = "System.Management.Automation." || o~label
        if o~type == "datetime" then t = "System.DateTime"; if o~type == "timespan" then t = "System.TimeSpan"
        if o~type == "custom" then t = "System.Management.Automation.PSCustomObject"
      end
      when k == "block" then t = "System.Management.Automation.ScriptBlock"
      otherwise nop
    end
    if t == "" then self~nm("GetType() of this object")
    r = .PsObj~new("runtimetype"); r~set("Name", t~substr(t~lastPos(".") + 1)); r~set("FullName", t); r~set("Namespace", t~left(t~lastPos(".") - 1))
    return r
  end
  select
    when k == "str" then do
      a1 = ""; a2 = ""
      if args~items > 0 then a1 = args[1]
      if args~items > 1 then a2 = args[2]
      select
        when low == "toupper" then return o~upper
        when low == "tolower" then return o~lower
        when low == "trim", args~items = 0 then return o~strip("B", " ")~strip("B", "09"x)~strip("B", " ")
        when low == "trimstart", args~items = 0 then return o~strip("L", " ")
        when low == "trimend", args~items = 0 then return o~strip("T", " ")
        when low == "substring" then do
          st = self~num(a1)~v
          if st < 0 | st > o~length then self~perr('Exception calling "Substring" with "' || args~items || '" argument(s): "startIndex cannot be larger than length of string. (Parameter ''startIndex'')"')
          if args~items = 1 then return o~substr(st + 1)
          len = self~num(a2)~v
          if len < 0 | st + len > o~length then self~perr('Exception calling "Substring" with "2" argument(s): "Index and length must refer to a location within the string. (Parameter ''length'')"')
          return o~substr(st + 1, len)
        end
        when low == "replace", args~items = 2 then return o~changestr(self~str(a1), self~str(a2))
        when low == "contains", args~items = 1 then return psB(o~pos(self~str(a1)) > 0 | self~str(a1) == "")
        when low == "startswith", args~items = 1 then return psB(o~left(self~str(a1)~length) == self~str(a1))
        when low == "endswith", args~items = 1 then return psB(o~right(self~str(a1)~length) == self~str(a1) & self~str(a1)~length <= o~length)
        when low == "indexof", args~items = 1 then return .PsN~new(o~pos(self~str(a1)) - 1)
        when low == "lastindexof", args~items = 1 then return .PsN~new(o~lastPos(self~str(a1)) - 1)
        when low == "padleft" | low == "padright" then do
          w = self~num(a1)~v; pad = " "
          if args~items > 1 then pad = self~str(a2)
          if o~length >= w then return o
          if low == "padleft" then return o~right(w, pad)
          return o~left(w, pad)
        end
        when low == "tochararray", args~items = 0 then do
          out = .array~new
          do i = 1 to o~length; out~append(o~subChar(i)); end
          return out
        end
        when low == "split", args~items = 1, psKind(a1) == "str" then do
          /* PowerShell 7 (.NET Core) has Split(string): the whole text is the
             separator. Windows PowerShell 5.1 has only Split(char[]): each
             character separates. */
          sep = a1
          out = .array~new; cur = .mutableBuffer~new; i = 1
          do while i <= o~length
            if pc~dialect == "ps51" | sep~length = 1 then hit = (pos(o~subChar(i), sep) > 0) * 1
            else hit = (o~substr(i, min(sep~length, o~length - i + 1)) == sep) * sep~length
            if sep == "" then hit = 0
            if hit > 0 then do; out~append(cur~string); cur = .mutableBuffer~new; i = i + hit; end
            else do; cur~append(o~subChar(i)); i = i + 1; end
          end
          out~append(cur~string)
          return out
        end
        when low == "equals", args~items = 1 then return psB(psKind(a1) == "str" & o == a1)
        otherwise self~nm("the string method" name "with" args~items "argument(s)")
      end
    end
    when k == "arr" then do
      select
        when low == "contains", args~items = 1 then do
          /* .NET equality: same type and same value, case-sensitive */
          do x over o
            if psKind(x) == psKind(args[1]) then do
              if psKind(x) == "str" then do; if x == args[1] then return .PsTrue; end
              else if psKind(x) == "num" then do; if x~v = args[1]~v then return .PsTrue; end
            end
          end
          return .PsFalse
        end
        when low == "add" then self~perr('Exception calling "Add" with "' || args~items || '" argument(s): "Collection was of a fixed size."')
        when low == "remove" | low == "removeat" | low == "clear" | low == "insert" then self~perr('Exception calling "' || name || '" with "' || args~items || '" argument(s): "Collection was of a fixed size."')
        otherwise self~nm("the array method" name)
      end
    end
    when k == "num" then do
      if low == "tostring", args~items = 1 then return self~spec(o, self~str(args[1]))
      self~nm("the number method" name)
    end
    when k == "obj" then do
      if o~type == "hashtable" | o~type == "ordered" then do
        select
          when low == "containskey", args~items = 1 then return psB(o~has(self~str(args[1])))
          when low == "add", args~items = 2 then do
            key = self~str(args[1])
            if o~has(key) then self~perr('Exception calling "Add" with "2" argument(s): "Item has already been added. Key in dictionary: ''' || key || '''  Key being added: ''' || key || '''"')
            o~set(key, args[2]); return .PsNull
          end
          when low == "remove", args~items = 1 then do; o~drop(self~str(args[1])); return .PsNull; end
          otherwise self~nm("the hashtable method" name)
        end
      end
      if o~isA(.PsDate) then return self~dateMethod(o, name, args)
      self~nm("the method" name "of a" o~type "object")
    end
    otherwise self~nm("the method" name)
  end

::method dateMethod
  use strict arg o, name, args
  numeric digits 20
  low = name~lower
  if args~items = 0 then select case low
    when "toshortdatestring" then return self~dateText(o, "d")
    when "tolongdatestring" then return self~dateText(o, "D")
    when "toshorttimestring" then return self~dateText(o, "t")
    when "tolongtimestring" then return self~dateText(o, "T")
    when "tofiletime", "tofiletimeutc" then return .PsN~new((o~exact + 11644473600) * 10000000)
    otherwise nop
  end
  if low == "tostring", args~items = 1 then return self~dateText(o, self~str(args[1]))
  unit = wordpos(low, "addseconds addminutes addhours adddays addmonths addyears")
  if unit > 0, args~items = 1 then do
    a = args[1]; q = "'"
    if psKind(a) == "str" then do
      if .PsParser~number(a~strip~strip("L", "-")~strip("L", "+")) == .nil then -
        self~perr('Cannot convert argument "value", with value: "' || a || '", for "' || name || '" to type "System.Double": "Cannot convert value "' || a || '" to type "System.Double". Error: "The input string' q || a || q 'was not in a correct format.""')
    end
    n = self~num(a)~v
    if unit <= 4 then return .PsDate~new(o~exact + n * word("1 60 3600 86400", unit))
    if \n~datatype("W") then self~nm("a part of a month or of a year in" name)
    new = o~plusMonths(n * word("1 12", unit - 4))
    if new == .nil then self~nm("a date outside the years 1 to 9999")
    return new
  end
  if wordpos(low, "subtract add equals compareto addticks addmilliseconds addmicroseconds isdaylightsavingtime getdatetimeformats gethashcode gettypecode") > 0 | unit > 0 | low~left(2) == "to" then -
    self~nm("the method" name "of a date with" args~items "argument(s)")
  self~perr("Method invocation failed because [System.DateTime] does not contain a method named '" || name || "'.")

::method dateText
  use strict arg o, f
  missing = .array~new; t = o~format(f, missing)
  if t == .nil then self~nm(missing[1])
  return t

/* what stands beside a date in a comparison, as a date */
::method toSpan
  use strict arg v
  if v~isA(.PsSpan) then return v; if psKind(v) \== "str" then self~nm("a value of the kind" psKind(v) "as a length of time"); s = .PsSpan~parse(v); if s == .nil then self~nm("reading '" || v || "' as a length of time"); return s
/* New-TimeSpan: from its parts, or from -Start to -End */
::method CMD_NEW_TIMESPAN
  expose pc
  use strict arg b
  numeric digits 30
  n = b["named"]; if b["input"] \== .nil then self~nm("piping into New-TimeSpan"); if n~hasIndex("milliseconds") then self~nm("New-TimeSpan -Milliseconds"); t = 0; parts = .false
  do u over .array~of("days 86400", "hours 3600", "minutes 60", "seconds 1"); if n~hasIndex(u~word(1)) then do; v = self~num(n[u~word(1)])~v; t = t + v * u~word(2); parts = .true; end; end
  if parts then return .array~of(.PsSpan~new(t)); a = self~p(b, "start", 1); e = self~p(b, "end", 2)
  if a == .nil & e == .nil then return .array~of(.PsSpan~new(0)); if a == .nil | e == .nil then if pc~clock == .nil then self~nm("New-TimeSpan up to now: this machine has no clock, so that")
  if a == .nil then a = .PsDate~new(pc~clock~time); if e == .nil then e = .PsDate~new(pc~clock~time); return .array~of(.PsSpan~new((self~toDate(e)~exact - self~toDate(a)~exact)~trunc))
/* Get-Uptime [-Since] of PowerShell 7 */
::method CMD_GET_UPTIME
  expose pc
  use strict arg b
  if pc~clock == .nil then self~nm("the time since the start: this machine has no clock, so Get-Uptime"); if \pc~clock~hasMethod("BOOT") then self~nm("Get-Uptime on a machine whose clock does not know the start")
  if pc~dialect == "ps51" then self~perr("The term '" || b["name"] || "' is not recognized as the name of a cmdlet, function, script file, or operable program. Check the spelling of the name, or if a path was included, verify that the path is correct and try again.")
  numeric digits 30; if self~has(b, "since") then return .array~of(.PsDate~new(pc~clock~boot)); return .array~of(.PsSpan~new(pc~clock~now - pc~clock~boot))
::method toDate
  use strict arg v
  if v~isA(.PsDate) then return v
  if psKind(v) \== "str" then self~nm("a value of the kind" psKind(v) "as a date")
  d = .PsDate~parse(v)
  if d == .nil then self~nm("reading '" || v || "' as a date (modelled: yyyy-MM-dd and MM/dd/yyyy, with a time HH:mm:ss or without)")
  return d

/* Get-Date: the clock of the machine, or -Date; -Format by the letters of .NET */
::method CMD_GET_DATE
  expose pc
  use strict arg b
  if b["input"] \== .nil then self~nm("Get-Date with something piped to it")
  do k over .array~of("uformat", "displayhint", "asutc", "unixtimeseconds", "year", "month", "day", "hour", "minute", "second", "millisecond")
    if b["named"]~hasIndex(k) then self~nm("Get-Date -" || k)
  end
  given = self~p(b, "date", 1)
  if given \== .nil then d = self~toDate(given)
  else do
    if pc~clock == .nil then self~nm("the time of day: this machine has no clock, so Get-Date without -Date")
    d = .PsDate~new(pc~clock~time)
  end
  f = self~p(b, "format")
  if f \== .nil then return .array~of(self~dateText(d, self~str(f)))
  return .array~of(d)

/* How many arguments a cmdlet takes by their place: read from Get-Command in PowerShell 7.4.6 on 2027-01-01; those of the
   services from general knowledge, they are not in PowerShell on Linux. A cmdlet that is not named here takes any number. A
   module may say it for its own: method positionals -> a Directory, name in lower case -> number (REQ-00018359). */
::method placesOf
  expose places
  use strict arg low, mod, b
  if b["pos"]~items = 0 then return
  if mod \== .nil then do
    if \mod~hasMethod("positionals") then return
    n = mod~positionals~at(low)
  end
  else do
    if \var("places") then do
      places = .directory~new
      t = "write-error 1 write-verbose 1 write-debug 1 select-object 1 sort-object 1 measure-object 1 get-content 1 set-content 2 add-content 2" -
          "out-file 2 get-childitem 2 get-item 1 test-path 1 get-itemproperty 2 get-itempropertyvalue 2 remove-itemproperty 2 set-itemproperty 3" -
          "new-itemproperty 2 new-item 1 remove-item 1 copy-item 2 move-item 2 rename-item 2 get-location 0 get-executionpolicy 1" -
          "set-executionpolicy 2 set-location 1 split-path 1 out-null 0 get-unique 0 get-process 1 start-process 2 start-job 3 get-job 1 wait-job 1" -
          "receive-job 2 remove-job 1 stop-job 1 stop-process 1 start-sleep 1 format-table 1 format-list 1 select-string 2 get-date 1 new-object 2" -
          "get-service 1 start-service 1 stop-service 1 restart-service 1 set-service 1"
      do i = 1 to t~words by 2; places[t~word(i)] = t~word(i + 1); end
    end
    n = places~at(low)
  end
  if n == .nil then return
  if b["pos"]~items > n then self~perr(b["name"] || ": A positional parameter cannot be found that accepts argument '" || self~str(b["pos"][n + 1]) || "'.")

/* a drive that belongs to a module, such as Cert: (REQ-00017457): the module has the methods drives (its names, in lower case)
   and driveCmd(shell, cmdlet, b) */
::method anyDrive
  expose modules
  do m over modules; if m~hasMethod("drives") then return .true; end
  return .false
::method driveOf
  expose modules
  use strict arg b
  p = self~p(b, "path", 1)
  if p == .nil, b["input"] \== .nil then if b["input"]~items > 0 then p = b["input"][1]
  if p == .nil then return .nil
  if psKind(p) == "obj" then do
    if \p~has("PSPath") then return .nil
    p = p~get("PSPath"); if b["named"]~hasIndex("path") | b["pos"]~items > 0 then b["named"]["path"] = p
  end
  if psKind(p) \== "str" | p~pos(":") = 0 then return .nil
  parse var p drive ":"
  if drive~length < 2 then return .nil
  do m over modules
    if m~hasMethod("drives") then if m~drives~wordpos(drive~lower) > 0 then return m
  end
  return .nil

::method getIndex
  use strict arg o, idx
  k = psKind(o)
  select
    when k == "null" then self~perr("Cannot index into a null array.")
    when k == "arr" | k == "str" then do
      if psKind(idx) == "arr" then do
        out = .array~new
        do x over idx
          v = self~getIndex(o, x)
          if psKind(v) \== "null" then out~append(v)
        end
        if k == "str" then return out
        return out
      end
      i = self~num(idx)~v
      if k == "str" then size = o~length; else size = o~items
      if i < 0 then i = size + i
      if i < 0 | i >= size then return .PsNull
      if k == "str" then return o~subChar(i + 1)
      return o[i + 1]
    end
    when k == "obj", o~isA(.PsForeign) then return o~door~item(self, o, idx)
    when k == "obj" then do
      v = o~get(self~str(idx))
      if v == .nil then return .PsNull
      return v
    end
    otherwise self~perr("Unable to index into an object of this type.")
  end

/* the .NET client of SQL Server belongs to lane rexxmas-dotnet (rulings of lane clarify, REQ-00017813 and REQ-00018099). Where
   nobody gives its objects (pc~objects), it is refused by name, with what does work from here. */
::method noSqlClient
  expose pc
  use strict arg typeName
  if pc~objects \== .nil then if pc~objects~knows(typeName) then return
  t = typeName~strip
  if t~lower~left(7) == "system." then t = t~substr(8)
  if wordpos(t~lower, "data.sqlclient.sqlconnection microsoft.data.sqlclient.sqlconnection") = 0 then return
  raise syntax 93.900 array("virtual PowerShell: a .NET SqlConnection (" || typeName~strip || ") is not modelled; here, use Invoke-Sqlcmd or sqlcmd")

/* New-Object TYPE [arguments] */
::method CMD_NEW_OBJECT
  expose pc
  use strict arg b
  do k over .array~of("comobject", "property", "strict")
    if b["named"]~hasIndex(k) then self~nm("New-Object -" || k)
  end
  type = self~p(b, "typename", 1)
  if type == .nil then self~nm("New-Object without a type")
  type = self~str(type); self~noSqlClient(type)
  known = .false; if pc~objects \== .nil then known = pc~objects~knows(type)
  if \known then self~nm("New-Object" type)
  args = self~p(b, "argumentlist", 2)
  if args == .nil then args = .array~new
  else if psKind(args) \== "arr" then args = .array~of(args)
  return .array~of(pc~objects~make(self, type, args))

/* an error of a .NET object: the words, and the object of the error for catch */
::method foreignError
  expose thrown
  use strict arg text, error
  thrown = .array~of(text, error)
  self~perr(text)

::method static
  expose pc
  use strict arg type, name, args
  self~noSqlClient(type)
  if pc~objects \== .nil then do
    if name~lower == "new", args \== .nil then if pc~objects~knows(type) then return pc~objects~make(self, type, args)
    v = pc~objects~fixed(self, type, name, args)           /* [DBNull]::Value, [System.Data.SqlDbType]::Int */
    if v \== .nil then return v
  end
  t = type
  if t~left(7) == "system." then t = t~substr(8)
  low = name~lower
  numeric digits 20
  select
    when t == "math" then do
      if args == .nil then self~nm("[math]::" || name)
      a = self~num(args[1])
      select
        when low == "round" then do
          d = 0; if args~items > 1 then d = self~num(args[2])~v
          r = psRound(a~v, d)
          return .PsN~new(r, a~dbl)
        end
        when low == "floor" then do
          f = a~v~trunc; if a~v < 0, a~v \= f then f = f - 1
          return .PsN~new(f, a~dbl)
        end
        when low == "ceiling" then do
          f = a~v~trunc; if a~v > 0, a~v \= f then f = f + 1
          return .PsN~new(f, a~dbl)
        end
        when low == "truncate" then return .PsN~new(a~v~trunc, a~dbl)
        when low == "abs" then return .PsN~new(abs(a~v), a~dbl)
        when low == "max" then do; b = self~num(args[2]); if b~v > a~v then return b; return a; end
        when low == "min" then do; b = self~num(args[2]); if b~v < a~v then return b; return a; end
        when low == "pow" then do
          b = self~num(args[2])
          if b~v \= b~v~trunc | b~v < 0 then self~nm("[math]::Pow with this exponent")
          return .PsN~new(a~v ** b~v, .true)
        end
        otherwise self~nm("[math]::" || name)
      end
    end
    when t == "string" then do
      select
        when low == "isnullorempty" then return psB(psKind(args[1]) == "null" | (psKind(args[1]) == "str" & args[1] == ""))
        when low == "isnullorwhitespace" then return psB(psKind(args[1]) == "null" | (psKind(args[1]) == "str" & args[1]~strip == ""))
        when low == "join", args~items >= 2 then do
          p = .array~new
          do k = 2 to args~items
            do x over self~enum(args[k]); p~append(self~str(x)); end
          end
          return p~makeString("L", self~str(args[1]))
        end
        when low == "empty", args == .nil then return ""
        otherwise self~nm("[string]::" || name)
      end
    end
    when t == "int" | t == "int32" then do
      if low == "parse" then return self~cast("int", self~str(args[1]))
      if low == "maxvalue" then return .PsN~new(2147483647)
      if low == "minvalue" then return .PsN~new(-2147483648)
      self~nm("[int]::" || name)
    end
    when t == "io.path" then do
      select
        when low == "combine", args~items = 2 then return self~str(args[1])~strip("T", "\") || "\" || self~str(args[2])
        when low == "getfilename" then return .WinPC~leafOf(self~str(args[1]))
        when low == "getextension" then do
          leaf = .WinPC~leafOf(self~str(args[1]))
          if leaf~lastPos(".") = 0 then return ""
          return leaf~substr(leaf~lastPos("."))
        end
        when low == "getfilenamewithoutextension" then do
          leaf = .WinPC~leafOf(self~str(args[1]))
          if leaf~lastPos(".") = 0 then return leaf
          return leaf~left(leaf~lastPos(".") - 1)
        end
        otherwise self~nm("[System.IO.Path]::" || name)
      end
    end
    when t == "datetime" then do
      /* steps of 100 ns since 1 January 1601. The machine has no time zone: local time is UTC (REQ-00018689) */
      if (low == "fromfiletime" | low == "fromfiletimeutc"), args \== .nil then if args~items = 1 then do
        n = self~cast("long", args[1])~v
        if n < 0 then self~perr('Exception calling "' || name || '" with "1" argument(s): "Not a valid Win32 FileTime. (Parameter ''fileTime'')"')
        return .PsDate~new(n / 10000000 - 11644473600)
      end
      if (low == "now" | low == "utcnow" | low == "today"), args == .nil then do
        if pc~clock == .nil then self~nm("the time of day: this machine has no clock, so [datetime]::" || name)
        d = .PsDate~new(pc~clock~time); if low == "today" then d = d~midnight
        return d
      end
      self~nm("[datetime]::" || name)
    end
    when t == "environment" then do
      if low == "newline" then return "0d0a"x
      self~nm("[Environment]::" || name)
    end
    otherwise self~nm("[" || type || "]::" || name)
  end

::method cast
  use strict arg type, v
  t = type
  if t~left(7) == "system." then t = t~substr(8)
  numeric digits 20
  select
    when t == "int" | t == "int32" | t == "long" | t == "int64" then do
      if psKind(v) == "arr" then self~perr('Cannot convert the "System.Object[]" value of type "System.Object[]" to type "System.Int32".')
      n = self~num(v); r = psRound(n~v)
      if left(t, 3) == "int", t \== "int64" then if r < -2147483648 | r > 2147483647 then self~perr('Cannot convert value "' || self~str(v) || '" to type "System.Int32". Error: "Value was either too large or too small for an Int32."')
      if r < -9223372036854775808 | r > 9223372036854775807 then self~perr('Cannot convert value "' || self~str(v) || '" to type "System.Int64". Error: "Value was either too large or too small for an Int64."')
      return .PsN~new(r)
    end
    when t == "double" | t == "decimal" | t == "float" | t == "single" then do
      n = self~num(v)
      return .PsN~new(n~v, .true)
    end
    when t == "string" then return self~str(v)
    when t == "bool" | t == "boolean" then return psB(psTruthy(v))
    when t == "array" | t == "object[]" then return self~enum(v)
    when t == "void" then return .PsNull
    when t == "char" then do
      if psKind(v) == "num" then return d2c(v~v)
      if psKind(v) == "str", v~length = 1 then return v
      self~perr('Cannot convert value "' || self~str(v) || '" to type "System.Char".')
    end
    when t == "int[]" | t == "string[]" | t == "double[]" then do
      out = .array~new
      do x over self~enum(v); out~append(self~cast(t~left(t~length - 2), x)); end
      return out
    end
    when t == "ordered" then do
      if psKind(v) == "obj" then v~type = "ordered"
      return v
    end
    when t == "pscustomobject" then do
      if psKind(v) == "obj" then v~type = "custom"
      return v
    end
    otherwise self~nm("the type [" || type || "]")
  end

/* ---------------------------------------------------------------- evaluation */
::method eval
  expose pc
  use strict arg node
  kind = node[1]
  select
    when kind == "num" then return node[2]
    when kind == "str" then return node[2]
    when kind == "estr" then do
      t = .mutableBuffer~new
      do p over node[2]
        if p~isA(.String) then t~append(p)
        else t~append(self~str(self~eval(p)))
      end
      return t~string
    end
    when kind == "var" then return self~getVar(node[2])
    when kind == "arr" then do
      out = .array~new
      do x over node[2]; out~append(self~eval(x)); end
      return out
    end
    when kind == "sub" then return self~collapse(self~collect(node[2]))
    when kind == "arrsub" then return self~collect(node[2])
    when kind == "paren" then do
      stmts = node[2]
      if stmts~items = 1 then do
        st = stmts[1]
        if st[1] == "assign" then do
          self~assign(st)
          return self~eval(self~targetVar(st[2]))
        end
        if st[1] == "pipe" then return self~pipeValue(st)
      end
      return self~collapse(self~collect(stmts))
    end
    when kind == "block" then do; if node~items > 2 then return .PsBlock~new(node[2], node[3]); return .PsBlock~new(node[2]); end
    when kind == "hash" then do
      h = .PsObj~new("hashtable")
      do pair over node[2]
        key = self~str(self~eval(pair[1]))
        if h~has(key) then raise syntax 93.900 array("PSPARSE:Duplicate keys '" || key || "' are not allowed in hash literals.")
        h~set(key, self~stmtValue(pair[2]))
      end
      return h
    end
    when kind == "un" then do
      x = self~eval(node[3])
      select
        when node[2] == "neg" then do
          n = self~num(x)
          return n~negated
        end
        when node[2] == "not" then return psB(\psTruthy(x))
        when node[2] == "join" then do
          t = .array~new
          do y over self~enum(x); t~append(self~str(y)); end
          return t~makeString("L", "")
        end
        otherwise do
          out = .array~new
          do y over self~enum(x)
            do w over self~str(y)~space(1)~translate(" ", "090a0d"x)~space(1)~makeArray(" "); out~append(w); end
          end
          return out
        end
      end
    end
    when kind == "bin" then do
      op = node[2]
      if op == "and" then do
        if \psTruthy(self~eval(node[3])) then return .PsFalse
        return psB(psTruthy(self~eval(node[4])))
      end
      if op == "or" then do
        if psTruthy(self~eval(node[3])) then return .PsTrue
        return psB(psTruthy(self~eval(node[4])))
      end
      if op == "xor" then return psB(psTruthy(self~eval(node[3])) \== psTruthy(self~eval(node[4])))
      l = self~eval(node[3])
      return self~binop(op, l, self~eval(node[4]), node[5])
    end
    when kind == "cast" then return self~cast(node[2], self~eval(node[3]))
    when kind == "memx" then return self~getMember(self~eval(node[2]), self~str(self~eval(node[3])))
    when kind == "mem" then return self~getMember(self~eval(node[2]), node[3])
    when kind == "call" then do
      o = self~eval(node[2])
      args = .array~new
      do a over node[4]; args~append(self~eval(a)); end
      return self~callMethod(o, node[3], args)
    end
    when kind == "idx" then return self~getIndex(self~eval(node[2]), self~eval(node[3]))
    when kind == "static" then do
      args = .nil
      if node[4] \== .nil then do
        args = .array~new
        do a over node[4]; args~append(self~eval(a)); end
      end
      return self~static(node[2], node[3], args)
    end
    otherwise self~nm("the expression kind" kind)
  end

/* the variable under casts, for ($x = 5) */
::method targetVar
  use strict arg t
  if t[1] == "cast" then return self~targetVar(t[3])
  return t

::method stmtValue
  use strict arg st
  if st[1] == "pipe" then return self~pipeValue(st)
  return self~collapse(self~collect(.array~of(st)))

::method pipeValue
  use strict arg st
  elems = st[2]
  if elems~items = 1, elems[1][1] == "expr", st[3] == .nil then return self~eval(elems[1][2])
  return self~collapse(self~runPipe(st))

::method assign
  expose pc
  use strict arg st
  target = st[2]; op = st[3]
  type = ""
  do while target[1] == "cast"
    type = target[2]; target = target[3]
  end
  v = self~stmtValue(st[4])
  if op \== "=" then v = self~binop(op~left(1), self~eval(target), v, .false)
  if type \== "" then v = self~cast(type, v)
  else if target[1] == "var" then v = self~asTyped(target[2], v)
  if target[1] == "memx" then target = .array~of("mem", target[2], self~str(self~eval(target[3])))
  select
    when target[1] == "var", target[2]~lower == "null" then nop        /* $null = ... throws the value away */
    when target[1] == "var" then do
      self~setVar(target[2], v)
      if type \== "", target[2]~pos(":") = 0 then self~typeOf(target[2], type)
    end
    when target[1] == "idx" then do
      o = self~eval(target[2]); idx = self~eval(target[3])
      select
        when psKind(o) == "arr" then do
          i = self~num(idx)~v
          if i < 0 then i = o~items + i
          if i < 0 | i >= o~items then self~perr("Index was outside the bounds of the array.")
          o[i + 1] = v
        end
        when psKind(o) == "obj", o~isA(.PsForeign) then o~door~putItem(self, o, idx, v)
        when psKind(o) == "obj" then o~set(self~str(idx), v)
        when psKind(o) == "null" then self~perr("Cannot index into a null array.")
        otherwise self~perr("Unable to index into an object of this type.")
      end
    end
    when target[1] == "mem" then do
      o = self~eval(target[2])
      if psKind(o) \== "obj" then self~perr("The property '" || target[3] || "' cannot be found on this object. Verify that the property exists and can be set.")
      if o~isA(.PsForeign) then do; o~door~put(self, o, target[3], v); return; end
      if o~type \== "hashtable", o~type \== "ordered", \o~has(target[3]) then self~perr("The property '" || target[3] || "' cannot be found on this object. Verify that the property exists and can be set.")
      if o~type == "item" then if wordpos(target[3]~lower, "lastwritetime lastwritetimeutc creationtime creationtimeutc") > 0 then do
        v = self~toDate(v); n = pc~node(o~get("FullName")); if n == .nil then self~perr("Exception setting" '"' || target[3] || '": "Could not find file' "'" || o~get("FullName") || "'." || '"')
        if \self~mayChange("file", o~get("FullName")) then self~perr("Exception setting" '"' || target[3] || '": "Access to the path' "'" || o~get("FullName") || "' is denied." || '"')
        which = "mtime"; if target[3]~lower~left(1) == "c" then which = "ctime"; n[which] = v~seconds
      end
      o~set(target[3], v)
    end
    otherwise self~perr("The assignment expression is not valid. The input to an assignment operator must be an object that is able to accept assignments, such as a variable or a property.")
  end

/* ---------------------------------------------------------------- statements */
/* try, catch, finally. An error that ends a statement (a cmdlet with -ErrorAction Stop, a failed method, a throw) inside the
   block goes to the first catch; $_ there is the error, $_.Exception.Message its text. What is only reported (a cmdlet error
   without -ErrorAction Stop) is not caught, as in PowerShell. What is not modelled is never caught. */
::method tryStmt
  expose scopes collectors thrown
  use strict arg st
  nScopes = scopes~items; nColl = collectors~items; was = self~trying
  self~trying = was + 1
  signal on syntax name thrown
  sig = self~execStmts(st[2])
  self~trying = was
  return self~tryFinally(st, sig)
thrown:
  self~trying = was
  c = condition("O"); msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  select
    when msg~left(6) == "PSERR:" then text = msg~substr(7)
    when msg~left(8) == "PSTHROW:" then text = msg~substr(9)
    otherwise raise propagate
  end
  do while scopes~items > nScopes; scopes~delete(scopes~items); end
  do while collectors~items > nColl; collectors~delete(collectors~items); end
  if st[3]~items = 0 then do
    ignore = self~tryFinally(st, "")
    raise syntax 93.900 array(msg)
  end
  /* an error of a .NET object has its own exception inside; a catch that names the type of it gets that one */
  inner = .nil
  if var("thrown") then if thrown \== .nil then if thrown[1] == text then inner = thrown[2]
  chosen = .nil; typed = .false
  do clause over st[3] until chosen \== .nil
    if clause[1]~items = 0 then chosen = clause
    do t over clause[1] while chosen == .nil
      if wordpos(t~lower, "exception system.exception system.management.automation.runtimeexception") > 0 then chosen = clause
      else if wordpos(t~lower, "system.data.sqlclient.sqlexception data.sqlclient.sqlexception microsoft.data.sqlclient.sqlexception system.invalidoperationexception invalidoperationexception") = 0 then self~nm("catch [" || t || "]")
      else if inner \== .nil then if inner~door~isNamed(inner, t) then do; chosen = clause; typed = .true; end
    end
  end
  if chosen == .nil then do
    ignore = self~tryFinally(st, "")
    raise syntax 93.900 array(msg)
  end
  if typed then do; ex = inner; text = self~str(inner~door~get(self, inner, "Message")); end
  else do
    ex = .PsObj~new("exception"); ex~set("Message", text)
    if inner \== .nil then ex~set("InnerException", inner)
  end
  rec = .PsObj~new("errorrecord"); rec~set("Message", text); rec~set("Exception", ex)
  top = scopes[scopes~items]; old = top~at("_")
  top["_"] = rec
  sig = self~execStmts(chosen[2])
  if old == .nil then top~remove("_"); else top["_"] = old
  return self~tryFinally(st, sig)

::method tryFinally private
  use strict arg st, sig
  if st[4] \== .nil then do
    s2 = self~execStmts(st[4])
    if s2 \== "" then return s2
  end
  return sig

::method execStmts
  use strict arg stmts
  do st over stmts
    sig = psStmt(self, st)
    if sig \== "" then return sig
  end
  return ""

::method truth
  use strict arg stmts
  return psTruthy(self~collapse(self~collect(stmts)))

::method execStmt
  expose lastOk failed exitCode funcs err quiet
  use strict arg st
  self~tick
  kind = st[1]
  select
    when kind == "pipe" then do
      failed = .false
      mark = err~length
      items = self~runPipe(st)
      if st[3] \== .nil then if st[3][1] == "2>" then err~delete(mark + 1)
      do x over items; self~emit(x); end
      lastOk = \failed
      return ""
    end
    when kind == "assign" then do
      failed = .false
      self~assign(st)
      lastOk = \failed
      return ""
    end
    when kind == "if" then do
      do clause over st[2]
        if self~truth(clause[1]) then return self~execStmts(clause[2])
      end
      if st[3] \== .nil then return self~execStmts(st[3])
      return ""
    end
    when kind == "foreach" then do
      src = self~stmtValue(st[3])
      if psKind(src) == "null" then return ""
      do x over self~enum(src)
        self~tick
        self~setVar(st[2], x)
        sig = self~execStmts(st[4])
        if sig == "BREAK" then leave
        if sig == "CONTINUE" | sig == "" then iterate
        return sig
      end
      return ""
    end
    when kind == "for" then do
      if st[2] \== .nil then self~execStmts(.array~of(st[2]))
      do forever
        self~tick
        if st[3] \== .nil then if \self~truth(.array~of(st[3])) then leave
        sig = self~execStmts(st[5])
        if sig == "BREAK" then leave
        if sig \== "", sig \== "CONTINUE" then return sig
        if st[4] \== .nil then self~execStmts(.array~of(st[4]))
      end
      return ""
    end
    when kind == "while" then do
      do forever
        self~tick
        if \self~truth(st[2]) then leave
        sig = self~execStmts(st[3])
        if sig == "BREAK" then leave
        if sig \== "", sig \== "CONTINUE" then return sig
      end
      return ""
    end
    when kind == "func" then do; funcs[st[2]~lower] = st; return ""; end
    when kind == "param" then return ""
    when kind == "return" then do
      if st[2] \== .nil then do x over self~runPipe(st[2]); self~emit(x); end
      return "RETURN"
    end
    when kind == "break" then return "BREAK"
    when kind == "continue" then return "CONTINUE"
    when kind == "exit" then do
      exitCode = 0
      if st[2] \== .nil then exitCode = self~num(self~eval(st[2]))~v
      return "EXIT"
    end
    when kind == "try" then return self~tryStmt(st)
    when kind == "throw" then do
      msg = "ScriptHalted"
      if st[2] \== .nil then msg = self~str(self~eval(st[2]))
      raise syntax 93.900 array("PSTHROW:" || msg)
    end
    when kind == "chain" then do
      sig = psStmt(self, st[2])
      if sig \== "" then return sig
      if (st[3] == "&&" & lastOk) | (st[3] == "||" & \lastOk) then return psStmt(self, st[4])
      return ""
    end
    otherwise self~nm("the statement kind" kind)
  end

/* run statements; what they emit is gathered, not printed */
::method collect
  expose collectors
  use strict arg stmts
  collectors~append(.array~new)
  self~execStmts(stmts)
  list = collectors[collectors~items]
  collectors~delete(collectors~items)
  return list

::method emit
  expose collectors
  use strict arg x
  if collectors~items = 0 then self~print(x)
  else collectors[collectors~items]~append(x)

/* the default display of one value on the console */
::method print
  expose out loose modules fmtStarted fmtShape fmtList
  use strict arg x
  k = psKind(x)
  /* objects that the console shows as a table, a list or matched lines wait
     until their neighbours are known: the widths come from all of them */
  if k == "obj" then do
    if wordpos(x~type, "custom measure matchinfo service registrykey job item process datetime timespan") > 0 | x~columns \== .nil then do; self~fmtAdd(x); return; end
  end
  if k \== "arr" then self~fmtFlush
  if k == "obj", x~type == "formatted" then do
    if fmtStarted then do; if \fmtList then out~append("0a"x); fmtStarted = .false; fmtShape = ""; end     /* the table before it is closed first */
    out~append(x~get("Text")); return
  end
  if k == "obj", x~type == "command" then do
    /* the table of Get-Command: its widths are fixed (15, 50, 10) */
    if self~commandRows == 0 then out~append("0a"x || "CommandType     Name                                               Version    Source" || "0a"x || "-----------     ----                                               -------    ------" || "0a"x)
    self~commandRows = self~commandRows + 1
    out~append(x~get("CommandType")~left(15) x~get("Name")~left(50) x~get("Version")~left(10) x~get("Source") || "0a"x)
    return
  end
  if k == "obj", (x~type == "errorrecord" | x~type == "exception") then do; out~append(x~get("Message") || "0a"x); return; end
  if k == "obj" then do m over modules
    if \m~hasMethod("DISPLAY") then iterate       /* a module with cmdlets only */
    t = m~display(self, x)
    if t \== .nil then do; out~append(t); return; end
  end
  select
    when k == "null" then nop
    when k == "arr" then do y over x; self~print(y); end
    when k == "str" | k == "num" | k == "bool" then out~append(self~str(x) || "0a"x)
    when k == "obj", x~type == "pathinfo" then out~append("0a"x || "Path" || "0a"x || "----" || "0a"x || x~get("Path") || "0a0a"x)
    when k == "obj", x~type == "version" then self~nm("the default display of a version object")
    otherwise do
      what = "script block"; if k == "obj" then what = x~type
      if loose then out~append("<" || what || ">" || "0a"x)
      else self~nm("the default display of a" what "object")
    end
  end

/* ---- the console's formatter: tables, lists, matched lines */
::method fmtShapeOf
  use strict arg x
  if x~type == "item" | x~type == "process" then return x~type       /* one view for files and folders alike */
  if x~type == "measure" then return "custom"                       /* a list; what comes after it is a list as well */
  if x~type == "custom" | x~columns \== .nil then return x~type      /* an object with other properties goes under the head of the first one (read from 7.4.6) */
  return x~type || ":" || x~keys~makeString("L", "01"x)

::method fmtAdd
  expose fmtBuf fmtShape fmtStarted fmtList
  use strict arg x
  if x~isA(.PsSpan) then do; was = x; x = .PsObj~new("custom"); do k over was~keys; v = was~get(k); if v~dbl then do; numeric digits 15; v = .PsN~new(v~v + 0, .true); end; x~set(k, v); end; end
  shape = self~fmtShapeOf(x)
  if x~type == "measure", fmtShape == "custom" then do
    list = .false; if fmtStarted then list = fmtList; else if fmtBuf~items > 0 then list = fmtBuf[1]~keys~items >= 5
    if \list then self~nm("the answer of Measure-Object behind a table")
  end
  if fmtShape \== "", shape \== fmtShape then do
    self~fmtFlush
    self~nm("objects of two shapes in one output")
  end
  /* what is shown is the object as it is now: a later line may change it */
  if x~type == "custom" then do; was = x; x = .PsObj~new("custom"); do k over was~keys; x~set(k, was~get(k)); end; end
  fmtShape = shape; fmtBuf~append(x)

::method fmtFlush
  expose out fmtBuf fmtStarted fmtWidths fmtDir fmtCols fmtLead fmtList
  if \var("FMTBUF") then return
  if fmtBuf~items = 0 then return
  rows = fmtBuf; fmtBuf = .array~new
  nl = "0a"x
  first = rows[1]
  select
    when first~type == "datetime" then do
      if \fmtStarted then out~append(nl)
      do r over rows; out~append(r~format("F") || nl); end
    end
    when first~type == "matchinfo" then do
      if \fmtStarted then out~append(nl)
      do r over rows; out~append(r~get("Line") || nl); end
    end
    when first~type == "job" then do
      /* the view of a job, as PowerShell 7.4 writes it */
      if \fmtStarted then out~append(nl || "Id     Name            PSJobTypeName   State         HasMoreData     Location             Command" || nl || "--     ----            -------------   -----         -----------     --------             -------" || nl)
      do r over rows
        cmd = self~str(r~get("Command")); k = cmd~pos("0a"x); if k > 0 then cmd = cmd~left(k - 1) || "…"
        /* a cut name ends in an ellipsis of three bytes and one place */
        nm15 = self~str(r~get("Name")); if nm15~length > 15 then nm15 = self~fmtCut(nm15, 15) || " "; else nm15 = nm15~left(16)
        out~append((self~str(r~get("Id"))~left(7) || nm15 || self~str(r~get("PSJobTypeName"))~left(16) || self~str(r~get("State"))~left(14) || self~str(r~get("HasMoreData"))~left(16) || self~str(r~get("Location"))~left(21) || self~fmtCut(cmd, 30))~strip("T") || nl)
      end
    end
    when first~type == "item" then do
      /* the view of files and folders of PowerShell 7 on Windows: Mode 7, LastWriteTime 26, Length 14, Name, a head for
         each folder. LastWriteTime is empty when the machine has no clock; Mode is what a new folder or file has */
      if \fmtStarted then fmtDir = ""
      do r over rows
        parent = .WinPC~parentOf(self~str(r~get("FullName")))
        if parent \== fmtDir then do
          fmtDir = parent
          out~append(nl || "    Directory:" parent || nl || nl || "Mode                 LastWriteTime         Length Name" || nl || "----                 -------------         ------ ----" || nl)
        end
        folder = psTruthy(r~get("PSIsContainer"))
        if folder then do; mode = "d----"; length = ""; end
        else do; mode = "-a---"; length = self~str(r~get("Length")); end
        out~append(mode~left(7) || " " || self~writeTimeText(r)~right(26) || " " || length~right(14) || " " || self~str(r~get("Name")) || nl)
      end
    end
    when first~type == "process" then do
      /* the view of a process. These machines keep a name and a number for a process: the other columns are empty */
      if \fmtStarted then out~append(nl || " NPM(K)    PM(M)      WS(M)     CPU(s)      Id  SI ProcessName" || nl || " ------    -----      -----     ------      --  -- -----------" || nl)
      do r over rows
        out~append(""~left(7 + 1 + 8 + 1 + 10 + 1 + 10) || self~str(r~get("Id"))~right(8) || ""~left(4) self~str(r~get("ProcessName")) || nl)
      end
    end
    when first~type == "service" then do
      /* the view of a service: Status 8, Name 18, DisplayName 38; what is longer ends in an ellipsis */
      if \fmtStarted then out~append(nl || "Status   Name               DisplayName" || nl || "------   ----               -----------" || nl)
      do r over rows
        out~append((self~str(r~get("Status"))~left(8) self~fmtCut(self~str(r~get("Name")), 18)~left(18) self~fmtCut(self~str(r~get("DisplayName")), 38))~strip("T") || nl)
      end
    end
    when first~type == "registrykey" then do
      /* the view of a key of the registry: the hive line, then Name 30 and its values as "name : value", colons in line */
      if \fmtStarted then out~append(nl || "    Hive:" first~get("Parent") || nl || nl || "Name                           Property" || nl || "----                           --------" || nl)
      do r over rows
        vals = r~get("Values"); w = 0
        do v over vals; w = max(w, v[1]~length); end
        line = self~fmtCut(r~get("PSChildName"), 30)~left(31)
        if vals~items = 0 then out~append(line~strip("T") || nl)
        do v over vals
          out~append(line || v[1]~left(w) ":" self~str(self~regValueOf(v[2], v[3])) || nl); line = ""~left(31)
        end
      end
    end
    otherwise do
      if \fmtStarted then do
        props = first~keys; if first~columns \== .nil then props = first~columns
        fmtList = first~columns == .nil & props~items >= 5; fmtLead = .array~of(first)
        if fmtList then out~append(nl)
        else do
          if first~type == "memberdef" then out~append(nl || "   TypeName:" first~get("TypeName") || nl)
          fmtCols = self~fmtColumns(props); fmtWidths = self~fmtMeasure(rows, fmtCols)
          out~append(nl || self~fmtHead(rows, fmtCols, fmtWidths))
        end
      end
      if fmtList then do r over rows; out~append(self~fmtListOf(r, r~keys) || nl); end
      else out~append(self~fmtRows(rows, fmtCols, fmtWidths, .true, fmtLead))
    end
  end
  fmtStarted = .true

::method fmtCut
  use strict arg text, width
  if text~length <= width then return text
  return text~left(width - 1) || "e280a6"x          /* the ellipsis of PowerShell 7 */

/* columns: Array of (title, name or block, ..., width, alignment, format): see specs. A view of Windows gives its columns ready made */
::method fmtColumns
  use strict arg props, row = .nil
  cols = .array~new
  do pr over props; if pr~isA(.Array) then cols~append(pr); else cols~appendAll(self~specs(.array~of(pr), row)); end
  return cols

::method fmtValue
  use strict arg row, col
  what = col[2]
  if psKind(what) == "block" then return self~collapse(self~invoke(what~stmts, row, .array~new))
  return self~getMember(row, what)

/* a cell: its text, and whether it stands at the right (numbers and booleans) */
::method fmtCell
  use strict arg v, list = .false
  k = psKind(v)
  if k == "num" then if v~shown \== "" then do
    /* a System.Decimal: two places in a table, rounded away from zero; all of them in a list (PowerShell 7.4.6) */
    if list then return v~shown
    numeric digits 30
    t = (abs(v~v) + 0.005)~trunc(2); if v~v < 0, t \= 0 then t = "-" || t
    return t
  end
  if k == "num" then do
    if list then return self~str(v)
    if v~dbl | v~v~pos(".") > 0 then do          /* two places in a table */
      numeric digits 30
      t = (abs(v~v) + 0.005)~trunc(2); if v~v < 0, t \= 0 then t = "-" || t
      return t
    end
  end
  if k == "block" then self~nm("a script block in a table or a list")
  /* {1, 2} and {[k, 2]}: four parts at most, then an ellipsis */
  if k == "arr" then do
    t = ""; do i = 1 to min(4, v~items); if i > 1 then t = t || ", "; t = t || self~str(v[i]); end
    if v~items > 4 then t = t || "e280a6"x
    return "{" || t || "}"
  end
  if k == "obj" then if wordpos(v~type, "hashtable ordered") > 0 then do
    t = ""; n = 0
    do key over v~keys; n = n + 1; if n > 4 then do; t = t || "e280a6"x; leave; end; if n > 1 then t = t || ", "; t = t || "[" || key || "," self~str(v~get(key)) || "]"; end
    return "{" || t || "}"
  end
  return self~str(v)

::method fmtMeasure
  use strict arg rows, cols
  w = .array~new
  do c over cols; if c~at(4) \== .nil then w~append(c[4]); else w~append(c[1]~length); end
  do r over rows
    do i = 1 to cols~items
      if cols[i]~at(4) \== .nil then iterate
      w[i] = max(w[i], psWide(self~fmtText(r, cols[i])))
    end
  end
  return w

/* a cell with its own format */
::method fmtText
  use strict arg row, c, list = .false
  v = self~fmtValue(row, c)
  if c~at(6) \== .nil then return self~str(self~binop("f", "{0:" || c[6] || "}", v, .false))
  return self~fmtCell(v, list)

::method fmtRight
  use strict arg rows, cols, i
  if cols[i]~at(5) \== .nil then do; if wordpos(cols[i][5], "left right") = 0 then self~nm("the alignment" cols[i][5]); return cols[i][5] == "right"; end
  if psKind(rows[1]) == "obj" then if rows[1]~columns \== .nil then return .false           /* a view of Windows: all at the left */
  k = psKind(self~fmtValue(rows[1], cols[i]))
  if psKind(rows[1]) == "obj" then if rows[1]~keys~makeString("L", " ") == "Scope ExecutionPolicy" then return .true     /* names of an enumeration stand right */
  return k == "num" | k == "bool"

::method fmtLine
  use strict arg cells, rows, cols, widths
  line = ""
  do i = 1 to cols~items
    if i > 1 then line = line || " "
    if self~fmtRight(rows, cols, i) then line = line || copies(" ", widths[i] - psWide(cells[i])) || cells[i]
    else if i = cols~items then line = line || cells[i]              /* the last one at the left is not filled up */
    else line = line || cells[i] || copies(" ", widths[i] - psWide(cells[i]))
  end
  return line

::method fmtHead
  use strict arg rows, cols, widths
  names = .array~new; dashes = .array~new
  do c over cols; names~append(c[1]); dashes~append(copies("-", c[1]~length)); end
  nl = "0a"x
  return self~fmtLine(names, rows, cols, widths) || nl || self~fmtLine(dashes, rows, cols, widths) || nl

::method fmtRows
  use strict arg rows, cols, widths, fixed, lead = (rows)
  text = ""
  do r over rows
    cells = .array~new
    do i = 1 to cols~items
      cell = self~fmtText(r, cols[i]); if cols[i]~at(4) \== .nil, psWide(cell) > widths[i] then cell = self~fmtCut(cell, widths[i])
      if i = cols~items, psKind(lead[1]) == "obj" then if lead[1]~columns \== .nil then do        /* a view of Windows ends at 120 places */
        room = 119; do k = 1 to i - 1; room = room - widths[k] - 1; end; if room > 9, cell~length > room then cell = self~fmtCut(cell, room)
        widths[i] = max(widths[i], psWide(cell))
      end
      if psWide(cell) > widths[i] then self~nm("a table row wider than the rows before it")
      cells~append(cell)
    end
    /* the alignment of a column is that of its first row */
    text = text || self~fmtLine(cells, lead, cols, widths) || "0a"x
  end
  return text

::method fmtListOf
  use strict arg row, props, names = .nil
  cols = self~fmtColumns(props, names)
  w = 0
  do c over cols; w = max(w, c[1]~length); end
  text = ""
  do c over cols
    text = text || c[1]~left(w) || " : " || self~fmtText(row, c, .true) || "0a"x
  end
  return text

/* the objects a Format- cmdlet may show: custom ones, and a module's */
::method fmtInput
  use strict arg b, what
  rows = .array~new
  if b["input"] == .nil then return rows
  do x over b["input"]
    if psKind(x) \== "obj" then self~nm(what "of a value that is not an object")
    if wordpos(x~type, "service file directory process pathinfo version hashtable ordered formatted matchinfo") > 0 then self~nm(what "of a" x~type "object")
    rows~append(x)
  end
  return rows

::method fmtProps
  use strict arg b, rows
  props = self~p(b, "property", 1)
  if props == .nil then return rows[1]~keys
  return self~enum(props)

::method fmtResult
  use strict arg text
  o = .PsObj~new("formatted"); o~set("Text", text)
  return .array~of(o)

::method CMD_FORMAT_TABLE
  use strict arg b
  if self~has(b, "wrap") then self~nm("Format-Table -Wrap")
  rows = self~fmtInput(b, "Format-Table")
  if rows~items = 0 then return .array~new
  cols = self~fmtColumns(self~fmtProps(b, rows), rows[1])
  /* with -Width and without -AutoSize, the columns that have none share what is left of the window */
  some = .false; free = .false; do i = 1 to cols~items; if cols[i]~at(4) \== .nil then some = .true; else if self~fmtRight(rows, cols, i) then free = .true; end
  if some, free, \self~has(b, "autosize") then self~nm("Format-Table with Width for one column and a column of numbers without it")
  if cols~items > 10 then self~nm("a table of more than 10 columns")
  widths = self~fmtMeasure(rows, cols)
  text = "0a"x
  if \self~has(b, "hidetableheaders") then text = text || self~fmtHead(rows, cols, widths)
  return self~fmtResult(text || self~fmtRows(rows, cols, widths, .false) || "0a"x)

::method CMD_FORMAT_LIST
  use strict arg b
  rows = self~fmtInput(b, "Format-List")
  if rows~items = 0 then return .array~new
  props = self~fmtProps(b, rows)
  text = ""
  do r over rows; text = text || "0a"x || self~fmtListOf(r, props, r); end
  return self~fmtResult(text || "0a"x)

::method CMD_SELECT_STRING
  use strict arg b
  if b["named"]~hasIndex("path") then self~nm("Select-String -Path")
  if b["pos"]~items > 1 then self~nm("Select-String with a path")
  pat = self~p(b, "pattern", 1)
  if pat == .nil then self~perr("Cannot bind argument to parameter 'Pattern' because it is null.")
  if psKind(pat) == "arr" then self~nm("Select-String with more than one pattern")
  pat = self~str(pat)
  cs = self~has(b, "casesensitive"); simple = self~has(b, "simplematch")
  neg = self~has(b, "notmatch"); quiet = self~has(b, "quiet")
  out = .array~new
  if b["input"] == .nil then return out
  n = 0
  do x over b["input"]
    self~tick
    n = n + 1
    line = self~str(x)        /* an object is searched as its text: @{Name=Priya} */
    if simple then do
      if cs then hit = line~pos(pat) > 0
      else hit = line~lower~pos(pat~lower) > 0
    end
    else hit = .PsRegex~new(pat, cs)~find(line) \== .nil
    if neg then hit = \hit
    if \hit then iterate
    if quiet then return .array~of(.PsTrue)
    o = .PsObj~new("matchinfo")
    o~set("Line", line); o~set("LineNumber", .PsN~new(n)); o~set("Pattern", pat)
    out~append(o)
  end
  if quiet then self~nm("Select-String -Quiet when nothing matches")
  return out

::method runPipe
  expose err
  use strict arg st
  elems = st[2]
  cur = .nil
  do k = 1 to elems~items
    e = elems[k]
    mark = err~length
    if e[1] == "expr" then cur = self~enum(self~eval(e[2]))
    else cur = self~runCmd(e, cur)
    if e[6] == "2>" then err~delete(mark + 1)
    if e[7] == "3>" then self~warningsGone(mark)
  end
  redir = st[3]
  if redir \== .nil, redir[1] \== "2>" then do
    target = self~eval(redir[2])
    if psKind(target) == "null" then return .array~new
    self~writeFile(self~str(target), cur, redir[1] == ">>", "outfile", .nil)
    return .array~new
  end
  return cur

/* ---------------------------------------------------------------- commands */
::method aliases
  expose pc aliasTable
  if var("aliasTable") then return aliasTable
  a = .directory~new
  list = "% foreach-object foreach foreach-object ? where-object where where-object echo write-output write write-output" -
    "gc get-content cat get-content type get-content ac add-content gci get-childitem ls get-childitem dir get-childitem" -
    "cd set-location sl set-location chdir set-location pwd get-location gl get-location ni new-item" -
    "rm remove-item del remove-item erase remove-item rd remove-item ri remove-item rmdir remove-item" -
    "cp copy-item copy copy-item cpi copy-item mv move-item move move-item mi move-item ren rename-item rni rename-item" -
    "select select-object sort sort-object measure measure-object gsv get-service sasv start-service spsv stop-service" -
    "gps get-process ps get-process kill stop-process spps stop-process cls clear-host clear clear-host sleep start-sleep" -
    "gu get-unique gi get-item md mkdir iwr invoke-webrequest irm invoke-restmethod iex invoke-expression" -
    "ft format-table fl format-list sls select-string group group-object tee tee-object gm get-member" -
    "pushd push-location popd pop-location ipcsv import-csv epcsv export-csv compare compare-object diff compare-object sv set-variable gv get-variable clc clear-content rvpa resolve-path" -
    "sajb start-job gjb get-job wjb wait-job rcjb receive-job rjb remove-job spjb stop-job"
  do i = 1 to list~words by 2; a[list~word(i)] = list~word(i + 1); end
  /* Windows PowerShell 5.1 only */
  if pc~dialect == "ps51" then do
    a["sc"] = "set-content"; a["curl"] = "invoke-webrequest"; a["wget"] = "invoke-webrequest"
  end
  a["ft"] = "format-table"; a["fl"] = "format-list"; a["sls"] = "select-string"
  aliasTable = a
  return a

/* cmdlet -> parameters; ! marks a switch */
::method cmdlets
  expose cmdletTable
  if var("cmdletTable") then return cmdletTable
  c = .directory~new
  c["write-output"] = "inputobject noenumerate!"
  c["write-host"] = "object nonewline! foregroundcolor backgroundcolor separator"
  c["write-error"] = "message"
  c["write-verbose"] = "message"
  c["write-debug"] = "message"
  c["foreach-object"] = "process membername begin end"
  c["where-object"] = "filterscript value eq ne gt ge lt le like notlike match notmatch contains notcontains in notin not!"
  c["select-object"] = "property first last skip unique! expandproperty excludeproperty skiplast index wait!"
  c["sort-object"] = "property descending! unique! casesensitive! inputobject top bottom"
  c["group-object"] = "property noelement! ashashtable! asstring! casesensitive! inputobject"
  c["compare-object"] = "referenceobject differenceobject property syncwindow includeequal! excludedifferent! casesensitive! passthru!"
  c["convertto-csv"] = "inputobject delimiter useculture! includetypeinformation! notypeinformation! quotefields usequotes noheader!"
  c["export-csv"] = "path literalpath inputobject delimiter useculture! includetypeinformation! notypeinformation! quotefields usequotes noheader! append! force! noclobber! encoding"
  c["convertfrom-csv"] = "inputobject delimiter header useculture!"
  c["import-csv"] = "path literalpath delimiter header useculture! encoding"
  c["get-member"] = "name membertype inputobject static! view force!"
  c["tee-object"] = "filepath literalpath variable append! encoding"
  c["set-variable"] = "name value scope option description visibility include exclude force! passthru!"
  c["get-variable"] = "name valueonly! scope include exclude"
  c["invoke-expression"] = "command"; c["clear-content"] = "path literalpath force!"; c["resolve-path"] = "path literalpath relative!"
  c["push-location"] = "path literalpath stackname passthru!"; c["pop-location"] = "stackname passthru!"; c["write-warning"] = "message"
  c["convertfrom-json"] = "inputobject ashashtable! noenumerate! depth"
  c["add-member"] = "inputobject membertype name value notepropertyname notepropertyvalue notepropertymembers force! passthru!"
  c["convertto-json"] = "inputobject depth compress! asarray! enumsasstrings! escapehandling"
  c["measure-object"] = "property sum! average! maximum! minimum! line! word! character!"
  c["get-content"] = "path raw! totalcount first head tail last encoding"
  c["set-content"] = "path value nonewline! encoding force!"
  c["add-content"] = "path value nonewline! encoding force!"
  c["out-file"] = "filepath append! encoding nonewline! force!"
  c["get-childitem"] = "path filter recurse! file! directory! name! force!"
  c["get-item"] = "path"
  c["new-object"] = "typename argumentlist comobject property strict!"
  c["get-date"] = "date format uformat displayhint asutc! unixtimeseconds year month day hour minute second millisecond"
  c["test-path"] = "path pathtype"
  c["get-itemproperty"] = "path name"
  c["get-itempropertyvalue"] = "path name"
  c["remove-itemproperty"] = "path name"
  c["set-itemproperty"] = "path name value type"
  c["new-itemproperty"] = "path name value propertytype force!"
  c["new-item"] = "path itemtype name value force! type"
  c["mkdir"] = "path force!"
  c["remove-item"] = "path recurse! force!"
  c["copy-item"] = "path destination recurse! force! tosession fromsession"
  c["move-item"] = "path destination force!"
  c["rename-item"] = "path newname force!"
  c["get-location"] = ""
  c["get-executionpolicy"] = "scope list!"
  c["set-executionpolicy"] = "executionpolicy scope force!"
  c["set-location"] = "path"
  c["join-path"] = "path childpath"
  c["split-path"] = "path leaf! parent!"
  c["out-null"] = ""
  c["get-unique"] = ""
  c["get-service"] = "name"
  c["start-service"] = "name"
  c["set-service"] = "name startuptype status"
  c["stop-service"] = "name force!"
  c["restart-service"] = "name force!"
  c["get-process"] = "name id"; c["new-timespan"] = "start end days hours minutes seconds milliseconds"; c["get-uptime"] = "since!"
  c["start-process"] = "filepath argumentlist wait! nonewwindow! passthru! workingdirectory redirectstandardoutput redirectstandarderror redirectstandardinput windowstyle verb credential"
  c["get-command"] = "name commandtype all!"
  c["start-job"] = "scriptblock name argumentlist filepath initializationscript credential authentication psversion runas32! workingdirectory inputobject"
  c["get-job"] = "id name state"
  c["wait-job"] = "job id name timeout state any! force!"
  c["receive-job"] = "job id name keep! wait! autoremovejob! location session computername"
  c["remove-job"] = "job id name state force!"
  c["stop-job"] = "job id name state"
  c["stop-process"] = "name id force!"
  c["start-sleep"] = "seconds milliseconds"
  c["clear-host"] = ""
  c["format-table"] = "property autosize! hidetableheaders! wrap!"
  c["format-list"] = "property"
  c["select-string"] = "pattern path simplematch! casesensitive! notmatch! quiet!"
  cmdletTable = c
  return c

::method runCmd
  expose funcs pc scopes
  use strict arg e, input
  self~tick
  name = e[2]
  dot = .false; if e~items >= 5 then dot = e[5]
  if e[4] then do
    v = self~eval(name)
    if dot, psKind(v) \== "block" then do
      /* dot-sourcing a script file: it runs in this scope, and what it sets and defines stays */
      name = self~str(v); full = ""
      if name~pos("\") > 0 | name~pos("/") > 0 then do
        full = pc~norm(name)
        if pc~node(full) == .nil then self~perr("The term '" || name || "' is not recognized as a name of a cmdlet, function, script file, or executable program." || "0a"x || "Check the spelling of the name, or if a path was included, verify that the path is correct and try again.")
      end
      else full = self~findInPath(name~lower)
      if full == "" then self~nm("dot-sourcing" name "(only a script file is dot-sourced here)")
      if full~right(4)~lower \== ".ps1" then self~nm("dot-sourcing" name "(only a script file is dot-sourced here)")
      return self~runScript(name, full, pc~node(full), e[3], input, .true)
    end
    if psKind(v) == "block" then do
      body = v~stmts; params = .array~new; advanced = .false
      if body~items > 0, body[1][1] == "param" then do; params = body[1][2]; advanced = body[1][3]; end
      local = self~localsFor(params, e[3], "", advanced); args = local["args"]
      if dot then do                                                /* . { }: in this scope */
        do k over local~allIndexes; if k \== "args" then scopes[scopes~items][k] = local[k]; end
        return self~invoke(body, .PsNull, args)
      end
      /* & { }: a scope of its own; what the block sets is gone after it (until v0.1-dev29 it stayed, a fault) */
      scopes~append(local); depth = scopes~items
      signal on syntax name blockStopped
      list = self~invoke(v~stmts, .PsNull, args)
      scopes~delete(scopes~items)
      return list
    end
    name = self~str(v)
  end
  low = name~lower
  f = funcs~at(low)
  if f \== .nil then return self~callFunc(f, e[3], input)
  al = self~aliases~at(low)
  if al \== .nil then low = al
  spec = self~cmdlets~at(low)
  mod = .nil
  if spec == .nil then do
    mod = self~moduleFor(low)
    if mod \== .nil then spec = mod~cmdlets[low]
  end
  if spec == .nil then do
    exe = low; if exe~right(4) == ".exe" then exe = exe~left(exe~length - 4)
    do m over self~modules
      if m~hasMethod("refuses") then do
        if m~refuses(low) then self~nm("the cmdlet" name)
      end
    end
    nat = self~nativeFor(exe)
    /* programs of every Windows that are answered from the shell's own state; a module that has its own (virtual AD's
       whoami and sc) comes first */
    if nat == .nil, wordpos(exe, "whoami tasklist sc net") > 0 then do
      said = self~ownProgram(exe, e[3])
      if said \== .nil then return said
    end
    if nat \== .nil then do
      /* a program gets its arguments as words, as cmd.exe would hand them over */
      words = .array~new
      do a over e[3]
        if a[1] == "pos" then self~argWords(words, a[2])
        else do
          words~append("-" || a[2])
          if a[3] \== .nil then words~append(self~str(self~eval(a[3])))
        end
      end
      /* what comes down the pipe, for a program that reads it (v0.1-dev62, REQ-00018861): runPiped(shell, exe, words, input) */
      if nat~hasMethod("RUNPIPED") then return nat~runPiped(self, exe, words, input)
      return nat~runNative(self, exe, words)
    end
    if low~pos("\") = 0, low~pos("/") = 0 then do
      full = self~findInPath(low)
      if full \== "" then return self~runFile(name, full, pc~node(full), e[3], input)
    end
    known = self~knownCmdlets
    if wordpos(low, known) > 0 then self~nm("the cmdlet" name)
    exe = low; if exe~right(4) == ".exe" then exe = exe~left(exe~length - 4)
    if exe == "cmd" then return self~runCmdExe(e[3])
    native = self~knownPrograms
    if wordpos(exe, native) > 0 then self~nm("the program" name)
    if low~pos("\") > 0 | low~pos("/") > 0 then do
      /* a file typed by its path: the program door of the machine has it */
      full = pc~norm(name); n = pc~node(full)
      if n == .nil then self~perr("The term '" || name || "' is not recognized as a name of a cmdlet, function, script file, or executable program." || "0a"x || "Check the spelling of the name, or if a path was included, verify that the path is correct and try again.")
      if n["type"] == "d" then self~nm("a folder typed as a command")
      return self~runFile(name, full, n, e[3], input)
    end
    self~perr("The term '" || name || "' is not recognized as a name of a cmdlet, function, script file, or executable program." || "0a"x || "Check the spelling of the name, or if a path was included, verify that the path is correct and try again.")
  end
  more = ""
  if mod \== .nil then do
    if mod~hasMethod("unmodelled") then more = mod~unmodelled(low)
  end
  onDrive = mod == .nil & wordpos(low, "get-childitem get-item test-path remove-item") > 0
  if onDrive then onDrive = self~anyDrive
  if onDrive, low == "get-childitem" then spec = spec "codesigningcert!"      /* the drive Cert: gives it this one */
  b = self~bind(e[3], spec, name, mod \== .nil, more)
  b["input"] = input
  self~placesOf(low, mod, b)
  if onDrive then do
    d = self~driveOf(b)
    if d \== .nil then return d~driveCmd(self, low, b)
    if b["named"]~hasIndex("codesigningcert") then self~perr("A parameter cannot be found that matches parameter name 'CodeSigningCert'.")
  end
  if mod \== .nil then return mod~run(self, low, b)
  return self~send("CMD_" || low~changestr("-", "_")~upper, b)

blockStopped:
  do while scopes~items >= depth; scopes~delete(scopes~items); end
  raise propagate

/* arguments against a parameter list: positional values, named values */
::method bind
  use strict arg args, spec, name, forModule = .false, more = ""
  common = "erroraction ea verbose! debug! whatif! confirm! passthru! warningaction"
  all = spec common more
  b = .directory~new
  pos = .array~new; named = .directory~new
  i = 1
  do while i <= args~items
    a = args[i]
    if a[1] == "pos" then do; pos~append(self~eval(a[2])); i = i + 1; iterate; end
    p = a[2]~lower
    hit = ""
    do w over all~makeArray(" ")
      bare = w~strip("T", "!")
      if bare == p then do; hit = w; leave; end
    end
    if hit == "" then do
      n = 0
      do w over all~makeArray(" ")
        if w~left(p~length) == p then do; hit = w; n = n + 1; end
      end
      if n > 1 then self~perr("Parameter cannot be processed because the parameter name '" || a[2] || "' is ambiguous.")
      if n = 0 then self~perr("A parameter cannot be found that matches parameter name '" || a[2] || "'.")
    end
    key = hit~strip("T", "!")
    /* a parameter the real cmdlet has and the module does not model: said, not "cannot be found" */
    do w over more~makeArray(" ")
      if w~strip("T", "!") == key, wordpos(hit, spec common) = 0 then self~nm("the parameter -" || a[2] "of" name)
    end
    if key == "whatif", \forModule then self~nm("-WhatIf")
    if a[3] \== .nil then named[key] = self~eval(a[3])
    else if hit~right(1) == "!" then named[key] = .PsTrue
    else do
      if i = args~items then self~perr("Missing an argument for parameter '" || a[2] || "'. Specify a parameter of type 'System.Object' and try again.")
      if args[i + 1][1] \== "pos" then self~perr("Missing an argument for parameter '" || a[2] || "'. Specify a parameter of type 'System.Object' and try again.")
      named[key] = self~eval(args[i + 1][2])
      i = i + 1
    end
    i = i + 1
  end
  b["pos"] = pos; b["named"] = named; b["name"] = name
  return b

/* a parameter by name, else by position */
::method p
  use strict arg b, name, k = 0
  v = b["named"]~at(name)
  if v \== .nil then return v
  if k > 0, k <= b["pos"]~items then return b["pos"][k]
  return .nil

::method has
  use strict arg b, name
  v = b["named"]~at(name)
  if v == .nil then return .false
  return psTruthy(v)

/* an error a cmdlet reports and then carries on */
::method cmdErr
  expose quiet
  use strict arg b, msg
  ea = b["named"]~at("erroraction")
  if ea == .nil then ea = b["named"]~at("ea")
  mode = ""
  if ea \== .nil then mode = self~str(ea)~lower
  if mode == "stop" then self~perr(msg)
  if mode == "silentlycontinue" | mode == "ignore" | mode == "0" then do
    was = quiet; quiet = .true
    self~fail(msg)
    quiet = was
    return
  end
  self~fail(b["name"] || ": " || msg)

/* a script block run with $_ and $args */
::method invoke
  expose scopes
  use strict arg stmts, item, args
  top = scopes[scopes~items]
  old = top~at("_"); oldArgs = top~at("args")
  top["_"] = item; top["args"] = args
  list = self~collect(stmts)
  if old == .nil then top~remove("_"); else top["_"] = old
  if oldArgs == .nil then top~remove("args"); else top["args"] = oldArgs
  return list

::method callFunc
  expose scopes
  use strict arg f, args, input = .nil
  params = f[3]; body = f[4]; advanced = .false
  if body~items > 0, body[1][1] == "param" then do; params = body[1][2]; advanced = body[1][3]; end
  local = self~localsFor(params, args, f[2], advanced)
  local["input"] = self~piped(input)
  scopes~append(local)
  list = self~collect(body)
  scopes~delete(scopes~items)
  return list

/* a variable that was made with a type keeps it: what is given to it later is turned into that type */
::method typeOf
  expose scopes
  use strict arg name, type
  if wordpos(type~lower, "pscustomobject ordered void") = 0 then scopes[scopes~items]["type of" name~lower] = type
::method asTyped
  expose scopes
  use strict arg name, v
  type = scopes[scopes~items]~at("type of" name~lower)
  if type == .nil then return v
  return self~cast(type, v)

/* the variables that a function, a script block or a script file starts with: its parameters by name and by place, the rest in $args */
::method localsFor
  use strict arg params, args, name, advanced = .false
  given = .array~new
  do a over args
    if a[1] == "pos" then given~append(.array~of("pos", self~eval(a[2])))
    else if a[3] == .nil then given~append(.array~of("par", a[2], .nil))
    else given~append(.array~of("par", a[2], self~eval(a[3])))
  end
  return self~bindValues(params, given, name, advanced)

/* The rules of PowerShell 7.4.6, read from runs (tests/fixtures/ps_params.txt). A function without [CmdletBinding()] and without
   [Parameter()] is a simple one: a name that it does not have goes to $args, with the value behind it. */
::method bindValues
  use strict arg params, given, name, advanced
  info = .array~new; placed = .false
  do pr over params
    f = .directory~new; f["low"] = pr[1]~lower; f["name"] = pr[1]; f["default"] = pr[2]; f["switch"] = .false; f["place"] = .nil
    f["names"] = .array~of(f["low"]); f["checks"] = .array~new; f["mandatory"] = .false; f["type"] = ""
    do t over pr[3]
      if t~left(7) == "system." then t = t~substr(8)
      if t == "switch" | t == "management.automation.switchparameter" then do; f["switch"] = .true; t = "switch"; end
      f["type"] = t
    end
    do a over pr[4]
      select
        when a[1] == "parameter" then do
          advanced = .true
          do key over a[2]~allIndexes
            v = .PsTrue; if a[2][key] \== .nil then v = self~eval(a[2][key])
            select
              when key == "mandatory" then f["mandatory"] = psTruthy(v)
              when key == "position" then do; f["place"] = self~num(v)~v; placed = .true; end
              when key == "helpmessage" then nop
              when \psTruthy(v) then nop
              otherwise self~nm("[Parameter(" || key || ")]")
            end
          end
        end
        when a[1] == "alias" then do x over self~enum(self~eval(a[2])); f["names"]~append(self~str(x)~lower); end
        when wordpos(a[1], "allownull allowemptystring allowemptycollection") > 0 then f[a[1]] = 1
        otherwise f["checks"]~append(a)
      end
    end
    info~append(f)
  end
  /* who takes the words without a name, in which order */
  order = .array~new
  if placed then do
    do f over info; if f["place"] \== .nil then order~append(right(f["place"], 9, "0") f["low"]); end
    order = order~sort
    do i = 1 to order~items; do f over info; if f["low"] == order[i]~word(2) then order[i] = f; end; end
  end
  else do f over info; if \f["switch"] then order~append(f); end
  got = .directory~new; extra = .array~new; free = .array~new; typed = .array~new; i = 1      /* typed: where each free word stood */
  do while i <= given~items
    a = given[i]; i = i + 1
    if a[1] == "pos" then do; free~append(a[2]); typed~append(i); iterate; end
    f = self~paramNamed(info, a[2], advanced)
    if f == "common" then do
      low = a[2]~lower; v = a[3]
      if wordpos(low, "verbose debug vb db") > 0 then iterate
      if v == .nil, i <= given~items then do; v = given[i][2]; i = i + 1; end
      /* the preference inside the function would change: only what is the standard anyway is taken */
      if wordpos(low, "erroraction ea") = 0 then self~nm("-" || a[2] "of a function")
      if v == .nil then self~perr("Missing an argument for parameter 'ErrorAction'. Specify a parameter of type 'System.Management.Automation.ActionPreference' and try again.")
      if self~str(v)~lower \== "continue" then self~nm("-ErrorAction" self~str(v) "of a function")
      iterate
    end
    if f == .nil then do
      if a[3] == .nil then extra~append(.array~of(i, "-" || a[2]))
      else do; extra~append(.array~of(i, "-" || a[2] || ":")); extra~append(.array~of(i, a[3])); end
      if i <= given~items, given[i][1] == "pos" then do; extra~append(.array~of(i + 1, given[i][2])); i = i + 1; end
      iterate
    end
    if got~hasIndex(f["low"]) then self~perr("Cannot bind parameter because parameter '" || f["name"] || "' is specified more than once. To provide multiple values to parameters that can accept multiple values, use the array syntax. For example, ""-parameter value1,value2,value3"".")
    v = a[3]
    if v == .nil then do
      if f["switch"] then v = .PsTrue
      else do
        if i > given~items then self~perr("Missing an argument for parameter '" || f["name"] || "'. Specify a parameter of type '" || self~typeName(f["type"]) || "' and try again.")
        if given[i][1] == "pos" then v = given[i][2]
        else do
          v = "-" || given[i][2]
          if given[i][3] \== .nil then self~nm("a parameter with a value as the value of a parameter")
        end
        i = i + 1
      end
    end
    got[f["low"]] = self~paramValue(f, v)
  end
  /* the words without a name */
  k = 1
  do f over order while k <= free~items
    if got~hasIndex(f["low"]) then iterate
    got[f["low"]] = self~paramValue(f, free[k]); k = k + 1
  end
  if k <= free~items, advanced then self~perr("A positional parameter cannot be found that accepts argument '" || self~str(free[k]) || "'.")
  /* $args has the order in which the words were typed */
  rest = .array~new
  do x over extra
    do while k <= free~items, typed[k] < x[1]; rest~append(free[k]); k = k + 1; end
    rest~append(x[2])
  end
  do j = k to free~items; rest~append(free[j]); end
  do f over info
    if f["mandatory"], \got~hasIndex(f["low"]) then self~nm("asking at the keyboard for the mandatory parameter" f["name"])
  end
  local = .directory~new; local["args"] = rest
  do f over info; if got~hasIndex(f["low"]) then local[f["low"]] = got[f["low"]]; end
  do f over info
    if \local~hasIndex(f["low"]) then do
      if f["default"] \== .nil then v = self~withScope(local, f["default"]); else v = .nil
      if v \== .nil then do; if f["type"] \== "" then v = self~paramCast(f, v); end
      else v = self~emptyOf(f["type"])
      if v \== .nil then local[f["low"]] = v
    end
    if f["type"] \== "", f["type"] \== "switch" then local["type of" f["low"]] = f["type"]
  end
  return local

/* a parameter by its name, an alias, or the beginning of one; .nil: none; "common": one that every advanced function has */
::method paramNamed
  use strict arg info, name, advanced
  low = name~lower; hits = .array~new
  do f over info; do w over f["names"]; if w == low then return f; end; end
  do f over info; do w over f["names"]; if w~abbrev(low) then do; hits~append(f); leave; end; end; end
  if hits~items > 1 then do
    t = ""; do f over hits; t = t "-" || f["name"]; end
    self~perr("Parameter cannot be processed because the parameter name '" || name || "' is ambiguous. Possible matches include:" t~strip || ".")
  end
  if hits~items = 1 then return hits[1]
  if \advanced then return .nil
  if wordpos(low, "verbose debug erroraction warningaction informationaction erroraction errorvariable warningvariable outvariable outbuffer pipelinevariable ea ev ov wa vb db") > 0 then return "common"
  self~perr("A parameter cannot be found that matches parameter name '" || name || "'.")

/* a default value is calculated where the parameters before it are known */
::method withScope
  expose scopes
  use strict arg local, node
  scopes~append(local); depth = scopes~items
  signal on syntax name stopped
  v = self~eval(node)
  scopes~delete(depth)
  return v
stopped:
  do while scopes~items >= depth; scopes~delete(scopes~items); end
  raise propagate

/* turned into the type of the parameter, and checked */
::method paramValue
  use strict arg f, v
  if f["type"] \== "" then v = self~paramCast(f, v)
  if f["mandatory"] then do
    if psKind(v) == "null", \f~hasIndex("allownull") then self~perr("Cannot bind argument to parameter '" || f["name"] || "' because it is null.")
    if psKind(v) == "str", v == "", \f~hasIndex("allowemptystring") then self~perr("Cannot bind argument to parameter '" || f["name"] || "' because it is an empty string.")
  end
  do c over f["checks"]
    say2 = "Cannot validate argument on parameter '" || f["name"] || "'. "
    select
      when c[1] == "validateset" then do
        set = self~enum(self~eval(c[2])); ok = .true; bad = ""
        do x over self~enum(v)
          hit = .false; do y over set; if self~str(y)~caselessEquals(self~str(x)) then hit = .true; end
          if \hit then do; ok = .false; bad = self~str(x); leave; end
        end
        if \ok then do
          t = ""; do y over set; t = t || "," || self~str(y); end
          self~perr(say2 || 'The argument "' || bad || '" does not belong to the set "' || t~substr(2) || '" specified by the ValidateSet attribute. Supply an argument that is in the set and then try the command again.')
        end
      end
      when c[1] == "validaterange" then do
        r = self~enum(self~eval(c[2])); if r~items \= 2 then self~nm("[ValidateRange()] with something other than two numbers")
        do x over self~enum(v)
          numeric digits 30
          n = self~num(x)~v
          if n > self~num(r[2])~v then self~perr(say2 || "The" self~str(x) "argument is greater than the maximum allowed range of" self~str(r[2]) || ". Supply an argument that is less than or equal to" self~str(r[2]) "and then try the command again.")
          if n < self~num(r[1])~v then self~perr(say2 || "The" self~str(x) "argument is less than the minimum allowed range of" self~str(r[1]) || ". Supply an argument that is greater than or equal to" self~str(r[1]) "and then try the command again.")
        end
      end
      when c[1] == "validatepattern" then do
        re = self~str(self~eval(c[2]))
        do x over self~enum(v)
          if \psTruthy(self~binop("match", x, re, .false)) then self~perr(say2 || 'The argument "' || self~str(x) || '" does not match the "' || re || '" pattern. Supply an argument that matches "' || re || '" and try the command again.')
        end
      end
      when c[1] == "validatenotnullorempty" then do
        if psKind(v) == "null" | (psKind(v) == "str" & v == "") then self~perr(say2 || "The argument is null or empty. Provide an argument that is not null or empty, and then try the command again.")
        if psKind(v) == "arr" then self~nm("[ValidateNotNullOrEmpty()] for an array")
      end
      otherwise self~nm("the attribute [" || c[1] || "()] of a parameter")
    end
  end
  return v

::method paramCast
  use strict arg f, v
  t = f["type"]; why = ""
  select
    when t == "object" | t == "psobject" | t == "management.automation.psobject" then return v
    when t == "switch" | t == "bool" | t == "boolean" then do
      if wordpos(psKind(v), "bool num") > 0 then return psB(psTruthy(v))
      if psKind(v) == "null", t \== "switch" then return .PsFalse
      what = "System.Boolean"; if t == "switch" then what = "System.Management.Automation.SwitchParameter"
      if psKind(v) == "str" then why = 'Cannot convert value "System.String" to type "' || what || '". Boolean parameters accept only Boolean values and numbers, such as $True, $False, 1 or 0.'
      else self~nm("this value for a parameter of type [" || t || "]")
    end
    when t == "hashtable" | t == "collections.hashtable" then do
      if psKind(v) == "null" then return v
      if psKind(v) == "obj" then if v~type == "hashtable" | v~type == "ordered" then return v
      if psKind(v) == "str" then why = 'Cannot convert the "' || v || '" value of type "System.String" to type "System.Collections.Hashtable".'
      else self~nm("this value for a parameter of type [hashtable]")
    end
    when t == "scriptblock" then do
      if psKind(v) == "block" | psKind(v) == "null" then return v
      self~nm("this value for a parameter of type [scriptblock]")
    end
    when t == "datetime" then do
      if psKind(v) == "obj" then if v~type == "datetime" then return v
      d = .nil; if psKind(v) == "str" then d = .PsDate~parse(v)
      if d == .nil then self~nm("this value for a parameter of type [datetime]")
      return d
    end
    otherwise do
      if psKind(v) == "null", (t == "array" | t~right(2) == "[]") then return v
      return self~castFor(f["name"], t, v)
    end
  end
  self~perr("Cannot process argument transformation on parameter '" || f["name"] || "'. " || why)

/* a cast whose words of refusal name the parameter */
::method castFor
  use strict arg name, type, v
  signal on syntax name refused
  return self~cast(type, v)
refused:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if said~abbrev("PSERR:") then self~perr("Cannot process argument transformation on parameter '" || name || "'. " || said~substr(7))
  raise propagate

/* what a parameter holds that got nothing */
::method emptyOf
  use strict arg type
  select
    when type == "string" then return ""
    when wordpos(type, "int int32 long int64") > 0 then return .PsN~new(0)
    when wordpos(type, "double single float decimal") > 0 then return .PsN~new(0, .true)
    when wordpos(type, "bool boolean switch") > 0 then return .PsFalse
    when type == "datetime" then self~nm("a [datetime] parameter without a value")
    otherwise return .nil
  end

::method typeName
  use strict arg type
  k = wordpos(type, "string int int32 long int64 double bool boolean datetime hashtable string[] int[] scriptblock")
  if k = 0 then return "System.Object"
  return word("System.String System.Int32 System.Int32 System.Int64 System.Int64 System.Double System.Boolean System.Boolean System.DateTime System.Collections.Hashtable System.String[] System.Int32[] System.Management.Automation.ScriptBlock", k)

/* cmdlets and programs that are known to be on a Windows machine and are not modelled: named so, never "not recognized" */
::method knownCmdlets
  return "select-string format-table format-list out-string invoke-webrequest invoke-restmethod" -
      "get-random read-host " -
      "get-help get-itemproperty" -
      "set-itemproperty get-acl test-connection out-host get-filehash" -
      "set-service new-service get-ciminstance get-wmiobject " -
      "enter-pssession exit-pssession invoke-command new-pssession remove-pssession get-pssession" -
      "disconnect-pssession connect-pssession receive-pssession export-pssession import-pssession" -
      "get-nettcpconnection get-netudpendpoint get-netroute get-netfirewallrule get-netipconfiguration get-eventlog get-winevent" -
      "get-computerinfo get-hotfix " -
      "restart-computer stop-computer get-disk get-volume get-partition get-psdrive" -
      "get-scheduledtask register-scheduledtask get-windowsfeature install-windowsfeature start-threadjob" -
      " add-history add-type clear-history clear-item clear-itemproperty clear-variable compress-archive convert-path convertfrom-markdown" -
      " convertfrom-securestring convertfrom-stringdata convertto-html convertto-securestring convertto-xml copy-itemproperty debug-job debug-process expand-archive" -
      " export-alias export-clixml find-module find-package find-script format-custom format-hex format-wide get-alias" -
      " get-clipboard get-cmsmessage get-credential get-culture get-error get-event get-eventsubscriber get-experimentalfeature get-formatdata" -
      " get-history get-host get-installedmodule get-module get-package get-packageprovider get-packagesource get-pfxcertificate get-psbreakpoint" -
      " get-pscallstack get-pshostprocessinfo get-psprovider get-psreadlineoption get-psrepository get-runspace get-timezone get-typedata get-uiculture" -
      " get-unique get-uptime get-variable get-verb import-alias import-clixml import-localizeddata import-module import-powershelldatafile" -
      " install-module install-package install-script invoke-history invoke-item join-string measure-command move-itemproperty new-alias" -
      " new-event new-guid new-module new-modulemanifest new-psdrive new-pssessionoption new-temporaryfile new-timespan new-variable" -
      " out-default pause protect-cmsmessage register-engineevent register-objectevent register-psrepository remove-alias remove-module remove-psdrive" -
      " remove-variable rename-itemproperty resolve-path save-module select-xml send-mailmessage set-alias set-clipboard set-date" -
      " set-item set-psbreakpoint set-psdebug set-psreadlineoption set-strictmode set-variable show-markdown start-transcript stop-transcript" -
      " test-json test-modulemanifest trace-command unblock-file uninstall-module unregister-event update-help update-list update-module" -
      " wait-event wait-process write-debug write-information write-progress write-verbose get-netipinterface set-netipinterface new-netipaddress" -
      " set-netipaddress remove-netipaddress get-netneighbor remove-netneighbor new-netroute remove-netroute set-netroute find-netroute get-dnsclient" -
      " set-dnsclient get-dnsclientcache clear-dnsclientcache get-dnsclientserveraddress set-dnsclientserveraddress get-dnsclientnrptpolicy register-dnsclient enable-netadapter disable-netadapter" -
      " restart-netadapter rename-netadapter set-netadapter get-netadapterstatistics get-netadapterbinding get-netconnectionprofile set-netconnectionprofile new-netfirewallrule get-netfirewallprofile" -
      " get-netudpendpoint get-netlbfoteam new-netnat get-netnat rename-computer add-computer remove-computer test-computersecurechannel get-smbshare" -
      " new-smbshare remove-smbshare set-smbshare get-smbshareaccess grant-smbshareaccess revoke-smbshareaccess get-smbconnection get-smbmapping new-smbmapping" -
      " remove-smbmapping get-smbsession get-smbopenfile get-windowsoptionalfeature enable-windowsoptionalfeature disable-windowsoptionalfeature get-windowscapability add-windowscapability uninstall-windowsfeature" -
      " get-appxpackage remove-appxpackage add-appxpackage get-physicaldisk initialize-disk new-partition format-volume resize-partition set-disk" -
      " clear-disk get-storagepool mount-diskimage dismount-diskimage new-scheduledtask new-scheduledtaskaction new-scheduledtasktrigger new-scheduledtaskprincipal set-scheduledtask" -
      " start-scheduledtask stop-scheduledtask unregister-scheduledtask enable-scheduledtask disable-scheduledtask get-scheduledtaskinfo remove-service suspend-service resume-service" -
      " set-acl get-authenticodesignature set-authenticodesignature new-selfsignedcertificate export-certificate import-certificate export-pfxcertificate import-pfxcertificate test-wsman" -
      " enable-psremoting disable-psremoting set-wsmanquickconfig connect-wsman get-wsmaninstance new-pssessionconfigurationfile register-pssessionconfiguration get-pssessionconfiguration new-wineventlog" -
      " write-eventlog new-eventlog clear-eventlog limit-eventlog get-counter get-mppreference set-mppreference get-mpcomputerstatus start-mpscan" -
      " update-mpsignature get-bitlockervolume enable-bitlocker get-tpm get-printer add-printer get-printjob get-vm new-vm" -
      " start-vm stop-vm get-vmswitch new-vmswitch invoke-cimmethod new-cimsession get-cimsession remove-cimsession get-cimclass" -
      " set-ciminstance invoke-wmimethod checkpoint-computer restore-computer out-gridview show-command"
::method knownPrograms
  return "cmd ipconfig ping findstr robocopy xcopy tasklist taskkill net sc whoami hostname curl tar ssh git python node npm" -
      "notepad explorer attrib icacls choice timeout reg schtasks wmic systeminfo powershell pwsh certutil msiexec winget" -
      "netsh nslookup tracert fc comp more wsl netstat shutdown gpupdate gpresult query logoff scp sftp ssh-keygen tree telnet winrm winrs mstsc net1 setx dnscmd bcdedit bitsadmin cipher cleanmgr compact control cscript wscript defrag driverquery eventvwr expand fsutil hdwwiz iscsicli klist ksetup manage-bde mmc mode mountvol msg msinfo32 nltest openfiles perfmon pnputil powercfg quser qwinsta regedit regsvr32 rundll32 services setspn sigverif subst tftp tzutil vssadmin w32tm wbadmin wevtutil where wusa route arp chkdsk sfc dism diskpart runas pathping getmac nbtstat cacls takeown"

/* what was piped, as the Array that $input gives */
::method piped
  use strict arg input
  a = .array~new
  if input \== .nil then do x over self~enum(input); a~append(x); end
  return a

/* ---------------------------------------------------------------- a file typed as a command */
/* the execution policy that counts: the first scope that is set, in the order of Windows */
::method policyNow
  expose pc
  do s over .array~of("machinepolicy", "userpolicy", "process", "currentuser", "localmachine")
    if s == "process" then v = self~processPolicy; else v = pc~policies~at(s)
    if v \== .nil, v \== "", v \== "Undefined" then return v
  end
  return "Restricted"                     /* all Undefined is Restricted on Windows */

/* a command name without a path: the folders of $env:PATH are asked, in each first NAME.ps1, then the endings of programs.
   The current folder is not asked, as in PowerShell. -> the full path or "" */
::method findInPath
  expose pc
  use strict arg name
  path = pc~env~at("PATH"); if path == .nil then return ""
  ends = ".ps1 .com .exe .bat .cmd"
  do dir over path~makeArray(";")
    dir = dir~strip; if dir == "" then iterate
    dir = dir~strip("T", "\")
    if name~pos(".") > 0 then do
      n = pc~node(dir || "\" || name)
      if n \== .nil then if n["type"] \== "d" then return pc~norm(dir || "\" || name)
    end
    do e over ends~makeArray(" ")
      n = pc~node(dir || "\" || name || e)
      if n \== .nil then if n["type"] \== "d" then return pc~norm(dir || "\" || name || e)
    end
  end
  return ""

/* run a file: a script of PowerShell here, everything else through the program door of the machine */
::method runFile
  expose pc
  use strict arg name, full, n, rawArgs, input
  if full~right(4)~lower == ".ps1" then return self~runScript(name, full, n, rawArgs, input)
  words = self~wordsOf(rawArgs)
  if wordpos(full~right(4)~lower, ".bat .cmd") > 0 then do
    /* a batch file: cmd.exe runs it, in a process of its own (its cd and its set do not stay) */
    cmd = .WinCmd~new(self); was = pc~cwd
    signal on syntax name batchStopped
    lines = cmd~runFile(full, words)
    pc~cwd = was
    self~exitOf(cmd~errorlevel)
    return lines
  end
  door = pc~programs; if door == .nil then door = .WinProgramDoor~standard~new
  /* what was piped to the program is its standard input: the door reads shell~stdin, an Array of lines, or .nil */
  self~stdin = .nil
  if input \== .nil then do
    lines = .array~new
    do x over self~enum(input); lines~append(self~str(x)); end
    self~stdin = lines
  end
  got = door~run(self, full, n, words)
  self~stdin = .nil
  return got
batchStopped:
  pc~cwd = was
  raise propagate

/* the arguments of a command as the words that a program gets */
::method wordsOf
  use strict arg rawArgs
  words = .array~new
  do a over rawArgs
    if a[1] == "pos" then self~argWords(words, a[2])
    else do
      words~append("-" || a[2])
      if a[3] \== .nil then words~append(self~str(self~eval(a[3])))
    end
  end
  return words

/* cmd /c LINE: one line for cmd.exe. Without /c it is a prompt of its own, which is not modelled. */
::method runCmdExe
  expose pc
  use strict arg rawArgs
  words = self~wordsOf(rawArgs)
  if words~items = 0 then self~nm("cmd without /c (a prompt of cmd.exe)")
  if \words[1]~caselessEquals("/c") then self~nm("cmd" words[1])
  line = ""
  do i = 2 to words~items; line = line words[i]; end
  cmd = .WinCmd~new(self); was = pc~cwd
  signal on syntax name cmdStopped
  cmd~runLine(line~strip)
  pc~cwd = was
  self~exitOf(cmd~errorlevel)
  return cmd~out
cmdStopped:
  pc~cwd = was
  raise propagate

/* A script file. Windows asks the execution policy first. The script has variables and functions of its own (they are gone
   when it ends), its parameters (param(...) in its first line) and $args, $PSScriptRoot and $PSCommandPath. 'exit 3' ends the
   script, not the shell, and is $LASTEXITCODE; return ends it too. What it writes goes down the pipeline. */
::method runScript
  expose pc scopes funcs exitCode collectors lastOk failed
  use strict arg name, full, n, rawArgs, input, dot = .false
  more = " For more information, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170."
  policy = self~policyNow
  text = n["data"]
  if policy == "Restricted" then self~perr(name || ": File" full "cannot be loaded because running scripts is disabled on this system." || more)
  judge = pc~signatures
  if policy == "AllSigned", judge \== .nil then do
    why = judge~refuses(self, name, full, text)        /* the file as it is; the words of the refusal are the judge's */
    if why \== "" then self~perr(why)
  end
  else if policy == "AllSigned" then do
    if text~pos("# SIG # Begin signature block") > 0 then self~nm("checking the signature of the script" full "(the execution policy is AllSigned)")
    self~perr(name || ": File" full "cannot be loaded. The file" full "is not digitally signed. You cannot run this script on the current system. For more information about running scripts and setting execution policy, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170.")
  end
  if wordpos(policy, "AllSigned RemoteSigned Unrestricted Bypass") = 0 then self~nm("the execution policy" policy)
  if text~left(3) == "EFBBBF"x then text = text~substr(4)
  text = text~changeStr("0d0a"x, "0a"x)
  ast = psParse(text, pc~dialect)
  if ast~isA(.String) then self~perr("ParserError:" full || "0a"x || ast)
  params = .array~new
  advanced = .false
  if ast~items > 0, ast[1][1] == "param" then do; params = ast[1][2]; advanced = ast[1][3]; end
  local = self~localsFor(params, rawArgs, name, advanced)
  k = full~lastPos("\")
  local["psscriptroot"] = full~left(k - 1); if k = 3 then local["psscriptroot"] = full~left(3)
  local["pscommandpath"] = full
  wasInput = scopes[scopes~items]~at("input")
  local["input"] = self~piped(input)
  wasExit = exitCode; exitCode = .nil; deep = collectors~items
  if dot then do
    /* dot-sourced: the parameters and all that the script sets go into the scope that typed it; only $args, $PSScriptRoot and
       $PSCommandPath are put back */
    top = scopes[scopes~items]; back = .directory~new
    do k over .array~of("args", "psscriptroot", "pscommandpath"); back[k] = top~at(k); end
    do k over local~allIndexes; top[k] = local[k]; end
    collectors~append(.array~new)
    signal on syntax name dotStopped
    sig = self~execStmts(ast)
    list = collectors[collectors~items]; collectors~delete(collectors~items)
    do k over back~allIndexes; if back[k] == .nil then top~remove(k); else top[k] = back[k]; end
    do k over .array~of("args", "psscriptroot", "pscommandpath"); if \back~hasIndex(k) then top~remove(k); end
    if wasInput == .nil then top~remove("input"); else top["input"] = wasInput
  end
  else do
    mine = funcs; funcs = funcs~copy                   /* what the script defines is gone when it ends */
    scopes~append(local); depth = scopes~items
    collectors~append(.array~new)
    signal on syntax name stopped
    sig = self~execStmts(ast)
    list = collectors[collectors~items]
    collectors~delete(collectors~items); scopes~delete(scopes~items); funcs = mine
  end
  code = exitCode; exitCode = wasExit
  self~scriptExit = .nil; if sig == "EXIT" then do; self~exitOf(code); self~scriptExit = code; end
  return list
stopped:
  do while collectors~items > deep; collectors~delete(collectors~items); end
  do while scopes~items >= depth; scopes~delete(scopes~items); end
  funcs = mine; exitCode = wasExit
  raise propagate
dotStopped:
  do while collectors~items > deep; collectors~delete(collectors~items); end
  if wasInput == .nil then top~remove("input"); else top["input"] = wasInput
  do k over .array~of("args", "psscriptroot", "pscommandpath"); if back[k] == .nil then top~remove(k); else top[k] = back[k]; end
  exitCode = wasExit
  raise propagate

/* ---------------------------------------------------------------- the cmdlets */
::method CMD_WRITE_OUTPUT
  use strict arg b
  out = .array~new
  v = b["named"]~at("inputobject")
  if v \== .nil then do x over self~enum(v); out~append(x); end
  do a over b["pos"]
    do x over self~enum(a); out~append(x); end
  end
  if v == .nil, b["pos"]~items = 0, b["input"] \== .nil then return b["input"]
  return out

/* ---------------------------------------------------------------- background jobs (v0.1-dev40)
   A job runs here to its end at Start-Job: the next line of a session finds it Completed or Failed, never Running.
   It has its own variables, functions, environment and current folder; what it does to the machine stays. */
::method forgetJobs
  expose jobs nextJob
  jobs = .array~new; nextJob = 1

::method jobList
  expose jobs
  if \var("JOBS") then self~forgetJobs
  return jobs

::method CMD_START_JOB
  expose pc out err scopes funcs lastOk exitCode collectors failed fmtBuf fmtShape fmtStarted fmtWidths fmtList jobs nextJob
  use strict arg b
  do k over .array~of("filepath", "initializationscript", "credential", "authentication", "psversion", "runas32", "workingdirectory", "inputobject")
    if b["named"]~hasIndex(k) then self~nm("Start-Job -" || k)
  end
  if b["input"] \== .nil then if self~enum(b["input"])~items > 0 then self~nm("piping into Start-Job")
  block = self~p(b, "scriptblock", 1)
  if block == .nil then self~nm("Start-Job with no script block")
  if psKind(block) \== "block" then self~nm("Start-Job -ScriptBlock that is not written as { }")
  if b["pos"]~items > 1 | (b["named"]~hasIndex("scriptblock") & b["pos"]~items > 0) then self~nm("Start-Job with more positional arguments")
  args = .array~new
  if b["named"]~hasIndex("argumentlist") then args = self~enum(b["named"]["argumentlist"])
  list = self~jobList
  id = nextJob
  name = "Job" || id
  if b["named"]~hasIndex("name") then do
    given = b["named"]["name"]
    if psKind(given) == "arr" then self~perr("Start-Job: Cannot convert 'System.Object[]' to the type 'System.String' required by parameter 'Name'. Specified method is not supported.")
    name = self~str(given)
  end
  /* what the caller has, to be put back */
  was = .directory~new
  was["out"] = out; was["err"] = err; was["scopes"] = scopes; was["funcs"] = funcs; was["collectors"] = collectors
  was["lastok"] = lastOk; was["failed"] = failed; was["exit"] = exitCode; was["trying"] = self~trying; was["policy"] = self~processPolicy
  was["fmtbuf"] = fmtBuf; was["fmtshape"] = fmtShape; was["fmtstarted"] = fmtStarted; was["fmtwidths"] = fmtWidths
  was["env"] = pc~env; was["cwd"] = pc~cwd; was["using"] = .local~psUsingShell
  .local~psUsingShell = .PsOuter~new(was["scopes"])
  pc~env = was["env"]~copy
  if pc~dialect == "ps51" then pc~cwd = pc~home || "\Documents"
  out = .mutableBuffer~new; err = .mutableBuffer~new
  local = .directory~new; local["args"] = args
  body = block~stmts
  scopes = .array~of(local); funcs = .directory~new
  collectors = .array~of(.array~new)
  lastOk = .true; failed = .false; exitCode = .nil; self~trying = 0
  fmtBuf = .array~new; fmtShape = ""; fmtStarted = .false; fmtList = .false; fmtWidths = .nil
  signal on syntax name jobStopped
  if body~items > 0, body[1][1] == "param" then do
    given = .array~new; do a over args; given~append(.array~of("pos", a)); end
    bound = self~bindValues(body[1][2], given, "", body[1][3])
    do k over bound~allIndexes; local[k] = bound[k]; end
  end
  reason = psJob(self, body)
  results = collectors[1]; said = out~string; errors = err~string
  self~jobRestore(was)
  out = was["out"]; err = was["err"]; scopes = was["scopes"]; funcs = was["funcs"]; collectors = was["collectors"]
  lastOk = was["lastok"]; failed = was["failed"]; exitCode = was["exit"]
  fmtBuf = was["fmtbuf"]; fmtShape = was["fmtshape"]; fmtStarted = was["fmtstarted"]; fmtWidths = was["fmtwidths"]

  job = .PsObj~new("job")
  job~set("Id", .PsN~new(id)); job~set("Name", name); job~set("PSJobTypeName", "BackgroundJob")
  if reason == "" then job~set("State", "Completed"); else job~set("State", "Failed")
  more = results~items > 0 | said \== "" | errors \== ""
  if more then job~set("HasMoreData", .PsTrue); else job~set("HasMoreData", .PsFalse)
  job~set("Location", "localhost"); job~set("Command", block~source)
  record = .directory~new
  record["job"] = job; record["results"] = results; record["said"] = said; record["errors"] = errors; record["reason"] = reason
  list~append(record)
  nextJob = nextJob + 2          /* every job has a child job, which takes the next number */
  return .array~of(job)

jobStopped:
  self~jobRestore(was)
  out = was["out"]; err = was["err"]; scopes = was["scopes"]; funcs = was["funcs"]; collectors = was["collectors"]
  lastOk = was["lastok"]; failed = was["failed"]; exitCode = was["exit"]
  fmtBuf = was["fmtbuf"]; fmtShape = was["fmtshape"]; fmtStarted = was["fmtstarted"]; fmtWidths = was["fmtwidths"]
  raise propagate

::method jobRestore
  expose pc
  use strict arg was
  pc~env = was["env"]; pc~cwd = was["cwd"]
  self~trying = was["trying"]; self~processPolicy = was["policy"]
  .local~psUsingShell = was["using"]

/* the jobs that a job cmdlet names: by the pipe, by -Job, -Id, -Name and -State, or by place. -> Array of records.
   all: .true when naming nothing means every job. byPlace: what a number or a word in place 1 means */
::method pickJobs
  use strict arg b, cmdlet, all
  list = self~jobList
  wanted = .array~new
  named = .false
  if b["input"] \== .nil then do x over self~enum(b["input"]); wanted~append(self~jobKey(x, cmdlet)); named = .true; end
  do k over .array~of("job", "id", "name")
    if \b["named"]~hasIndex(k) then iterate
    named = .true
    do x over self~enum(b["named"][k])
      if k == "id" then wanted~append(.array~of("id", self~num(x)~v))
      else if k == "name" then wanted~append(.array~of("name", self~str(x)))
      else wanted~append(self~jobKey(x, cmdlet))
    end
  end
  do p over b["pos"]
    named = .true
    do x over self~enum(p); wanted~append(self~jobKey(x, cmdlet)); end
  end
  picked = .array~new; taken = .directory~new
  if \named then do
    if \all, \b["named"]~hasIndex("state") then do
      if b["input"] == .nil then self~nm(cmdlet "with no job named")
      return picked
    end
    picked~appendAll(list)
  end
  else do w over wanted
    hit = .false
    do r over list
      id = self~str(r["job"]~get("Id"))
      if w[1] == "id" then yes = (id = w[2])
      else yes = .ShellPath~match(w[2]~lower, self~str(r["job"]~get("Name"))~lower)
      if \yes then iterate
      hit = .true
      if \taken~hasIndex(id) then do; taken[id] = 1; picked~append(r); end
    end
    if hit then iterate
    if w[1] == "id" then self~cmdErr(b, "The command cannot find a job with the job ID" w[2] || ". Verify the value of the Id parameter and then try the command again.")
    else if w[2]~pos("*") = 0, w[2]~pos("?") = 0 then self~cmdErr(b, "The command cannot find the job because the job name" w[2] "was not found. Verify the value of the Name parameter, and then try the command again.")
  end
  if b["named"]~hasIndex("state") then do
    state = self~str(b["named"]["state"])~lower
    if wordpos(state, "notstarted running completed failed stopped blocked suspended disconnected suspending stopping atbreakpoint") = 0 then self~perr(cmdlet || ": Cannot bind parameter 'State'. Cannot convert value '" || self~str(b["named"]["state"]) || "' to type 'System.Management.Automation.JobState'.")
    kept = .array~new
    do r over picked; if self~str(r["job"]~get("State"))~lower == state then kept~append(r); end
    picked = kept
  end
  return picked

::method jobKey
  use strict arg x, cmdlet
  k = psKind(x)
  if k == "obj" then if x~type == "job" then return .array~of("id", self~str(x~get("Id")))
  if k == "str" then return .array~of("name", self~str(x))
  if k == "num" then return .array~of("id", self~num(x)~v)
  self~nm(cmdlet "of something that is not a job, a name or a number")

::method CMD_GET_JOB
  use strict arg b
  /* a number in place 1 is -Id */
  out = .array~new
  do r over self~pickJobs(b, "Get-Job", .true); out~append(r["job"]); end
  return out

::method CMD_WAIT_JOB
  use strict arg b
  out = .array~new
  do r over self~pickJobs(b, "Wait-Job", .false); out~append(r["job"]); end
  if self~has(b, "any"), out~items > 1 then return .array~of(out[1])
  return out

::method CMD_STOP_JOB
  use strict arg b
  picked = self~pickJobs(b, "Stop-Job", .false)     /* every job here has ended: there is nothing to stop */
  out = .array~new
  if self~has(b, "passthru") then do r over picked; out~append(r["job"]); end
  return out

::method CMD_RECEIVE_JOB
  expose out
  use strict arg b
  do k over .array~of("location", "session", "computername")
    if b["named"]~hasIndex(k) then self~nm("Receive-Job -" || k)
  end
  if self~has(b, "autoremovejob"), \self~has(b, "wait") then self~perr("Receive-Job: Parameter set cannot be resolved using the specified named parameters. One or more parameters issued cannot be used together or an insufficient number of parameters were provided.")
  got = .array~new
  do r over self~pickJobs(b, "Receive-Job", .false)
    job = r["job"]
    if r["said"] \== "" then do; self~fmtFlush; out~append(r["said"]); end
    got~appendAll(r["results"])
    if r["errors"] \== "" then self~jobError(b, r["errors"]~strip("T", "0a"x))
    if r["reason"] \== "" then self~jobError(b, r["reason"])
    if \self~has(b, "keep") then do
      r["results"] = .array~new; r["said"] = ""; r["errors"] = ""; r["reason"] = ""
      job~set("HasMoreData", .PsFalse)
    end
    if self~has(b, "autoremovejob") then self~dropJob(r)
  end
  return got

/* an error that the job had, told now */
::method jobError
  use strict arg b, msg
  ea = b["named"]~at("erroraction")
  if ea == .nil then ea = b["named"]~at("ea")
  mode = ""
  if ea \== .nil then mode = self~str(ea)~lower
  if mode == "silentlycontinue" | mode == "ignore" | mode == "0" then return
  if mode == "stop" then self~perr(msg)
  self~fail(msg)

::method CMD_REMOVE_JOB
  use strict arg b
  do r over self~pickJobs(b, "Remove-Job", .false); self~dropJob(r); end
  return .array~new

::method dropJob
  expose jobs
  use strict arg record
  do i = jobs~items to 1 by -1
    if jobs[i]~identityHash == record~identityHash then jobs~delete(i)
  end

::method CMD_WRITE_HOST
  expose out
  use strict arg b
  parts = .array~new
  v = b["named"]~at("object")
  if v \== .nil then parts~append(self~str(v))
  do a over b["pos"]; parts~append(self~str(a)); end
  sep = " "
  if b["named"]~hasIndex("separator") then sep = self~str(b["named"]["separator"])
  out~append(parts~makeString("L", sep))
  if \self~has(b, "nonewline") then out~append("0a"x)
  return .array~new

::method CMD_WRITE_ERROR
  use strict arg b
  self~fail("Write-Error: " || self~str(self~p(b, "message", 1)))
  return .array~new

::method CMD_WRITE_VERBOSE
  use strict arg b
  return .array~new
::method CMD_WRITE_DEBUG
  use strict arg b
  return .array~new
::method CMD_OUT_NULL
  use strict arg b
  return .array~new
::method CMD_START_SLEEP
  use strict arg b
  return .array~new
::method CMD_CLEAR_HOST
  use strict arg b
  return .array~new

::method CMD_FOREACH_OBJECT
  use strict arg b
  out = .array~new
  what = self~p(b, "process", 1)
  if what == .nil then what = b["named"]~at("membername")
  if what == .nil then self~perr("ForEach-Object: Parameter set cannot be resolved using the specified named parameters.")
  if b["pos"]~items > 1 then self~nm("ForEach-Object with several script blocks")
  if b["input"] == .nil then return out
  do x over b["input"]
    self~tick
    if psKind(what) == "block" then do y over self~invoke(what~stmts, x, .array~new); out~append(y); end
    else do
      name = self~str(what)
      v = self~getMember(x, name)
      if psKind(v) == "null", psKind(x) == "str" then v = self~callMethod(x, name, .array~new)
      if psKind(v) \== "null" then do y over self~enum(v); out~append(y); end
    end
  end
  return out

::method CMD_WHERE_OBJECT
  use strict arg b
  out = .array~new
  if b["input"] == .nil then return out
  what = self~p(b, "filterscript", 1)
  if what == .nil then self~perr("Where-Object: The specified operator requires both the -Property and -Value parameters.")
  if psKind(what) == "block" then do
    do x over b["input"]
      self~tick
      if psTruthy(self~collapse(self~invoke(what~stmts, x, .array~new))) then out~append(x)
    end
    return out
  end
  prop = self~str(what)
  op = ""
  do o over .array~of("eq", "ne", "gt", "ge", "lt", "le", "like", "notlike", "match", "notmatch", "contains", "notcontains", "in", "notin")
    if b["named"]~hasIndex(o) then op = o
  end
  do x over b["input"]
    v = self~getMember(x, prop)
    if op == "" then hit = psTruthy(v)
    else hit = psTruthy(self~binop(op, v, b["named"][op], .false))
    if self~has(b, "not") then hit = \hit
    if hit then out~append(x)
  end
  return out

::method CMD_SELECT_OBJECT
  use strict arg b
  list = b["input"]
  if list == .nil then list = .array~new
  if b["named"]~hasIndex("skip") then do
    n = self~num(b["named"]["skip"])~v
    if n >= list~items then list = .array~new
    else list = list~section(n + 1)
  end
  if b["named"]~hasIndex("first") then do
    n = self~num(b["named"]["first"])~v
    if n < list~items then list = list~section(1, n)
  end
  if b["named"]~hasIndex("last") then do
    n = self~num(b["named"]["last"])~v
    if n < list~items then list = list~section(list~items - n + 1)
  end
  if b["named"]~hasIndex("skiplast") then list = list~section(1, max(0, list~items - self~num(b["named"]["skiplast"])~v))
  if b["named"]~hasIndex("index") then do; some = .array~new; do k over self~enum(b["named"]["index"]); k = self~num(k)~v + 1; if k >= 1, k <= list~items then some~append(list[k]); end; list = some; end
  if b["named"]~hasIndex("expandproperty") then do
    name = self~str(b["named"]["expandproperty"])
    out = .array~new
    do x over list
      v = self~getMember(x, name)
      if psKind(v) \== "null" then do y over self~enum(v); out~append(y); end
    end
    list = out
  end
  props = self~p(b, "property", 1)
  without = self~p(b, "excludeproperty"); if props == .nil, without \== .nil then props = "*"
  if props \== .nil then do
    out = .array~new
    do x over list
      o = .PsObj~new("custom")
      do c over self~specs(props, x, without); o~set(c[1], self~fmtValue(x, c)); end
      out~append(o)
    end
    list = out
  end
  if self~has(b, "unique") then do
    /* Select-Object -Unique compares with case */
    seen = .directory~new; out = .array~new
    do x over list
      key = psKind(x) || ":" || self~str(x)
      if seen~hasIndex(key) then iterate
      seen[key] = 1; out~append(x)
    end
    list = out
  end
  return list

::method sortKey
  use strict arg x, prop
  if prop \== .nil then return self~getMember(x, prop)
  return x

/* numbers by value, everything else as text without case */
::method order
  use strict arg a, b, cs
  if psKind(a) == "num", psKind(b) == "num" then do
    if a~v < b~v then return -1
    if a~v > b~v then return 1
    return 0
  end
  if psKind(a) == "num" | psKind(b) == "num" then do
    if psKind(a) == "str" | psKind(b) == "str" then self~nm("sorting numbers and strings together")
  end
  if a~isA(.PsDate) | a~isA(.PsSpan) then if b~class == a~class then return self~cmp(a, b, cs)
  as = self~str(a); bs = self~str(b)
  if cs then return as~compareTo(bs)
  return as~caselessCompareTo(bs)

::method CMD_MEASURE_OBJECT
  use strict arg b
  list = b["input"]
  if list == .nil then list = .array~new
  o = .PsObj~new("measure")
  numeric digits 20
  if self~has(b, "line") | self~has(b, "word") | self~has(b, "character") then do
    lines = 0; words = 0; chars = 0
    do x over list
      t = self~str(x)
      lines = lines + t~countStr("0a"x) + 1
      words = words + t~translate("  ", "0a0d"x)~words
      chars = chars + t~length
    end
    if self~has(b, "line") then o~set("Lines", .PsN~new(lines))
    if self~has(b, "word") then o~set("Words", .PsN~new(words))
    if self~has(b, "character") then o~set("Characters", .PsN~new(chars))
    return .array~of(o)
  end
  prop = self~p(b, "property", 1)
  o~set("Count", .PsN~new(list~items))
  if self~has(b, "sum") | self~has(b, "average") | self~has(b, "maximum") | self~has(b, "minimum") then do
    sum = 0; max = .nil; min = .nil; dbl = .false
    do x over list
      if prop \== .nil then x = self~getMember(x, self~str(prop))
      n = self~num(x)
      dbl = dbl | n~dbl
      sum = sum + n~v
      if max == .nil then do; max = n~v; min = n~v; end
      if n~v > max then max = n~v
      if n~v < min then min = n~v
    end
    if self~has(b, "sum") then o~set("Sum", .PsN~new(sum, dbl))
    if self~has(b, "average"), list~items > 0 then do
      avg = sum / list~items
      o~set("Average", .PsN~new(avg, avg \= avg~trunc))
    end
    if self~has(b, "maximum"), max \== .nil then o~set("Maximum", .PsN~new(max, dbl))
    if self~has(b, "minimum"), min \== .nil then o~set("Minimum", .PsN~new(min, dbl))
  end
  do k over .array~of("Average", "Sum", "Maximum", "Minimum", "StandardDeviation"); if \o~has(k) then if k \== "StandardDeviation" | self~dialectOf \== "ps51" then do; v = .PsNull; end; else v = .nil; else v = o~get(k); if o~has(k) then o~drop(k); if v \== .nil then o~set(k, v); end
  o~set("Property", .PsNull); if prop \== .nil then o~set("Property", self~str(prop))
  return .array~of(o)

/* ------------------------------------------------------------ lists: properties that are calculated, sorting, groups, comparing, CSV (v0.1-dev65) */
/* -Property values -> Array of (title, name or block, descending .true .false or .nil, width, alignment, format, .true when written as a table).
   With a row, a wildcard becomes the names of that row. */
::method specs
  use strict arg props, row = .nil, without = .nil
  out = .array~new
  do pr over self~enum(props)
    if psKind(pr) == "obj" then do
      if pr~type \== "hashtable" & pr~type \== "ordered" then self~nm("this kind of -Property value")
      t = .array~new(7); title = .nil; what = .nil; desc = .nil; width = .nil; align = .nil; form = .nil
      do key over pr~keys
        low = key~lower; v = pr~get(key)
        select
          when wordpos(low, "n name l label") > 0 then title = self~str(v)
          when wordpos(low, "e ex expr expression") > 0 then what = v
          when wordpos(low, "d desc descending") > 0 then desc = psTruthy(v)
          when wordpos(low, "a asc ascending") > 0, psKind(v) == "bool" then desc = \psTruthy(v)
          when low == "width" then width = self~num(v)~v
          when wordpos(low, "a align alignment") > 0 then align = self~str(v)~lower
          when wordpos(low, "f format formatstring") > 0 then form = self~str(v)
          otherwise self~nm("the key" key "of a calculated property")
        end
      end
      if what == .nil then self~perr("The Expression key is missing from the calculated property.")
      if title == .nil then do; if psKind(what) == "block" then title = what~source; else title = self~str(what); if title == .nil then self~nm("a calculated property without a name"); end
      out~append(.array~of(title, what, desc, width, align, form))
      iterate
    end
    if psKind(pr) == "block" then do; if pr~source == .nil then self~nm("a calculated property without a name"); out~append(.array~of(pr~source, pr)); iterate; end
    name = self~str(pr)
    if name~verify("*?[", "M") > 0 then do
      if row == .nil then self~nm("a wildcard in -Property")
      if psKind(row) \== "obj" then self~nm("a wildcard in -Property for a value that is no object")
      if wordpos(row~type, "custom hashtable ordered measure") = 0 & row~columns == .nil then self~nm("a wildcard in -Property for a" row~type "object")
      do k over row~keys; if psTruthy(self~binop("like", k~lower, name~lower, .false)) then out~append(.array~of(k, k)); end
    end
    else out~append(.array~of(name, name))
  end
  if without \== .nil then do
    keep = .array~new
    do c over out; yes = .true; do x over self~enum(without); if psTruthy(self~binop("like", c[1]~lower, self~str(x)~lower, .false)) then yes = .false; end; if yes then keep~append(c); end
    out = keep
  end
  return out

::method CMD_SORT_OBJECT
  use strict arg b
  list = b["input"]; given = self~p(b, "inputobject"); if given \== .nil then list = self~enum(given)
  if list == .nil then return .array~new
  props = self~p(b, "property", 1); cols = .array~of(.nil); if props \== .nil then cols = self~specs(props)
  cs = self~has(b, "casesensitive"); all = self~has(b, "descending"); rows = .array~new
  do x over list
    if psKind(x) == "null" then iterate
    k = .array~new; do c over cols; if c == .nil then k~append(x); else k~append(self~rank(x, c, self~fmtValue(x, c))); end
    rows~append(.array~of(x, k))
  end
  down = .array~new; do c over cols; d = all; if c \== .nil then if c~at(3) \== .nil then d = c[3]; down~append(d); end
  rows = self~sorted(rows, down, cs); out = .array~new; last = .nil
  do r over rows
    if self~has(b, "unique"), last \== .nil then if self~compareKeys(last, r[2], down, cs) = 0 then iterate
    last = r[2]; out~append(r[1])
  end
  if b["named"]~hasIndex("top") then out = out~section(1, max(0, self~num(b["named"]["top"])~v))
  if b["named"]~hasIndex("bottom") then do; n = min(out~items, self~num(b["named"]["bottom"])~v); out = out~section(out~items - n + 1); end
  return out
/* the state of a service is an enumeration: it is sorted by its number, Stopped before Running */
::method rank private
  use strict arg x, c, v
  if psKind(x) \== "obj" | psKind(c[2]) \== "str" | psKind(v) \== "str" then return v
  if x~type \== "service" then return v
  if c[2]~caselessEquals("Status") then k = wordpos(v, "Stopped StartPending StopPending Running ContinuePending PausePending Paused")
  else if c[2]~caselessEquals("StartType") then do; k = wordpos(v, "Automatic Manual Disabled"); if k > 0 then k = k + 1; end
  else return v
  if k = 0 then return v
  return .PsN~new(k)
/* a merge sort: rows that are equal keep their order */
::method sorted private
  use strict arg rows, down, cs
  n = rows~items; if n < 2 then return rows
  m = n % 2; a = self~sorted(rows~section(1, m), down, cs); b = self~sorted(rows~section(m + 1), down, cs)
  out = .array~new; i = 1; j = 1; na = a~items; nb = b~items
  do while i <= na, j <= nb; if self~compareKeys(a[i][2], b[j][2], down, cs) <= 0 then do; out~append(a[i]); i = i + 1; end; else do; out~append(b[j]); j = j + 1; end; end
  do i = i to na; out~append(a[i]); end; do j = j to nb; out~append(b[j]); end
  return out
::method compareKeys private
  use strict arg a, b, down, cs
  do i = 1 to a~items
    x = a[i]; y = b[i]; nx = psKind(x) == "null"; ny = psKind(y) == "null"
    select; when nx & ny then c = 0; when nx then c = -1; when ny then c = 1; otherwise c = self~order(x, y, cs); end
    if c \= 0 then do; if down[i] then return -c; return c; end
  end
  return 0

::method CMD_GROUP_OBJECT
  use strict arg b
  list = b["input"]; given = self~p(b, "inputobject"); if given \== .nil then list = self~enum(given)
  if list == .nil then return .array~new
  props = self~p(b, "property", 1); cols = .array~of(.nil); if props \== .nil then cols = self~specs(props)
  cs = self~has(b, "casesensitive"); groups = .array~new; at = .directory~new
  do x over list
    if psKind(x) == "null" then iterate
    k = .array~new; ranks = .array~new; t = ""; do c over cols; v = x; if c \== .nil then v = self~fmtValue(x, c); k~append(v); if c == .nil then ranks~append(v); else ranks~append(self~rank(x, c, v)); t = t || "01"x || self~str(v); end
    if \cs then t = t~lower
    if \at~hasIndex(t) then do; g = .array~of(.array~new, ranks, k); at[t] = g; groups~append(g); end
    at[t][1]~append(x)
  end
  down = .array~new; do c over cols; down~append(.false); end
  if self~dialectOf \== "ps51" then groups = self~sorted(groups, down, cs)          /* 7 gives them in order, 5.1 as they come */
  table = self~has(b, "ashashtable"); if table then h = .PsObj~new("hashtable"); out = .array~new; bare = self~has(b, "noelement")
  if table, \self~has(b, "asstring"), props \== .nil then do g over groups; if psKind(g[3][1]) \== "str" then self~nm("Group-Object -AsHashTable with keys that are no text (-AsString makes them so)"); end
  do g over groups
    name = ""; do v over g[3]; if name \== "" then name = name || ", "; name = name || self~str(v); end
    if table then do; h~set(name, g[1]); iterate; end
    o = .PsObj~new("group"); o~set("Values", g[3]); o~set("Count", .PsN~new(g[1]~items)); o~set("Group", g[1]); o~set("Name", name)
    o~columns = .array~of(.array~of("Count", "Count", .nil, 5, "right"), .array~of("Name", "Name", .nil, 25, "left"))
    if bare then o~set("Group", .array~new); else o~columns~append(.array~of("Group", "Group"))
    out~append(o)
  end
  if table then return .array~of(h)
  return out
::method dialectOf; expose pc; return pc~dialect

/* Compare-Object as ObjectCommandComparer does it: two rows, side by side; what has no partner waits */
::method CMD_COMPARE_OBJECT
  use strict arg b
  a = self~p(b, "referenceobject", 1); d = self~p(b, "differenceobject", 2); if d == .nil then d = b["input"]
  if a == .nil | d == .nil then self~perr("Cannot bind argument to parameter 'ReferenceObject' because it is null.")
  if b["named"]~hasIndex("syncwindow") then self~nm("Compare-Object -SyncWindow")
  if psKind(a) == "null" then self~perr("Cannot bind argument to parameter 'ReferenceObject' because it is null.")
  if psKind(d) == "null" then self~perr("Cannot bind argument to parameter 'DifferenceObject' because it is null.")
  a = self~enum(a); d = self~enum(d); props = self~p(b, "property", 3); cols = .nil; if props \== .nil then cols = self~specs(props)
  cs = self~has(b, "casesensitive"); pass = self~has(b, "passthru"); equal = self~has(b, "includeequal") | self~has(b, "excludedifferent"); out = .array~new; wa = .array~new; wd = .array~new
  do i = 1 to max(a~items, d~items)
    x = .nil; if i <= a~items then x = .array~of(a[i], self~compareKey(a[i], cols, cs)); y = .nil; if i <= d~items then y = .array~of(d[i], self~compareKey(d[i], cols, cs))
    if x \== .nil, y \== .nil then if x[2] == y[2] then do; if equal then out~append(self~compared(x[1], "==", cols, pass)); iterate; end
    if y \== .nil then do
      k = self~waits(wa, y[2]); if k > 0 then do; if equal then out~append(self~compared(wa[k][1], "==", cols, pass)); wa~delete(k); y = .nil; end
    end
    if x \== .nil then do
      k = self~waits(wd, x[2]); if k > 0 then do; if equal then out~append(self~compared(x[1], "==", cols, pass)); wd~delete(k); x = .nil; end
    end
    if y \== .nil then wd~append(y); if x \== .nil then wa~append(x)
  end
  if self~has(b, "excludedifferent") then return out
  do y over wd; out~append(self~compared(y[1], "=>", cols, pass)); end; do x over wa; out~append(self~compared(x[1], "<=", cols, pass)); end
  return out
::method compareKey private
  use strict arg x, cols, cs
  if cols == .nil then t = psKind(x) || "01"x || self~str(x)
  else do; t = ""; do c over cols; v = self~fmtValue(x, c); t = t || "01"x || psKind(v) || "02"x || self~str(v); end; end
  if cs then return t
  return t~lower
::method waits private
  use strict arg list, key
  do k = 1 to list~items; if list[k][2] == key then return k; end
  return 0
::method compared private
  use strict arg x, side, cols, pass
  if pass then do; if psKind(x) == "obj" then do; if x~has("SideIndicator") then x~drop("SideIndicator"); x~set("SideIndicator", side); end; return x; end
  o = .PsObj~new("custom"); if cols == .nil then o~set("InputObject", x); else do c over cols; o~set(c[1], self~fmtValue(x, c)); end
  o~set("SideIndicator", side); return o

/* ---- CSV */
::method CMD_CONVERTTO_CSV
  use strict arg b
  list = b["input"]; given = self~p(b, "inputobject", 1); if given \== .nil then list = .array~of(given)
  if list == .nil then return .array~new
  return self~csvLines(b, list, .nil)
/* -> the lines; head: the names that a file has already, or .nil */
::method csvLines private
  expose pc
  use strict arg b, list, head
  old = pc~dialect == "ps51"; named = b["named"]; sep = ","; if named~hasIndex("delimiter") then sep = self~str(named["delimiter"]); if sep~length \= 1 then self~perr("Cannot bind parameter 'Delimiter'.")
  if named~hasIndex("useculture") then self~nm(b["name"] "-UseCulture")
  quote = "always"; if named~hasIndex("usequotes") then quote = self~str(named["usequotes"])~lower; fields = .nil
  if named~hasIndex("quotefields") then do; fields = .set~new; do f over self~enum(named["quotefields"]); fields~put(self~str(f)~lower); end; end
  if old, named~hasIndex("usequotes") | fields \== .nil | named~hasIndex("noheader") then self~perr("A parameter cannot be found that matches parameter name 'UseQuotes'.")
  out = .array~new; names = head
  do x over list
    if psKind(x) == "null" then iterate
    if psKind(x) == "str" then do; o = .PsObj~new("custom"); o~set("Length", .PsN~new(x~length)); x = o; end
    if psKind(x) \== "obj" then self~nm(b["name"] "of a value that is no object")
    if wordpos(x~type, "custom hashtable ordered measure") = 0 & x~columns == .nil then self~nm(b["name"] "of a" x~type "object (Select-Object with the names of the properties makes one that can be written)")
    if old, x~type == "hashtable" | x~type == "ordered" then self~nm(b["name"] "of a hashtable in Windows PowerShell 5.1")
    if names == .nil then do
      names = x~keys~copy
      if self~has(b, "includetypeinformation") | (old & \self~has(b, "notypeinformation")) then do
        if x~type \== "custom" then self~nm("the #TYPE line for a" x~type "object"); t = "System.Management.Automation.PSCustomObject"; if old then t = "Selected.System.Management.Automation.PSCustomObject"~substr(10); out~append("#TYPE" t)
      end
      if \self~has(b, "noheader") then do; l = ""; do n over names; if l \== "" then l = l || sep; l = l || self~csvCell(n, n, quote, fields, sep); end; out~append(l); end
    end
    else if head \== .nil, \self~has(b, "force") then do n over names
      if \x~has(n) then self~perr("Cannot append CSV content to the following file:" head~of || ". The appended object does not have a property that corresponds to the following column:" n || ". To continue with mismatched properties, add the -Force parameter, and then retry the command.")
    end
    l = ""; first = .true
    do n over names
      if \first then l = l || sep; first = .false; v = .PsNull; if x~has(n) then v = x~get(n); if psKind(v) == "null" then iterate
      select
        when psKind(v) == "arr" then t = "System.Object[]"
        when psKind(v) == "obj" then do; if v~type == "hashtable" then t = "System.Collections.Hashtable"; else t = self~str(v); end
        otherwise t = self~str(v)
      end
      l = l || self~csvCell(t, n, quote, fields, sep)
    end
    out~append(l)
  end
  return out
::method csvCell private
  use strict arg t, name, quote, fields, sep
  yes = quote == "always"; if quote == "asneeded" then yes = t~verify(sep || '"' || "0a0d"x, "M") > 0; if fields \== .nil then yes = fields~hasIndex(name~lower)
  if wordpos(quote, "always asneeded never") = 0 then self~perr("Cannot bind parameter 'UseQuotes'.")
  if yes then return '"' || t~changeStr('"', '""') || '"'
  return t
::method CMD_EXPORT_CSV
  expose pc
  use strict arg b
  path = self~p(b, "path", 1); if path == .nil then path = self~p(b, "literalpath"); if path == .nil then self~perr("Export-Csv: You must specify either the -Path or -LiteralPath parameters, but not both.")
  path = self~str(path); if b["pos"]~items > 1, \b["named"]~hasIndex("delimiter") then b["named"]["delimiter"] = b["pos"][2]
  if b["named"]~hasIndex("encoding") then if wordpos(self~str(b["named"]["encoding"])~lower, "utf8 utf8nobom ascii") = 0 then self~nm("Export-Csv -Encoding" self~str(b["named"]["encoding"]))
  list = b["input"]; if list == .nil then list = .array~new; given = self~p(b, "inputobject"); if given \== .nil then list = .array~of(given)
  n = pc~node(pc~norm(path)); head = .nil; add = self~has(b, "append")
  if n \== .nil, self~has(b, "noclobber"), \add then do; self~cmdErr(b, "The file '" || pc~norm(path) || "' already exists."); return .array~new; end
  if add, n \== .nil then if n["data"]~strip \== "" then do
    sep = ","; if b["named"]~hasIndex("delimiter") then sep = self~str(b["named"]["delimiter"])
    t = n["data"]~makeArray("0a"x); l = t[1]~strip("T", "0d"x); if l~left(6) == "#TYPE " then l = t[2]~strip("T", "0d"x); head = .PsHead~new; head~of = pc~norm(path); do c over self~csvRows(l, sep)[1]; head~append(c); end
  end
  self~writeFile(path, self~csvLines(b, list, head), add, "content", b)
  return .array~new
/* a text -> its rows, each an Array of texts (.nil: nothing there) */
::method csvRows private
  use strict arg text, sep
  rows = .array~new; row = .array~new; i = 1; n = text~length; some = .false
  do while i <= n
    do while i <= n, text~subChar(i) == " " | (text~subChar(i) == "09"x & sep \== "09"x); i = i + 1; end
    if text~subChar(i) == '"' then do
      v = ""; i = i + 1
      do forever; k = text~pos('"', i); if k = 0 then do; v = v || text~substr(i); i = n + 1; leave; end; v = v || text~substr(i, k - i); i = k + 1; if text~subChar(i) \== '"' then leave; v = v || '"'; i = i + 1; end
      e = text~verify(sep || "0a"x, "M", i); if e = 0 then e = n + 1; v = v || text~substr(i, e - i)~strip("T", "0d"x)~strip("T"); i = e; some = .true
    end
    else do; e = text~verify(sep || "0a"x, "M", i); if e = 0 then e = n + 1; v = text~substr(i, e - i)~strip("T", "0d"x); i = e; if v \== "" | text~subChar(e) == sep then some = .true; end
    row~append(v); c = text~subChar(i); i = i + 1
    if c == sep, i > n then row~append("")
    if c \== sep then do; if some then rows~append(row); row = .array~new; some = .false; end
  end
  if row~items > 0, some then rows~append(row)
  return rows
::method fromCsv private
  use strict arg b, text
  sep = ","; if b["named"]~hasIndex("delimiter") then sep = self~str(b["named"]["delimiter"]); if b["named"]~hasIndex("useculture") then self~nm(b["name"] "-UseCulture")
  if text~left(6) == "#TYPE " then text = text~substr(text~pos("0a"x) + 1)
  rows = self~csvRows(text, sep); out = .array~new; if rows~items = 0 then return out
  if b["named"]~hasIndex("header") then do; names = .array~new; do h over self~enum(b["named"]["header"]); names~append(self~str(h)); end; end
  else do; names = rows[1]; rows = rows~section(2); end
  seen = .set~new; do h over names; if h == "" then self~nm("a CSV text with an empty name in its head"); if seen~hasIndex(h~lower) then self~perr("The member """ || h || """ is already present."); seen~put(h~lower); end
  do r over rows; o = .PsObj~new("custom"); do k = 1 to names~items; v = .PsNull; if k <= r~items then v = r[k]; o~set(names[k], v); end; out~append(o); end
  return out
::method CMD_CONVERTFROM_CSV
  use strict arg b
  list = b["input"]; given = self~p(b, "inputobject", 1); if given \== .nil then list = self~enum(given)
  if list == .nil then return .array~new
  t = ""; do x over list; t = t || self~str(x) || "0a"x; end
  return self~fromCsv(b, t)
::method CMD_IMPORT_CSV
  expose pc
  use strict arg b
  list = self~p(b, "path", 1); if list == .nil then list = self~p(b, "literalpath"); if list == .nil then list = b["input"]; if list == .nil then self~perr("Import-Csv: You must specify either the -Path or -LiteralPath parameters, but not both.")
  if b["pos"]~items > 1, \b["named"]~hasIndex("delimiter") then b["named"]["delimiter"] = b["pos"][2]; out = .array~new
  do p over self~enum(list)
    if psKind(p) == "obj" then do; f = .nil; do k over .array~of("FullName", "Path"); if p~has(k) then f = p~get(k); end; if f == .nil then self~nm("Import-Csv of this object"); p = f; end
    do full over pc~glob(self~str(p))
      n = pc~node(full); if n == .nil then do; self~cmdErr(b, "Could not find file '" || full || "'."); iterate; end
      out~appendAll(self~fromCsv(b, n["data"]))
    end
  end
  return out

/* ---- the rest */
::method CMD_GET_MEMBER
  use strict arg b
  if \b["named"]~hasIndex("membertype") then self~nm("Get-Member without -MemberType NoteProperty")
  if \self~str(b["named"]["membertype"])~caselessEquals("NoteProperty") then self~nm("Get-Member -MemberType" self~str(b["named"]["membertype"]))
  list = b["input"]; given = self~p(b, "inputobject"); if given \== .nil then list = self~enum(given); if list == .nil then self~perr("You must specify an object for the Get-Member cmdlet.")
  want = self~p(b, "name", 1); out = .array~new; head = "TypeName: System.Management.Automation.PSCustomObject"
  do x over list
    if psKind(x) \== "obj" then self~nm("Get-Member of a value that is no object"); if x~type \== "custom" then self~nm("Get-Member of a" x~type "object")
    do k over x~keys~sortWith(.CaselessComparator~new)
      if want \== .nil then if \psTruthy(self~binop("like", k~lower, self~str(want)~lower, .false)) then iterate
      v = x~get(k); kind = psKind(v)
      select
        when kind == "null" then t = "object" k || "=null"
        when kind == "str" then t = "string" k || "=" || v
        when kind == "bool" then t = "bool" k || "=" || self~str(v)
        when kind == "num" then do; w = "int"; if v~dbl then w = "double"; else if v~shown \== "" then w = "decimal"; else if abs(v~v) > 2147483647 then w = "long"; t = w k || "=" || self~str(v); end
        when kind == "arr" then t = "Object[]" k || "=System.Object[]"
        when kind == "obj" then if v~type == "custom" then t = "System.Management.Automation.PSCustomObject" k || "=" || self~str(v); else if v~type == "hashtable" then t = "hashtable" k || "=System.Collections.Hashtable"; else self~nm("Get-Member with the property" k)
        otherwise self~nm("Get-Member with the property" k)
      end
      o = .PsObj~new("memberdef"); o~set("TypeName", "System.Management.Automation.PSCustomObject"); o~set("Name", k); o~set("MemberType", "NoteProperty"); o~set("Definition", t); o~columns = .array~of("Name", "MemberType", "Definition"); out~append(o)
    end
    leave                       /* objects of one type are shown once */
  end
  return out
::method CMD_TEE_OBJECT
  use strict arg b
  list = b["input"]; if list == .nil then list = .array~new
  if b["named"]~hasIndex("variable") then do; v = list~copy; if v~items = 1 then v = v[1]; self~setVar(self~str(b["named"]["variable"]), v); return list; end
  path = self~p(b, "filepath", 1); if path == .nil then path = self~p(b, "literalpath"); if path == .nil then self~nm("asking at the keyboard for -FilePath")
  self~writeFile(self~str(path), list, self~has(b, "append"), "outfile", b); return list
::method CMD_SET_VARIABLE
  use strict arg b
  do k over .array~of("scope", "option", "description", "visibility", "include", "exclude"); if b["named"]~hasIndex(k) then self~nm("Set-Variable -" || k); end
  v = self~p(b, "value", 2); if v == .nil then v = .PsNull
  do n over self~enum(self~p(b, "name", 1)); self~setVar(self~str(n), v); end
  if self~has(b, "passthru") then self~nm("Set-Variable -PassThru")
  return .array~new
::method CMD_GET_VARIABLE
  use strict arg b
  if \self~has(b, "valueonly") then self~nm("Get-Variable without -ValueOnly")
  n = self~p(b, "name", 1); if n == .nil then self~nm("Get-Variable without a name"); n = self~str(n); if n~verify("*?[", "M") > 0 then self~nm("Get-Variable with a wildcard")
  v = self~getVar(n); if psKind(v) == "null" then do; self~cmdErr(b, "Cannot find a variable with the name '" || n || "'."); return .array~new; end
  return .array~of(v)
/* in the variables where it stands, as PowerShell does it */
::method CMD_INVOKE_EXPRESSION
  expose pc
  use strict arg b
  list = b["input"]; given = self~p(b, "command", 1); if given \== .nil then list = .array~of(given); if list == .nil then self~nm("asking at the keyboard for -Command"); out = .array~new
  do t over list
    signal on syntax name wrong
    tree = .PsParser~new(self~str(t), pc~dialect)~parseScript
    signal off syntax
    out~appendAll(self~collect(tree))
  end
  return out
wrong:
  c = condition("O"); m = ""; if c~additional \== .nil then if c~additional~items > 0 then m = c~additional[1]~string
  if m~left(8) == "PSPARSE:" then self~perr(m~substr(9))
  raise propagate
::method CMD_CLEAR_CONTENT
  expose pc
  use strict arg b
  do p over self~paths(b); do full over pc~glob(p)
    n = pc~node(full); if n == .nil then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); iterate; end
    if n["type"] == "d" then self~nm("Clear-Content of a folder"); if \self~mayChange("file", full) then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end; n["data"] = ""; pc~effect("write" full)
  end; end
  return .array~new
::method CMD_RESOLVE_PATH
  expose pc
  use strict arg b
  if self~has(b, "relative") then self~nm("Resolve-Path -Relative"); out = .array~new
  do p over self~paths(b); do full over pc~glob(p)
    n = pc~node(full); if n == .nil then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); iterate; end
    o = .PsObj~new("pathinfo"); o~set("Path", n["path"]); out~append(o)
  end; end
  return out
::method CMD_PUSH_LOCATION
  expose pc folderStack
  use strict arg b
  if \var("FOLDERSTACK") then folderStack = .array~new
  if b["named"]~hasIndex("stackname") then self~nm("Push-Location -StackName"); was = pc~cwd
  if self~paths(b)~items > 0 then do; mark = pc~cwd; self~CMD_SET_LOCATION(b); if pc~cwd == mark, \pc~isDir(pc~norm(self~paths(b)[1])) then return .array~new; end
  folderStack~append(was); return .array~new
::method CMD_POP_LOCATION
  expose pc folderStack
  use strict arg b
  if var("FOLDERSTACK") then if folderStack~items > 0 then do; pc~cwd = folderStack[folderStack~items]; folderStack~delete(folderStack~items); end
  return .array~new
::method CMD_WRITE_WARNING
  use strict arg b
  v = self~p(b, "message", 1); list = b["input"]; if v \== .nil then list = .array~of(v); if list == .nil then self~nm("asking at the keyboard for -Message")
  do x over list; self~said("WARNING:" self~str(x) || "0a"x); end
  return .array~new

/* ------------------------------------------------------------ JSON (class PsJson) */
::method CMD_CONVERTFROM_JSON
  expose pc
  use strict arg b
  if b["named"]~hasIndex("noenumerate"), pc~dialect == "ps51" then self~perr("A parameter cannot be found that matches parameter name 'NoEnumerate'.")
  if b["named"]~hasIndex("ashashtable"), pc~dialect == "ps51" then self~perr("A parameter cannot be found that matches parameter name 'AsHashtable'.")
  if b["named"]~hasIndex("depth") then self~nm("ConvertFrom-Json -Depth")
  given = self~p(b, "inputobject", 1); list = .array~new
  if given \== .nil then list = self~enum(given); else if b["input"] \== .nil then list = b["input"]
  lines = .array~new
  do x over list
    if psKind(x) == "null" then do; self~cmdErr(b, "Cannot bind argument to parameter 'InputObject' because it is null."); iterate; end
    lines~append(self~str(x))
  end
  all = lines~makeString("L", "0a"x); if all~space(0) == "" then return .array~new
  j = .PsJson~new(self, pc~dialect == "ps51"); j~table = self~has(b, "ashashtable"); out = .array~new
  /* several texts: each is JSON of its own when the first one is; else they are the lines of one */
  texts = .array~of(all); if lines~items > 1 then if j~parsed(lines[1]) \== .nil then texts = lines
  do t over texts
    v = j~parsed(t)
    if v == .nil then do
      why = j~why; if why == "" then why = "Conversion from JSON failed with error: [the fault and its place are not modelled here]"
      if self~trying > 0 then self~perr(why)          /* it ends the statement: catch has it */
      self~cmdErr(b, why); return out
    end
    if psKind(v) == "arr", pc~dialect \== "ps51", \self~has(b, "noenumerate") then out~appendAll(v)
    else out~append(v)
  end
  return out

/* Add-Member of a property with a value (NoteProperty); the members that are code are refused */
::method CMD_ADD_MEMBER
  use strict arg b
  named = b["named"]; list = b["input"]; given = self~p(b, "inputobject"); if given \== .nil then list = .array~of(given)
  if list == .nil then self~nm("asking at the keyboard for -InputObject")
  add = .array~new
  if named~hasIndex("notepropertymembers") | (b["pos"]~items = 1 & \named~hasIndex("name") & \named~hasIndex("notepropertyname") & \named~hasIndex("membertype")) then do
    h = self~p(b, "notepropertymembers", 1); if psKind(h) \== "obj" then self~nm("Add-Member with this argument")
    do k over h~keys; add~append(.array~of(k, h~get(k))); end
  end
  else do
    at = 1; kind = named~at("membertype"); name = named~at("notepropertyname"); if name == .nil then name = named~at("name")
    if kind == .nil, name == .nil, b["pos"]~items = 3 then do; kind = b["pos"][1]; at = 2; end
    if kind \== .nil then if \self~str(kind)~caselessEquals("NoteProperty") then self~nm("Add-Member -MemberType" self~str(kind))
    if name == .nil then do; if at > b["pos"]~items then self~nm("asking at the keyboard for -Name"); name = b["pos"][at]; at = at + 1; end
    v = named~at("notepropertyvalue"); if v == .nil then v = named~at("value"); if v == .nil then if at <= b["pos"]~items then v = b["pos"][at]; else v = .PsNull
    add~append(.array~of(self~str(name), v))
  end
  do x over list
    if psKind(x) \== "obj" then self~nm("Add-Member to a value that is no object")
    if x~type \== "custom" then self~nm("Add-Member to an object of the type" x~type)
    do a over add
      if x~has(a[1]), \self~has(b, "force") then do
        self~cmdErr(b, 'Cannot add a member with the name "' || a[1] || '" because a member with that name already exists. To overwrite the member anyway, add the Force parameter to your command.'); iterate
      end
      if x~has(a[1]) then x~drop(a[1])
      x~set(a[1], a[2])
    end
  end
  if self~has(b, "passthru") then return list
  return .array~new

::method CMD_CONVERTTO_JSON
  expose pc
  use strict arg b
  old = pc~dialect == "ps51"; list = b["input"]; given = self~p(b, "inputobject", 1)
  if b["named"]~hasIndex("escapehandling") then self~nm("ConvertTo-Json -EscapeHandling")
  depth = 2; if b["named"]~hasIndex("depth") then depth = self~num(b["named"]["depth"])~v
  if \datatype(depth, "W") | depth < 0 | depth > 100 then self~perr("Cannot validate argument on parameter 'Depth'.")
  select
    when given \== .nil then v = given
    when list == .nil then v = .PsNull
    when list~items = 0 then return .array~new
    when list~items = 1, \self~has(b, "asarray") then v = list[1]
    otherwise v = list
  end
  if self~has(b, "asarray") then do
    if old then self~perr("A parameter cannot be found that matches parameter name 'AsArray'.")
    if given \== .nil, psKind(given) \== "arr" then v = .array~of(given)
  end
  j = .PsJson~new(self, old); t = j~write(v, depth, self~has(b, "compress"))
  if j~cut, \old then self~said("WARNING: Resulting JSON is truncated as serialization has exceeded the set depth of" depth || "." || "0a"x)
  return .array~of(t)

::method CMD_GET_UNIQUE
  use strict arg b
  out = .array~new
  if b["input"] == .nil then return out
  do x over b["input"]
    if out~items > 0 then if self~str(out[out~items]) == self~str(x) then iterate
    out~append(x)
  end
  return out

/* the paths a cmdlet is given: -Path, a position, or the pipeline */
::method paths
  expose pc
  use strict arg b, k = 1
  v = self~p(b, "path", k)
  if v == .nil, b["input"] \== .nil then v = b["input"]
  out = .array~new
  if v == .nil then return out
  do x over self~enum(v)
    if psKind(x) == "obj" then x = x~get("FullName")
    if self~regKey(self~str(x)) \== "" then self~nm("the registry in" b["name"])       /* Test-Path, New-Item, Get-ChildItem, Remove-Item and the ItemProperty cmdlets know it */
    out~append(self~str(x))
  end
  return out

/* ---- the registry: HKLM: and HKCU: */
/* a path of the registry -> "HKLM\Software\X" without a last backslash; "" when it is no path of the registry */
::method regKey
  use strict arg path
  low = path~lower; hive = ""
  do pair over .array~of("hklm:\ HKLM", "hkcu:\ HKCU", "hklm: HKLM", "hkcu: HKCU", "registry::hkey_local_machine\ HKLM", "registry::hkey_current_user\ HKCU", "registry::hkey_local_machine HKLM", "registry::hkey_current_user HKCU")
    parse var pair prefix hive
    if low~abbrev(prefix) then return (hive || "\" || path~substr(prefix~length + 1))~strip("T", "\")
  end
  return ""

::method regShow                            /* as PowerShell writes it in a message */
  use strict arg key
  return key~left(4) || ":" || key~substr(5)

::method regLong
  use strict arg key
  if key~left(4) == "HKLM" then return "HKEY_LOCAL_MACHINE" || key~substr(5)
  return "HKEY_CURRENT_USER" || key~substr(5)

/* is the key there? The hive itself always is */
::method regHas
  expose pc
  use strict arg key
  if key~pos("\") = 0 then return .true
  /* the keys that every Windows has */
  if wordpos(key~lower, "hklm\software hklm\system hklm\software\policies hklm\software\microsoft hkcu\software hkcu\software\policies hkcu\software\microsoft hkcu\environment") > 0 then return .true
  low = key~lower || "\"
  do k over pc~registry~allIndexes; if k~lower~abbrev(low) then return .true; end
  return .false

/* the values of a key -> Array of (name, type, value), sorted by name */
::method regValues
  expose pc
  use strict arg key
  low = key~lower || "\"; out = .array~new
  do k over pc~registry~allIndexes~sort
    if \k~lower~abbrev(low) then iterate
    name = k~substr(low~length + 1); if name == "" | name~pos("\") > 0 then iterate
    out~append(.array~of(name, pc~registry[k][1], pc~registry[k][2]))
  end
  return out

::method regIndex                           /* the index of a value as it is written in the registry, or .nil */
  expose pc
  use strict arg key, name
  low = (key || "\" || name)~lower
  do k over pc~registry~allIndexes; if k~lower == low then return k; end
  return .nil

::method regValueOf                         /* (type, value) -> a value of PowerShell */
  use strict arg type, value
  if wordpos(type~lower, "dword qword") > 0, datatype(value, "W") then return .PsN~new(value)
  return value

::method regPath private                    /* the key that -Path names, checked; "" after an error */
  use strict arg b, cmdlet
  path = self~p(b, "path", 1)
  if path == .nil then self~perr(cmdlet || ": Cannot bind argument to parameter 'Path' because it is null.")
  key = self~regKey(self~str(path))
  if key == "" then self~nm(cmdlet "on a path that is not in the registry")
  if \self~regHas(key) then do; self~cmdErr(b, "Cannot find path '" || self~str(path) || "' because it does not exist."); return ""; end
  return key

::method CMD_GET_ITEMPROPERTY
  use strict arg b
  out = .array~new
  key = self~regPath(b, "Get-ItemProperty"); if key == "" then return out
  want = self~p(b, "name", 2)
  o = .PsObj~new("custom"); found = .false
  do v over self~regValues(key)
    if want \== .nil then if \v[1]~caselessEquals(self~str(want)) then iterate
    o~set(v[1], self~regValueOf(v[2], v[3])); found = .true
  end
  if want \== .nil, \found then do; self~cmdErr(b, "Property" self~str(want) "does not exist at path" self~regLong(key) || "."); return out; end
  if \found then return out                  /* a key without values gives nothing */
  up = ""; if key~lastPos("\") > 5 then up = key~left(key~lastPos("\") - 1); else up = key~left(4)
  o~set("PSPath", "Microsoft.PowerShell.Core\Registry::" || self~regLong(key))
  o~set("PSParentPath", "Microsoft.PowerShell.Core\Registry::" || self~regLong(up))
  o~set("PSChildName", key~substr(key~lastPos("\") + 1))
  o~set("PSDrive", key~left(4)); o~set("PSProvider", "Microsoft.PowerShell.Core\Registry")
  out~append(o)
  return out

::method CMD_GET_ITEMPROPERTYVALUE
  expose pc
  use strict arg b
  out = .array~new
  key = self~regPath(b, "Get-ItemPropertyValue"); if key == "" then return out
  want = self~p(b, "name", 2)
  if want == .nil then self~perr("Get-ItemPropertyValue: Cannot bind argument to parameter 'Name' because it is null.")
  k = self~regIndex(key, self~str(want))
  if k == .nil then do; self~cmdErr(b, "Property" self~str(want) "does not exist at path" self~regLong(key) || "."); return out; end
  out~append(self~regValueOf(pc~registry[k][1], pc~registry[k][2]))
  return out

::method regSet private
  expose pc
  use strict arg b, cmdlet, typeName, mustBeNew
  out = .array~new
  key = self~regPath(b, cmdlet); if key == "" then return out
  want = self~p(b, "name", 2); value = self~p(b, "value", 3)
  if want == .nil then self~perr(cmdlet || ": Cannot bind argument to parameter 'Name' because it is null.")
  if value == .nil then value = ""
  k = self~regIndex(key, self~str(want))
  if k \== .nil, mustBeNew, \self~has(b, "force") then do; self~cmdErr(b, "The property already exists."); return out; end
  type = ""; if b["named"]~hasIndex(typeName) then type = self~str(b["named"][typeName])
  if type == "" then do
    if k \== .nil then type = pc~registry[k][1]
    else if psKind(value) == "num" then type = "DWord"
    else type = "String"
  end
  known = "String ExpandString DWord QWord"
  if wordpos(type~lower, known~lower) = 0 then self~nm("the registry type" type)
  type = known~word(wordpos(type~lower, known~lower))
  text = self~str(value)
  if wordpos(type, "DWord QWord") > 0, \datatype(text, "W") then do; self~cmdErr(b, "The parameter is incorrect."); return out; end
  if \self~mayChange("registry", key) then do; self~cmdErr(b, "Requested registry access is not allowed."); return out; end
  if k == .nil then k = key || "\" || self~str(want)
  pc~registry[k] = .array~of(type, text)
  pc~effect("regset" k)
  return out

::method CMD_SET_ITEMPROPERTY
  use strict arg b
  return self~regSet(b, "Set-ItemProperty", "type", .false)

/* Windows shows the new value with its PS properties; here nothing is shown */
::method CMD_NEW_ITEMPROPERTY
  use strict arg b
  return self~regSet(b, "New-ItemProperty", "propertytype", .true)

::method writeTimeText private          /* read from 7.4.6: the day in 10 places, two blanks, the time in 8 */
  use strict arg r
  t = r~get("LastWriteTime"); if t == .nil then return ""; return t~format("d")~right(10) || "  " || t~format("t")~right(8)
::method item
  expose pc
  use strict arg n
  o = .PsObj~new("item")
  full = n["path"]; leaf = .WinPC~leafOf(full)
  o~set("Name", leaf); o~set("FullName", full)
  o~set("PSIsContainer", psB(n["type"] == "d"))
  if n["type"] == "f" then do
    len = n["data"]~length
    if n~at("enc") == "utf16" then len = 2 + 2 * len
    o~set("Length", .PsN~new(len))
    k = leaf~lastPos(".")
    if k > 1 then do; o~set("Extension", leaf~substr(k)); o~set("BaseName", leaf~left(k - 1)); end
    else do; o~set("Extension", ""); o~set("BaseName", leaf); end
    o~set("DirectoryName", .WinPC~parentOf(full))
  end
  else do; o~set("Extension", ""); o~set("BaseName", leaf); end
  t = pc~timeOf(n, "ctime"); if t \== "" then do; o~set("CreationTime", .PsDate~new(t)); o~set("CreationTimeUtc", .PsDate~new(t)); end
  t = pc~timeOf(n); if t \== "" then do; o~set("LastWriteTime", .PsDate~new(t)); o~set("LastWriteTimeUtc", .PsDate~new(t)); end
  return o

::method CMD_GET_CONTENT
  expose pc
  use strict arg b
  out = .array~new
  list = self~paths(b)
  if list~items = 0 then self~perr("Get-Content: Cannot bind argument to parameter 'Path' because it is null.")
  do p over list
    hits = pc~glob(p)
    do full over hits
      n = pc~node(full)
      if n == .nil then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); iterate; end
      if n["type"] == "d" then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end
      if self~has(b, "raw") then do; out~append(n["data"]); iterate; end
      lines = .WinPC~lines(n["data"])
      do key over .array~of("totalcount", "first", "head")
        if b["named"]~hasIndex(key) then do
          c = self~num(b["named"][key])~v
          if c < lines~items then lines = lines~section(1, c)
        end
      end
      do key over .array~of("tail", "last")
        if b["named"]~hasIndex(key) then do
          c = self~num(b["named"][key])~v
          if c < lines~items then lines = lines~section(lines~items - c + 1)
        end
      end
      do l over lines; out~append(l); end
    end
  end
  return out

/* write items as lines; how: content (Set-Content) or outfile (Out-File, >) */
::method writeFile
  expose pc
  use strict arg path, items, append, how, b
  if self~regKey(path) \== "" then self~nm("writing a file to a path of the registry")     /* a key is no file; Set-ItemProperty writes values */
  full = pc~norm(path)
  if pc~isDir(full) then do
    msg = "Access to the path '" || full || "' is denied."
    if b == .nil then self~perr(msg)
    self~cmdErr(b, msg); return
  end
  if \pc~isDir(.WinPC~parentOf(full)) then do
    msg = "Could not find a part of the path '" || full || "'."
    if b == .nil then self~perr(msg)
    self~cmdErr(b, msg); return
  end
  if \self~mayChange("file", full) then do
    msg = "Access to the path '" || full || "' is denied."
    if b == .nil then self~perr(msg)
    self~cmdErr(b, msg); return
  end
  data = .mutableBuffer~new
  if items \== .nil then do x over items
    do y over self~enum(x)
      if psKind(y) == "obj" then self~nm("writing a" y~type "object to a file")
      data~append(self~str(y) || "0d0a"x)
    end
  end
  n = pc~node(full)
  old = ""
  if append, n \== .nil then old = n["data"]
  fresh = (n == .nil)
  n = pc~file(full, old || data~string)
  /* Windows PowerShell 5.1: Out-File and > write UTF-16 */
  if how == "outfile", pc~dialect == "ps51", fresh | \append then n["enc"] = "utf16"
  else if \append then n["enc"] = "utf8"
  pc~effect("write" full)

::method CMD_SET_CONTENT
  use strict arg b
  self~content(b, .false)
  return .array~new
::method CMD_ADD_CONTENT
  use strict arg b
  self~content(b, .true)
  return .array~new

::method content
  use strict arg b, append
  path = self~p(b, "path", 1)
  if path == .nil then self~perr(b["name"] || ": Cannot bind argument to parameter 'Path' because it is null.")
  v = self~p(b, "value", 2)
  if v == .nil then items = b["input"]
  else items = self~enum(v)
  if self~has(b, "nonewline") then self~nm("-NoNewline")
  do pth over self~enum(path); self~writeFile(self~str(pth), items, append, "content", b); end

::method CMD_OUT_FILE
  use strict arg b
  path = self~p(b, "filepath", 1)
  if path == .nil then self~perr("Out-File: Cannot bind argument to parameter 'FilePath' because it is null.")
  if self~has(b, "nonewline") then self~nm("-NoNewline")
  self~writeFile(self~str(path), b["input"], self~has(b, "append"), "outfile", b)
  return .array~new

/* the keys directly below a key -> Array of names as they are written, sorted without regard to case */
::method regSubKeys
  expose pc
  use strict arg key
  low = key~lower || "\"; seen = .directory~new; out = .array~new
  do k over pc~registry~allIndexes~sort
    if \k~lower~abbrev(low) then iterate
    rest = k~substr(low~length + 1); if rest~pos("\") = 0 then iterate
    name = rest~left(rest~pos("\") - 1)
    if \seen~hasIndex(name~lower) then do; seen[name~lower] = 1; out~append(name); end
  end
  return out

/* is the first path a cmdlet was given a path of the registry? */
::method regFirst private
  use strict arg b
  v = self~p(b, "path", 1)
  if v == .nil then return .false
  if psKind(v) \== "str" then return .false
  return self~regKey(v) \== ""

::method regChildItems private
  use strict arg b
  out = .array~new
  do k over .array~of("recurse", "filter", "include", "exclude", "name", "depth")
    if b["named"]~hasIndex(k) then self~nm("Get-ChildItem -" || k "in the registry")
  end
  key = self~regPath(b, "Get-ChildItem"); if key == "" then return out
  do name over self~regSubKeys(key)
    o = .PsObj~new("registrykey"); sub = key || "\" || name
    o~set("Name", self~regLong(sub)); o~set("PSChildName", name); o~set("Parent", self~regLong(key)); o~set("Values", self~regValues(sub))
    o~set("ValueCount", .PsN~new(self~regValues(sub)~items)); o~set("SubKeyCount", .PsN~new(self~regSubKeys(sub)~items))
    o~set("PSPath", "Microsoft.PowerShell.Core\Registry::" || self~regLong(sub))
    out~append(o)
  end
  return out

/* Remove-Item on a key: the key, its values and all below it. A key that has keys below it asks first in PowerShell unless -Recurse is given */
::method regRemoveKey private
  expose pc
  use strict arg b
  key = self~regPath(b, "Remove-Item"); if key == "" then return .array~new
  if key~pos("\") = 0 then self~nm("Remove-Item on a whole hive")
  if self~regSubKeys(key)~items > 0, \self~has(b, "recurse") then self~nm("Remove-Item's confirmation prompt for a key that has keys below it (give -Recurse)")
  if \self~mayChange("registry", key) then do; self~cmdErr(b, "Requested registry access is not allowed."); return .array~new; end
  low = key~lower || "\"; n = 0
  do k over pc~registry~allIndexes
    if k~lower~abbrev(low) then do; pc~registry~remove(k); n = n + 1; end
  end
  if n = 0 then do; self~cmdErr(b, "Cannot remove the key '" || self~regLong(key) || "': every Windows has it, and this machine does not let it go."); end
  return .array~new

::method CMD_REMOVE_ITEMPROPERTY
  expose pc
  use strict arg b
  out = .array~new
  key = self~regPath(b, "Remove-ItemProperty"); if key == "" then return out
  name = self~p(b, "name", 2)
  if name == .nil then self~perr("Remove-ItemProperty: Cannot bind argument to parameter 'Name' because it is null.")
  do one over self~enum(name)
    k = self~regIndex(key, self~str(one))
    if k == .nil then do; self~cmdErr(b, "Property" self~str(one) "does not exist at path" self~regLong(key) || "."); iterate; end
    if \self~mayChange("registry", key) then do; self~cmdErr(b, "Requested registry access is not allowed."); return out; end
    pc~registry~remove(k)
    /* a key that lost its last value is still there */
    if \self~regHas(key) then pc~registry[key || "\"] = .array~of("Key", "")
  end
  return out

::method CMD_GET_CHILDITEM
  expose pc
  use strict arg b
  if self~regFirst(b) then return self~regChildItems(b)
  out = .array~new
  list = self~paths(b)
  if list~items = 0 then list = .array~of(".")
  filter = ""
  if self~p(b, "filter", 2) \== .nil then filter = self~str(self~p(b, "filter", 2))~lower
  do p over list
    full = pc~norm(p)
    leaf = .WinPC~leafOf(full)
    if leaf~verify("*?[", "M") > 0 then do
      base = .WinPC~parentOf(full)
      do h over pc~glob(p); self~listInto(out, pc~node(h), base, filter, b, .false); end
      iterate
    end
    n = pc~node(full)
    if n == .nil then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); iterate; end
    if n["type"] == "f" then do; self~listInto(out, n, .WinPC~parentOf(full), filter, b, .false); iterate; end
    self~listDir(out, full, full, filter, b)
  end
  return out

::method listDir
  expose pc
  use strict arg out, dir, base, filter, b
  kids = pc~children(dir)
  do n over kids; if n["type"] == "d" then self~listInto(out, n, base, filter, b, .true); end       /* folders first */
  do n over kids; if n["type"] \== "d" then self~listInto(out, n, base, filter, b, .true); end
  if self~has(b, "recurse") then do n over kids
    if n["type"] == "d" then self~listDir(out, n["path"], base, filter, b)
  end

::method listInto
  use strict arg out, n, base, filter, b, inDir
  leaf = .WinPC~leafOf(n["path"])
  if filter \== "", \.ShellPath~match(filter, leaf~lower) then return
  if self~has(b, "file"), n["type"] \== "f" then return
  if self~has(b, "directory"), n["type"] \== "d" then return
  if self~has(b, "name") then do
    rel = n["path"]
    if rel~length > base~length, rel~left(base~length)~caselessEquals(base) then rel = rel~substr(base~length + 1)~strip("L", "\")
    out~append(rel)
  end
  else out~append(self~item(n))

::method CMD_GET_ITEM
  expose pc
  use strict arg b
  out = .array~new
  do p over self~paths(b)
    do full over pc~glob(p)
      n = pc~node(full)
      if n == .nil then self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist.")
      else out~append(self~item(n))
    end
  end
  return out

::method CMD_TEST_PATH
  expose pc
  use strict arg b
  out = .array~new
  kind = ""
  if b["named"]~hasIndex("pathtype") then kind = self~str(b["named"]["pathtype"])~lower
  first = self~p(b, "path", 1)
  if first \== .nil, psKind(first) == "str", self~regKey(self~str(first)) \== "" then do
    if kind == "leaf" then return .array~of(psB(.false))
    return .array~of(psB(self~regHas(self~regKey(self~str(first)))))
  end
  list = self~paths(b)
  if list~items = 0 then self~perr("Test-Path: Cannot bind argument to parameter 'Path' because it is null.")
  do p over list
    hit = .false
    do full over pc~glob(p)
      n = pc~node(full)
      if n == .nil then iterate
      if kind == "leaf", n["type"] \== "f" then iterate
      if kind == "container", n["type"] \== "d" then iterate
      hit = .true
    end
    out~append(psB(hit))
  end
  return out

::method CMD_NEW_ITEM
  expose pc
  use strict arg b
  out = .array~new
  path = self~p(b, "path", 1)
  name = b["named"]~at("name")
  type = b["named"]~at("itemtype")
  if type == .nil then type = b["named"]~at("type")
  if type == .nil then type = "file"
  type = self~str(type)~lower
  if path == .nil, name == .nil then self~perr("New-Item: Cannot bind argument to parameter 'Path' because it is null.")
  if path \== .nil, psKind(path) == "str", self~regKey(self~str(path)) \== "" then do
    /* a key of the registry. Windows shows the new key; here nothing is shown */
    key = self~regKey(self~str(path)); if name \== .nil then key = key || "\" || self~str(name)
    if self~regHas(key) then do
      if \self~has(b, "force") then self~cmdErr(b, "A key in this path already exists.")
      return out
    end
    up = key~left(key~lastPos("\") - 1)
    if up~pos("\") > 0, \self~regHas(up), \self~has(b, "force") then do; self~cmdErr(b, "Cannot find path '" || self~regShow(up) || "' because it does not exist."); return out; end
    if \self~mayChange("registry", key) then do; self~cmdErr(b, "Requested registry access is not allowed."); return out; end
    pc~registry[key || "\"] = .array~of("Key", ""); pc~effect("regkey" key)
    return out
  end
  if path == .nil then path = "."
  do pth over self~enum(path)
    full = pc~norm(self~str(pth))
    if name \== .nil then full = pc~norm(full || "\" || self~str(name))
    n = pc~node(full)
    select
      when type == "directory" | type == "dir" | type == "container" then do
        if n \== .nil then do
          if n["type"] == "d", self~has(b, "force") then do; out~append(self~item(n)); iterate; end
          self~cmdErr(b, "An item with the specified name" full "already exists."); iterate
        end
        if \self~mayChange("file", full) then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end
        out~append(self~item(pc~mkdir(full)))
        pc~effect("mkdir" full)
      end
      when type == "file" then do
        if n \== .nil, \self~has(b, "force") then do; self~cmdErr(b, "The file '" || full || "' already exists."); iterate; end
        if n \== .nil then if n["type"] == "d" then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end
        if \pc~isDir(.WinPC~parentOf(full)), \self~has(b, "force") then do
          self~cmdErr(b, "Could not find a part of the path '" || full || "'."); iterate
        end
        if \self~mayChange("file", full) then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end
        data = ""
        if b["named"]~hasIndex("value") then data = self~str(b["named"]["value"])
        out~append(self~item(pc~file(full, data)))
        pc~effect("write" full)
      end
      otherwise self~nm("New-Item -ItemType" type)
    end
  end
  return out

::method CMD_MKDIR
  use strict arg b
  b["named"]["itemtype"] = "directory"
  return self~CMD_NEW_ITEM(b)

::method CMD_REMOVE_ITEM
  expose pc
  use strict arg b
  if self~regFirst(b) then return self~regRemoveKey(b)
  list = self~paths(b)
  if list~items = 0 then self~perr("Remove-Item: Cannot bind argument to parameter 'Path' because it is null.")
  do p over list
    hits = pc~glob(p)
    do full over hits
      n = pc~node(full)
      if n == .nil then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); iterate; end
      if n["type"] == "d", pc~children(full)~items > 0, \self~has(b, "recurse") then self~nm("Remove-Item's confirmation prompt for a directory that is not empty")
      if full~length <= 3 then self~nm("removing a drive root")
      if \self~mayChange("file", full) then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end
      pc~remove(full)
      pc~effect("remove" full)
    end
  end
  return .array~new

/* copy a file or a tree; the two sides may be two machines (Copy-Item -ToSession, -FromSession) */
::method copyTree
  expose pc
  use strict arg from, to, fromPc = (pc), toPc = (pc)
  n = fromPc~node(from)
  if n["type"] == "f" then do
    t = toPc~file(to, n["data"]); t["enc"] = n~at("enc"); m = fromPc~timeOf(n); if m \== "", toPc~timeOf(t) \== "" then t["mtime"] = m          /* a copy keeps the time of writing and is new itself */
    return
  end
  toPc~mkdir(to)
  do k over fromPc~children(from)
    self~copyTree(k["path"], to || "\" || .WinPC~leafOf(k["path"]), fromPc, toPc)
  end

::method CMD_COPY_ITEM
  expose pc
  use strict arg b
  self~transfer(b, .false)
  return .array~new
::method CMD_MOVE_ITEM
  expose pc
  use strict arg b
  self~transfer(b, .true)
  return .array~new

::method transfer
  expose pc
  use strict arg b, move
  src = self~p(b, "path", 1)
  dest = self~p(b, "destination", 2)
  do x over .array~of(src, dest)            /* Copy-Item and Move-Item do not know the registry here */
    if x \== .nil then do y over self~enum(x)
      if psKind(y) == "str" then if self~regKey(y) \== "" then self~nm("the registry in" b["name"])
    end
  end
  if src == .nil then do
    if b["input"] == .nil then self~perr(b["name"] || ": Cannot bind argument to parameter 'Path' because it is null.")
    src = b["input"]
    if dest == .nil then dest = self~p(b, "destination", 1)
  end
  if dest == .nil then self~nm(b["name"] "without a destination")
  /* Copy-Item -ToSession $s and -FromSession $s: one side of the copy is the machine of a session (New-PSSession).
     The session answers copyDoor -> (the WinPC there or .nil, the directory of the session, the words of a refusal). */
  from = pc; to2 = pc; far = .nil; farWas = ""
  one = .nil
  if b["named"]~hasIndex("tosession") then one = "tosession"
  if b["named"]~hasIndex("fromsession") then do
    if one \== .nil then self~perr(b["name"] || ": Parameter set cannot be resolved using the specified named parameters.")
    one = "fromsession"
  end
  if one \== .nil then do
    if move then self~nm("Move-Item with a session")
    so = b["named"][one]
    ok = .false
    if psKind(so) == "obj" then if so~type == "pssession" then ok = .true
    if \ok then self~perr(b["name"] || ": Cannot bind parameter '" || one~left(1)~upper || one~substr(2, one~length - 8) || "Session'. Cannot convert the value to type System.Management.Automation.Runspaces.PSSession.")
    door = so~get("_seat")~copyDoor
    if door[1] == .nil then do
      if door[3]~abbrev("NM:") then self~nm(door[3]~substr(4))
      self~cmdErr(b, door[3]); return
    end
    far = door[1]; farWas = far~cwd; far~cwd = door[2]          /* a path without a drive is counted from the directory of the session */
    if one == "tosession" then to2 = far; else from = far
  end
  dest = to2~norm(self~str(dest))
  do s over self~enum(src)
    if psKind(s) == "obj" then s = s~get("FullName")
    do full over from~glob(self~str(s))
      n = from~node(full)
      if n == .nil then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); iterate; end
      to = dest
      if to2~isDir(dest) then to = dest || "\" || .WinPC~leafOf(full)
      else if \to2~isDir(.WinPC~parentOf(dest)) then do
        self~cmdErr(b, "Could not find a part of the path '" || dest || "'."); iterate
      end
      if from == to2, to~caselessEquals(full) then do
        self~cmdErr(b, "Cannot overwrite the item" full "with itself."); iterate
      end
      if n["type"] == "d", \move, \self~has(b, "recurse") then self~nm("Copy-Item of a directory without -Recurse")
      if move, to2~exists(to), \self~has(b, "force") then do
        self~cmdErr(b, "Cannot create a file when that file already exists."); iterate
      end
      if to2~exists(to), to2~isDir(to) \== (n["type"] == "d") then self~nm("replacing a file with a directory or the reverse")
      /* the modules here know the rules of this machine, not those of the other side of a session */
      no = .false; if to2 \== pc then if so~get("_seat")~hasMethod("MAYCHANGE") then no = \so~get("_seat")~mayChange("file", to)          /* the far machine knows its own rules */
      if no then do; self~cmdErr(b, "Access to the path '" || to || "' is denied."); iterate; end
      if to2 == pc then if \self~mayChange("file", to) then do; self~cmdErr(b, "Access to the path '" || to || "' is denied."); iterate; end
      if move then if \self~mayChange("file", full) then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); iterate; end
      self~copyTree(full, to, from, to2)
      if move then do; q = pc~node(to); if q \== .nil then do t over .array~of("mtime", "ctime"); if n~hasIndex(t) then q[t] = n[t]; else q~remove(t); end; pc~remove(full); end
      if move then pc~effect("move" full to); else to2~effect("copy" full to)
    end
  end
  if far \== .nil then far~cwd = farWas

::method CMD_RENAME_ITEM
  expose pc
  use strict arg b
  list = self~paths(b)
  new = self~p(b, "newname", 2)
  if list~items = 0 | new == .nil then self~perr("Rename-Item: Cannot bind argument to parameter 'NewName' because it is null.")
  full = pc~norm(list[1])
  new = self~str(new)
  if new~pos("\") > 0 then do; self~cmdErr(b, "Cannot rename the specified target, because it represents a path or device name."); return .array~new; end
  if \pc~exists(full) then do; self~cmdErr(b, "Cannot rename because item at '" || full || "' does not exist."); return .array~new; end
  to = .WinPC~parentOf(full)~strip("T", "\") || "\" || new
  if pc~exists(to), \to~caselessEquals(full) then do; self~cmdErr(b, "Cannot create a file when that file already exists."); return .array~new; end
  if \self~mayChange("file", full) then do; self~cmdErr(b, "Access to the path '" || full || "' is denied."); return .array~new; end
  if \self~mayChange("file", to) then do; self~cmdErr(b, "Access to the path '" || to || "' is denied."); return .array~new; end
  if \to~caselessEquals(full) then do; n = pc~node(full); self~copyTree(full, to); q = pc~node(to); do t over .array~of("mtime", "ctime"); if n~hasIndex(t) then q[t] = n[t]; else q~remove(t); end; pc~remove(full); end
  else pc~node(full)["path"] = to
  pc~effect("move" full to)
  return .array~new

/* Get-ExecutionPolicy [-Scope s] [-List]; Set-ExecutionPolicy name [-Scope s] [-Force]. The scopes MachinePolicy and UserPolicy
   are set by Group Policy only (pc~policies["machinepolicy"] = ...), as on Windows. */
::method CMD_GET_EXECUTIONPOLICY
  expose pc
  use strict arg b
  names = .array~of("MachinePolicy", "UserPolicy", "Process", "CurrentUser", "LocalMachine")
  if b["named"]~hasIndex("list") then do
    out = .array~new
    do s over names
      o = .PsObj~new("custom"); o~set("Scope", s); o~set("ExecutionPolicy", self~policyOf(s)); out~append(o)
    end
    return out
  end
  s = b["named"]~at("scope")
  if s == .nil then return .array~of(self~policyNow)
  s = self~str(s)
  do n over names; if n~caselessEquals(s) then return .array~of(self~policyOf(n)); end
  self~perr("Get-ExecutionPolicy: Cannot bind parameter 'Scope'. Cannot convert value """ || s || """ to type ""Microsoft.PowerShell.ExecutionPolicyScope"". Error: ""Unable to match the identifier name" s "to a valid enumerator name. Specify one of the following enumerator names and try again:" || "0a"x || "Process, CurrentUser, LocalMachine, UserPolicy, MachinePolicy""")

::method policyOf
  expose pc
  use strict arg scope
  if scope~caselessEquals("Process") then v = self~processPolicy; else v = pc~policies~at(scope~lower)
  if v == .nil | v == "" then return "Undefined"
  return v

::method CMD_SET_EXECUTIONPOLICY
  expose pc
  use strict arg b
  v = self~p(b, "executionpolicy", 1)
  if v == .nil then self~nm("Set-ExecutionPolicy without a policy (it asks at the console)")
  v = self~str(v); name = ""
  do n over .array~of("Unrestricted", "RemoteSigned", "AllSigned", "Restricted", "Default", "Bypass", "Undefined")
    if n~caselessEquals(v) then name = n
  end
  if name == "" then self~perr("Set-ExecutionPolicy: Cannot bind parameter 'ExecutionPolicy'. Cannot convert value """ || v || """ to type ""Microsoft.PowerShell.ExecutionPolicy"". Error: ""Unable to match the identifier name" v "to a valid enumerator name. Specify one of the following enumerator names and try again:" || "0a"x || "Unrestricted, RemoteSigned, AllSigned, Restricted, Default, Bypass, Undefined""")
  if name == "Default" then self~nm("Set-ExecutionPolicy Default")
  scope = "LocalMachine"; s = b["named"]~at("scope"); if s \== .nil then scope = self~str(s)
  select
    when scope~caselessEquals("Process") then self~processPolicy = name
    when scope~caselessEquals("CurrentUser") then pc~policies["currentuser"] = name
    when scope~caselessEquals("LocalMachine") then pc~policies["localmachine"] = name
    when scope~caselessEquals("MachinePolicy") | scope~caselessEquals("UserPolicy") then self~perr("Set-ExecutionPolicy: Cannot set execution policy. Execution policies at the MachinePolicy or UserPolicy scopes must be set through Group Policy.")
    otherwise self~nm("Set-ExecutionPolicy -Scope" scope)
  end
  if name == "Undefined" then do
    if scope~caselessEquals("Process") then self~processPolicy = ""; else pc~policies~remove(scope~lower)
  end
  /* a scope above this one may still decide: Windows says so */
  now = self~policyNow; want = name; if want == "Undefined" then want = now
  if now \== want then self~fail("Set-ExecutionPolicy: Windows PowerShell updated your execution policy successfully, but the setting is overridden by a policy defined at a more specific scope.  Due to the override, your shell will retain its current effective execution policy of" now || ". Type ""Get-ExecutionPolicy -List"" to view your execution policy settings. For more information please see ""Get-Help Set-ExecutionPolicy"".")
  return .array~new

::method CMD_GET_LOCATION
  expose pc
  use strict arg b
  o = .PsObj~new("pathinfo"); o~set("Path", pc~cwd)
  return .array~of(o)

::method CMD_SET_LOCATION
  expose pc
  use strict arg b
  list = self~paths(b)
  target = pc~home
  if list~items > 0 then target = list[1]
  full = pc~norm(target)
  if \pc~isDir(full) then do; self~cmdErr(b, "Cannot find path '" || full || "' because it does not exist."); return .array~new; end
  pc~cwd = pc~node(full)["path"]
  return .array~new

::method CMD_JOIN_PATH
  use strict arg b
  a = self~p(b, "path", 1); c = self~p(b, "childpath", 2)
  if a == .nil | c == .nil then self~perr("Join-Path: Cannot bind argument to parameter 'ChildPath' because it is null.")
  if psKind(a) == "arr" | psKind(c) == "arr" then self~nm("Join-Path with several paths")
  return .array~of(self~str(a)~strip("T", "\")~strip("T", "/") || "\" || self~str(c)~strip("L", "\")~strip("L", "/"))

::method CMD_SPLIT_PATH
  use strict arg b
  t = self~str(self~p(b, "path", 1))~changestr("/", "\")
  k = t~lastPos("\")
  if self~has(b, "leaf") then return .array~of(t~substr(k + 1))
  if k = 0 then return .array~of("")
  if k = 3, t~subChar(2) == ":" then return .array~of(t~left(3))
  return .array~of(t~left(k - 1))

::method serviceNames
  use strict arg b
  v = self~p(b, "name", 1)
  if v == .nil then v = b["input"]
  out = .array~new
  if v == .nil then return out
  do x over self~enum(v)
    if psKind(x) == "obj" then x = x~get("Name")
    out~append(self~str(x))
  end
  return out

::method CMD_GET_SERVICE
  expose pc
  use strict arg b
  out = .array~new
  names = self~serviceNames(b)
  if names~items = 0 then do
    do k over pc~services~allIndexes~sort; out~append(pc~services[k]); end
    return out
  end
  do nmx over names
    s = pc~services~at(nmx~lower)
    if s == .nil then self~cmdErr(b, "Cannot find any service with service name '" || nmx || "'.")
    else out~append(s)
  end
  return out

::method serviceSet
  expose pc
  use strict arg b, status, verb
  do nmx over self~serviceNames(b)
    s = pc~services~at(nmx~lower)
    if s == .nil then do; self~cmdErr(b, "Cannot find any service with service name '" || nmx || "'."); iterate; end
    if \self~mayChange("service", self~str(s~get("Name"))) then do
      what = "started"; if verb \== "start" then what = "stopped"
      self~cmdErr(b, "Service '" || self~str(s~get("DisplayName")) "(" || self~str(s~get("Name")) || ")' cannot be" what "due to the following error: Cannot open '" || self~str(s~get("Name")) || "' service on computer '.'."); iterate
    end
    /* Windows does not start a service that is disabled */
    if status == "Running", self~str(s~get("StartType")) == "Disabled" then do
      self~cmdErr(b, "Service '" || self~str(s~get("DisplayName")) "(" || self~str(s~get("Name")) || ")' cannot be started due to the following error: Cannot start service '" || self~str(s~get("Name")) || "' on computer '.'."); iterate
    end
    s~set("Status", status)
    pc~effect(verb s~get("Name"))
    /* a machine on a network is told, so that the port of the service closes and opens with it */
    if pc~net \== .nil then if pc~net~hasMethod("serviceChanged") then pc~net~serviceChanged(self~str(s~get("Name")), status)
  end
  return .array~new

/* Set-Service -Name N [-StartupType Automatic|Manual|Disabled] [-Status Running|Stopped] */
::method CMD_SET_SERVICE
  expose pc
  use strict arg b
  type = b["named"]~at("startuptype"); status = b["named"]~at("status")
  if type \== .nil then do
    k = wordpos(self~str(type)~lower, "automatic manual disabled")
    if k = 0 then self~nm("Set-Service -StartupType" self~str(type))
    type = word("Automatic Manual Disabled", k)
  end
  if status \== .nil then do
    k = wordpos(self~str(status)~lower, "running stopped")
    if k = 0 then self~nm("Set-Service -Status" self~str(status))
    status = word("Running Stopped", k)
  end
  do nmx over self~serviceNames(b)
    s = pc~services~at(nmx~lower)
    if s == .nil then do; self~cmdErr(b, "Service" nmx "was not found on computer '.'."); iterate; end
    if type \== .nil, \self~mayChange("service", self~str(s~get("Name"))) then do
      self~cmdErr(b, "Service '" || self~str(s~get("DisplayName")) "(" || self~str(s~get("Name")) || ")' cannot be configured due to the following error: Access is denied."); return .array~new
    end
    if type \== .nil then do; s~set("StartType", type); pc~effect("starttype" s~get("Name") type); end
  end
  if status == .nil then return .array~new
  if status == "Running" then return self~serviceSet(b, "Running", "start")
  return self~serviceSet(b, "Stopped", "stop")

::method CMD_START_SERVICE
  use strict arg b
  return self~serviceSet(b, "Running", "start")
::method CMD_STOP_SERVICE
  use strict arg b
  return self~serviceSet(b, "Stopped", "stop")
::method CMD_RESTART_SERVICE
  use strict arg b
  return self~serviceSet(b, "Running", "restart")

/* Start-Process FILE [-ArgumentList a, b] [-Wait] [-NoNewWindow] [-PassThru] [-WorkingDirectory d] [-RedirectStandardOutput f]
   The file is a program for the program door of the machine. It runs to its end at once: a program that goes on while the
   shell goes on is not modelled, so -Wait changes nothing. Without -NoNewWindow the program has a window of its own, and what
   it writes is not seen here. $LASTEXITCODE is not touched, as in PowerShell; -PassThru gives a process with ExitCode. */
::method CMD_START_PROCESS
  expose pc scopes lastOk failed err out
  use strict arg b
  v = self~p(b, "filepath", 1)
  if v == .nil then self~perr("Start-Process: Cannot validate argument on parameter 'FilePath'. The argument is null or empty. Provide an argument that is not null or empty, and then try the command again.")
  name = self~str(v)
  do k over .array~of("verb", "credential", "redirectstandardinput", "redirectstandarderror")
    if b["named"]~hasIndex(k) then self~nm("Start-Process -" || k)
  end
  was = pc~cwd
  wd = b["named"]~at("workingdirectory")
  if wd \== .nil then do
    wd = pc~norm(self~str(wd)); n = pc~node(wd)
    if n == .nil then self~perr("Start-Process: Cannot validate argument on parameter 'WorkingDirectory'. The directory" wd "does not exist.")
    if n["type"] \== "d" then self~perr("Start-Process: Cannot validate argument on parameter 'WorkingDirectory'. The directory" wd "does not exist.")
  end
  else wd = pc~cwd
  /* the file: a path from the working directory, or a name in PATH */
  full = ""
  if name~pos("\") > 0 | name~pos("/") > 0 | name~pos(":") > 0 then do
    pc~cwd = wd; full = pc~norm(name); pc~cwd = was
    n = pc~node(full); if n == .nil then full = ""; else if n["type"] == "d" then full = ""
  end
  else do
    pc~cwd = wd; here = pc~norm(".\" || name); pc~cwd = was
    n = pc~node(here)
    if n \== .nil then if n["type"] \== "d" then full = here
    if full == "" then full = self~findInPath(name~lower)
  end
  if full == "" then do
    exe = name~lower; if exe~right(4) == ".exe" then exe = exe~left(exe~length - 4)
    if self~nativeFor(exe) \== .nil then self~nm("Start-Process of" name "(a tool of this machine that is no file)")
    if wordpos(exe, self~knownPrograms) > 0 then self~nm("Start-Process of the program" name)
    if pc~dialect == "ps51" then self~cmdErr(b, "This command cannot be run due to the error: The system cannot find the file specified.")
    else self~cmdErr(b, "This command cannot be run due to the error: An error occurred trying to start process '" || name || "' with working directory '" || wd || "'. The system cannot find the file specified.")
    return .array~new
  end
  node = pc~node(full)
  info = .WinProgramDoor~kindOf(node["data"], full)
  if info["kind"] \== "pe" then self~nm("Start-Process of" full "(Windows opens it with the program that it keeps for such a file)")
  words = .array~new
  al = b["named"]~at("argumentlist"); if al == .nil, b["pos"]~items >= 2 then al = b["pos"][2]
  if al \== .nil then do x over self~enum(al)
    /* Start-Process joins the list with blanks and the program splits the line again: a word with a blank in it is two words */
    do w over self~str(x)~space(1)~makeArray(" "); if w \== "" then words~append(w); end
  end
  door = pc~programs; if door == .nil then door = .WinProgramDoor~standard~new
  keepCode = scopes[1]~at("lastexitcode"); keepOk = lastOk; keepFailed = failed; mark = err~length
  scopes[1]~remove("lastexitcode")
  pc~cwd = wd; self~stdin = .nil
  signal on syntax name back
  got = door~run(self, full, node, words)
  pc~cwd = was
  code = scopes[1]~at("lastexitcode"); if code == .nil then code = .PsN~new(0)
  said = err~substr(mark + 1); err~delete(mark + 1)
  if keepCode == .nil then scopes[1]~remove("lastexitcode"); else scopes[1]["lastexitcode"] = keepCode
  lastOk = keepOk; failed = keepFailed
  lines = .array~new
  do x over self~enum(got); lines~append(self~str(x)); end
  to = b["named"]~at("redirectstandardoutput")
  if to \== .nil then do
    if \self~mayChange("file", pc~norm(self~str(to))) then self~perr("Start-Process: Access to the path '" || pc~norm(self~str(to)) || "' is denied.")
    text = ""; do l over lines; text = text || l || "0d0a"x; end
    pc~file(pc~norm(self~str(to)), text)
  end
  else if self~has(b, "nonewwindow") then do
    /* in the window of this shell: straight to the screen, not down the pipeline */
    self~fmtFlush
    do l over lines; out~append(l || "0a"x); end
    if said \== "" then out~append(said)
  end
  if \self~has(b, "passthru") then return .array~new
  o = .PsObj~new("process")
  base = full~substr(full~lastPos("\") + 1); if base~lower~right(4) == ".exe" then base = base~left(base~length - 4)
  pid = 7000 + pc~procs~items * 4 + pc~effects~items
  o~set("ProcessName", base); o~set("Name", base); o~set("Id", .PsN~new(pid)); o~set("HasExited", .PsTrue); o~set("ExitCode", code); o~set("Path", full)
  return .array~of(o)
back:
  pc~cwd = was
  if keepCode == .nil then scopes[1]~remove("lastexitcode"); else scopes[1]["lastexitcode"] = keepCode
  lastOk = keepOk; failed = keepFailed
  raise propagate

/* Get-Command NAME: a function, a script file or a program file (by its path or through PATH). A cmdlet, an alias and a tool
   that is no file are known to be there, and their table is not modelled. */
::method CMD_GET_COMMAND
  expose pc funcs
  use strict arg b
  v = self~p(b, "name", 1)
  if v == .nil then self~nm("Get-Command without a name (the list of all commands)")
  if b["named"]~hasIndex("commandtype") | b["named"]~hasIndex("all") then self~nm("Get-Command -CommandType and -All")
  out = .array~new
  do x over self~enum(v)
    name = self~str(x); low = name~lower
    if name~verify("*?[", "M") > 0 then self~nm("Get-Command with a pattern")
    o = .PsObj~new("command")
    f = funcs~at(low)
    select
      when low~pos("\") = 0 & low~pos("/") = 0 & f \== .nil then do
        o~set("CommandType", "Function"); o~set("Name", f[2]); o~set("Version", ""); o~set("Source", "")
      end
      when low~pos("\") = 0 & low~pos("/") = 0 & (self~aliases~at(low) \== .nil | self~cmdlets~at(low) \== .nil | self~moduleFor(low) \== .nil) then
        self~nm("Get-Command of a cmdlet or an alias (" || name || " is there; its name as Windows writes it and its module are not kept)")
      otherwise do
        full = ""
        if low~pos("\") > 0 | low~pos("/") > 0 then do
          full = pc~norm(name); n = pc~node(full)
          if n == .nil then full = ""; else if n["type"] == "d" then full = ""
        end
        else full = self~findInPath(low)
        if full == "" then do
          exe = low; if exe~right(4) == ".exe" then exe = exe~left(exe~length - 4)
          if self~nativeFor(exe) \== .nil then self~nm("Get-Command of" name "(a tool of this machine that is no file)")
          if wordpos(low, self~knownCmdlets) > 0 then self~nm("Get-Command of the cmdlet" name)
          if wordpos(exe, self~knownPrograms) > 0 then self~nm("Get-Command of the program" name)
          self~cmdErr(b, "The term '" || name || "' is not recognized as a name of a cmdlet, function, script file, or executable program." || "0a"x || "Check the spelling of the name, or if a path was included, verify that the path is correct and try again.")
          iterate
        end
        base = full~substr(full~lastPos("\") + 1)
        if full~right(4)~lower == ".ps1" then o~set("CommandType", "ExternalScript"); else o~set("CommandType", "Application")
        o~set("Name", base); o~set("Version", ""); o~set("Source", full); o~set("Path", full)
        if o~get("CommandType") == "Application" then o~set("Version", "0.0.0.0")
      end
    end
    out~append(o)
  end
  return out

::method CMD_GET_PROCESS
  expose pc
  use strict arg b
  out = .array~new
  want = self~p(b, "name", 1)
  found = .false
  do p over pc~procs
    if want \== .nil then if \.ShellPath~match(self~str(want)~lower, p[1]~lower) then iterate
    o = .PsObj~new("process")
    o~set("ProcessName", p[1]); o~set("Name", p[1]); o~set("Id", .PsN~new(p[2]))
    out~append(o); found = .true
  end
  if want \== .nil, \found then self~cmdErr(b, 'Cannot find a process with the name "' || self~str(want) || '". Verify the process name and call the cmdlet again.')
  return out

::method CMD_STOP_PROCESS
  expose pc
  use strict arg b
  want = b["named"]~at("name"); id = self~p(b, "id", 1)
  if want == .nil, id == .nil, b["input"] \== .nil then do
    if b["input"]~items > 0 then id = b["input"][1]~get("Id")
  end
  keep = .array~new; hit = .false
  do p over pc~procs
    match = .false
    if want \== .nil then match = p[1]~caselessEquals(self~str(want))
    if id \== .nil then match = (p[2] = self~num(id)~v)
    if match then do; hit = .true; pc~effect("kill" p[1]); end
    else keep~append(p)
  end
  if \hit then self~cmdErr(b, "Cannot find a process with the given name or id.")
  pc~procs = keep
  return .array~new
