/* As400HostDatabase.cls - the database host server: SQL for IBM's own driver (jt400).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A connection is a job QZDASOINIT of its user, and each statement a RUNSQL of that job: rights, locks, journal and log are the usual ones. */
::requires "As400Host.cls"
::options digits 20

::class As400HostStatement public          /* one handle of the client */
::attribute text                           /* SQL, or "" */
::attribute columns                        /* .Array of As400SqlColumn, or .nil */
::attribute answer                         /* As400SqlAnswer, or .nil */
::attribute given                          /* .Array: the values for its markers */
::attribute next                           /* row that is fetched next */
::attribute more                           /* .Array of further answers: result sets of a CALL */
::method init
  self~text = ""; self~columns = .nil; self~answer = .nil; self~given = .array~new; self~next = 1; self~more = .array~new

::class As400DatabaseServer public subclass As400HostServer
::constant NAME "QZDASOINIT"
::constant SERVES "*DATABASE"
::constant JOBNAME "QZDASOINIT"
::constant WIREPORT 8471
::constant MOSTROWS 2000                   /* in one message */
::method init
  use strict arg system, authenticator, port = 8471
  self~init:super(system, authenticator, port)
::method admitted
  use strict arg p
  p~session = .As400SqlSession~new(p~job)
::method work
  use strict arg p, m
  t = m~template; if t~length < 20 then do; p~ending = "its request is too short"; return ""; end
  wanted = t~left(4)~c2d; reply = wanted >= 2147483648; handle = t~substr(15, 2)~c2d; f = m~function~c2x; a = .As400HostAnswer~new; h = p~statements[handle]
  if h == .nil then do; h = .As400HostStatement~new; p~statements[handle] = h; end
  signal on syntax name refused; m = m~unpacked
  select case f
    when "1F80", "1F81" then do; x = m~parameter("3824"); if x \== .nil then self~commitMode(p, x); a~add("3804", self~attributes(p)); end
    when "1D00", "1D03" then self~take(p, h, m)
    when "1D02" then ignore = p~statements~remove(handle)
    when "1D04", "1E00", "1E01", "1F01", "1810", "1811", "1813", "1818", "1819" then do; if f == "1E00" then p~markers[t~substr(17, 2)~c2d] = m~parameter("381E"); nop; end
    when "0000" then do; a~class = 7; a~code = -201; end                        /* are you there?  This is how it says yes */
    when "1F00" then do; e = p~last; if e == .nil then e = .array~of("00000", 0, ""); a~code = 0; self~message(p, a, e, wanted); end
    when "1800", "1803", "1801", "1802" then do; self~take(p, h, m); self~describe(p, h, a, wanted); end
    when "1805", "1806", "180D", "1804", "180E", "1812", "180C" then do; self~take(p, h, m); self~execute(p, h, m, a, wanted, f); end
    when "180B" then self~fetch(h, m, a)
    when "180A" then do; if h~more~items > 0 then do; h~answer = h~more[1]; h~more~delete(1); h~columns = h~answer~columns; h~next = 1; end; else h~answer = .nil; end
    when "1807" then p~session~commit
    when "1808" then p~session~rollback
    otherwise raise syntax 93.900 array(.As400Message~new("*ESCAPE", "SQL0084", "The function" f "of the client is not served here."))
  end
  if \reply then return ""; return a~bytes(m, wanted)
refused:
  e = as400SqlState(as400Caught(condition("O"))); signal off syntax; p~last = e; if \reply then return ""
  a = .As400HostAnswer~new; a~class = 1; a~code = e[2]; self~message(p, a, e, wanted); return a~bytes(m, wanted)
/* ---- what is asked ---- */
::method commitMode private                /* E8: each statement for itself */
  use strict arg p, x
  p~session~autoCommit = x~left(1) \== "D5"x
::method take private                      /* the statement and its values, as far as they are in this message */
  use strict arg p, h, m
  x = m~parameter("3831"); if x \== .nil then s = textOf(x~left(2), x~substr(7)); else do; x = m~parameter("3807"); if x == .nil then s = .nil; else s = textOf(x~left(2), x~substr(5)); end
  if s \== .nil then do; h~text = s~strip("T", "00"x)~strip; h~answer = .nil; h~columns = .nil; h~given = .array~new; end
