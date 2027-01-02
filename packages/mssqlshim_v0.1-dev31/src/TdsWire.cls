/* TdsWire.cls - the bytes of TDS, the protocol of Microsoft SQL Server (TDS 7.4), for a server and a client.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.
 * Written from Microsoft's open specification [MS-TDS].  No code of Microsoft or of any driver was read. */
::requires "TSqlText.cls"
::requires "TSqlFunctions.cls"

::class TdsWire public

/* ---- numbers ---- */
::method le class                                        /* n as so many bytes, lowest first; negative numbers in two's complement */
  use arg n, bytes
  numeric digits 40
  if n < 0 then n = 256 ** bytes + n
  out = ""
  do bytes
    out ||= d2c(n // 256)
    n = n % 256
  end
  return out

::method unsigned class
  use arg bytes
  numeric digits 40
  n = 0
  do i = bytes~length to 1 by -1
    n = n * 256 + bytes~subChar(i)~c2d
  end
  return n

::method signed class
  use arg bytes
  numeric digits 40
  n = self~unsigned(bytes)
  if bytes~length > 0 then if bytes~subChar(bytes~length)~c2d >= 128 then n = n - 256 ** bytes~length
  return n

/* ---- texts: UTF-8 here, UTF-16 (lowest byte first) on the wire ---- */
::method utf16 class
  use arg text
  out = .MutableBuffer~new
  n = text~length
  i = 1
  do while i <= n
    b = text~subChar(i)~c2d
    select
      when b < 128 then do; cp = b; i += 1; end
      when b >= 192 & b < 224 & i + 1 <= n then do; cp = (b - 192) * 64 + (text~subChar(i + 1)~c2d // 64); i += 2; end
      when b >= 224 & b < 240 & i + 2 <= n then do; cp = (b - 224) * 4096 + (text~subChar(i + 1)~c2d // 64) * 64 + (text~subChar(i + 2)~c2d // 64); i += 3; end
      when b >= 240 & i + 3 <= n then do; cp = (b - 240) * 262144 + (text~subChar(i + 1)~c2d // 64) * 4096 + (text~subChar(i + 2)~c2d // 64) * 64 + (text~subChar(i + 3)~c2d // 64); i += 4; end
      otherwise cp = b; i += 1                            /* no UTF-8: the byte as a character */
    end
    if cp < 65536 then out~append(d2c(cp // 256) || d2c(cp % 256))
    else do
      cp -= 65536
      hi = 55296 + cp % 1024; lo = 56320 + cp // 1024
      out~append(d2c(hi // 256) || d2c(hi % 256) || d2c(lo // 256) || d2c(lo % 256))
    end
  end
  return out~string

::method utf8 class
  use arg bytes
  out = .MutableBuffer~new
  n = bytes~length
  i = 1
  do while i + 1 <= n
    cp = bytes~subChar(i)~c2d + bytes~subChar(i + 1)~c2d * 256
    i += 2
    if cp >= 55296 & cp < 56320 & i + 1 <= n then do
      lo = bytes~subChar(i)~c2d + bytes~subChar(i + 1)~c2d * 256
      i += 2
      cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
    end
    select
      when cp < 128 then out~append(d2c(cp))
      when cp < 2048 then out~append(d2c(192 + cp % 64) || d2c(128 + cp // 64))
      when cp < 65536 then out~append(d2c(224 + cp % 4096) || d2c(128 + cp % 64 // 64) || d2c(128 + cp // 64))
      otherwise out~append(d2c(240 + cp % 262144) || d2c(128 + cp % 4096 // 64) || d2c(128 + cp % 64 // 64) || d2c(128 + cp // 64))
    end
  end
  return out~string

/* Windows-1252, the one-byte code of a VARCHAR under SQL Server's usual collation.  A character it has not is a ?. */
::method ansiTable class
  expose table back
  if table == "TABLE" then do
    table = .directory~new; back = .directory~new
    pairs = "20AC 80 201A 82 0192 83 201E 84 2026 85 2020 86 2021 87 02C6 88 2030 89 0160 8A 2039 8B 0152 8C 017D 8E 2018 91 2019 92 201C 93 201D 94 2022 95 2013 96 2014 97 02DC 98 2122 99 0161 9A 203A 9B 0153 9C 017E 9E 0178 9F"
    do i = 1 to pairs~words by 2
      table[pairs~word(i)~x2d] = pairs~word(i + 1)~x2c
      back[pairs~word(i + 1)~x2d] = pairs~word(i)~x2d
    end
  end
  use arg which
  if which == "BACK" then return back
  return table

::method ansi class
  use arg text
  if verify(text, xrange("00"x, "7F"x)) = 0 then return text
  t = self~ansiTable("TO")
  u = self~utf16(text)
  out = .MutableBuffer~new
  do i = 1 to u~length by 2
    cp = u~subChar(i)~c2d + u~subChar(i + 1)~c2d * 256
    if cp < 128 | (cp >= 160 & cp < 256) then out~append(d2c(cp))
    else if t~hasIndex(cp) then out~append(t[cp])
    else out~append("?")
  end
  return out~string

::method fromAnsi class
  use arg bytes
  if verify(bytes, xrange("00"x, "7F"x)) = 0 then return bytes
  b = self~ansiTable("BACK")
  u = .MutableBuffer~new
  do i = 1 to bytes~length
    cp = bytes~subChar(i)~c2d
    if b~hasIndex(cp) then cp = b[cp]
    u~append(d2c(cp // 256) || d2c(cp % 256))
  end
  return self~utf8(u~string)

::method bVarchar class                                  /* one byte: characters; then the text */
  use arg text
  u = self~utf16(text)
  return d2c(u~length % 2) || u
::method usVarchar class                                 /* two bytes: characters; then the text */
  use arg text
  u = self~utf16(text)
  return self~le(u~length % 2, 2) || u

/* ---- one message as packets ---- */
::method packets class
  use arg type, data, size = 4096
  out = .MutableBuffer~new
  body = size - 8
  n = 1
  if data~length = 0 then return d2c(type) || "01"~x2c || d2c(0) || d2c(8) || "00000100"~x2c
  do i = 1 to data~length by body
    piece = data~substr(i, min(body, data~length - i + 1))
    last = "00"~x2c
    if i + body > data~length then last = "01"~x2c
    len = piece~length + 8
    out~append(d2c(type) || last || d2c(len % 256) || d2c(len // 256) || "0000"~x2c || d2c(n // 256) || "00"~x2c || piece)
    n += 1
  end
  return out~string

/* ---- the types of a result ---- */
::method collation class
  return "0904D00034"~x2c                                /* Latin1_General_CI_AS, as a new SQL Server has it */

/* The types that SQL Server sends in a fixed form, without a length byte, for a column that cannot be NULL.
   Microsoft's own client takes the fixed form by itself when the column says NOT NULL, whatever type byte came;
   so the fixed form must be sent then (found with a real .NET client by lane rexxmas-dotnet, REQ-00017501). */
::method hasFixed class
  use arg type
  return wordPos(type, "INT BIGINT SMALLINT TINYINT BIT FLOAT DATETIME MONEY") > 0

/* TYPE_INFO for a column of a result (a TSqlLabel).  fixed: the column cannot be NULL and its type has a fixed form. */
::method typeInfo class
  use arg l, fixed = .false
  if fixed then select
    when l~type == "INT" then return "38"~x2c
    when l~type == "BIGINT" then return "7F"~x2c
    when l~type == "SMALLINT" then return "34"~x2c
    when l~type == "TINYINT" then return "30"~x2c
    when l~type == "BIT" then return "32"~x2c
    when l~type == "FLOAT" then return "3E"~x2c
    when l~type == "MONEY" then if l~precision = 10 then return "7A"~x2c; else return "3C"~x2c
    otherwise return "3D"~x2c
  end
  select
    when l~type == "INT" then return "2604"~x2c
    when l~type == "BIGINT" then return "2608"~x2c
    when l~type == "SMALLINT" then return "2602"~x2c
    when l~type == "TINYINT" then return "2601"~x2c
    when l~type == "BIT" then return "6801"~x2c
    when l~type == "MONEY" then if l~precision = 10 then return "6E04"~x2c; else return "6E08"~x2c     /* precision 10 is SMALLMONEY */
    when l~type == "DECIMAL" then do
      p = l~precision; if p < 1 | p > 38 then p = 38
      return "6C"~x2c || d2c(self~numericBytes(p) + 1) || d2c(p) || d2c(l~scale)
    end
    when l~type == "FLOAT" then return "6D08"~x2c
    when l~type == "DATETIME" then return "6F08"~x2c
    when l~type == "DATETIME2" then return "2A07"~x2c
    when l~type == "DATE" then return "28"~x2c
    when l~type == "TIME" then return "2907"~x2c
    when l~type == "UNIQUEIDENTIFIER" then return "2410"~x2c
    when l~type == "VARCHAR" | l~type == "CHAR" then do   /* one byte for a character, in Windows-1252 */
      code = "A7"; if l~type == "CHAR" then code = "AF"
      if l~length = -1 | l~length > 8000 then return "A7FFFF"~x2c || self~collation
      n = l~length; if n < 1 then n = 8000
      return x2c(code) || self~le(n, 2) || self~collation
    end
    otherwise do
      code = "E7"; if l~type == "NCHAR" then code = "EF"
      if l~length = -1 | l~length > 4000 then return "E7FFFF"~x2c || self~collation
      n = l~length; if n < 1 then n = 4000
      return x2c(code) || self~le(n * 2, 2) || self~collation
    end
  end

::method numericBytes class
  use arg precision
  if precision <= 9 then return 4
  if precision <= 19 then return 8
  if precision <= 28 then return 12
  return 16

/* One value of a row, as its column's type wants it.  fixed: as typeInfo. */
::method value class
  use arg l, v, fixed = .false
  numeric digits 40
  if fixed then do
    whole = self~value(l, v, .false)
    return whole~substr(2)                               /* the same bytes without the length byte */
  end
  select
    when wordPos(l~type, "INT BIGINT SMALLINT TINYINT BIT") > 0 then do
      if v == .nil then return "00"~x2c
      size = 4
      if l~type == "BIGINT" then size = 8; else if l~type == "SMALLINT" then size = 2; else if l~type == "TINYINT" | l~type == "BIT" then size = 1
      if \datatype(v, "N") then v = 0
      return d2c(size) || self~le(trunc(v), size)
    end
    when l~type == "MONEY" then do                       /* ten-thousandths; of eight bytes the higher four come first (v0.1-dev16) */
      if v == .nil then return "00"~x2c
      if \datatype(v, "N") then v = 0
      whole = trunc(v * 10000)
      if l~precision = 10 then return "04"~x2c || self~le(whole, 4)
      b = self~le(whole, 8)
      return "08"~x2c || b~substr(5, 4) || b~left(4)
    end
    when l~type == "DECIMAL" then do
      if v == .nil then return "00"~x2c
      p = l~precision; if p < 1 | p > 38 then p = 38
      bytes = self~numericBytes(p)
      if \datatype(v, "N") then v = 0
      whole = trunc(abs(v) * 10 ** l~scale)
      positive = "01"~x2c; if v < 0 then positive = "00"~x2c
      return d2c(bytes + 1) || positive || self~le(whole, bytes)
    end
    when l~type == "FLOAT" then do
      if v == .nil then return "00"~x2c
      return "08"~x2c || self~double(v)
    end
    when l~type == "DATETIME" then do
      if v == .nil then return "00"~x2c
      m = .TSqlFunctions~moment(v, "DATETIME2")
      days = self~dayNumber(m) - 693595
      ticks = (m~substr(12, 2) * 3600 + m~substr(15, 2) * 60 + m~substr(18, 2)) * 300 + format(("0." || m~substr(21, 7)) * 300, , 0)
      return "08"~x2c || self~le(days, 4) || self~le(ticks, 4)
    end
    when l~type == "DATETIME2" then do
      if v == .nil then return "00"~x2c
      m = .TSqlFunctions~moment(v, "DATETIME2")
      return "08"~x2c || self~le(self~hundredNanos(m), 5) || self~le(self~dayNumber(m), 3)
    end
    when l~type == "DATE" then do
      if v == .nil then return "00"~x2c
      return "03"~x2c || self~le(self~dayNumber(.TSqlFunctions~moment(v, "DATETIME2")), 3)
    end
    when l~type == "TIME" then do
      if v == .nil then return "00"~x2c
      return "05"~x2c || self~le(self~hundredNanos(.TSqlFunctions~moment("1900-01-01" v, "DATETIME2")), 5)
    end
    when l~type == "UNIQUEIDENTIFIER" then do
      if v == .nil then return "00"~x2c
      h = v~changeStr("-", "")~strip
      if h~length \= 32 | \datatype(h, "X") then h = "0"~copies(32)
      return "10"~x2c || x2c(h~substr(7, 2) || h~substr(5, 2) || h~substr(3, 2) || h~substr(1, 2) || h~substr(11, 2) || h~substr(9, 2) || h~substr(15, 2) || h~substr(13, 2) || h~substr(17))
    end
    when l~type == "VARCHAR" | l~type == "CHAR" then do
      plp = l~length = -1 | l~length > 8000
      if v == .nil then do
        if plp then return "FFFFFFFFFFFFFFFF"~x2c
        return "FFFF"~x2c
      end
      u = self~ansi(v)
      if plp then do
        if u~length = 0 then return self~le(0, 8) || self~le(0, 4)
        return self~le(u~length, 8) || self~le(u~length, 4) || u || self~le(0, 4)
      end
      if u~length > 8000 then u = u~left(8000)
      return self~le(u~length, 2) || u
    end
    otherwise do
      plp = l~length = -1 | l~length > 4000
      if v == .nil then do
        if plp then return "FFFFFFFFFFFFFFFF"~x2c
        return "FFFF"~x2c
      end
      u = self~utf16(v)
      if plp then do
        if u~length = 0 then return self~le(0, 8) || self~le(0, 4)
        return self~le(u~length, 8) || self~le(u~length, 4) || u || self~le(0, 4)
      end
      if u~length > 8000 then u = u~left(8000)
      return self~le(u~length, 2) || u
    end
  end

::method dayNumber class                                 /* days since 1 January 0001 */
  use arg m
  return .DateTime~new(m~left(4) + 0, m~substr(6, 2) + 0, m~substr(9, 2) + 0)~baseDate
::method hundredNanos class
  use arg m
  numeric digits 40
  return (m~substr(12, 2) * 3600 + m~substr(15, 2) * 60 + m~substr(18, 2)) * 10000000 + m~substr(21, 7)
::method dateOf class
  use arg days
  return .DateTime~fromBaseDate(days)~isoDate~left(10)
::method timeOf class
  use arg units, scale
  numeric digits 40
  units = units * 10 ** (7 - scale)
  s = units % 10000000
  return right(s % 3600, 2, 0) || ":" || right(s // 3600 % 60, 2, 0) || ":" || right(s // 60, 2, 0) || "." || right(units // 10000000, 7, 0)

/* ---- a double: eight bytes, lowest first ---- */
::method double class
  use arg v
  numeric digits 60
  if v = 0 then return "0000000000000000"~x2c
  sign = 0
  if v < 0 then do; sign = 1; v = abs(v); end
  e = 0
  do while v >= 2; v = v / 2; e += 1; end
  do while v < 1; v = v * 2; e -= 1; end
  mantissa = format((v - 1) * 2 ** 52, , 0)
  if mantissa >= 2 ** 52 then do; mantissa = 0; e += 1; end
  bits = sign * 2 ** 63 + (e + 1023) * 2 ** 52 + mantissa
  return self~le(bits, 8)

::method fromDouble class
  use arg bytes
  numeric digits 60
  bits = self~unsigned(bytes)
  if bits = 0 then return 0
  sign = bits % 2 ** 63
  e = bits % 2 ** 52 // 2048
  mantissa = bits // 2 ** 52
  if e = 0 then v = mantissa / 2 ** 52 * 2 ** (-1022)
  else do
    v = 1 + mantissa / 2 ** 52
    if e >= 1023 then v = v * 2 ** (e - 1023)
    else v = v / 2 ** (1023 - e)
  end
  numeric digits 15
  v = v + 0
  if sign = 1 then v = 0 - v
  numeric digits 40
  if v~pos("E") > 0 then v = format(v, , , 0)             /* no exponent */
  v = v~strip
  if v~pos(".") > 0 then v = v~strip("T", "0")~strip("T", ".")
  return v

::method fromFloat class                                 /* four bytes */
  use arg bytes
  numeric digits 60
  bits = self~unsigned(bytes)
  if bits = 0 then return 0
  sign = bits % 2 ** 31
  e = bits % 2 ** 23 // 256
  mantissa = bits // 2 ** 23
  v = 1 + mantissa / 2 ** 23
  if e >= 127 then v = v * 2 ** (e - 127)
  else v = v / 2 ** (127 - e)
  numeric digits 7
  v = v + 0
  if sign = 1 then v = 0 - v
  numeric digits 40
  if v~pos("E") > 0 then v = format(v, , , 0)
  v = v~strip
  if v~pos(".") > 0 then v = v~strip("T", "0")~strip("T", ".")
  return v

/* ---- a reader over the bytes of one message ---- */
::class TdsReader public
::attribute at
::method init
  expose data at
  use arg data, at = 1
::method more
  expose data at
  return at <= data~length
::method bytes
  expose data at
  use arg n
  if at + n - 1 > data~length then raise syntax 93.900 array("TDS: the message ends before its end")
  piece = data~substr(at, n)
  at += n
  return piece
::method byte
  return self~bytes(1)~c2d
::method number
  use arg n
  return .TdsWire~unsigned(self~bytes(n))
::method integer
  use arg n
  return .TdsWire~signed(self~bytes(n))
::method bVarchar
  n = self~byte
  return .TdsWire~utf8(self~bytes(n * 2))
::method usVarchar
  n = self~number(2)
  return .TdsWire~utf8(self~bytes(n * 2))
::method rest
  expose data at
  piece = data~substr(at)
  at = data~length + 1
  return piece

/* The type of a parameter or of a column, read from the wire: a Directory with type (a T-SQL name), and what the type needs. */
::method typeInfo
  t = .directory~new
  code = self~byte
  t~code = code
  t~length = 0; t~precision = 0; t~scale = 0; t~plp = .false; t~fixed = 0; t~long = .false
  select
    when code = 38 then do; n = self~byte; t~type = "INT"; if n = 8 then t~type = "BIGINT"; else if n = 2 then t~type = "SMALLINT"; else if n = 1 then t~type = "TINYINT"; end
    when code = 104 then do; self~byte; t~type = "BIT"; end
    when code = 108 | code = 106 then do; self~byte; t~precision = self~byte; t~scale = self~byte; t~type = "DECIMAL"; end
    when code = 109 then do; t~length = self~byte; t~type = "FLOAT"; end
    when code = 110 then do; t~length = self~byte; t~type = "MONEY"; end
    when code = 111 then do; t~length = self~byte; t~type = "DATETIME"; end
    when code = 42 then do; t~scale = self~byte; t~type = "DATETIME2"; end
    when code = 43 then do; t~scale = self~byte; t~type = "DATETIMEOFFSET"; end
    when code = 41 then do; t~scale = self~byte; t~type = "TIME"; end
    when code = 40 then t~type = "DATE"
    when code = 36 then do; self~byte; t~type = "UNIQUEIDENTIFIER"; end
    when code = 231 | code = 239 then do; n = self~number(2); self~bytes(5); t~type = "NVARCHAR"; t~plp = (n = 65535); t~length = n % 2; if t~plp then t~length = -1; end
    when code = 167 | code = 175 then do; n = self~number(2); self~bytes(5); t~type = "VARCHAR"; t~plp = (n = 65535); t~length = n; if t~plp then t~length = -1; end
    /* TEXT and NTEXT, as SqlDbType.Text sends them (v0.1-dev15): four bytes of length, 0xFFFFFFFF for NULL */
    when code = 35 | code = 99 then do; self~bytes(4); self~bytes(5); t~type = "VARCHAR"; if code = 99 then t~type = "NVARCHAR"; t~length = -1; t~long = .true; end
    when code = 34 then do; self~bytes(4); t~type = "VARBINARY"; t~long = .true; end
    when code = 165 | code = 173 then do; n = self~number(2); t~type = "VARBINARY"; t~plp = (n = 65535); end
    when code = 48 then do; t~type = "TINYINT"; t~fixed = 1; end
    when code = 50 then do; t~type = "BIT"; t~fixed = 1; end
    when code = 52 then do; t~type = "SMALLINT"; t~fixed = 2; end
    when code = 56 then do; t~type = "INT"; t~fixed = 4; end
    when code = 127 then do; t~type = "BIGINT"; t~fixed = 8; end
    when code = 62 then do; t~type = "FLOAT"; t~fixed = 8; end
    when code = 59 then do; t~type = "FLOAT"; t~fixed = 4; end
    when code = 60 then do; t~type = "MONEY"; t~fixed = 8; end
    when code = 122 then do; t~type = "MONEY"; t~fixed = 4; end
    when code = 61 then do; t~type = "DATETIME"; t~fixed = 8; end
    when code = 31 then do; t~type = "NULL"; t~fixed = 0; end
    otherwise raise syntax 93.900 array("TDS: a type that this server does not know: 0x" || d2x(code, 2))
  end
  return t

/* One value of that type: a text, or .nil for NULL. */
::method value
  use arg t
  numeric digits 40
  type = t~type
  if type == "NULL" then return .nil
  if t~long then do
    n = self~bytes(4)
    if n == "FFFFFFFF"x then return .nil
    raw = self~bytes(.TdsWire~unsigned(n))
    if type == "NVARCHAR" then return .TdsWire~utf8(raw)
    if type == "VARCHAR" then return .TdsWire~fromAnsi(raw)
    return raw
  end
  if t~plp then do
    total = self~bytes(8)
    if total == "FFFFFFFFFFFFFFFF"~x2c then return .nil
    out = .MutableBuffer~new
    do forever
      n = self~number(4)
      if n = 0 then leave
      out~append(self~bytes(n))
    end
    if type == "NVARCHAR" then return .TdsWire~utf8(out~string)
    if type == "VARCHAR" then return .TdsWire~fromAnsi(out~string)
    return out~string
  end
  if type == "NVARCHAR" | type == "VARCHAR" | type == "VARBINARY" then do
    n = self~number(2)
    if n = 65535 then return .nil
    raw = self~bytes(n)
    if type == "NVARCHAR" then return .TdsWire~utf8(raw)
    if type == "VARCHAR" then return .TdsWire~fromAnsi(raw)
    return raw
  end
  if t~fixed > 0 then n = t~fixed
  else if type == "DATE" then do; n = self~byte; end
  else n = self~byte
  if n = 0 then return .nil
  raw = self~bytes(n)
  select
    when wordPos(type, "INT BIGINT SMALLINT") > 0 then return .TdsWire~signed(raw)
    when type == "TINYINT" | type == "BIT" then return .TdsWire~unsigned(raw)
    when type == "DECIMAL" then do
      whole = .TdsWire~unsigned(raw~substr(2))
      v = whole
      if t~scale > 0 then do
        s = whole~right(max(whole~length, t~scale + 1), 0)
        v = s~left(s~length - t~scale) || "." || s~right(t~scale)
      end
      if raw~left(1) == "00"~x2c & whole \= 0 then v = "-" || v
      return v
    end
    when type == "FLOAT" then do
      if n = 4 then return .TdsWire~fromFloat(raw)
      return .TdsWire~fromDouble(raw)
    end
    when type == "MONEY" then do
      if n = 8 then whole = .TdsWire~signed(raw~substr(5, 4) || raw~left(4))
      else whole = .TdsWire~signed(raw)
      return format(whole / 10000, , 4)~strip
    end
    when type == "DATETIME" then do
      if n = 4 then do
        days = .TdsWire~unsigned(raw~left(2)); minutes = .TdsWire~unsigned(raw~substr(3, 2))
        return .TdsWire~dateOf(days + 693595) right(minutes % 60, 2, 0) || ":" || right(minutes // 60, 2, 0) || ":00.000"
      end
      days = .TdsWire~signed(raw~left(4)); ticks = .TdsWire~unsigned(raw~substr(5, 4))
      ms = format(ticks * 1000 / 300, , 0)
      s = ms % 1000
      return .TdsWire~dateOf(days + 693595) right(s % 3600, 2, 0) || ":" || right(s // 3600 % 60, 2, 0) || ":" || right(s // 60, 2, 0) || "." || right(ms // 1000, 3, 0)
    end
    when type == "DATE" then return .TdsWire~dateOf(.TdsWire~unsigned(raw))
    when type == "TIME" then return .TdsWire~timeOf(.TdsWire~unsigned(raw), t~scale)
    when type == "DATETIME2" then return .TdsWire~dateOf(.TdsWire~unsigned(raw~right(3))) .TdsWire~timeOf(.TdsWire~unsigned(raw~left(n - 3)), t~scale)
    when type == "DATETIMEOFFSET" then return .TdsWire~dateOf(.TdsWire~unsigned(raw~substr(n - 4, 3))) .TdsWire~timeOf(.TdsWire~unsigned(raw~left(n - 5)), t~scale)
    when type == "UNIQUEIDENTIFIER" then do
      h = c2x(raw)
      return h~substr(7, 2) || h~substr(5, 2) || h~substr(3, 2) || h~substr(1, 2) || "-" || h~substr(11, 2) || h~substr(9, 2) || "-" || h~substr(15, 2) || h~substr(13, 2) || "-" || h~substr(17, 4) || "-" || h~substr(21)
    end
    otherwise return raw
  end
