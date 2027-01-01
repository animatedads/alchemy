/* FtDialect.cls — endian and size personality for the Fortran interpreter.
 * Borrowed from rexxmas-c-interpreter CDialectAix / CDialectIle:
 * byteOrder "big" | "little", pointer/integer widths selectable.
 * Default is little-endian LP64 (modern Linux). AIX/Power and classic
 * mainframe personalities use big.
 */
::class FtDialect public

::method init
  expose settings
  use strict arg given = .nil
  settings = .directory~new
  settings["BYTEORDER"] = "little"
  settings["MODE"] = "64"          /* 32 or 64 */
  settings["INTEGER"] = "4"        /* default INTEGER bytes */
  settings["REAL"] = "4"
  settings["DOUBLE"] = "8"
  if given \== .nil then do
    if \given~isA(.directory) then raise syntax 93.900 additional("DIALECT: options directory required")
    do k over given~allIndexes
      if \settings~hasIndex(k) then raise syntax 93.900 additional("DIALECT: unsupported option" k)
      settings[k] = given[k]
    end
  end
  if wordpos(settings["BYTEORDER"], "little big") = 0 then
    raise syntax 93.900 additional("DIALECT: BYTEORDER must be little or big")
  if wordpos(settings["MODE"], "32 64") = 0 then
    raise syntax 93.900 additional("DIALECT: MODE must be 32 or 64")

::method byteOrder
  expose settings
  return settings["BYTEORDER"]

::method mode
  expose settings
  return settings["MODE"]

::method integerBytes
  expose settings
  return settings["INTEGER"]

::method realBytes
  expose settings
  return settings["REAL"]

/* pack a signed integer into a byte string in the dialect's order */
::method packInteger
  expose settings
  use strict arg value, bytes = (settings["INTEGER"])
  numeric digits 20
  value = value + 0
  max = 2 ** (bytes * 8)
  if value < 0 then value = value + max
  out = ""
  do i = 1 to bytes
    out = out || d2c(value // 256)
    value = value % 256
  end
  if settings["BYTEORDER"] = "big" then out = reverse(out)
  return out

/* unpack a byte string to signed integer */
::method unpackInteger
  expose settings
  use strict arg bytes
  numeric digits 20
  if settings["BYTEORDER"] = "big" then bytes = reverse(bytes)
  value = 0
  do i = 1 to length(bytes)
    value = value + c2d(substr(bytes, i, 1)) * (256 ** (i - 1))
  end
  max = 2 ** (length(bytes) * 8)
  if value >= max / 2 then value = value - max
  return value

::method name
  expose settings
  return "fortran-" || settings["BYTEORDER"] || "-" || settings["MODE"]

/* Integer kind -> bits, from IBM Open XL Fortran langref data model */
::method integerBits
  use arg kind
  if kind = "" then kind = 4
  select
    when kind = 1 then return 8
    when kind = 2 then return 16
    when kind = 4 then return 32
    when kind = 8 then return 64
    otherwise return 32
  end

::method integerBytesFor
  use arg kind
  return self~integerBits(kind) / 8

/* Real kind -> bits (IEEE), from same reference */
::method realBits
  use arg kind
  if kind = "" then kind = 4
  select
    when kind = 4 then return 32
    when kind = 8 then return 64
    when kind = 16 then return 128
    otherwise return 32
  end

/* HUGE for integer kind (2**(q) - 1) */
::method huge
  use arg kind
  numeric digits 20
  bits = self~integerBits(kind)
  if bits = 8 then return 127
  if bits = 16 then return 32767
  if bits = 32 then return 2147483647
  if bits = 64 then return 9223372036854775807
  return 2147483647

::method digits
  use arg kind
  return self~integerBits(kind) - 1

/* pack a real as IEEE single (kind 4) or double (kind 8) in dialect order */
::method packReal
  expose settings
  use strict arg value, kind = 4
  numeric digits 20
  value = value + 0
  if kind = 4 then do
    /* IEEE 754 single: sign(1) exp(8) frac(23), bias 127 */
    if value = 0 then bits = 0
    else do
      sign = 0
      if value < 0 then do; sign = 1; value = -value; end
      /* rough frexp */
      exp = 0
      if value >= 2 then do while value >= 2; value = value / 2; exp = exp + 1; end
      else if value < 1 then do while value < 1; value = value * 2; exp = exp - 1; end
      exp = exp + 127
      frac = trunc((value - 1) * 2 ** 23)
      bits = sign * 2**31 + exp * 2**23 + frac
    end
    return self~packInteger(bits, 4)
  end
  if kind = 8 then do
    /* IEEE 754 double: sign(1) exp(11) frac(52), bias 1023 */
    if value = 0 then bits = 0
    else do
      sign = 0
      if value < 0 then do; sign = 1; value = -value; end
      exp = 0
      if value >= 2 then do while value >= 2; value = value / 2; exp = exp + 1; end
      else if value < 1 then do while value < 1; value = value * 2; exp = exp - 1; end
      exp = exp + 1023
      frac = trunc((value - 1) * 2 ** 52)
      /* pack as two 32-bit halves to stay inside numeric range */
      hi = sign * 2**31 + exp * 2**20 + (frac % 2**20)
      lo = trunc(frac / 2**20)
      /* actually lo is the high 32 of the fraction; recompute carefully */
      /* simpler: build 8 bytes low-to-high then reverse if big */
      numeric digits 20
      bits = sign * 2**63 + exp * 2**52 + trunc((value - 1) * 2 ** 52)
    end
    return self~packInteger(bits, 8)
  end
  return self~packInteger(0, 4)
