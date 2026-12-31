/* OcText.cls -- text beyond ASCII, counted as NSString counts it: in units
 *  of UTF-16. A string is kept as UTF-8. While a method takes one apart,
 *  each unit is one byte: ASCII as it is, any other by a book of this run.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-25.
 */
::requires "OcReal.cls"
::requires "OcUnicode.cls"
::options digits 60

::class OcText public subclass OcReal
::constant module_version "0.36"
::constant module_lastChanged "2026-12-26"
::constant QI_NSString "stringByFoldingWithOptions:locale: rangeOfComposedCharacterSequenceAtIndex: localizedUppercaseString localizedLowercaseString localizedCapitalizedString uppercaseStringWithLocale: lowercaseStringWithLocale: capitalizedStringWithLocale: getCharacters:range: initWithCharacters:length: localizedStandardCompare: componentsSeparatedByString: precomposedStringWithCanonicalMapping"
::constant QC_NSString "stringWithCharacters:length:"
::constant QC_NSCharacterSet "characterSetWithRange: symbolCharacterSet controlCharacterSet nonBaseCharacterSet"

::method openMore unguarded                               /* a new book for each run */
  expose book back free coding
  book = .directory~new; back = .directory~new; free = 128; coding = .false
  self~openMore:super
::method ascii unguarded
  use strict arg s
  return s~verify(xrange("00"x, "7f"x)) = 0
