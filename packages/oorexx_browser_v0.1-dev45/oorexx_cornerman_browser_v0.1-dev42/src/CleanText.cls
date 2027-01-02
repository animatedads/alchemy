/* CleanText.cls - text from a page or a form as a person may be shown it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. A file of its own since 24 Dec 2026, because the MI's side of
   a µMI shows approvals and has no browser in it.                          */
::class CleanText public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method decode class
  use strict arg s
  s = s~changeStr("+", " ")
  if s~pos("%") = 0 then return s
  parse var s out "%" rest
  do piece over rest~makeArray("%")
    if piece~left(2)~datatype("X") & piece~length >= 2 then out = out || piece~left(2)~x2c || piece~substr(3)
    else out = out || "%" || piece
  end
  return out
::method clean class
  /* UTF-8 without what a person cannot see: control characters, zero-width
     and direction marks, and the invisible "tag" letters, all of which can
     carry words that only a program reads */
  use strict arg s
  if s~verify(xrange("80"x, "ff"x), "M") > 0 then do
    if \.CleanText~isUtf8(s) then s = .CleanText~fromLatin(s)
    if s~pos("e280"x) > 0 then do
      do i = 139 to 143                                    /* U+200B-200F */
        s = s~changeStr("e280"x || d2c(i), "")
      end
      do i = 168 to 174                                    /* U+2028-202E */
        s = s~changeStr("e280"x || d2c(i), "")
      end
    end
    if s~pos("e281"x) > 0 then do i = 160 to 175           /* U+2060-206F */
      s = s~changeStr("e281"x || d2c(i), "")
    end
    s = s~changeStr("efbbbf"x, "")~changeStr("c2ad"x, "")
    if s~pos("f3a0"x) > 0 then do a = 128 to 131           /* U+E0000-E00FF */
      do while s~pos("f3a0"x || d2c(a)) > 0
        p = s~pos("f3a0"x || d2c(a))
        s = s~delStr(p, 4)
      end
    end
  end
  keep = "090a"x
  bad = xrange("00"x, "08"x) || "0b0c0d"x || xrange("0e"x, "1f"x) || "7f"x
  if s~verify(bad, "M") > 0 then s = s~translate("", bad, " ")
  return s
::method isUtf8 class
  use strict arg s
  i = s~verify(xrange("80"x, "ff"x), "M")
  do while i > 0
    b = s~subchar(i)~c2d
    select
      when b >= 194 & b <= 223 then n = 1
      when b >= 224 & b <= 239 then n = 2
      when b >= 240 & b <= 244 then n = 3
      otherwise return 0
    end
    tail = s~substr(i + 1, n, "00"x)
    if tail~verify(xrange("80"x, "bf"x)) > 0 then return 0
    second = tail~subchar(1)~c2d
    if (b = 224 & second < 160) | (b = 237 & second > 159) | (b = 240 & second < 144) | (b = 244 & second > 143) then return 0
    if i + n + 1 > s~length then return 1
    i = s~verify(xrange("80"x, "ff"x), "M", i + n + 1)
  end
  return 1
::method fromLatin class
  use strict arg s
  out = .MutableBuffer~new
  do i = 1 to s~length
    c = s~subchar(i)
    if c < "80"x then out~append(c)
    else out~append(.JsonText~utf8(c~c2d))
  end
  return out~string
::requires "JsonText.cls"
