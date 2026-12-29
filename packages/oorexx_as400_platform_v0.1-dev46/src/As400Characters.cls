/* As400Characters.cls - text of the platform is UTF-8, text of a program is EBCDIC of code page 037.  Here is the way between them.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * 037 has all the letters and signs of Latin-1: the pound sign, accents, umlauts.  It has no euro. */
/* ---- characters: UTF-8 and EBCDIC 037.  A character that 037 does not have becomes X'3F', the substitute ---- */
::routine as400To037 public
  use strict arg t
  if t~verify(xrange("00"x, "7F"x)) > 0 then do                                /* two bytes for A0 to FF; more is not in 037 */
    b = .mutableBuffer~new; i = 1; n = t~length
    do while i <= n
      c = t~subChar(i); if c << "80"x then do; j = t~verify(xrange("00"x, "7F"x), , i); if j = 0 then j = n + 1; b~append(t~substr(i, j - i)); i = j; iterate; end
      if (c == "C2"x | c == "C3"x) & i < n then do; b~append(d2c((c2d(c) - 192) * 64 + c2d(t~subChar(i + 1)) - 128)); i += 2; iterate; end
      b~append("1A"x); i += 1; do while i <= n; if t~subChar(i) << "80"x | t~subChar(i) >>= "C0"x then leave; i += 1; end
    end
    t = b~string
  end
  return t~translate(x2c(as400Latin()), xrange("00"x, "FF"x))
::routine as400From037 public              /* -> UTF-8 */
  use strict arg t
  t = t~translate(x2c(as400Latin(.true)), xrange("00"x, "FF"x)); if t~verify(xrange("00"x, "7F"x)) = 0 then return t
  b = .mutableBuffer~new; do i = 1 to t~length; c = t~subChar(i); n = c2d(c); if n < 128 then b~append(c); else b~append(d2c(192 + n % 64), d2c(128 + n // 64)); end; return b~string
::routine as400Text037 public              /* the characters of a name */
  use strict arg t
  return as400From037(t)
::routine as400Latin                       /* Latin-1 -> 037; or back */
  use strict arg back = .false
  if back then return "000102039C09867F978D8E0B0C0D0E0F101112139D8508871819928F1C1D1E1F80818283840A171B88898A8B8C050607909116939495960498999A9B14159E1A" || ,
  "20A0E2E4E0E1E3E5E7F1A22E3C282B7C26E9EAEBE8EDEEEFECDF21242A293BAC2D2FC2C4C0C1C3C5C7D1A62C255F3E3FF8C9CACBC8CDCECFCC603A2340273D22" || ,
  "D8616263646566676869ABBBF0FDFEB1B06A6B6C6D6E6F707172AABAE6B8C6A4B57E737475767778797AA1BFD0DDDEAE5EA3A5B7A9A7B6BCBDBE5B5DAFA8B4D7" || ,
  "7B414243444546474849ADF4F6F2F3F57D4A4B4C4D4E4F505152B9FBFCF9FAFF5CF7535455565758595AB2D4D6D2D3D530313233343536373839B3DBDCD9DA9F"
  return "00010203372D2E2F1605250B0C0D0E0F101112133C3D322618193F271C1D1E1F405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F" || ,
  "7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A107" || ,
  "202122232415061728292A2B2C090A1B30311A333435360838393A3B04143EFF41AA4AB19FB26AB5BDB49A8A5FCAAFBC908FEAFABEA0B6B39DDA9B8BB7B8B9AB" || ,
  "6465626663679E687471727378757677AC69EDEEEBEFECBF80FDFEFBFCADAE594445424643479C4854515253585556578C49CDCECBCFCCE170DDDEDBDC8D8EDF"

/* a value -> n bytes of a field, with blanks behind it; or .nil when it has more characters than that */
::routine as400CharBytes public
  use strict arg v, n
  b = as400To037(v); if b~length > n then if b~substr(n + 1)~strip("T", "40"x) \== "" then return .nil; return b~left(n, "40"x)
/* the bytes of a field -> its value without the blanks behind it; or .nil when they are no text: a control character, or the substitute */
::routine as400CharText public
  use strict arg b
  t = as400From037(b); if b~verify(as400Printable()) > 0 then return .nil; return t~strip("T")
::routine as400Printable
  if \.local~hasEntry("AS400.PRINTABLE") then do; x = xrange("20"x, "7E"x) || xrange("A0"x, "FF"x); .local["AS400.PRINTABLE"] = x~translate(x2c(as400Latin()), xrange("00"x, "FF"x)); end; return .local["AS400.PRINTABLE"]
/* the first n characters */
::routine as400Left public
  use strict arg v, n
  if v~verify(xrange("00"x, "7F"x)) = 0 then return v~left(n); k = 0; do i = 1 to v~length; if v~subChar(i) >>= "80"x & v~subChar(i) << "C0"x then iterate; k += 1; if k > n then return v~left(i - 1); end; return v