/* UTF-8 to a list of units, and back */
::method unitsOf unguarded
  use strict arg s
  l = .array~new; i = 1; n = s~length
  do while i <= n
    b = s~subchar(i)~c2d
    select
      when b < 128 then do; l~append(b); i = i + 1; iterate; end
      when b >= 240 then do; k = 3; v = b - 240; end
      when b >= 224 then do; k = 2; v = b - 224; end
      when b >= 192 then do; k = 1; v = b - 192; end
      otherwise self~refuse("UNSUPPORTED", "a string whose bytes are no UTF-8")
    end
    if i + k > n then self~refuse("UNSUPPORTED", "a string whose bytes are no UTF-8")
    do j = 1 to k; v = v * 64 + s~subchar(i + j)~c2d // 64; end
    i = i + k + 1
    if v < 65536 then l~append(v)
    else do; v = v - 65536; l~append(55296 + v % 1024); l~append(56320 + v // 1024); end
  end
  return l
::method utf8 unguarded
  use strict arg v
  select
    when v < 128 then return v~d2c
    when v < 2048 then return (192 + v % 64)~d2c || (128 + v // 64)~d2c
    when v < 65536 then return (224 + v % 4096)~d2c || (128 + v % 64 // 64)~d2c || (128 + v // 64)~d2c
    otherwise return (240 + v % 262144)~d2c || (128 + v % 4096 // 64)~d2c || (128 + v % 64 // 64)~d2c || (128 + v // 64)~d2c
  end
::method fromUnits unguarded
  use strict arg l
  r = .mutableBuffer~new; i = 1; n = l~items
  do while i <= n
    u = l[i]; i = i + 1
    if u >= 55296 & u < 57344 then do
      ok = .false; if u < 56320 & i <= n then if l[i] >= 56320 & l[i] < 57344 then ok = .true
      if \ok then self~refuse("UNSUPPORTED", "half of a character: a character beyond FFFF is two of an NSString's units, and one of them alone is no text")
      u = 65536 + (u - 55296) * 1024 + l[i] - 56320; i = i + 1
    end
    r~append(self~utf8(u))
  end
  return r~string
::method byteOf unguarded
  expose book back free
  use strict arg u
  if u < 128 then return u~d2c
  if \book~hasIndex(u) then do
    if free > 255 then self~refuse("UNSUPPORTED", "more than 128 different characters beyond ASCII in one run")
    book[u] = free~d2c; back[free~d2c] = u; free = free + 1
  end
  return book[u]
::method unitOf unguarded
  expose back
  use strict arg c
  if c~c2d < 128 then return c~c2d
  return back[c]
::method coded unguarded                                   /* UTF-8 in, a byte for each unit out */
  use strict arg s
  if self~ascii(s) then return s
  r = .mutableBuffer~new; do u over self~unitsOf(s); r~append(self~byteOf(u)); end
  return r~string
::method decoded2 unguarded
  use strict arg s
  if self~ascii(s) then return s
  l = .array~new; do i = 1 to s~length; l~append(self~unitOf(s~subchar(i))); end
  return self~fromUnits(l)
::attribute coding unguarded

/* the doors between the two: open only inside a method that asked for it */
::method plainText unguarded
  use strict arg s
  if self~ascii(s) then return s
  self~coding = .true; return self~coded(s)
::method needText unguarded
  use strict arg args, i, what
  s = self~needText:super(args, i, what); if self~coding then return self~coded(s)
  return s
::method newString unguarded
  use strict arg s, cls = "NSString"
  if self~coding then s = self~decoded2(s)
  return self~newString:super(s, cls)
::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  was = self~coding; self~coding = .false
  v = self~callNative:super(cls, sel, r, args, ofClass)
  self~coding = was
  return v

/* ---- letters ---- */
::attribute unicodeData private unguarded
::method letters1 private unguarded
  if \self~unicodeData~isA(.OcUnicode) then self~unicodeData = .OcUnicode~new; return self~unicodeData
::method isLetter unguarded
  use strict arg u
  if u < 128 then return u~d2c~datatype("M")
  return self~letters1~kind(u) == "L"
::method upper1 unguarded                                  /* of one unit; ß has no capital of its own */
  use strict arg u
  if u < 128 then return u~d2c~upper~c2d
  return self~letters1~upper(u)
::method lower1 unguarded                                  /* of one unit; ß has no capital of its own */
  use strict arg u
  if u < 128 then return u~d2c~lower~c2d
  return self~letters1~lower(u)
/* UTF-8 or bytes by the book: both come back as they came */
::method small unguarded
  use strict arg s
  if self~ascii(s) then return s~lower
  if self~coding then do; r = ""; do i = 1 to s~length; r = r || self~byteOf(self~lower1(self~unitOf(s~subchar(i)))); end; return r; end
  l = self~unitsOf(s); do i = 1 to l~items; l[i] = self~lower1(l[i]); end
  return self~fromUnits(l)
::method large unguarded
  use strict arg s
  if self~ascii(s) then return s~upper
  l = self~unitsOf(s); r = .array~new
  do u over l; if u = 223 then do; r~append(83); r~append(83); end; else r~append(self~upper1(u)); end
  return self~fromUnits(r)
::method xi_nsstring_uppercaseString unguarded
  use strict arg o, args
  return self~str(self~large(o~data~string))
::method xi_nsstring_lowercaseString unguarded
  use strict arg o, args
  return self~str(self~small(o~data~string))
::method xi_nsstring_capitalizedString unguarded
  use strict arg o, args
  l = self~unitsOf(o~data~string); start = .true; r = .array~new
  do u over l
    if start then do; if u = 223 then do; r~append(83); r~append(115); end; else r~append(self~upper1(u)); end; else r~append(self~lower1(u))
    start = \self~isLetter(u) & \(u >= 48 & u <= 57) & u \= 39 & u \= 8217
  end
  return self~str(self~fromUnits(r))
::method xi_nsstring_localizedUppercaseString unguarded
  use strict arg o, args
  return self~xi_nsstring_uppercaseString(o, args)
::method xi_nsstring_localizedLowercaseString unguarded
  use strict arg o, args
  return self~xi_nsstring_lowercaseString(o, args)
::method xi_nsstring_localizedCapitalizedString unguarded
  use strict arg o, args
  return self~xi_nsstring_capitalizedString(o, args)
::method xi_nsstring_uppercaseStringWithLocale_ unguarded
  use strict arg o, args
  return self~xi_nsstring_uppercaseString(o, args)
::method xi_nsstring_lowercaseStringWithLocale_ unguarded
  use strict arg o, args
  return self~xi_nsstring_lowercaseString(o, args)
::method xi_nsstring_capitalizedStringWithLocale_ unguarded
  use strict arg o, args
  return self~xi_nsstring_capitalizedString(o, args)
::method xi_nsstring_precomposedStringWithCanonicalMapping unguarded
  use strict arg o, args
  do u over self~unitsOf(o~data~string); if u >= 768 & u <= 879 then self~refuse("NOT_HERE", "putting a letter and its accent into one character"); end
  return self~str(o~data~string)

/* ---- places in a string ---- */
::method xi_nsstring_characterAtIndex_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); i = self~int(args, 1)
  if i >= s~length then self~beyond("-[NSString characterAtIndex:]", i, s~length)
  return .OcV~new("ushort", self~unitOf(s~subchar(i + 1)))
::method xi_nsstring_substringFromIndex_ unguarded
  use strict arg o, args
  i = self~int(args, 1); n = self~plainText(o~data~string)~length
  if i > n then self~throwNew("NSRangeException", "*** -[NSString substringFromIndex:]: Index" i "out of bounds; string length" n)
  return self~cut(o, i, n - i, "")
::method xi_nsstring_rangeOfString_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); f = self~needText(args, 1, "-[NSString rangeOfString:]"); p = 0
  if f \== "" then p = s~pos(f)
  if p = 0 then return self~range2(9223372036854775807, 0)
  return self~range2(p - 1, f~length)
::method xi_nsmutablestring_insertString_atIndex_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); i = self~int(args, 2); t = self~needText(args, 1, "-[NSMutableString insertString:atIndex:]")
  if i > s~length then self~beyond("-[NSMutableString insertString:atIndex:]", i, s~length)
  if self~coding then o~data = .mutableBuffer~new(self~decoded2(s~left(i) || t || s~substr(i + 1))); else o~data = .mutableBuffer~new(s~left(i) || t || s~substr(i + 1))
  return self~void
::method xi_nsmutablestring_deleteCharactersInRange_ unguarded
  use strict arg o, args
  if self~ascii(o~data~string) then return self~xi_nsmutablestring_deleteCharactersInRange_:super(o, args)
  s = self~plainText(o~data~string); r = args[1]~v; l = self~field(r, "location"); n = self~field(r, "length")
  if l + n > s~length then self~throwNew("NSRangeException", "*** -[__NSCFString deleteCharactersInRange:]: Range or index out of bounds")
  o~data = .mutableBuffer~new(self~decoded2(s~left(l) || s~substr(l + n + 1))); return self~void
::method xi_nsmutablestring_replaceCharactersInRange_withString_ unguarded
  use strict arg o, args
  v = self~xi_nsmutablestring_replaceCharactersInRange_withString_:super(o, args); if self~coding then o~data = .mutableBuffer~new(self~decoded2(o~data~string)); return v
::method xi_nsmutablestring_replaceOccurrencesOfString_withString_options_range_ unguarded
  use strict arg o, args
  v = self~xi_nsmutablestring_replaceOccurrencesOfString_withString_options_range_:super(o, args); if self~coding then o~data = .mutableBuffer~new(self~decoded2(o~data~string)); return v
::method seek unguarded
  use strict arg s, f, opt, l, n
  if opt // 2 = 1 & opt % 1024 // 2 = 0 then if \self~ascii(s) | \self~ascii(f) then return self~seek:super(self~small(s), self~small(f), opt - 1, l, n)
  return self~seek:super(s, f, opt, l, n)
::method spans private unguarded                           /* the characters a reader sees: start and length */
  use strict arg s, l, n
  r = .array~new; i = l + 1; e = l + n
  do while i <= e
    j = i; u = self~unitOf(s~subchar(j)); j = j + 1 + (u >= 55296 & u < 56320)
    if u >= 57344 | u < 55296 | .true then do while j <= e
      w = self~unitOf(s~subchar(j)); w2 = 0; if w = 55356 & j < e then w2 = self~unitOf(s~subchar(j + 1))
      if (w >= 768 & w <= 879) | w = 65039 | w = 8419 then do; j = j + 1; iterate; end          /* accents, and the sign for a picture */
      if w = 55356 & w2 >= 57339 & w2 <= 57343 then do; j = j + 2; iterate; end                 /* a skin colour */
      if w = 8205 & j < e then do; w2 = self~unitOf(s~subchar(j + 1)); j = j + 2 + (w2 >= 55296 & w2 < 56320); iterate; end      /* joined */
      leave
    end
    if u = 13 & j <= e then if s~subchar(j) == "0a"x then j = j + 1
    if u = 55356 & i + 3 <= e then do                                                          /* a flag is two letters */
      a = self~unitOf(s~subchar(i + 1)); b = self~unitOf(s~subchar(i + 2)); c = self~unitOf(s~subchar(i + 3))
      if a >= 56806 & a <= 56831 & b = 55356 & c >= 56806 & c <= 56831 then j = i + 4
    end
    r~append(.array~of(i - 1, min(j, e + 1) - i)); i = j
  end
  return r
::method pieces unguarded
  use strict arg s, l, n, how
  if self~ascii(s) then return self~pieces:super(s, l, n, how)
  if how // 256 = 2 then return self~spans(s, l, n)
  if how // 256 = 3 then do
    r = .array~new; i = l + 1; e = l + n
    do while i <= e
      if \self~wordy(s, i) then do; i = i + 1; iterate; end
      j = i; do while j <= e; if \self~wordy(s, j) then leave; j = j + 1; end
      r~append(.array~of(i - 1, j - i)); i = j
    end
    return r
  end
  return self~pieces:super(s, l, n, how)
::method wordy private unguarded
  use strict arg s, i
  u = self~unitOf(s~subchar(i)); return self~isLetter(u) | (u >= 48 & u <= 57) | u = 39 | u = 8217 | (u >= 768 & u <= 879)
::method xi_nsstring_rangeOfComposedCharacterSequenceAtIndex_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); i = self~int(args, 1)
  if i >= s~length then self~beyond("-[NSString rangeOfComposedCharacterSequenceAtIndex:]", i, s~length)
  do p over self~spans(s, 0, s~length); if i >= p[1] & i < p[1] + p[2] then return self~range2(p[1], p[2]); end