::method describe private
  use strict arg p, h, a, wanted
  if h~text~word(1)~upper == "CALL" then nop; else h~columns = p~session~describe(h~text)
  if h~columns \== .nil then a~add("3812", formatOf(h~columns, .false)); else a~add("3812", "")
  if has(wanted, 9) then do; k = p~session~parameters(h~text); if k~items > 0 then a~add("3813", formatOf(k, .true)); else a~add("3813", ""); end
::method execute private
  use strict arg p, h, m, a, wanted, f
  if f == "1804" & h~text~word(1)~upper == "CALL" then do; if h~answer == .nil then call as400Escape "SQL0501", "The CALL gave no rows."; a~add("3812", formatOf(h~columns, .false)); return; end
  x = m~parameter("381F"); if x \== .nil then do; form = p~markers[m~template~substr(17, 2)~c2d]; if form == .nil then call as400Escape "SQL0313", "The values came without their description."; all = valuesOf(form, x); end; else all = .array~of(h~given)
  n = 0; s = p~session
  do v over all; r = s~execute(h~text, v); if \r~isQuery then n += max(0, r~updateCount); end
  a~changed = n; if \r~isQuery then return
  if h~text~word(1)~upper == "CALL" then do; a~results = 1; h~answer = r; h~columns = r~columns; h~next = 1; return; end      /* the client opens it with 1804 */
  h~answer = r; h~columns = r~columns; h~next = 1; a~add("3812", formatOf(h~columns, .false))
  if wordPos(f, "180E 1812 180C") > 0 then self~fetch(h, m, a)
::method fetch private
  use strict arg h, m, a
  if h~answer == .nil then call as400Escape "SQL0501", "The cursor is not open."
  n = 1; x = m~parameter("380C"); if x \== .nil then n = x~c2d; x = m~parameter("3834"); if x \== .nil then n = max(1, x~c2d % max(1, recordOf(h~columns)))
  o = m~parameter("380E"); r = h~answer~rows; if o \== .nil then do
    k = o~left(2)~c2d; at = 0; if o~length >= 6 then at = o~substr(3, 4)~c2d(4)
    select case k; when 0 then nop; when 1 then h~next = h~next - 1 - n; when 2 then h~next = 1; when 3 then h~next = max(1, r~items - n + 1); when 4 then do; h~next = 1; return; end; when 5 then do; h~next = r~items + 1; return; end; when 6 then h~next = max(1, h~next - 1); when 7 then h~next = h~next - 1 + at; when 8 then do; h~next = at; if at < 0 then h~next = r~items + 1 + at; end; otherwise nop; end
  end
  i = h~next; n = min(n, self~MOSTROWS); if i < 1 | i > r~items then do; h~next = min(r~items + 1, max(1, i)); a~class = 1; a~code = 100; a~state = "02000"; return; end
  last = min(r~items, i + n - 1); a~add("380E", rowsOf(h~columns, r, i, last)); h~next = last + 1
/* ---- what is answered ---- */
::method attributes private
  use strict arg p
  s = self~system; l = p~job~currentLibrary~name; j = p~job; v = self~VERSION"M01"
  b = ""; do x over .array~of(0, 1, 0, 5, 0, 1, 0, 0); b = b || x~d2c(2); end          /* date and time as ISO, a point, SQL names, ... */
  b = b || copies("00"x, 2) || "F0"x || 37~d2c(2) || 2924~d2c(2) || ebcdic("ENU" || "*HEX"~left(10) || copies(" ", 10) || "2924" || v~left(10) || s~name~left(18) || l~left(10) || j~name~left(10) || j~userName~left(10) || j~number~right(6, "0")) || l~length~d2c(2) || ebcdic(l)
  return 37~d2c(2) || b
::method message private
  use strict arg p, a, e, wanted
  a~state = e[1]; a~sqlcode = e[2]; a~text = e[3]
  parse value e[3] with id ":" .; if id~length \= 7 | id~pos(" ") > 0 then id = "SQL"abs(e[2])~right(4, "0")
  if has(wanted, 2) then a~add("3801", 37~d2c(2) || ebcdic(id))
  t = e[3]; if t~abbrev(id": ") then t = t~substr(id~length + 3)
  if has(wanted, 3) then a~add("3802", 13488~d2c(2) || (t~length)~d2c(2) || toWide(t))
  if has(wanted, 4) then a~add("3803", 13488~d2c(2) || "0000"x || toWide("More is in the log of the job" p~job~string"."))

