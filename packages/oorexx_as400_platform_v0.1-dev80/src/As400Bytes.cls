/* As400Bytes.cls - numbers as the machine has them in storage, and back.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * kind P packed, Z or S zoned, B binary, I integer without a sign, C or A characters (bytes of code page 37 <-> UTF-8). */
::requires "As400Core.cls"
::requires "As400Characters.cls"
::routine as400NumberBytes public          /* a number that fits -> its bytes; size: of a B */
  use strict arg v, kind, digits, decimals, size = 0
  numeric digits 70; n = format(abs(v) * 10 ** decimals, , 0)~strip; s = word("F D", 1 + (v < 0 & n \= 0))
  select case kind
    when "P" then do; d = digits + (digits // 2 = 0); return x2c(n~right(d, "0") || s); end
    when "Z", "S" then do; h = ""; do c over n~right(digits, "0")~makeArray(""); h = h"F"c; end; return h~overlay(s, h~length - 1)~x2c; end
    otherwise if v < 0 then n = -n; return n~d2c(size)
  end
::routine as400BytesNumber public          /* or an escape */
  use strict arg b, kind, decimals
  numeric digits 70
  select case kind
    when "P" then do; h = b~c2x; n = h~left(h~length - 1); s = h~right(1); end
    when "Z", "S" then do; h = b~c2x; n = ""; do i = 2 to h~length by 2; n = n || h~subChar(i); end; s = h~substr(h~length - 1, 1); end
    when "I" then return b~c2d / 10 ** decimals
    otherwise return b~c2d(b~length) / 10 ** decimals
  end
  if n~verify("0123456789") > 0 | "ABCDEF"~pos(s) = 0 then call as400Escape "MCH1202", "Decimal data error: X'" || b~c2x"' is no number."
  n = n / 10 ** decimals; if s == "D" | s == "B" then n = -n; return format(n, , decimals)~strip