::method xi_nsstring_getCharacters_range_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); r = self~rangeIn(args[2], s~length, "-[NSString getCharacters:range:]"); p = .OcV~new("^ushort", self~convert(args[1], "^ushort"))
  do i = 1 to r[2]; self~store(self~pointed(self~shift(p, .OcV~new("long", i - 1))), .OcV~new("ushort", self~unitOf(s~subchar(r[1] + i)))); end
  return self~void
::method fromChars private unguarded
  use strict arg args
  n = self~convert(args[2], "ulong"); l = .array~new
  do i = 0 to n - 1; l~append(self~load(self~pointed(self~shift(args[1], .OcV~new("long", i))))~v); end
  return self~fromUnits(l)
::method xi_nsstring_initWithCharacters_length_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~fromChars(args)); return .OcV~new("@NSString", o)
::method xc_nsstring_stringWithCharacters_length_ unguarded
  use strict arg c, args
  return self~str(self~fromChars(args), c~name)

/* ---- order ---- */
::constant bases "A A A A A A AE C E E E E I I I I D N O O O O O * O U U U U Y TH ss a a a a a a ae c e e e e i i i i d n o o o o o / o u u u u y th y"
::method bare private unguarded                            /* without accents, for the order of a dictionary */
  use strict arg s
  if self~ascii(s) then return s
  l = self~pointsOf(s); r = ""
  do u over l
    select
      when u >= 192 & u <= 255 then r = r || self~bases~word(u - 191)
      when u >= 768 & u <= 879 then nop
      when u >= 256 & u <= 382 then do
        x = "AaAaAaCcCcCcCcDdDdEeEeEeEeEeGgGgGgGgHhHhIiIiIiIiIiIiJjKkkLlLlLlLlLlNnNnNnnNnOoOoOoOoRrRrRrSsSsSsSsTtTtTtUuUuUuUuUuUuWwYyYZzZzZz"; r = r || x~subchar(u - 255)
      end
      otherwise r = r || self~utf8(u)
    end
  end
  return r