::class As400HostAnswer public
::attribute class                          /* 0 good, 1 of SQL, 2 of the server */
::attribute code
::attribute sqlcode
::attribute state
::attribute text
::attribute changed
::attribute results                        /* result sets of a CALL */
::method init
  expose parts
  parts = .array~new; self~class = 0; self~code = 0; self~sqlcode = .nil; self~state = "00000"; self~text = ""; self~changed = 0; self~results = 0
::method add
  expose parts
  use strict arg cp, data
  parts~append(lp(cp, data))
::method bytes
  expose parts
  use strict arg m, wanted
  c = self~sqlcode; if c == .nil then c = self~code
  body = "00000000"x || "00000000"x || m~template~substr(9, 2) || m~function || "0000"x || self~class~d2c(2) || self~code~d2c(4) || parts~makeString("L", "")
  if has(wanted, 7) then body = body || lp("3807", ebcdic("SQLCA   ") || 136~d2c(4) || c~d2c(4) || (min(70, self~text~length))~d2c(2) || ebcdic(self~text~left(70)) || ebcdic("ALCHEMY4") || 0~d2c(4) || self~results~d2c(4) || self~changed~d2c(4) || 0~d2c(4) || 0~d2c(4) || 0~d2c(4) || ebcdic(copies(" ", 11)) || ebcdic(self~state))
  return m~reply("2800", body, "00"x, 20)

/* ---- small things ---- */
::routine has                              /* bit n, from 1 at the left, of the 32 */
  use strict arg wanted, n
  return wanted % 2 ** (32 - n) // 2 = 1
::routine textOf
  use strict arg ccsid, b
  select case ccsid~c2d; when 13488, 1200, 61952 then return fromWide(b); when 1208 then return b; otherwise return ascii(b); end
::routine typeOf                           /* column -> .Array: SQL type (it may be null), bytes in a row, CCSID */
  use strict arg c
  select case c~typeName
    when "CHAR" then return .array~of(453, c~length, 1208)
    when "VARCHAR" then return .array~of(449, min(32740, c~length * (1 + 3 * (c~length < 8000))) + 2, 1208)      /* a letter has up to 4 bytes */
    when "TIMESTAMP" then return .array~of(393, 26, 37)
    when "DECIMAL" then return .array~of(485, c~length % 2 + 1, 0)
    when "NUMERIC" then return .array~of(489, c~length, 0)
    when "SMALLINT" then return .array~of(501, 2, 0)
    when "BIGINT" then return .array~of(493, 8, 0)
    otherwise return .array~of(497, 4, 0)
  end
::routine recordOf
  use strict arg columns
  n = 0; do c over columns; n += typeOf(c)[2] + 2; end; return n
::routine formatOf                         /* the description of columns, or of markers */
  use strict arg columns, markers
  n = columns~items; size = 0; fixed = ""; names = ""; i = 0
  do c over columns
    i += 1; t = typeOf(c); if markers & t[1] = 453 then t = .array~of(449, c~length * 4 + 2, 1208); size += t[2]; l = ebcdic(c~label(i)); name = (l~length + 8)~d2c(4) || "3840"x || 37~d2c(2) || l; at = (n - i + 1) * 48 + names~length
    precision = c~length; scale = c~decimals; if t[1] = 497 then precision = 10; if t[3] \= 0 then do; precision = 0; scale = 0; end
    fixed = fixed || 48~d2c(2) || t[1]~d2c(2) || t[2]~d2c(4) || scale~d2c(2) || precision~d2c(2) || t[3]~d2c(2) || word("00 F0", 1 + markers)~x2c || copies("00"x, 17) || at~d2c(4) || name~length~d2c(4) || copies("00"x, 8); names = names || name
  end
  return "00000001"x || n~d2c(4) || "05050000"x || size~d2c(4) || fixed || names
