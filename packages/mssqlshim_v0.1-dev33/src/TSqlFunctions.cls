/* TSqlFunctions.cls - the functions of T-SQL that NoSQLServer does not have, given to its function registry.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.
 * The registry is one for the process: after install, every SQL layer of the process knows these names. */
::requires "NoSQLServer.cls"
::requires "TSqlText.cls"

::class TSqlFunctions public
::method install class
  expose installed
  if installed == .true then return
  installed = .true
  provider = self~new
  do f over .array~of("LEN 1 1", "DATALENGTH 1 1", "CHARINDEX 2 3", "REPLACE 3 3", "ROUND 2 3", "ABS 1 1", "FLOOR 1 1", "CEILING 1 1", "POWER 2 2", "SQRT 1 1", "SIGN 1 1", "TSQLMOD 2 2", "YEAR 1 1", "MONTH 1 1", "DAY 1 1", "DATEPART 2 2", "DATEADD 3 3", "DATEDIFF 3 3", "REVERSE 1 1", "REPLICATE 2 2", "SPACE 1 1", "STUFF 4 4", "STR 1 3", "LOWER 1 1", "ASCII 1 1", "CHAR 1 1", "EOMONTH 1 1", "ISNUMERIC 1 1", "NCHAR 1 1", "TSQLCAST 3 3", "TSQLDIV 2 2", "TSQLDIVN 2 2", "TSQLDIVF 2 2", "TSQLWHOLE 1 1", "TSQLPOWER 2 2", "TSQLPLUS 2 2", "TSQLMINUS 2 2", "TSQLCONCAT 2 254", "TSQLCONCATWS 3 254", "TSQLCOALESCE 2 254", "TSQLNULLIF 2 2", "TSQLISNULL 1 1", "DATENAME 2 2", "DATEFROMPARTS 3 3")
    parse var f name least most
    if \.SQLFunctionRegistry~has(name) then call tsqlRegister name, provider, least, most
  end