::method localized unguarded
  use strict arg a, b
  if self~ascii(a) & self~ascii(b) then return self~localized:super(a, b)
  c = self~small(self~bare(a))~compareTo(self~small(self~bare(b))); if c \= 0 then return c
  c = self~small(a)~compareTo(self~small(b)); if c \= 0 then return c
  return -a~compareTo(b)
::method xi_nsstring_localizedCaseInsensitiveCompare_ unguarded
  use strict arg o, args
  a = o~data~string; b = self~needText(args, 1, "localizedCaseInsensitiveCompare:"); c = self~small(self~bare(a))~compareTo(self~small(self~bare(b)))
  if c = 0 then c = self~small(a)~compareTo(self~small(b))
  return .OcV~new("long", c)
::method xi_nsstring_localizedStandardCompare_ unguarded
  use strict arg o, args
  a = o~data~string; b = self~needText(args, 1, "localizedStandardCompare:"); c = self~natural(self~small(self~bare(a)), self~small(self~bare(b)))
  if c = 0 then c = self~localized(a, b)
  return .OcV~new("long", c)
::method xi_nsstring_caseInsensitiveCompare_ unguarded
  use strict arg o, args
  return self~order(self~small(o~data~string), self~small(self~needText(args, 1, "caseInsensitiveCompare:")))