::routine rowsOf                           /* rows from .. to as data */
  use strict arg columns, rows, first, final
  numeric digits 70; types = .array~new; size = 0; do c over columns; t = typeOf(c); types~append(t); size += t[2]; end
  nulls = .MutableBuffer~new; data = .MutableBuffer~new("", (final - first + 1) * size)
  do i = first to final
    r = rows[i]; k = 0
    do c over columns
      k += 1; v = r[k]; t = types[k]; if v == .nil then do; nulls~append("FFFF"x); data~append(copies("00"x, t[2])); iterate; end
      nulls~append("0000"x)
      select case t[1]
        when 449 then do; v = v~left(min(v~length, t[2] - 2)); data~append(v~length~d2c(2), v, copies("00"x, t[2] - 2 - v~length)); end
        when 453 then data~append(v~left(t[2]))
        when 393 then data~append(ebcdic(v~left(26)))
        when 485 then data~append(packed(v, c~length, c~decimals))
        when 489 then data~append(zoned(v, c~length, c~decimals))
        otherwise data~append(trunc(v)~d2c(t[2]))
      end
    end
  end
  return "00000001"x || (final - first + 1)~d2c(4) || columns~items~d2c(2) || 2~d2c(2) || "00000000"x || size~d2c(4) || nulls~string || data~string
::routine packed
  use strict arg v, digits, decimals
  numeric digits 70; if \v~datatype("N") then v = 0; s = "F"; if v < 0 then s = "D"; n = format(abs(v) * 10 ** decimals, , 0)~strip; n = n~right(max(digits, n~length), "0")~right(digits + (digits // 2 = 0), "0"); return (n || s)~x2c
::routine zoned
  use strict arg v, digits, decimals
  numeric digits 70; if \v~datatype("N") then v = 0; n = format(abs(v) * 10 ** decimals, , 0)~strip~right(digits, "0"); h = ""; do d over n~makeArray(""); h = h || "F"d; end; if v < 0 then h = h~overlay("D", h~length - 1); return h~x2c
::routine valuesOf                         /* the values of the client, for each time that the statement runs -> .Array of .Array */
  use strict arg form, x
  numeric digits 70; n = form~substr(5, 4)~c2d; rows = x~substr(5, 4)~c2d; w = x~substr(11, 2)~c2d; size = x~substr(17, 4)~c2d; nulls = 21; data = 21 + rows * n * w; out = .array~new
  if n > form~length % 48 then call as400Escape "SQL0084", "The description has fewer fields than it says."
  if rows > 1 & size + n * w = 0 | 20 + rows * (n * w + size) > x~length then call as400Escape "SQL0084", "The values are fewer than the" rows "rows that they claim."       /* believed, it would fill the memory */
  do r = 0 to rows - 1
    v = .array~new(n); at = data + r * size
    do i = 0 to n - 1
      f = 17 + i * 64; type = form~substr(f + 2, 2)~c2d % 2 * 2; long = form~substr(f + 4, 4)~c2d; scale = form~substr(f + 8, 2)~c2d; ccsid = form~substr(f + 12, 2); from = at; at += long
      ind = 0; if w > 0 then ind = x~substr(nulls + (r * n + i) * w, w)~c2d(w); if ind < 0 then do; v[i + 1] = .nil; iterate; end
      if from + long - 1 > x~length then call as400Escape "SQL0084", "A value is longer than its row."
      b = x~substr(from, long); k = 0; if wordPos(type, "448 456") > 0 then k = b~left(2)~c2d; if wordPos(type, "464 472") > 0 then k = b~left(2)~c2d * 2; if k > max(0, long - 2) then call as400Escape "SQL0084", "A value is longer than its field."
      select case type
        when 448, 456 then t = textOf(ccsid, b~substr(3, b~left(2)~c2d))
        when 464, 472 then t = fromWide(b~substr(3, b~left(2)~c2d * 2))
        when 452 then t = textOf(ccsid, b)~strip("T")
        when 468 then t = fromWide(b)~strip("T")
        when 484 then do; h = b~c2x; t = h~left(h~length - 1) + 0; if wordPos(h~right(1), "D B") > 0 then t = -t; t = .As400SqlNumber~new(plain(t / 10 ** scale)); end
        when 488 then do; h = b~c2x; t = ""; do k = 2 to h~length by 2; t = t || h~subChar(k); end; t = t + 0; if h~substr(h~length - 1, 1) == "D" then t = -t; t = .As400SqlNumber~new(plain(t / 10 ** scale)); end
        when 492, 496, 500 then do; t = b~c2d(long); if scale > 0 then t = plain(t / 10 ** scale); t = .As400SqlNumber~new(t); end
        when 384, 388, 392 then t = ascii(b)~strip("T")
        otherwise call as400Escape "SQL0084", "A value of SQL type" type "is not taken here."
      end
      v[i + 1] = t
    end
    out~append(v)
  end
  return out
::routine plain                            /* never with an exponent */
  use strict arg n
  numeric digits 70; numeric form; return format(n, , , 0)
