/* TSqlRaise.cls - the text of RAISERROR: a message with %d, %s and the like, filled from its arguments.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 31 December 2026, v0.1-dev14.
 * After Microsoft's description of RAISERROR: %[flag][width][.precision][h|l|I64]type, type d i o s u x X; %% is a %. */
::requires "TSqlText.cls"

::class TSqlRaise public

/* values: an Array of .array~of(value or .nil, isText).  Gives the text; a fault is raised for a wrong format. */
::method format class
  use arg message, values
  out = .MutableBuffer~new
  used = 0
  i = 1
  do while i <= message~length
    c = message~subChar(i)
    if c \== "%" then do; out~append(c); i += 1; iterate; end
    if message~subChar(i + 1) == "%" then do; out~append("%"); i += 2; iterate; end
    start = i
    i += 1
    flags = ""
    do while message~subChar(i) \== "" & pos(message~subChar(i), "-+0# ") > 0
      flags ||= message~subChar(i); i += 1
    end
    width = ""; precision = ""
    do part = 1 to 2
      if part = 2 then do
        if message~subChar(i) \== "." then leave
        i += 1
      end
      number = ""
      if message~subChar(i) == "*" then do
        used += 1; i += 1
        number = self~argument(values, used, .false)
        if number == .nil then number = 0
      end
      else do while datatype(message~subChar(i), "W")
        number ||= message~subChar(i); i += 1
      end
      if part = 1 then width = number
      else do; precision = number; if precision == "" then precision = 0; end
    end
    if width \== "" then if width < 0 then do; flags ||= "-"; width = abs(width); end
    if precision \== "" then if precision < 0 then precision = ""
    if message~substr(i, 3) == "I64" then do; i += 3; bits = 64; end
    else do
      bits = 32
      if message~subChar(i) \== "" & pos(message~subChar(i), "hl") > 0 then i += 1
    end
    type = message~subChar(i)
    if type == "" | pos(type, "diosuxX") = 0 then self~fail(2787, "Invalid format specification: '" || message~substr(start, 20)~strip("T") || "'.")
    i += 1
    used += 1
    out~append(self~piece(type, flags, width, precision, bits, self~argument(values, used, type == "s")))
  end
  return self~cut(out~string)

/* At most 2047 characters: a longer one ends in three dots.  A character of several bytes is not cut in two. */
::method cut class
  use arg text
  if text~length <= 2047 then return text
  n = 2044
  do while n > 0 & bitand(text~subChar(n + 1), "C0"x) == "80"x; n -= 1; end
  return text~left(n) || "..."

::method argument class private
  use arg values, n, wantsText
  numeric digits 40
  if n > values~items then return .nil                  /* shown as (null) */
  value = values[n][1]
  if value == .nil then return .nil
  isText = values[n][2]
  if \isText then if \datatype(value, "W") then self~fail(2748, "Cannot specify numeric data type (parameter" n + 3 || ") as a substitution parameter.")
  if isText \= wantsText then self~fail(2786, "The data type of substitution parameter" n "does not match the expected type of the format specification.")
  return value

::method piece class private
  use arg type, flags, width, precision, bits, value
  numeric digits 40
  left = flags~pos("-") > 0
  fill = " "
  if value == .nil then text = "(null)"
  else if type == "s" then do
    text = value
    if precision \== "" then text = text~left(min(precision, text~length))
  end
  else do
    value = value + 0
    sign = ""; prefix = ""
    if type == "d" | type == "i" then do
      if value < 0 then sign = "-"
      else if flags~pos("+") > 0 then sign = "+"
      else if flags~pos(" ") > 0 then sign = " "
      text = abs(value)
    end
    else do
      if value < 0 then value += 2 ** bits
      if type == "u" then text = value
      else do
        base = 16; if type == "o" then base = 8
        text = ""
        rest = value
        do until rest = 0
          text = "0123456789abcdef"~subChar(rest // base + 1) || text
          rest = rest % base
        end
        if flags~pos("#") > 0 & value \= 0 then prefix = .directory~of(.array~of("o", "0"), .array~of("x", "0x"), .array~of("X", "0X"))[type]
        if type == "X" then text = text~upper
      end
    end
    if precision \== "" then text = text~right(max(precision, text~length), "0")
    else if flags~pos("0") > 0 & \left & width \== "" then text = text~right(max(width - sign~length - prefix~length, text~length), "0")
    text = sign || prefix || text
  end
  if width == "" then return text
  if text~length >= width then return text
  if left then return text~left(width)
  return text~right(width)

::method fail class private
  use arg number, message
  raise syntax 93.900 array(.TSqlFault~new(number, 16, message))