::method xi_nsstring_compare_options_ unguarded
  use strict arg o, args
  a = o~data~string; b = self~needText(args, 1, "compare:options:"); opt = args[2]~v
  if opt // 2 = 1 then do; a = self~small(a); b = self~small(b); end
  if opt % 128 // 2 = 1 then do; a = self~bare(a); b = self~bare(b); end
  if opt % 64 // 2 = 1 then return .OcV~new("long", self~natural(a, b))
  return .OcV~new("long", a~compareTo(b))
::method xi_nsstring_stringByFoldingWithOptions_locale_ unguarded
  use strict arg o, args
  s = o~data~string; opt = args[1]~v
  if opt // 2 = 1 then s = self~small(s); if opt % 128 // 2 = 1 then s = self~bare(s)
  return self~str(s)

/* ---- sets of characters: ASCII as it is, then ff and a rule for the rest ----
 *  L letters, U capitals, S small ones, A letters, =n.n. just these; ! turns it round */
::method setBytes unguarded
  use strict arg d                               /* the bytes that are in it, those of the book too */
  parse var d a "ff"x rule
  a = a~changeStr("fd"x, "")                                  /* the mark of a set that a real machine has more in: OcSundry */
  if rule == "" | \self~coding then return a
  do i = 128 to 255
    c = i~d2c; u = self~unitOf(c); if u == .nil then leave
    if self~ruled(rule, u) then a = a || c
  end
  return a
::method ruled private unguarded
  use strict arg rule, u
  if rule == "" then return .false
  if rule~left(1) == "!" then return \self~ruled(rule~substr(2), u)
  if rule~pos("|") > 0 then do; parse var rule x "|" y; return self~ruled(x, u) | self~ruled(y, u); end
  select case rule~left(1)
    when "L" then return self~isLetter(u)
    when "A" then return self~letters1~kind(u) \== "0"
    when "U" then return self~isLetter(u) & self~lower1(u) \= u
    when "S" then return self~isLetter(u) & (self~upper1(u) \= u | u = 223)
    when "P" then return wordpos(u, "161 167 171 182 183 187 191 8208 8209 8210 8211 8212 8213 8214 8215 8216 8217 8218 8220 8221 8222 8224 8225 8226 8230 8240 8249 8250 8251 12289 12290") > 0
    when "W" then return u = 160 | (u >= 8192 & u <= 8203) | u = 12288 | u = 8239 | u = 8287
    when "R" then do; parse var rule 2 x "-" y; return u >= x & u <= y; end
    otherwise return (rule || ".")~pos("=" || u || ".") > 0 | (rule || ".")~pos("." || u || ".") > 0
  end