::method sqlFunction
  use strict arg name, values, references
  numeric digits 40
  a = values[1]; b = values[2]; c = values[3]; d = values[4]
  select
    when name == "LEN" then do; if a == .nil then return .nil; return a~string~strip("T")~length; end
    when name == "TSQLCONCAT" then do
      all = ""
      do v over values~allItems; if v \== .nil then all ||= v; end
      return all
    end
    when name == "TSQLCONCATWS" then do                 /* NULL is left out, with its separator */
      all = .array~new; do i = 2 to values~last; if values[i] \== .nil then all~append(values[i]~string); end
      sep = a; if sep == .nil then sep = ""
      return all~makeString("L", sep)
    end
    when name == "TSQLCOALESCE" then do; do i = 1 to values~size; if values[i] \== .nil then return values[i]; end; return .nil; end
    when name == "TSQLISNULL" then return a == .nil
    when name == "TSQLNULLIF" then do
      if a == .nil | b == .nil then return a
      if datatype(a, "N") & datatype(b, "N") then do; if a = b then return .nil; end
      else if a~string~upper~strip("T") == b~string~upper~strip("T") then return .nil
      return a
    end
    when name == "DATEFROMPARTS" then do
      if a == .nil | b == .nil | c == .nil then return .nil
      bad = .TSqlFault~new(289, 16, "Cannot construct data type date, some of the arguments have values which are not valid.")
      do v over .array~of(a, b, c); if \datatype(v, "W") then raise syntax 93.900 array(bad~string); end
      if a < 1 | a > 9999 | b < 1 | b > 12 | c < 1 then raise syntax 93.900 array(bad~string)
      if c > self~lastDay(a, b) then raise syntax 93.900 array(bad~string)
      return right(a, 4, 0) || "-" || right(b, 2, 0) || "-" || right(c, 2, 0)
    end
    when name == "DATENAME" then do
      if b == .nil then return .nil
      n = self~sqlFunction("DATEPART", .array~of(a, b), references); p = self~part(a)
      if p == "MONTH" then return word("January February March April May June July August September October November December", n)
      if p == "WEEKDAY" then return word("Sunday Monday Tuesday Wednesday Thursday Friday Saturday", n)
      return n~string
    end
    when name == "DATALENGTH" then do; if a == .nil then return .nil; return a~string~length; end
    when name == "CHARINDEX" then do
      if a == .nil | b == .nil then return .nil
      from = 1; if c \== .nil then from = max(1, c)
      return b~string~upper~pos(a~string~upper, from)
    end
    when name == "REPLACE" then do
      if a == .nil | b == .nil | c == .nil then return .nil
      if b~string == "" then return a
      return a~string~changeStr(b~string, c~string)
    end
    when name == "ROUND" then do
      if a == .nil | b == .nil then return .nil
      self~number(a)
      if b >= 0 then do
        if c \== .nil then if c \= 0 then return trunc(a, b)
        return format(a, , b)~strip
      end
      p = 10 ** (0 - b)
      return format(a / p, , 0)~strip * p
    end
    when name == "ABS" then do; if a == .nil then return .nil; self~number(a); return abs(a); end
    when name == "SIGN" then do; if a == .nil then return .nil; self~number(a); return sign(a); end
    when name == "FLOOR" then do
      if a == .nil then return .nil
      self~number(a)
      t = trunc(a); if a < 0 & a \= t then t -= 1
      return t
    end
    when name == "CEILING" then do
      if a == .nil then return .nil
      self~number(a)
      t = trunc(a); if a > 0 & a \= t then t += 1
      return t
    end
    when name == "POWER" then do
      if a == .nil | b == .nil then return .nil
      self~number(a); self~number(b)
      if \datatype(b, "W") then raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server: POWER with an exponent that is no whole number.")~string)
      return a ** b
    end
    when name == "SQRT" then do
      if a == .nil then return .nil
      self~number(a)
      if a < 0 then raise syntax 93.900 array(.TSqlFault~new(3623, 16, "An invalid floating point operation occurred.")~string)
      return rxcalcsqrt(a, 16) + 0
    end
    when name == "TSQLWHOLE" then do; if a == .nil then return .nil; return trunc(a); end
    when name == "TSQLDIVF" then do                     /* FLOAT: the quotient as it is */
      if a == .nil | b == .nil then return .nil
      self~number(a); self~number(b); if b = 0 then raise syntax 93.900 array(.TSqlFault~new(8134, 16, "Divide by zero error encountered.")~string)
      numeric digits 15; return a / b
    end
    when name == "TSQLPOWER" then do                    /* a whole number stays one: POWER(2, -1) is 0 */
      if a == .nil | b == .nil then return .nil
      self~number(a); self~number(b); p = a~string~pos("."); if a = 0 & b < 0 then raise syntax 93.900 array(.TSqlFault~new(8134, 16, "Divide by zero error encountered.")~string)
      if datatype(b, "W") & abs(b) < 100000 then r = a ** (b + 0)
      else do; if a < 0 then raise syntax 93.900 array(.TSqlFault~new(3623, 16, "An invalid floating point operation occurred.")~string); r = rxcalcpower(a, b, 16); end
      if p = 0 then return trunc(r); return format(r, , a~string~length - p)~strip
    end
    when name == "TSQLPLUS" then do                     /* DATETIME + days */
      if a == .nil | b == .nil then return .nil
      self~number(b); m = self~class~moment(a, "DATETIME2"); t = self~stamp(m) * 1000 + m~substr(21, 3) + format(b * 86400000, , 0); s = t % 1000; rest = t // 1000
      return self~class~moment(self~seconds(m, s - self~stamp(m))~left(20) || right(rest, 3, 0), "DATETIME")
    end
    when name == "TSQLMINUS" then do                    /* DATETIME - DATETIME is a DATETIME from 1900 on */
      if a == .nil | b == .nil then return .nil
      x = self~class~moment(a, "DATETIME2"); y = self~class~moment(b, "DATETIME2"); return self~sqlFunction("TSQLPLUS", .array~of("1900-01-01 00:00:00.000", (self~stamp(x) - self~stamp(y) + (x~substr(21, 3) - y~substr(21, 3)) / 1000) / 86400), references)
    end
    when name == "TSQLDIV" | name == "TSQLDIVN" then do  /* two whole numbers give a whole number, cut toward zero, as in T-SQL */
      if a == .nil | b == .nil then return .nil
      self~number(a); self~number(b)
      if b = 0 then raise syntax 93.900 array(.TSqlFault~new(8134, 16, "Divide by zero error encountered.")~string)
      if name == "TSQLDIV" & a~string~pos(".") = 0 & b~string~pos(".") = 0 then return trunc(a / b)
      q = a / b
      parse var q whole "." fraction
      if fraction~length > 6 then return format(q, , 6)~strip
      return q
    end
    when name == "TSQLMOD" then do
      if a == .nil | b == .nil then return .nil
      self~number(a); self~number(b)
      if b = 0 then raise syntax 93.900 array(.TSqlFault~new(8134, 16, "Divide by zero error encountered.")~string)
      return a // b
    end
    when name == "YEAR" then do; if a == .nil then return .nil; return self~class~moment(a, "DATETIME2")~left(4) + 0; end
    when name == "MONTH" then do; if a == .nil then return .nil; return self~class~moment(a, "DATETIME2")~substr(6, 2) + 0; end
    when name == "DAY" then do; if a == .nil then return .nil; return self~class~moment(a, "DATETIME2")~substr(9, 2) + 0; end
    when name == "DATEPART" then do
      if b == .nil then return .nil
      m = self~class~moment(b, "DATETIME2")
      p = self~part(a)
      select
        when p == "YEAR" then return m~left(4) + 0
        when p == "MONTH" then return m~substr(6, 2) + 0
        when p == "DAY" then return m~substr(9, 2) + 0
        when p == "HOUR" then return m~substr(12, 2) + 0
        when p == "MINUTE" then return m~substr(15, 2) + 0
        when p == "SECOND" then return m~substr(18, 2) + 0
        when p == "MILLISECOND" then return m~substr(21, 3) + 0
        when p == "QUARTER" then return (m~substr(6, 2) + 2) % 3
        when p == "DAYOFYEAR" then return self~days(m) - self~days(m~left(4) || "-01-01") + 1
        when p == "WEEK" then do; first = self~days(m~left(4) || "-01-01"); return (self~days(m) - first + (first + 1) // 7) % 7 + 1; end
        when wordPos(p, "ISO_WEEK ISOWK ISOWW") > 0 then do; z = self~days(m); z = z - z // 7 + 3; return (z - self~days(right(.DateTime~fromBaseDate(z)~year, 4, 0) || "-01-01")) % 7 + 1; end
        when p == "WEEKDAY" then return (self~days(m) + 1) // 7 + 1          /* Sunday is 1, as with DATEFIRST 7 */
        otherwise raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server: DATEPART(" || a || ").")~string)
      end
    end
    when name == "DATEADD" then do
      if b == .nil | c == .nil then return .nil
      self~number(b)
      long = c~string~strip~length > 23
      m = self~class~moment(c, "DATETIME2")
      p = self~part(a)
      b = trunc(b)
      onlyDate = c~string~strip~length = 10 & c~string~strip~substr(5, 1) == "-"      /* a value of type DATE */
      if onlyDate & wordPos(p, "HOUR MINUTE SECOND MILLISECOND") > 0 then raise syntax 93.900 array(.TSqlFault~new(9810, 16, "The datepart" p~lower "is not supported by date function dateadd for data type date.")~string)
      select
        when p == "YEAR" then m = self~months(m, b * 12)
        when p == "QUARTER" then m = self~months(m, b * 3)
        when p == "MONTH" then m = self~months(m, b)
        when p == "DAY" | p == "DAYOFYEAR" | p == "WEEKDAY" then m = self~seconds(m, b * 86400)
        when p == "WEEK" then m = self~seconds(m, b * 604800)
        when p == "HOUR" then m = self~seconds(m, b * 3600)
        when p == "MINUTE" then m = self~seconds(m, b * 60)
        when p == "SECOND" then m = self~seconds(m, b)
        when p == "MILLISECOND" then do
          t = self~stamp(m) * 1000 + m~substr(21, 3) + b; rest = m~substr(24); m = self~seconds(m, t % 1000 - self~stamp(m)); m = m~left(20) || right(t // 1000, 3, 0) || rest
          if \long then return self~class~moment(m, "DATETIME")
        end
        otherwise raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server: DATEADD(" || a || ").")~string)
      end
      if long then return m
      if onlyDate then return m~left(10)
      return m~left(23)
    end
    when name == "DATEDIFF" then do
      if b == .nil | c == .nil then return .nil
      x = self~class~moment(b, "DATETIME2"); y = self~class~moment(c, "DATETIME2")
      p = self~part(a)
      select
        when p == "YEAR" then return y~left(4) - x~left(4)
        when p == "MONTH" then return (y~left(4) - x~left(4)) * 12 + y~substr(6, 2) - x~substr(6, 2)
        when p == "QUARTER" then return (y~left(4) - x~left(4)) * 4 + (y~substr(6, 2) + 2) % 3 - (x~substr(6, 2) + 2) % 3
        when p == "DAY" | p == "DAYOFYEAR" then return self~days(y) - self~days(x)
        when p == "WEEK" then return (self~days(y) + 1) % 7 - (self~days(x) + 1) % 7
        when p == "HOUR" then return self~stamp(y) % 3600 - self~stamp(x) % 3600
        when p == "MINUTE" then return self~stamp(y) % 60 - self~stamp(x) % 60
        when p == "SECOND" then return self~stamp(y) - self~stamp(x)
        when p == "MILLISECOND" then do
          n = (self~stamp(y) - self~stamp(x)) * 1000 + y~substr(21, 3) - x~substr(21, 3)
          if abs(n) > 2147483647 then raise syntax 93.900 array(.TSqlFault~new(535, 16, "The datediff function resulted in an overflow. The number of dateparts separating two date/time instances is too large. Try to use datediff with a less precise datepart.")~string)
          return n
        end
        otherwise raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server: DATEDIFF(" || a || ").")~string)
      end
    end
    when name == "REVERSE" then do; if a == .nil then return .nil; return a~string~reverse; end
    when name == "REPLICATE" then do; if a == .nil | b == .nil then return .nil; if b < 0 then return .nil; return a~string~copies(b); end
    when name == "SPACE" then do; if a == .nil then return .nil; return ""~left(max(0, a)); end
    when name == "STUFF" then do
      if a == .nil | b == .nil | c == .nil then return .nil
      s = a~string
      if b < 1 | b > s~length | c < 0 then return .nil
      ins = ""; if d \== .nil then ins = d~string
      return s~left(b - 1) || ins || s~substr(b + c)
    end
    when name == "STR" then do
      if a == .nil then return .nil
      self~number(a)
      len = 10; if b \== .nil then len = b
      dec = 0; if c \== .nil then dec = c
      t = format(a, , dec)~strip
      if t~length > len then return "*"~copies(len)
      return t~right(len)
    end
    when name == "LOWER" then do; if a == .nil then return .nil; return a~string~lower; end
    when name == "ASCII" then do; if a == .nil then return .nil; if a~string == "" then return .nil; return a~string~left(1)~c2d; end
    when name == "CHAR" | name == "NCHAR" then do; if a == .nil then return .nil; if a < 0 | a > 127 then return .nil; return a~d2c; end
    when name == "EOMONTH" then do
      if a == .nil then return .nil
      m = self~class~moment(a, "DATE")
      first = self~months(m~left(8) || "01 00:00:00.0000000", 1)
      return self~seconds(first, -86400)~left(10)
    end
    when name == "TSQLCAST" then return self~cast(a, b~string~upper, c~string)
    when name == "ISNUMERIC" then do; if a == .nil then return 0; return datatype(a~string~strip, "N"); end
    otherwise raise syntax 93.900 array(.TSqlFault~new(195, 15, "'" || name || "' is not a recognized built-in function name.")~string)
  end

/* CAST as SQL Server does it: a number to a whole number is cut, to a DECIMAL is rounded; a text must read as what it becomes. */
::method cast
  use arg v, type, arguments
  if v == .nil then return .nil
  numeric digits 40
  t = v~string
  select
    when wordPos(type, "INT INTEGER BIGINT SMALLINT TINYINT") > 0 then do
      if arguments == "TEXT" & t = "" then t = "0"
      if \datatype(t~strip, "N") | (arguments == "TEXT" & \datatype(t~strip, "W")) then raise syntax 93.900 array(.TSqlFault~new(245, 16, "Conversion failed when converting the varchar value '" || t || "' to data type" type~lower || ".")~string)
      n = trunc(t~strip)
      max = 2147483647; min = -2147483648
      if type == "BIGINT" then do; max = 9223372036854775807; min = -9223372036854775808; end
      if type == "SMALLINT" then do; max = 32767; min = -32768; end
      if type == "TINYINT" then do; max = 255; min = 0; end
      if n > max | n < min then raise syntax 93.900 array(.TSqlFault~new(8115, 16, "Arithmetic overflow error converting expression to data type" type~lower || ".")~string)
      return n + 0
    end
    when type == "BIT" then do
      u = t~strip~upper
      if u == "TRUE" then return 1
      if u == "FALSE" then return 0
      if \datatype(u, "N") then raise syntax 93.900 array(.TSqlFault~new(245, 16, "Conversion failed when converting the varchar value '" || t || "' to data type bit.")~string)
      return (u \= 0)
    end
    when wordPos(type, "DECIMAL NUMERIC DEC MONEY SMALLMONEY") > 0 then do
      if \datatype(t~strip, "N") then raise syntax 93.900 array(.TSqlFault~new(8114, 16, "Error converting data type varchar to numeric.")~string)
      p = 18; s = 0
      if type == "MONEY" then do; p = 19; s = 4; end
      if type == "SMALLMONEY" then do; p = 10; s = 4; end
      if arguments \== "" then do
        parse var arguments pp "," ss
        p = pp; if ss \== "" then s = ss; else s = 0
      end
      r = format(t~strip, , s)~strip
      whole = trunc(abs(r))
      if whole \= 0 & whole~length > p - s then raise syntax 93.900 array(.TSqlFault~new(8115, 16, "Arithmetic overflow error converting numeric to data type numeric.")~string)
      return r
    end
    when type == "FLOAT" | type == "REAL" then do
      if \datatype(t~strip, "N") then raise syntax 93.900 array(.TSqlFault~new(8114, 16, "Error converting data type varchar to float.")~string)
      return t~strip + 0
    end
    when wordPos(type, "VARCHAR NVARCHAR CHAR NCHAR") > 0 then do
      n = 30
      if arguments == "MAX" then return t
      if arguments \== "" then parse var arguments n "," source
      else source = ""
      if source \== "" & t~length > n then do
        if source == "INT" & type~left(1) \== "N" then return "*"~left(1 + (type == "CHAR") * (n - 1))
        raise syntax 93.900 array(.TSqlFault~new(8115, 16, "Arithmetic overflow error converting" word("numeric expression", 1 + (source == "INT")) "to data type" type~lower || ".")~string)
      end
      if type == "CHAR" | type == "NCHAR" then return t~left(n)
      return t~left(min(n, t~length))
    end
    when type == "DATETIME" | type == "SMALLDATETIME" then return self~class~moment(t, type)
    when type == "DATETIME2" then return self~class~moment(t, "DATETIME2")
    when type == "DATE" then return self~class~moment(t, "DATE")
    when type == "TIME" then return self~class~moment(t, "TIME")
    when type == "UNIQUEIDENTIFIER" then return t~strip~upper
    otherwise raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server: CAST to" type || ".")~string)
  end

::method number
  use arg v
  if \datatype(v, "N") then raise syntax 93.900 array(.TSqlFault~new(8114, 16, "Error converting data type varchar to numeric.")~string)

::method part
  use arg word
  w = word~string~upper~strip
  select
    when wordPos(w, "YEAR YY YYYY") > 0 then return "YEAR"
    when wordPos(w, "QUARTER QQ Q") > 0 then return "QUARTER"
    when wordPos(w, "MONTH MM M") > 0 then return "MONTH"
    when wordPos(w, "DAYOFYEAR DY Y") > 0 then return "DAYOFYEAR"
    when wordPos(w, "DAY DD D") > 0 then return "DAY"
    when wordPos(w, "WEEK WK WW") > 0 then return "WEEK"
    when wordPos(w, "WEEKDAY DW") > 0 then return "WEEKDAY"
    when wordPos(w, "HOUR HH") > 0 then return "HOUR"
    when wordPos(w, "MINUTE MI N") > 0 then return "MINUTE"
    when wordPos(w, "SECOND SS S") > 0 then return "SECOND"
    when wordPos(w, "MILLISECOND MS") > 0 then return "MILLISECOND"
    otherwise return w
  end

/* Days since 1 January 0001, and seconds since then. */
::method days
  use arg m
  return .DateTime~new(m~left(4) + 0, m~substr(6, 2) + 0, m~substr(9, 2) + 0)~baseDate
::method stamp
  use arg m
  numeric digits 20                                       /* seconds since the year 1 have 11 digits; they were rounded to 9 until v0.1-dev19 */
  return self~days(m) * 86400 + m~substr(12, 2) * 3600 + m~substr(15, 2) * 60 + m~substr(18, 2)
::method seconds
  use arg m, n
  numeric digits 20
  total = self~stamp(m) + n
  d = total % 86400; s = total // 86400
  if s < 0 then do; s += 86400; d -= 1; end
  day = .DateTime~fromBaseDate(d)
  return day~isoDate~left(10) right(s % 3600, 2, 0) || ":" || right(s // 3600 % 60, 2, 0) || ":" || right(s // 60, 2, 0) || m~substr(20)

::method months
  use arg m, n
  y = m~left(4) + 0; mo = m~substr(6, 2) + 0; d = m~substr(9, 2) + 0
  total = y * 12 + mo - 1 + n
  y = total % 12; mo = total // 12 + 1
  last = self~lastDay(y, mo)
  if d > last then d = last
  return right(y, 4, 0) || "-" || right(mo, 2, 0) || "-" || right(d, 2, 0) || m~substr(11)

::method lastDay
  use arg y, mo
  if mo = 2 then do
    if (y // 4 = 0 & y // 100 \= 0) | y // 400 = 0 then return 29
    return 28
  end
  if wordPos(mo, "4 6 9 11") > 0 then return 30
  return 31

/* A date or a time as this server keeps it.
   DATETIME  YYYY-MM-DD HH:MM:SS.fff      DATETIME2  YYYY-MM-DD HH:MM:SS.fffffff      DATE  YYYY-MM-DD      TIME  HH:MM:SS.fffffff */
::method moment class
  use arg text, type
  t = text~string~strip
  bad = .TSqlFault~new(241, 16, "Conversion failed when converting date and/or time from character string.")
  date = ""; time = ""
  t = t~changeStr("T", " ")
  if t~right(1) == "Z" then t = t~left(t~length - 1)
  if t~pos(" ") > 0 then parse var t date time
  else if t~pos(":") > 0 then time = t
  else date = t
  date = date~strip; time = time~strip
  if date == "" then date = "1900-01-01"
  select
    when date~length = 8 & datatype(date, "W") then date = date~left(4) || "-" || date~substr(5, 2) || "-" || date~substr(7, 2)
    when date~pos("/") > 0 then do
      parse var date mo "/" d "/" y
      if \datatype(mo, "W") | \datatype(d, "W") | \datatype(y, "W") then raise syntax 93.900 array(bad~string)
      if y < 100 then y = 2000 + y
      date = right(y, 4, 0) || "-" || right(mo, 2, 0) || "-" || right(d, 2, 0)
    end
    otherwise do
      parse var date y "-" mo "-" d
      if \datatype(mo, "W") | \datatype(d, "W") | \datatype(y, "W") then raise syntax 93.900 array(bad~string)
      date = right(y, 4, 0) || "-" || right(mo, 2, 0) || "-" || right(d, 2, 0)
    end
  end
  y = date~left(4); mo = date~substr(6, 2); d = date~substr(9, 2)
  if mo < 1 | mo > 12 | d < 1 | d > 31 | y < 1 then raise syntax 93.900 array(bad~string)
  if d > 30 & wordPos(mo + 0, "4 6 9 11") > 0 then raise syntax 93.900 array(bad~string)
  if mo = 2 then if d > 29 | (d = 29 & \((y // 4 = 0 & y // 100 \= 0) | y // 400 = 0)) then raise syntax 93.900 array(bad~string)
  frac = ""
  if time == "" then time = "00:00:00"
  if time~pos(".") > 0 then parse var time time "." frac
  parse var time h ":" mi ":" s
  if s == "" then s = 0
  if mi == "" then mi = 0
  if \datatype(h, "W") | \datatype(mi, "W") | \datatype(s, "W") | (frac \== "" & \datatype(frac, "W")) then raise syntax 93.900 array(bad~string)
  if h > 23 | mi > 59 | s > 59 then raise syntax 93.900 array(bad~string)
  time = right(h, 2, 0) || ":" || right(mi, 2, 0) || ":" || right(s, 2, 0)
  select
    when type == "DATE" then return date
    when type == "TIME" then return time || "." || left(frac, 7, "0")
    when type == "DATETIME" then do                      /* SQL Server keeps it in parts of 1/300 second: .000, .003, .007 (v0.1-dev20) */
      n = format(("0." || frac || "0") * 300, , 0) + 0
      if n < 300 then return date time || "." || right(format(n * 10 / 3, , 0) + 0, 3, 0)
      return self~new~seconds(date time || ".000", 1)
    end
    when type == "SMALLDATETIME" then do                 /* to the nearest minute; 29.998 seconds go down */
      m = date left(time, 5) || ":00.000"
      if s + ("0." || left(frac, 3, "0")) > 29.998 then m = self~new~seconds(m, 60)
      return m
    end
    otherwise return date time || "." || left(frac, 7, "0")
  end

::routine tsqlRegister
  use arg name, provider, least, most
  signal on syntax
  .SQLFunctionRegistry~register(name, provider, least, most)
  return
syntax:
  return                                                  /* a name that the engine has itself */

::requires "rxmath" LIBRARY