::method xc_nscharacterset_nonBaseCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars("ff"x || "R768-879")
::method xc_nscharacterset_letterCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~upperOnes || self~lowerOnes || "ff"x || "L")
::method xc_nscharacterset_alphanumericCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~upperOnes || self~lowerOnes || self~digitOnes || "ff"x || "A")
::method xc_nscharacterset_uppercaseLetterCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~upperOnes || "ff"x || "U")
::method xc_nscharacterset_lowercaseLetterCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~lowerOnes || "ff"x || "S")
::method xc_nscharacterset_punctuationCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars("!""#%&'()*,-./:;?@[\]_{}" || "ff"x || "P")
::method xc_nscharacterset_symbolCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars("$+<=>^`|~" || "ff"x || "=162.163.164.165.166.168.169.172.174.175.176.177.180.184.215.247.8364.8482")
::method xc_nscharacterset_controlCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(xrange("00"x, "1f"x) || "7f"x)
::method xc_nscharacterset_whitespaceCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(" " || "09"x || "ff"x || "W")
::method xc_nscharacterset_whitespaceAndNewlineCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(" " || "090a0b0c0d"x || "ff"x || "W")
::method xc_nscharacterset_characterSetWithCharactersInString_ unguarded
  use strict arg c, args
  s = self~needText(args, 1, "characterSet.."); a = ""; r = ""
  if self~ascii(s) then return self~setOfChars(s)
  do u over self~unitsOf(s)
    if u < 128 then do; a = a || u~d2c; iterate; end
    if u >= 55296 & u < 57344 then self~refuse("UNSUPPORTED", "a character set with characters beyond FFFF")
    if r == "" then r = "=" || u; else r = r || "." || u
  end
  return self~setOfChars(a || "ff"x || r)
::method xc_nscharacterset_characterSetWithRange_ unguarded
  use strict arg c, args
  l = self~field(args[1]~v, "location"); n = self~field(args[1]~v, "length"); a = ""; do i = l to min(127, l + n - 1); a = a || i~d2c; end
  if l + n > 128 then a = a || "ff"x || "R" || max(l, 128) || "-" || l + n - 1
  return self~setOfChars(a)
::method xi_nscharacterset_invertedSet unguarded
  use strict arg o, args
  parse value o~data with a "ff"x rule
  b = ""; do i = 0 to 127; if a~pos(i~d2c) = 0 then b = b || i~d2c; end
  if rule~left(1) == "!" then rule = rule~substr(2); else rule = "!" || rule
  if rule == "" then return self~setOfChars(b)
  return self~setOfChars(b || "ff"x || rule)
::method xi_nscharacterset_characterIsMember_ unguarded
  use strict arg o, args
  parse value o~data with a "ff"x rule; v = args[1]~v
  if v < 128 then return self~bool(a~pos(v~d2c) > 0)
  if rule == "!" then return self~bool(.true)
  return self~bool(self~ruled(rule, v))
::method xi_nsstring_rangeOfCharacterFromSet_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); set = self~setBytes(args[1]~v~data); p = 0; if set \== "" then p = s~verify(set, "M")
  if p = 0 then return self~range2(9223372036854775807, 0)
  n = 1; u = self~unitOf(s~subchar(p)); if u >= 55296 & u < 56320 then n = 2
  return self~range2(p - 1, n)
::method xi_nsstring_componentsSeparatedByCharactersInSet_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); f = self~setBytes(args[1]~v~data); l = .array~new
  do forever; p = 0; if f \== "" & s \== "" then p = s~verify(f, "M"); if p = 0 then leave; l~append(s~left(p - 1)); s = s~substr(p + 1); end
  l~append(s); return self~textsOf(l)
::method xi_nsstring_stringByTrimmingCharactersInSet_ unguarded
  use strict arg o, args
  c = self~obj(args, 1)
  if c == .nil then self~throwNew("NSInvalidArgumentException", "*** stringByTrimmingCharactersInSet: nil argument")
  s = self~plainText(o~data~string); set = self~setBytes(c~data); if set == "" then return self~str(s)
  p = s~verify(set); if p = 0 then return self~str("")
  return self~str(s~reverse~substr(s~reverse~verify(set))~reverse~substr(p))

/* ---- NSScanner keeps its text by the book ---- */
::method scanning private unguarded
  use strict arg o
  if \self~ascii(o~data["text"]) then self~coding = .true
::method skipOn unguarded
  use strict arg o
  self~scanning(o); d = o~data; had = d["skip"]; d["skip"] = self~setBytes(had); r = self~skipOn:super(o); d["skip"] = had
  return r
::method scannedSet unguarded
  use strict arg o, set, how, p
  self~scanning(o); return self~scannedSet:super(o, self~setBytes(set), how, p)
::method xi_nsscanner_scanString_intoString_ unguarded
  use strict arg o, args
  self~scanning(o); return self~xi_nsscanner_scanString_intoString_:super(o, args)
::method xi_nsscanner_string unguarded
  use strict arg o, args
  self~scanning(o); return self~xi_nsscanner_string:super(o, args)
