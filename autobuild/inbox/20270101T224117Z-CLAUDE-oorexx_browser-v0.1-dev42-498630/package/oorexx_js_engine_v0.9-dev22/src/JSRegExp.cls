/* Rexxmas - JavaScript regular expressions, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).

   A small explicitly-scoped backtracking matcher, written for
   ECMAScript semantics rather than translated to rxregexp.cls
   (whose syntax and capture behaviour diverge from JS: no \b,
   no non-greedy quantifiers, no i/g/m flags as JS means them).

   Supported:
   - literals, . (dotAll with s flag), escapes \n \r \t \f \v \0
     \xHH \uHHHH \u{...} \cX and escaped punctuation; a \u high
     surrogate immediately followed by a \u low surrogate combines
     into one code point
   - character classes [abc] [a-z] [^...] with \d \D \w \W \s \S
     inside and out; [] matches nothing, [^] matches anything
   - anchors ^ $ (multiline with m), word boundaries \b \B
     (ASCII word characters, as in JS even with u)
   - alternation |, capturing groups (...), non-capturing (?:...),
     named groups (?<name>...) (duplicate names are a SyntaxError),
     lookahead (?=...) (?!...), lookbehind (?<=...) (?<!...)
     of any length, backreferences \1-\9 and \k<name>
   - greedy and non-greedy quantifiers * + ? {n} {n,} {n,m}
   - flags d g i m s u v y (canonical order d g i m s u v y);
     u and v together are a SyntaxError. y is sticky (the match
     must start exactly at the search position), d asks the
     caller to build match indices.
   - unicode property escapes \p{...} / \P{...} with the u or v
     flag, inside and outside classes: general categories
     L/Letter, Lu, Ll, N/Number, Nd, the binary properties
     Alphabetic, White_Space, ASCII, Any, Uppercase, Lowercase,
     Emoji, and Script=/sc= Greek, Latin, Cyrillic, Han,
     Hiragana, Katakana, Hebrew, Arabic, Hangul, Thai,
     Devanagari, Common. The range tables are documented
     approximations covering ASCII and Latin-1 exactly and the
     common blocks of the named scripts; they are not the full
     Unicode Character Database. Without u/v, \p and \P are the
     Annex B identity escapes (literal p / P).
   - v flag: unicode semantics plus set notation in classes:
     nested classes, intersection &&, subtraction --, and string
     alternatives \q{ab|cd} (a class may then match more than
     one code point; the longest matching alternative wins).

   String model: Rexxmas strings are byte strings and code points
   above U+00FF arrive as UTF-8 byte sequences. The matcher
   therefore decodes one code point at a time from UTF-8 (a byte
   that is not part of a valid UTF-8 sequence is taken as the
   Latin-1 code point of the same value, so raw Latin-1 text and
   \xHH escapes still match). This decoding is used with and
   without u/v, so . and classes always consume a whole code
   point rather than one byte of it; u/v additionally turn on
   \p escapes, strict escape validation, and (in v) set notation.
   Positions - match index, lastIndex, d indices - remain byte
   offsets into the Rexxmas string, not UTF-16 code-unit offsets;
   for ASCII and Latin-1 text the two coincide. A lone surrogate
   is carried as its three-byte WTF-8 encoding and matches only
   itself. Case-insensitive matching folds ASCII, Latin-1,
   Greek and Cyrillic capitals (plus Kelvin sign and long s);
   it is not full Unicode case folding.

   Lookbehind is matched by trying every code-point boundary at
   or before the current position as the start of the assertion
   and requiring it to end exactly here, so variable-length
   lookbehind works and captures inside a positive lookbehind
   are kept. Because the assertion is matched forwards from the
   earliest boundary rather than backwards as the spec does,
   which capture an ambiguous lookbehind yields can differ from
   a spec engine; whether it matches does not.

   Captures inside a repeated group are not reset between
   iterations as the spec requires in some cases. A step budget
   stops catastrophic backtracking with an error instead of
   hanging. */

::class JSRegExpEngine public
::constant module_version "0.9-dev20"
::constant module_lastChanged "2027-01-01"

::method compile class unguarded
  use strict arg pattern, flags
  engine = .JSRegExpEngine~new(pattern, flags)
  out = .directory~new
  out["engine"] = engine
  out["flags"] = engine~flags
  out["global"] = engine~isGlobal
  out["ignoreCase"] = engine~isIgnoreCase
  out["multiline"] = engine~isMultiline
  out["dotAll"] = engine~isDotAll
  out["sticky"] = engine~isSticky
  out["unicode"] = engine~isUnicode
  out["unicodeSets"] = engine~isUnicodeSets
  out["hasIndices"] = engine~hasIndicesFlag
  return out

::method init unguarded
  expose pattern flags ignoreCase multiline dotAll globalFlag sticky unicodeFlag unicodeSets hasIndices groupCount groupNames groupNameIndex pendingNamedRefs pendingNumericRefs ast parsePos parseLen steps
  use strict arg pattern, flagsIn
  ignoreCase = 0
  multiline = 0
  dotAll = 0
  globalFlag = 0
  sticky = 0
  unicodeFlag = 0
  unicodeSets = 0
  hasIndices = 0
  seen = ""
  do i = 1 to length(flagsIn)
    f = substr(flagsIn, i, 1)
    if pos(f, "dgimsuvy") = 0 then do
      raise syntax 93.900 additional ("SyntaxError: Invalid regular expression flag '"f"'")
    end
    if pos(f, seen) > 0 then do
      raise syntax 93.900 additional ("SyntaxError: Duplicate regular expression flag '"f"'")
    end
    seen = seen || f
    if f = "d" then hasIndices = 1
    if f = "g" then globalFlag = 1
    if f = "i" then ignoreCase = 1
    if f = "m" then multiline = 1
    if f = "s" then dotAll = 1
    if f = "u" then unicodeFlag = 1
    if f = "v" then unicodeSets = 1
    if f = "y" then sticky = 1
  end
  if unicodeFlag then do
    if unicodeSets then do
      raise syntax 93.900 additional ("SyntaxError: Invalid regular expression flags: u and v cannot be combined")
    end
  end
  flags = ""
  if hasIndices then flags = flags || "d"
  if globalFlag then flags = flags || "g"
  if ignoreCase then flags = flags || "i"
  if multiline then flags = flags || "m"
  if dotAll then flags = flags || "s"
  if unicodeFlag then flags = flags || "u"
  if unicodeSets then flags = flags || "v"
  if sticky then flags = flags || "y"
  groupCount = 0
  groupNames = .array~new
  groupNameIndex = .directory~new
  pendingNamedRefs = .array~new
  pendingNumericRefs = .array~new
  parsePos = 1
  parseLen = length(pattern)
  steps = 0
  ast = self~parseAlt
  if parsePos <= parseLen then do
    self~regexError("unexpected '"substr(pattern, parsePos, 1)"'")
  end
  do refName over pendingNamedRefs
    if \groupNameIndex~hasIndex(refName) then do
      self~regexError("invalid capture group name in \k<"refName">")
    end
  end
  if self~isUnicodeMode then do
    do refIdx over pendingNumericRefs
      if refIdx > groupCount then do
        self~regexError("invalid escape: backreference \"refIdx" has no group")
      end
    end
  end

::method flags unguarded
  expose flags
  return flags
::method isGlobal unguarded
  expose globalFlag
  return globalFlag
::method isIgnoreCase unguarded
  expose ignoreCase
  return ignoreCase
::method isMultiline unguarded
  expose multiline
  return multiline
::method isDotAll unguarded
  expose dotAll
  return dotAll
::method isSticky unguarded
  expose sticky
  return sticky
::method isUnicode unguarded
  expose unicodeFlag
  return unicodeFlag
::method isUnicodeSets unguarded
  expose unicodeSets
  return unicodeSets
::method isUnicodeMode unguarded
  expose unicodeFlag unicodeSets
  if unicodeFlag then return 1
  return unicodeSets
::method hasIndicesFlag unguarded
  expose hasIndices
  return hasIndices
::method groupCount unguarded
  expose groupCount
  return groupCount
::method groupNamesList unguarded
  expose groupNames
  return groupNames
::method hasNamedGroups unguarded
  expose groupNameIndex
  return groupNameIndex~items > 0
::method pattern unguarded
  expose pattern
  return pattern

::method regexError unguarded
  expose pattern
  use strict arg msg
  raise syntax 93.900 additional ("SyntaxError: Invalid regular expression /"pattern"/: "msg)

/* ---- code point decoding over the byte string ---- */

/* One code point at 0-based byte position pos: a directory with
   "cp" and byte "len". Valid UTF-8 decodes; anything else is the
   single byte as a Latin-1 code point. */
::method decodeUnit unguarded
  use strict arg str, pos
  out = .directory~new
  total = length(str)
  if pos >= total then do
    out["cp"] = -1
    out["len"] = 0
    return out
  end
  b0 = c2d(substr(str, pos + 1, 1))
  if b0 < 128 then do
    out["cp"] = b0
    out["len"] = 1
    return out
  end
  need = 0
  cp = 0
  minCp = 0
  if b0 >= 194 then do
    if b0 <= 223 then do
      need = 1
      cp = b0 - 192
      minCp = 128
    end
  end
  if b0 >= 224 then do
    if b0 <= 239 then do
      need = 2
      cp = b0 - 224
      minCp = 2048
    end
  end
  if b0 >= 240 then do
    if b0 <= 244 then do
      need = 3
      cp = b0 - 240
      minCp = 65536
    end
  end
  if need = 0 then do
    out["cp"] = b0
    out["len"] = 1
    return out
  end
  if pos + need >= total + 1 then do
    out["cp"] = b0
    out["len"] = 1
    return out
  end
  do k = 1 to need
    bk = c2d(substr(str, pos + 1 + k, 1))
    if bk < 128 then do
      out["cp"] = b0
      out["len"] = 1
      return out
    end
    if bk > 191 then do
      out["cp"] = b0
      out["len"] = 1
      return out
    end
    cp = cp * 64 + (bk - 128)
  end
  if cp < minCp then do
    out["cp"] = b0
    out["len"] = 1
    return out
  end
  if cp > 1114111 then do
    out["cp"] = b0
    out["len"] = 1
    return out
  end
  out["cp"] = cp
  out["len"] = need + 1
  return out

/* Code point of the unit ending at pos (pos exclusive), or -1. */
::method prevCp unguarded
  use strict arg str, pos
  if pos <= 0 then return -1
  do back = 1 to 4
    start = pos - back
    if start < 0 then leave
    unit = self~decodeUnit(str, start)
    if start + unit["len"] = pos then return unit["cp"]
  end
  return c2d(substr(str, pos, 1))

/* Position after the code point at pos, for advancing past an
   empty match. */
::method advanceIndex unguarded
  use strict arg str, pos
  if pos >= length(str) then return pos + 1
  unit = self~decodeUnit(str, pos)
  return pos + unit["len"]

::method foldCp unguarded
  use strict arg cp
  if cp >= 65 then do
    if cp <= 90 then return cp + 32
  end
  if cp >= 192 then do
    if cp <= 222 then do
      if cp \= 215 then return cp + 32
    end
  end
  if cp = 376 then return 255
  if cp >= 913 then do
    if cp <= 937 then do
      if cp \= 930 then return cp + 32
    end
  end
  if cp = 962 then return 963
  if cp >= 1040 then do
    if cp <= 1071 then return cp + 32
  end
  if cp >= 1024 then do
    if cp <= 1039 then return cp + 80
  end
  if cp = 8490 then return 107
  if cp = 383 then return 115
  return cp

::method cpEq unguarded
  expose ignoreCase
  use strict arg a, b
  if a = b then return 1
  if ignoreCase then return self~foldCp(a) = self~foldCp(b)
  return 0

/* ---- pattern parser ---- */

::method peekPat unguarded
  expose pattern parsePos parseLen
  use arg offset = 0
  p = parsePos + offset
  if p > parseLen then return ""
  return substr(pattern, p, 1)

::method parseAlt unguarded
  expose parsePos
  branches = .array~new
  branches~append(self~parseSeq)
  do while self~peekPat = "|"
    parsePos = parsePos + 1
    branches~append(self~parseSeq)
  end
  node = .directory~new
  node["kind"] = "alt"
  node["branches"] = branches
  return node

::method parseSeq unguarded
  expose parsePos
  items = .array~new
  do forever
    c = self~peekPat
    if c == "" then leave
    if c = "|" then leave
    if c = ")" then leave
    items~append(self~parseTerm)
  end
  node = .directory~new
  node["kind"] = "seq"
  node["items"] = items
  return node

::method parseTerm unguarded
  expose parsePos
  atom = self~parseAtom
  c = self~peekPat
  min = -1
  max = -1
  select
    when c = "*" then do
      min = 0
      max = -1
      parsePos = parsePos + 1
    end
    when c = "+" then do
      min = 1
      max = -1
      parsePos = parsePos + 1
    end
    when c = "?" then do
      min = 0
      max = 1
      parsePos = parsePos + 1
    end
    when c = "{" then do
      q = self~tryBraceQuantifier
      if q~identityHash \== .nil~identityHash then do
        min = q["min"]
        max = q["max"]
      end
    end
    otherwise nop
  end
  if min < 0 then return atom
  greedy = 1
  if self~peekPat = "?" then do
    greedy = 0
    parsePos = parsePos + 1
  end
  node = .directory~new
  node["kind"] = "repeat"
  node["child"] = atom
  node["min"] = min
  node["max"] = max
  node["greedy"] = greedy
  return node

/* {n} {n,} {n,m}; a brace that is not a valid quantifier is a
   literal in JS (outside u/v mode), so failure here leaves the
   position untouched. */
::method tryBraceQuantifier unguarded
  expose pattern parsePos parseLen
  save = parsePos
  parsePos = parsePos + 1
  minText = ""
  do while parsePos <= parseLen
    if \datatype(self~peekPat, "W") then leave
    minText = minText || self~peekPat
    parsePos = parsePos + 1
  end
  if minText == "" then do
    parsePos = save
    return .nil
  end
  max = minText + 0
  if self~peekPat = "," then do
    parsePos = parsePos + 1
    maxText = ""
    do while parsePos <= parseLen
      if \datatype(self~peekPat, "W") then leave
      maxText = maxText || self~peekPat
      parsePos = parsePos + 1
    end
    if maxText == "" then max = -1
    else max = maxText + 0
  end
  if self~peekPat \= "}" then do
    parsePos = save
    return .nil
  end
  parsePos = parsePos + 1
  if max >= 0 then do
    if max < minText then self~regexError("numbers out of order in {} quantifier")
  end
  out = .directory~new
  out["min"] = minText + 0
  out["max"] = max
  return out

/* Consume one code point of pattern text, returning its bytes. */
::method takePatternUnit unguarded
  expose pattern parsePos
  unit = self~decodeUnit(pattern, parsePos - 1)
  text = substr(pattern, parsePos, unit["len"])
  parsePos = parsePos + unit["len"]
  return text

::method charNode unguarded
  use strict arg text
  node = .directory~new
  node["kind"] = "char"
  node["char"] = text
  node["cp"] = self~decodeUnit(text, 0)["cp"]
  return node

::method charItem unguarded
  use strict arg text
  item = .directory~new
  item["kind"] = "char"
  item["char"] = text
  item["cp"] = self~decodeUnit(text, 0)["cp"]
  return item

/* Group name after (?< or \k<, up to and including the >.
   The < is already consumed. */
::method parseGroupName unguarded
  expose parsePos
  name = ""
  do forever
    c = self~peekPat
    if c == "" then self~regexError("unterminated capture group name")
    if c = ">" then do
      parsePos = parsePos + 1
      leave
    end
    if c2d(c) >= 128 then do
      name = name || self~takePatternUnit
      iterate
    end
    if datatype(c, "A") then do
      name = name || c
      parsePos = parsePos + 1
      iterate
    end
    if datatype(c, "W") then do
      name = name || c
      parsePos = parsePos + 1
      iterate
    end
    if c = "_" then do
      name = name || c
      parsePos = parsePos + 1
      iterate
    end
    if c = "$" then do
      name = name || c
      parsePos = parsePos + 1
      iterate
    end
    self~regexError("invalid capture group name")
  end
  if name == "" then self~regexError("empty capture group name")
  first = substr(name, 1, 1)
  if datatype(first, "W") then self~regexError("invalid capture group name '"name"'")
  return name

::method parseAtom unguarded
  expose parsePos groupCount groupNames groupNameIndex
  c = self~peekPat
  select
    when c = "(" then do
      parsePos = parsePos + 1
      index = 0
      if self~peekPat = "?" then do
        parsePos = parsePos + 1
        k = self~peekPat
        if k = ":" then parsePos = parsePos + 1
        else if k = "=" then do
          parsePos = parsePos + 1
          node = .directory~new
          node["kind"] = "lookahead"
          node["positive"] = 1
          node["child"] = self~parseAlt
          self~expectPat(")")
          return node
        end
        else if k = "!" then do
          parsePos = parsePos + 1
          node = .directory~new
          node["kind"] = "lookahead"
          node["positive"] = 0
          node["child"] = self~parseAlt
          self~expectPat(")")
          return node
        end
        else if k = "<" then do
          after = self~peekPat(1)
          if after = "=" then do
            parsePos = parsePos + 2
            node = .directory~new
            node["kind"] = "lookbehind"
            node["positive"] = 1
            node["child"] = self~parseAlt
            self~expectPat(")")
            return node
          end
          if after = "!" then do
            parsePos = parsePos + 2
            node = .directory~new
            node["kind"] = "lookbehind"
            node["positive"] = 0
            node["child"] = self~parseAlt
            self~expectPat(")")
            return node
          end
          parsePos = parsePos + 1
          gname = self~parseGroupName
          if groupNameIndex~hasIndex(gname) then do
            self~regexError("duplicate capture group name '"gname"'")
          end
          groupCount = groupCount + 1
          index = groupCount
          groupNames[index] = gname
          groupNameIndex[gname] = index
        end
        else self~regexError("unsupported group syntax '(?"k"'")
      end
      else do
        groupCount = groupCount + 1
        index = groupCount
      end
      if index > 0 then do
        if groupNames~hasIndex(index) = 0 then groupNames[index] = .nil
      end
      node = .directory~new
      node["kind"] = "group"
      node["index"] = index
      node["child"] = self~parseAlt
      self~expectPat(")")
      return node
    end
    when c = "[" then return self~parseClass
    when c = "." then do
      parsePos = parsePos + 1
      node = .directory~new
      node["kind"] = "dot"
      return node
    end
    when c = "^" then do
      parsePos = parsePos + 1
      node = .directory~new
      node["kind"] = "anchorStart"
      return node
    end
    when c = "$" then do
      parsePos = parsePos + 1
      node = .directory~new
      node["kind"] = "anchorEnd"
      return node
    end
    when c = "\" then do
      parsePos = parsePos + 1
      return self~parseEscape(0)
    end
    when wordpos(c, "* + ?") > 0 then do
      self~regexError("nothing to repeat")
    end
    otherwise do
      return self~charNode(self~takePatternUnit)
    end
  end

::method expectPat unguarded
  expose parsePos
  use strict arg c
  if self~peekPat \= c then self~regexError("expected '"c"'")
  parsePos = parsePos + 1
  return self

/* Escape outside (inClass=0) or inside a character class.
   Returns a node; inside a class, class items are returned as
   item directories. */
::method parseEscape unguarded
  expose parsePos pendingNamedRefs pendingNumericRefs
  use strict arg inClass
  c = self~peekPat
  if c == "" then self~regexError("trailing backslash")
  parsePos = parsePos + 1
  if wordpos(c, "d D w W s S") > 0 then do
    item = .directory~new
    item["kind"] = "classCode"
    item["code"] = lower(c)
    item["negated"] = datatype(c, "U")
    if inClass then return item
    node = .directory~new
    node["kind"] = "class"
    node["negated"] = 0
    node["items"] = .array~of(item)
    node["intersectWith"] = .nil
    node["subtractWith"] = .nil
    return node
  end
  if c = "p" then do
    if self~isUnicodeMode then return self~parsePropertyEscape(inClass, 0)
  end
  if c = "P" then do
    if self~isUnicodeMode then return self~parsePropertyEscape(inClass, 1)
  end
  if c = "q" then do
    if inClass then do
      if self~isUnicodeSets then do
        if self~peekPat = "{" then return self~parseStringSetEscape
      end
    end
  end
  if c = "k" then do
    if inClass then do
      if self~isUnicodeMode then self~regexError("invalid escape \k in character class")
    end
    if \inClass then do
      if self~peekPat = "<" then do
        parsePos = parsePos + 1
        gname = self~parseGroupName
        pendingNamedRefs~append(gname)
        node = .directory~new
        node["kind"] = "backref"
        node["index"] = 0
        node["name"] = gname
        return node
      end
      if self~isUnicodeMode then self~regexError("invalid escape \k")
    end
  end
  if c = "b" then do
    if inClass then return self~charItem("08"x)
    node = .directory~new
    node["kind"] = "boundary"
    node["negated"] = 0
    return node
  end
  if c = "B" then do
    if inClass then do
      if self~isUnicodeMode then self~regexError("invalid escape \B in character class")
      return self~charItem("B")
    end
    node = .directory~new
    node["kind"] = "boundary"
    node["negated"] = 1
    return node
  end
  if datatype(c, "W") then do
    if c \= "0" then do
      if \inClass then do
        pendingNumericRefs~append(c % 1)
        node = .directory~new
        node["kind"] = "backref"
        node["index"] = c + 0
        node["name"] = .nil
        return node
      end
    end
  end
  if c = "u" then do
    ch = self~parseUnicodeEscapeText
    if inClass then return self~charItem(ch)
    return self~charNode(ch)
  end
  if self~isUnicodeMode then do
    if datatype(c, "A") then do
      if wordpos(c, "n r t f v x c") = 0 then do
        self~regexError("invalid escape \"c)
      end
    end
    if datatype(c, "W") then do
      if c \= "0" then do
        if inClass then self~regexError("invalid escape \"c" in character class")
      end
    end
  end
  ch = self~escapeChar(c)
  if inClass then return self~charItem(ch)
  return self~charNode(ch)

/* \uHHHH or \u{...}, the u already consumed. Returns the UTF-8
   (or WTF-8, for a lone surrogate) bytes of the code point. A
   high surrogate followed by a \u low surrogate combines. */
::method parseUnicodeEscapeText unguarded
  expose pattern parsePos parseLen
  if self~peekPat = "{" then do
    parsePos = parsePos + 1
    h = ""
    do while self~peekPat \= "}"
      if self~peekPat == "" then self~regexError("unterminated \u{...} escape")
      if \datatype(self~peekPat, "X") then self~regexError("invalid \u{...} escape")
      h = h || self~peekPat
      parsePos = parsePos + 1
    end
    parsePos = parsePos + 1
    if h == "" then self~regexError("empty \u{} escape")
    cp = x2d(h)
    if cp > 1114111 then self~regexError("\u escape out of range")
    if \self~isUnicodeMode then do
      /* Annex B: \u{...} is still a code point escape here, as
         it was before Round 7. */
      nop
    end
    return self~codePointToUtf8(cp)
  end
  h = ""
  do 4
    if datatype(self~peekPat, "X") then do
      h = h || self~peekPat
      parsePos = parsePos + 1
    end
  end
  if length(h) < 4 then do
    if self~isUnicodeMode then self~regexError("invalid \u escape")
    parsePos = parsePos - length(h)
    return "u"
  end
  cp = x2d(h)
  if cp >= 55296 then do
    if cp <= 56319 then do
      save = parsePos
      if substr(pattern, parsePos, 2) == "\u" then do
        h2 = substr(pattern, parsePos + 2, 4)
        if length(h2) = 4 then do
          if datatype(h2, "X") then do
            lo = x2d(h2)
            if lo >= 56320 then do
              if lo <= 57343 then do
                parsePos = parsePos + 6
                cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
              end
            end
          end
        end
      end
      if parsePos = save then nop
    end
  end
  return self~codePointToUtf8(cp)

/* \p{...} / \P{...}, the p already consumed. */
::method parsePropertyEscape unguarded
  expose parsePos
  use strict arg inClass, negated
  if self~peekPat \= "{" then self~regexError("invalid unicode property escape")
  parsePos = parsePos + 1
  body = ""
  do while self~peekPat \= "}"
    if self~peekPat == "" then self~regexError("unterminated unicode property escape")
    body = body || self~peekPat
    parsePos = parsePos + 1
  end
  parsePos = parsePos + 1
  ranges = self~propertyRanges(body)
  if ranges~identityHash == .nil~identityHash then do
    self~regexError("invalid unicode property '"body"'")
  end
  item = .directory~new
  item["kind"] = "property"
  item["ranges"] = ranges
  item["negated"] = negated
  if inClass then return item
  node = .directory~new
  node["kind"] = "class"
  node["negated"] = 0
  node["items"] = .array~of(item)
  node["intersectWith"] = .nil
  node["subtractWith"] = .nil
  return node

/* \q{ab|cd} inside a v-mode class, the q already consumed and
   the { known to follow. Alternatives are literal text; a
   backslash escapes the next character literally, with the
   usual \n \r \t \f \v \0 \xHH \uHHHH meanings. */
::method parseStringSetEscape unguarded
  expose parsePos
  parsePos = parsePos + 1
  strings = .array~new
  current = ""
  do forever
    c = self~peekPat
    if c == "" then self~regexError("unterminated \q{...} escape")
    if c = "}" then do
      parsePos = parsePos + 1
      strings~append(current)
      leave
    end
    if c = "|" then do
      parsePos = parsePos + 1
      strings~append(current)
      current = ""
      iterate
    end
    if c = "\" then do
      parsePos = parsePos + 1
      e = self~peekPat
      if e == "" then self~regexError("trailing backslash in \q{...}")
      parsePos = parsePos + 1
      if e = "u" then current = current || self~parseUnicodeEscapeText
      else current = current || self~escapeChar(e)
      iterate
    end
    current = current || self~takePatternUnit
  end
  item = .directory~new
  item["kind"] = "stringSet"
  item["strings"] = strings
  return item

/* The character an escape denotes, for escapes that denote one.
   c is the character after the backslash, already consumed. */
::method escapeChar unguarded
  expose parsePos
  use strict arg c
  select
    when c = "n" then return "0a"x
    when c = "r" then return "0d"x
    when c = "t" then return "09"x
    when c = "f" then return "0c"x
    when c = "v" then return "0b"x
    when c = "0" then return "00"x
    when c = "c" then do
      n = self~peekPat
      if datatype(n, "A") then do
        parsePos = parsePos + 1
        return d2c(c2d(upper(n)) // 32)
      end
      if self~isUnicodeMode then self~regexError("invalid \c escape")
      return "c"
    end
    when c = "x" then do
      h = ""
      do 2
        if datatype(self~peekPat, "X") then do
          h = h || self~peekPat
          parsePos = parsePos + 1
        end
      end
      if length(h) < 2 then do
        if self~isUnicodeMode then self~regexError("invalid \x escape")
        parsePos = parsePos - length(h)
        return "x"
      end
      return .JSText~encode(x2d(h))
    end
    otherwise return c
  end

::method codePointToUtf8 unguarded
  use strict arg cp
  if cp < 128 then return d2c(cp)
  if cp < 2048 then return d2c(192 + cp % 64) || d2c(128 + cp // 64)
  if cp < 65536 then do
    return d2c(224 + cp % 4096) || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)
  end
  return d2c(240 + cp % 262144) || d2c(128 + (cp % 4096) // 64) ,
    || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)

::method parseClass unguarded
  expose parsePos
  parsePos = parsePos + 1
  negated = 0
  if self~peekPat = "^" then do
    negated = 1
    parsePos = parsePos + 1
  end
  return self~parseClassBody(negated)

/* Class body after [ or [^, up to and including the closing ].
   In v mode && and -- combine the items so far with the rest of
   the body, and [ starts a nested class. */
::method parseClassBody unguarded
  expose parsePos
  use strict arg negated
  items = .array~new
  do forever
    c = self~peekPat
    if c == "" then self~regexError("unterminated character class")
    if c = "]" then do
      parsePos = parsePos + 1
      leave
    end
    if self~isUnicodeSets then do
      if c = "&" then do
        if self~peekPat(1) = "&" then do
          parsePos = parsePos + 2
          node = .directory~new
          node["kind"] = "class"
          node["negated"] = negated
          node["items"] = items
          node["intersectWith"] = self~parseClassBody(0)
          node["subtractWith"] = .nil
          return node
        end
      end
      if c = "-" then do
        if self~peekPat(1) = "-" then do
          if items~items > 0 then do
            parsePos = parsePos + 2
            node = .directory~new
            node["kind"] = "class"
            node["negated"] = negated
            node["items"] = items
            node["intersectWith"] = .nil
            node["subtractWith"] = self~parseClassBody(0)
            return node
          end
        end
      end
    end
    if c = "\" then do
      parsePos = parsePos + 1
      item = self~parseEscape(1)
    end
    else if c = "[" then do
      if self~isUnicodeSets then item = self~parseClass
      else do
        parsePos = parsePos + 1
        item = self~charItem(c)
      end
    end
    else do
      item = self~charItem(self~takePatternUnit)
    end
    if item["kind"] \= "char" then do
      if self~isUnicodeMode then do
        if self~peekPat = "-" then do
          afterItem = self~peekPat(1)
          if afterItem \= "]" then do
            if afterItem \== "" then do
              isSubtractItem = 0
              if self~isUnicodeSets then do
                if afterItem = "-" then isSubtractItem = 1
              end
              if \isSubtractItem then self~regexError("invalid character class range")
            end
          end
        end
      end
    end
    /* range? a-z, where - is not last before ] and, in v mode,
       -- is subtraction rather than a range to - */
    if item["kind"] = "char" then do
      if self~peekPat = "-" then do
        after = self~peekPat(1)
        isSubtract = 0
        if self~isUnicodeSets then do
          if after = "-" then isSubtract = 1
        end
        if \isSubtract then do
          if after \= "]" then do
            if after \== "" then do
              parsePos = parsePos + 1
              if self~peekPat = "\" then do
                parsePos = parsePos + 1
                hiItem = self~parseEscape(1)
                if hiItem["kind"] \= "char" then self~regexError("invalid character class range")
                hi = hiItem
              end
              else do
                hi = self~charItem(self~takePatternUnit)
              end
              range = .directory~new
              range["kind"] = "range"
              range["lo"] = item["cp"]
              range["hi"] = hi["cp"]
              if range["lo"] > range["hi"] then self~regexError("range out of order in character class")
              items~append(range)
              iterate
            end
          end
        end
      end
    end
    items~append(item)
  end
  node = .directory~new
  node["kind"] = "class"
  node["negated"] = negated
  node["items"] = items
  node["intersectWith"] = .nil
  node["subtractWith"] = .nil
  return node

/* ---- unicode property range tables ----
   Ranges are "lo-hi,lo,..." in decimal code points. ASCII and
   Latin-1 are exact; beyond that these are the common blocks,
   documented approximations rather than the full UCD. */

::method makeRanges unguarded
  use strict arg spec
  out = .array~new
  do part over spec~makeArray(",")
    dash = pos("-", part)
    pair = .directory~new
    if dash = 0 then do
      pair["lo"] = part + 0
      pair["hi"] = part + 0
    end
    else do
      pair["lo"] = left(part, dash - 1) + 0
      pair["hi"] = substr(part, dash + 1) + 0
    end
    out~append(pair)
  end
  return out

::method normalizePropertyName unguarded
  use strict arg text
  out = ""
  do i = 1 to length(text)
    c = substr(text, i, 1)
    if c = "_" then iterate
    if c = "-" then iterate
    if c = " " then iterate
    out = out || lower(c)
  end
  return out

/* Ranges for a \p body, or .nil if the property is unknown. */
::method propertyRanges unguarded
  use strict arg body
  eq = pos("=", body)
  if eq > 0 then do
    propName = self~normalizePropertyName(left(body, eq - 1))
    propValue = self~normalizePropertyName(substr(body, eq + 1))
    if propName = "script" then return self~scriptRanges(propValue)
    if propName = "sc" then return self~scriptRanges(propValue)
    if propName = "scriptextensions" then return self~scriptRanges(propValue)
    if propName = "scx" then return self~scriptRanges(propValue)
    if propName = "generalcategory" then return self~categoryRanges(propValue)
    if propName = "gc" then return self~categoryRanges(propValue)
    return .nil
  end
  key = self~normalizePropertyName(body)
  ranges = self~categoryRanges(key)
  if ranges~identityHash \== .nil~identityHash then return ranges
  select
    when key = "alphabetic" then return self~categoryRanges("l")
    when key = "alpha" then return self~categoryRanges("l")
    when key = "whitespace" then return self~makeRanges("9-13,32,160,5760,8192-8202,8232,8233,8239,8287,12288,65279")
    when key = "ascii" then return self~makeRanges("0-127")
    when key = "any" then return self~makeRanges("0-1114111")
    when key = "uppercase" then return self~categoryRanges("lu")
    when key = "lowercase" then return self~categoryRanges("ll")
    when key = "emoji" then return self~makeRanges("169,174,8252,8265,8482,8505,8596-8601,8617,8618,8986,8987,9000,9167,9193-9203,9208-9210,9410,9642,9643,9654,9664,9723-9726,9728,9730,9731,9733,9734,9737,9738,9742,9744,9745,9748,9752,9757,9760,9762,9763,9766,9770,9774,9775,9784,9786,9787,9792,9794,9800-9811,9823-9827,9829,9830,9832,9851,9854,9855,9874,9876,9877,9878,9881,9883,9884,9888,9895,9898,9899,9904,9905,9917,9918,9924,9925,9927,9928,9934,9935,9937,9939,9940,9961,9962,9968-9973,9975,9978,9981,9986,9988,9989,9992-9997,9999,10002,10004,10006,10013,10017,10024,10035,10036,10052,10055,10060,10062,10067-10069,10071,10083,10084,10133-10135,10145,10160,10175,10548,10549,11013-11015,11035,11036,11088,11093,12336,12349,12951,12953,126976-127231,127344-127776,128000-128767,129024-129535,131069-131069")
    otherwise return .nil
  end

::method categoryRanges unguarded
  use strict arg key
  select
    when key = "l" then return self~letterRanges
    when key = "letter" then return self~letterRanges
    when key = "lu" then return self~makeRanges("65-90,192-214,216-222,256,258,260,262,264,266,268,270,272,274,276,278,280,282,284,286,288,290,292,294,296,298,300,302,304,306,308,310,313,315,317,319,321,323,325,327,330,332,334,336,338,340,342,344,346,348,350,352,354,356,358,360,362,364,366,368,370,372,374,376,377,379,381,913-929,931-937,1024-1039,1040-1071,1329-1366,4256-4293,7680-7828,7936-7943,7960-7965,7976-7983,8008-8013,8025,8027,8029,8031,8040-8047,8120-8123,8136-8139,8152-8155,8168-8171,8184-8187")
    when key = "uppercaseletter" then return self~categoryRanges("lu")
    when key = "ll" then return self~makeRanges("97-122,170,181,186,223-246,248-255,257,259,261,263,265,267,269,271,273,275,277,279,281,283,285,287,289,291,293,295,297,299,301,303,305,307,309,311,312,314,316,318,320,322,324,326,328,329,331,333,335,337,339,341,343,345,347,349,351,353,355,357,359,361,363,365,367,369,371,373,375,378,380,382,383,945-969,1072-1103,1104-1119,1377-1414,4304-4346,7829-7830,7937-7944,7961-7966,7977-7984,8009-8014,8026,8028,8030,8048-8055,8124-8126,8140-8142,8156-8158,8172-8174,8188-8190")
    when key = "lowercaseletter" then return self~categoryRanges("ll")
    when key = "n" then return self~makeRanges("48-57,178,179,185,188-190,1632-1641,1776-1785,1984-1993,2406-2415,2534-2543,2662-2671,2790-2799,2918-2927,3046-3055,3174-3183,3302-3311,3430-3439,3664-3673,3792-3801,3872-3881,4160-4169,4240-4249,6112-6121,6160-6169,6470-6479,6608-6617,6784-6793,6800-6809,6992-7001,7088-7097,7232-7241,7248-7257,8304,8308-8313,8320-8329,8528-8543,8544-8585,9312-9371,9450,10102-10131,42528-42537,43216-43225,43264-43273,43472-43481,43504-43513,43600-43609,44016-44025,65296-65305")
    when key = "number" then return self~categoryRanges("n")
    when key = "nd" then return self~makeRanges("48-57,1632-1641,1776-1785,1984-1993,2406-2415,2534-2543,2662-2671,2790-2799,2918-2927,3046-3055,3174-3183,3302-3311,3430-3439,3664-3673,3792-3801,3872-3881,4160-4169,4240-4249,6112-6121,6160-6169,6470-6479,6608-6617,6784-6793,6800-6809,6992-7001,7088-7097,7232-7241,7248-7257,42528-42537,43216-43225,43264-43273,43472-43481,43504-43513,43600-43609,44016-44025,65296-65305")
    when key = "decimalnumber" then return self~categoryRanges("nd")
    otherwise return .JSRegExpTables~category(self, key)
  end

::method letterRanges unguarded
  return self~makeRanges("65-90,97-122,170,181,186,192-214,216-246,248-255,256-591,880-1023,1024-1279,1329-1366,1377-1414,1488-1514,1569-1610,1646-1747,2304-2431,2432-2559,2560-2687,2688-2815,2816-2943,2944-3071,3072-3199,3200-3327,3328-3455,3456-3583,3584-3711,3712-3839,4256-4351,4304-4346,4352-4607,5024-5119,5120-5759,5760-5791,5792-5887,5888-5919,5920-5951,5952-5983,5984-6015,6016-6067,6068-6111,6144-6159,6160-6175,6176-6271,6272-6319,6320-6387,6400-6430,6432-6500,6501-6510,6512-6571,6576-6601,6656-6683,6688-6750,6752-6780,6783-6790,6800-6815,6912-7039,7040-7163,7168-7223,7424-7675,7680-7935,7936-8191,11264-11359,11360-11391,11520-11567,11648-11743,11744-11775,11904-12031,12032-12245,12288-12351,12353-12438,12449-12538,12540-12543,12549-12591,12784-12799,12800-13055,13056-13311,13312-19903,19968-40959,40960-42191,42192-42239,42240-42559,42560-42655,42656-42751,42752-42783,42784-43007,43008-43047,43072-43135,43136-43231,43232-43359,43360-43391,43392-43487,43488-43583,43584-43647,43648-43743,43744-43775,43776-43887,43888-44015,44016-44031,44032-55203,55216-55291,63744-64109,64112-64217,64256-64335,64336-65023,65024-65039,65040-65055,65056-65071,65072-65103,65104-65135,65136-65279,65281-65376,65382-65470,65474-65500,65536-65547,65549-65574,65576-65594,65596-65597,65599-65613,65616-65629,65664-65786,65792-65794,65799-65843,65856-65908,65936-65948,65952-65967,66000-66045,66176-66204,66208-66256,66304-66335,66349-66378,66384-66421,66432-66461,66464-66499,66504-66511,66560-66639,66640-66687,66688-66717,66720-66729,66736-66771,66776-66811,66816-66855,66864-66915,67072-67103,67104-67127,67128-67155,67184-67199,67232-67263,67264-67295,67296-67391,67424-67455,67456-67487,67584-67589,67592-67593,67595-67637,67639-67640,67644-67644,67647-67669,67671-67679,67680-67702,67705-67742,67751-67759,67760-67807,67808-67826,67828-67829,67835-67867,67872-67897,67904-67929,67968-68023,68028-68047,68050-68095,68112-68115,68117-68119,68121-68149,68160-68168,68192-68222,68224-68252,68288-68295,68297-68326,68331-68335,68352-68405,68416-68437,68440-68466,68472-68497,68505-68508,68521-68527,68608-68680,68736-68786,68800-68850,68864-68903,68912-68921,69216-69246,69248-69289,69296-69297,69376-69415,69424-69445,69457-69460,69552-69579,69600-69622,69635-69687,69734-69743,69759-69807,69821-69826,69837-69837,69840-69864,69872-69881,69891-69926,69942-69951,69956-69956,69959-69959,69968-70002,70006-70006,70019-70066,70081-70084,70089-70092,70094-70106,70108-70108,70113-70132,70144-70161,70163-70187,70196-70196,70199-70199,70206-70206,70272-70278,70280-70280,70282-70285,70287-70301,70303-70312,70320-70366,70384-70393,70405-70412,70415-70416,70419-70440,70442-70448,70450-70451,70453-70457,70459-70460,70464-70464,70469-70469,70471-70472,70475-70477,70480-70480,70487-70487,70493-70499,70502-70508,70512-70516,70656-70708,70727-70730,70736-70745,70750-70750,70752-70753,70784-70831,70832-70851,70852-70853,70855-70855,70864-70873,71040-71086,71096-71104,71128-71133,71168-71215,71216-71232,71236-71236,71248-71257,71296-71338,71352-71352,71360-71369,71424-71450,71453-71466,71472-71481,71488-71503,71680-71723,71840-71913,71935-71942,71945-71945,71948-71955,71957-71958,71960-71983,71999-71999,72000-72000,72002-72002,72016-72025,72096-72103,72106-72144,72161-72161,72163-72163,72192-72192,72203-72242,72250-72250,72272-72272,72284-72329,72349-72349,72384-72440,72704-72712,72714-72750,72768-72768,72818-72847,72960-72966,72968-72969,72971-73008,73030-73030,73056-73061,73063-73064,73066-73097,73112-73112,73120-73129,73136-73164,73184-73193,73440-73458,73648-73648,73664-73684,73728-74649,74752-74862,74880-75075,77824-78894,82944-83526,92160-92728,92736-92766,92768-92777,92880-92909,92912-92916,92928-92975,92992-92995,93008-93017,93027-93047,93053-93071,93760-93846,93856-93880,93883-93907,93952-94026,94032-94032,94099-94111,94176-94177,94179-94180,94192-94193,94208-100343,100352-101589,101632-101640,110592-110878,110928-110930,110948-110951,110960-111355,113664-113770,113776-113788,113792-113800,113808-113817,119808-119892,119894-119964,119966-119967,119970-119970,119973-119974,119977-119980,119982-119993,119995-120003,120005-120069,120071-120074,120077-120084,120086-120092,120094-120121,120123-120126,120128-120132,120134-120134,120138-120144,120146-120485,120488-120512,120514-120538,120540-120570,120572-120596,120598-120628,120630-120654,120656-120686,120688-120712,120714-120744,120746-120770,120772-120779,123136-123180,123191-123197,123200-123209,123214-123214,123584-123627,123632-123641,124928-125124,125127-125135,125184-125251,125259-125259,126464-126467,126469-126495,126497-126498,126500-126500,126503-126503,126505-126514,126516-126519,126521-126521,126523-126523,126530-126530,126535-126535,126537-126537,126539-126539,126541-126543,126545-126546,126548-126548,126551-126551,126553-126553,126555-126555,126557-126557,126559-126559,126561-126562,126564-126564,126567-126570,126572-126578,126580-126583,126585-126588,126590-126590,126592-126601,126603-126619,126625-126627,126629-126633,126635-126651,127232-127244,127248-127277,127280-127337,127344-127404,127406-127461,127465-127490,127504-127547,127552-127560,127568-127569,127584-127589,127744-127776,127789-127797,127799-127868,127870-127891,127904-127946,127951-127955,127968-127984,127988-127988,127992-128062,128064-128064,128066-128252,128255-128317,128331-128334,128336-128359,128378-128378,128405-128406,128420-128420,128507-128591,128640-128709,128716-128716,128720-128722,128725-128727,128736-128748,128752-128764,128992-129003,129008-129008,129292-129338,129340-129349,129351-129400,129402-129402,129404-129411,129413-129425,129431-129435,129620-129627,129632-129645,129648-129652,129656-129658,129664-129670,129680-129704,129712-129722,129728-129733,129742-129755,129760-129767,129776-129784,129792-129938,129940-129994,130032-130041,130048-130096,131072-173791,173824-177972,177984-178205,178208-183981,183984-191456,194560-195101,196608-201546,201552-205743")

::method scriptRanges unguarded
  use strict arg key
  select
    when key = "greek" then return self~makeRanges("880-1023,7936-8191")
    when key = "grek" then return self~scriptRanges("greek")
    when key = "latin" then return self~makeRanges("65-90,97-122,170,181,186,192-214,216-246,248-255,256-591,7680-7935,11360-11391,42784-43007,43824-43887,65281-65376")
    when key = "latn" then return self~scriptRanges("latin")
    when key = "cyrillic" then return self~makeRanges("1024-1279,1280-1327,11744-11775,42560-42655,42656-42751")
    when key = "cyrl" then return self~scriptRanges("cyrillic")
    when key = "han" then return self~makeRanges("13312-19903,19968-40959,63744-64109,64112-64217,131072-173791,173824-177972,177984-178205,178208-183981,183984-191456,194560-195101,196608-201546,201552-205743")
    when key = "hani" then return self~scriptRanges("han")
    when key = "hiragana" then return self~makeRanges("12353-12438,12445-12447,110592-110878")
    when key = "hira" then return self~scriptRanges("hiragana")
    when key = "katakana" then return self~makeRanges("12449-12538,12540-12543,12784-12799,13008-13055,65382-65437")
    when key = "kana" then return self~scriptRanges("katakana")
    when key = "hebrew" then return self~makeRanges("1424-1535,64256-64335")
    when key = "hebr" then return self~scriptRanges("hebrew")
    when key = "arabic" then return self~makeRanges("1536-1791,1872-1919,2208-2303,64336-65023,65040-65279,126464-126719,126720-126975,127232-127487")
    when key = "arab" then return self~scriptRanges("arabic")
    when key = "hangul" then return self~makeRanges("4352-4607,12592-12687,12800-13055,43360-43391,44032-55203,55216-55291")
    when key = "hang" then return self~scriptRanges("hangul")
    when key = "thai" then return self~makeRanges("3584-3711")
    when key = "devanagari" then return self~makeRanges("2304-2431,43232-43359")
    when key = "deva" then return self~scriptRanges("devanagari")
    when key = "common" then return self~makeRanges("0-64,91-96,123-191,215,247,768-879,8192-8303,8304-8591,8592-8703,8704-8959,8960-9215,9216-9279,9312-9471,9472-9631,9632-9727,9728-9983,9984-10175,10176-10239,10240-10495,10496-10623,10624-10751,10752-11007,11008-11263,11264-11359,64256-64262,65024-65071,65281-65519,65520-65535,126976-127231,127232-127487,127488-127743,127744-127999,128000-128255,128256-128511,128512-128767,128768-129023,129024-129279,129280-129535,129536-129791,129792-130047,130048-130303")
    when key = "zyyy" then return self~scriptRanges("common")
    otherwise return .nil
  end

::method inRanges unguarded
  use strict arg cp, ranges
  do pair over ranges
    if cp >= pair["lo"] then do
      if cp <= pair["hi"] then return 1
    end
  end
  return 0

/* ---- matcher: backtracking with explicit continuations ---- */

/* Search for a match at or after startPos (byte offset). With
   the y flag the match must start exactly at startPos, unless
   forceScan is set (String.prototype.split builds its own
   sticky splitter in the spec, so a sticky separator must not
   anchor the scan). Returns a match directory or .nil. */
::method searchFrom unguarded
  expose ast groupCount groupNames hasIndices sticky steps
  use arg str, startPos = 0, forceScan = 0
  steps = 0
  len = length(str)
  pos = startPos
  if pos < 0 then pos = 0
  do while pos <= len
    caps = .array~new
    do i = 1 to groupCount
      caps~append(.nil)
    end
    out = self~matchNode(ast, str, pos, caps, .nil)
    if out~identityHash \== .nil~identityHash then do
      matchDir = .directory~new
      matchDir["start"] = pos
      matchDir["end"] = out["end"]
      matchDir["captures"] = out["caps"]
      matchDir["groupNames"] = groupNames
      matchDir["hasNamed"] = self~hasNamedGroups
      matchDir["hasIndices"] = hasIndices
      return matchDir
    end
    if sticky then do
      if \forceScan then return .nil
    end
    if pos >= len then leave
    pos = self~advanceIndex(str, pos)
  end
  return .nil

::method tick unguarded
  expose steps
  steps = steps + 1
  if steps > 250000 then do
    err = .JSObject~new(.JSNull~instance, "Error")
    err~defineHidden("name", .JSString~new("RangeError"))
    err~defineHidden("message", .JSString~new("Rexxmas regex backtracking limit exceeded"))
    raise syntax 93.900 additional (.array~of(err))
  end
  return self

::method success unguarded
  use strict arg pos, caps
  out = .directory~new
  out["end"] = pos
  out["caps"] = caps
  return out

::method seqCont unguarded
  use strict arg items, idx, next
  cont = .directory~new
  cont["kind"] = "seq"
  cont["items"] = items
  cont["idx"] = idx
  cont["next"] = next
  return cont

::method matchCont unguarded
  use strict arg cont, str, pos, caps
  self~tick
  if cont~identityHash == .nil~identityHash then return self~success(pos, caps)
  kind = cont["kind"]
  select
    when kind = "seq" then do
      items = cont["items"]
      idx = cont["idx"]
      if idx > items~items then return self~matchCont(cont["next"], str, pos, caps)
      return self~matchNode(items[idx], str, pos, caps, ,
        self~seqCont(items, idx + 1, cont["next"]))
    end
    when kind = "groupEnd" then do
      newCaps = self~copyCaps(caps)
      cap = .directory~new
      cap["start"] = cont["start"]
      cap["end"] = pos
      newCaps[cont["index"]] = cap
      return self~matchCont(cont["next"], str, pos, newCaps)
    end
    when kind = "endAt" then do
      /* lookbehind body must end exactly where the assertion is */
      if pos \= cont["endPos"] then return .nil
      return self~matchCont(cont["next"], str, pos, caps)
    end
    when kind = "repeatNext" then do
      node = cont["node"]
      newCount = cont["count"] + 1
      if pos = cont["startPos"] then do
        /* empty iteration: stop repeating once the minimum is met */
        if newCount >= node["min"] then return self~matchCont(cont["next"], str, pos, caps)
      end
      return self~repeatMatch(node, str, newCount, pos, caps, cont["next"])
    end
    otherwise return .nil
  end

::method copyCaps unguarded
  use strict arg caps
  out = .array~new
  do c over caps
    out~append(c)
  end
  return out

::method repeatMatch unguarded
  use strict arg node, str, count, pos, caps, cont
  self~tick
  canMore = 0
  if node["max"] < 0 then canMore = 1
  else if count < node["max"] then canMore = 1
  if node["greedy"] then do
    if canMore then do
      next = .directory~new
      next["kind"] = "repeatNext"
      next["node"] = node
      next["count"] = count
      next["startPos"] = pos
      next["next"] = cont
      out = self~matchNode(node["child"], str, pos, caps, next)
      if out~identityHash \== .nil~identityHash then return out
    end
    if count >= node["min"] then return self~matchCont(cont, str, pos, caps)
    return .nil
  end
  if count >= node["min"] then do
    out = self~matchCont(cont, str, pos, caps)
    if out~identityHash \== .nil~identityHash then return out
  end
  if canMore then do
    next = .directory~new
    next["kind"] = "repeatNext"
    next["node"] = node
    next["count"] = count
    next["startPos"] = pos
    next["next"] = cont
    return self~matchNode(node["child"], str, pos, caps, next)
  end
  return .nil

::method isLineTerminator unguarded
  use strict arg cp
  if cp = 10 then return 1
  if cp = 13 then return 1
  if cp = 8232 then return 1
  if cp = 8233 then return 1
  return 0

::method matchNode unguarded
  expose multiline dotAll groupNameIndex
  use strict arg node, str, pos, caps, cont
  self~tick
  len = length(str)
  kind = node["kind"]
  select
    when kind = "alt" then do
      do branch over node["branches"]
        out = self~matchNode(branch, str, pos, caps, cont)
        if out~identityHash \== .nil~identityHash then return out
      end
      return .nil
    end
    when kind = "seq" then do
      return self~matchCont(self~seqCont(node["items"], 1, cont), str, pos, caps)
    end
    when kind = "group" then do
      if node["index"] = 0 then do
        return self~matchNode(node["child"], str, pos, caps, cont)
      end
      next = .directory~new
      next["kind"] = "groupEnd"
      next["index"] = node["index"]
      next["start"] = pos
      next["next"] = cont
      return self~matchNode(node["child"], str, pos, caps, next)
    end
    when kind = "lookahead" then do
      sub = self~matchNode(node["child"], str, pos, caps, .nil)
      if node["positive"] then do
        if sub~identityHash == .nil~identityHash then return .nil
        return self~matchCont(cont, str, pos, sub["caps"])
      end
      if sub~identityHash \== .nil~identityHash then return .nil
      return self~matchCont(cont, str, pos, caps)
    end
    when kind = "lookbehind" then do
      /* Every code-point boundary at or before pos is a possible
         start; the body must end exactly at pos. Trying them in
         ascending order makes the whole match backtrack into
         other starts and other ways for the body to match. */
      starts = .array~new
      scan = 0
      do while scan < pos
        starts~append(scan)
        scan = self~advanceIndex(str, scan)
      end
      starts~append(pos)
      if node["positive"] then do
        endCont = .directory~new
        endCont["kind"] = "endAt"
        endCont["endPos"] = pos
        endCont["next"] = cont
        do startAt over starts
          out = self~matchNode(node["child"], str, startAt, caps, endCont)
          if out~identityHash \== .nil~identityHash then return out
        end
        return .nil
      end
      endCont = .directory~new
      endCont["kind"] = "endAt"
      endCont["endPos"] = pos
      endCont["next"] = .nil
      do startAt over starts
        sub = self~matchNode(node["child"], str, startAt, caps, endCont)
        if sub~identityHash \== .nil~identityHash then return .nil
      end
      return self~matchCont(cont, str, pos, caps)
    end
    when kind = "repeat" then do
      return self~repeatMatch(node, str, 0, pos, caps, cont)
    end
    when kind = "char" then do
      if pos >= len then return .nil
      unit = self~decodeUnit(str, pos)
      if self~cpEq(unit["cp"], node["cp"]) then do
        return self~matchCont(cont, str, pos + unit["len"], caps)
      end
      return .nil
    end
    when kind = "dot" then do
      if pos >= len then return .nil
      unit = self~decodeUnit(str, pos)
      if \dotAll then do
        if self~isLineTerminator(unit["cp"]) then return .nil
      end
      return self~matchCont(cont, str, pos + unit["len"], caps)
    end
    when kind = "class" then do
      matchLen = self~classMatchLen(node, str, pos)
      if matchLen < 0 then return .nil
      return self~matchCont(cont, str, pos + matchLen, caps)
    end
    when kind = "anchorStart" then do
      if pos = 0 then return self~matchCont(cont, str, pos, caps)
      if multiline then do
        if self~isLineTerminator(self~prevCp(str, pos)) then do
          return self~matchCont(cont, str, pos, caps)
        end
      end
      return .nil
    end
    when kind = "anchorEnd" then do
      if pos = len then return self~matchCont(cont, str, pos, caps)
      if multiline then do
        if pos < len then do
          unit = self~decodeUnit(str, pos)
          if self~isLineTerminator(unit["cp"]) then do
            return self~matchCont(cont, str, pos, caps)
          end
        end
      end
      return .nil
    end
    when kind = "boundary" then do
      before = 0
      after = 0
      if pos > 0 then before = self~isWordCp(self~prevCp(str, pos))
      if pos < len then after = self~isWordCp(self~decodeUnit(str, pos)["cp"])
      isBoundary = before \= after
      if node["negated"] then isBoundary = \isBoundary
      if isBoundary then return self~matchCont(cont, str, pos, caps)
      return .nil
    end
    when kind = "backref" then do
      idx = node["index"]
      if node["name"]~identityHash \== .nil~identityHash then do
        idx = groupNameIndex[node["name"]]
      end
      if idx > caps~items then return self~matchCont(cont, str, pos, caps)
      cap = caps[idx]
      if cap~identityHash == .nil~identityHash then return self~matchCont(cont, str, pos, caps)
      text = substr(str, cap["start"] + 1, cap["end"] - cap["start"])
      if pos + length(text) > len then return .nil
      candidate = substr(str, pos + 1, length(text))
      if \self~textEq(candidate, text) then return .nil
      return self~matchCont(cont, str, pos + length(text), caps)
    end
    otherwise return .nil
  end

/* Byte-string equality honouring the i flag code point by code
   point; lengths must already agree. */
::method textEq unguarded
  expose ignoreCase
  use strict arg a, b
  if a == b then return 1
  if \ignoreCase then return 0
  posA = 0
  posB = 0
  do while posA < length(a)
    unitA = self~decodeUnit(a, posA)
    unitB = self~decodeUnit(b, posB)
    if self~foldCp(unitA["cp"]) \= self~foldCp(unitB["cp"]) then return 0
    posA = posA + unitA["len"]
    posB = posB + unitB["len"]
  end
  return posB = length(b)

::method isWordCp unguarded
  use strict arg cp
  if cp >= 48 then do
    if cp <= 57 then return 1
  end
  if cp >= 65 then do
    if cp <= 90 then return 1
  end
  if cp >= 97 then do
    if cp <= 122 then return 1
  end
  return cp = 95

::method isSpaceCp unguarded
  use strict arg cp
  if cp >= 9 then do
    if cp <= 13 then return 1
  end
  if cp = 32 then return 1
  if cp = 160 then return 1
  if cp = 5760 then return 1
  if cp >= 8192 then do
    if cp <= 8202 then return 1
  end
  if cp = 8232 then return 1
  if cp = 8233 then return 1
  if cp = 8239 then return 1
  if cp = 8287 then return 1
  if cp = 12288 then return 1
  if cp = 65279 then return 1
  return 0

::method classCodeMatches unguarded
  use strict arg code, cp
  select
    when code = "d" then do
      if cp < 48 then return 0
      return cp <= 57
    end
    when code = "w" then return self~isWordCp(cp)
    when code = "s" then return self~isSpaceCp(cp)
    otherwise return 0
  end

/* Does one code point satisfy the union of a class node's
   items (ignoring string alternatives and the node's own
   negation/intersection/subtraction)? */
/* The code point and its simple case counterparts, for i-flag
   matching against ranges and property escapes. */
::method caseVariants unguarded
  use strict arg cp
  out = .array~of(cp, self~foldCp(cp))
  if cp >= 97 then do
    if cp <= 122 then out~append(cp - 32)
  end
  if cp >= 224 then do
    if cp <= 254 then do
      if cp \= 247 then out~append(cp - 32)
    end
  end
  if cp = 255 then out~append(376)
  if cp >= 945 then do
    if cp <= 969 then out~append(cp - 32)
  end
  if cp = 962 then out~append(931)
  if cp >= 1072 then do
    if cp <= 1103 then out~append(cp - 32)
  end
  if cp >= 1104 then do
    if cp <= 1119 then out~append(cp - 80)
  end
  if cp = 107 then out~append(8490)
  if cp = 115 then out~append(383)
  return out

::method classItemsMatchCp unguarded
  expose ignoreCase
  use strict arg node, cp
  do item over node["items"]
    select
      when item["kind"] = "char" then do
        if self~cpEq(cp, item["cp"]) then return 1
      end
      when item["kind"] = "range" then do
        if cp >= item["lo"] then do
          if cp <= item["hi"] then return 1
        end
        if ignoreCase then do
          do variant over self~caseVariants(cp)
            if variant >= item["lo"] then do
              if variant <= item["hi"] then return 1
            end
          end
        end
      end
      when item["kind"] = "classCode" then do
        hit = self~classCodeMatches(item["code"], cp)
        if item["negated"] then hit = \hit
        if hit then return 1
      end
      when item["kind"] = "property" then do
        hit = self~inRanges(cp, item["ranges"])
        if \hit then do
          if ignoreCase then do
            do variant over self~caseVariants(cp)
              if self~inRanges(variant, item["ranges"]) then hit = 1
            end
          end
        end
        if item["negated"] then hit = \hit
        if hit then return 1
      end
      when item["kind"] = "class" then do
        if self~classNodeMatchCp(item, cp) then return 1
      end
      otherwise nop
    end
  end
  return 0

/* One code point against a whole class node, honouring its
   negation, intersection and subtraction (string alternatives
   do not participate). */
::method classNodeMatchCp unguarded
  use strict arg node, cp
  matched = self~classItemsMatchCp(node, cp)
  if node["intersectWith"]~identityHash \== .nil~identityHash then do
    if matched then matched = self~classNodeMatchCp(node["intersectWith"], cp)
  end
  if node["subtractWith"]~identityHash \== .nil~identityHash then do
    if matched then matched = \self~classNodeMatchCp(node["subtractWith"], cp)
  end
  if node["negated"] then return \matched
  return matched

/* Byte length of a class match at pos, or -1 for no match.
   Normally one code point; a v-mode \q{...} alternative may
   match a longer string (the longest matching one wins), or
   the empty string. */
::method classMatchLen unguarded
  use strict arg node, str, pos
  best = -1
  if \node["negated"] then do
    if node["intersectWith"]~identityHash == .nil~identityHash then do
      if node["subtractWith"]~identityHash == .nil~identityHash then do
        do item over node["items"]
          if item["kind"] = "stringSet" then do
            do altText over item["strings"]
              if pos + length(altText) <= length(str) then do
                candidate = substr(str, pos + 1, length(altText))
                if self~textEq(candidate, altText) then do
                  if length(altText) > best then best = length(altText)
                end
              end
            end
          end
          if item["kind"] = "class" then do
            subLen = self~classMatchLen(item, str, pos)
            if subLen > best then best = subLen
          end
        end
      end
    end
  end
  if pos < length(str) then do
    unit = self~decodeUnit(str, pos)
    if self~classNodeMatchCp(node, unit["cp"]) then do
      if unit["len"] > best then best = unit["len"]
    end
  end
  return best

/* The general categories of Unicode 15.1.0 that are asked for by name in \p{P},
   \p{Symbol} and so on; read when one is first wanted. Made from the
   Unicode data by a program; unassigned and private letters are left out. */
::class JSRegExpTables
::constant module_version "0.9-dev20"
::constant module_lastChanged "2027-01-01"
::method category class unguarded
  expose found
  use strict arg asker, key
  if \var("found") then found = .directory~new
  if found~hasIndex(key) then return found[key]
  do line over .context~package~resource("CATEGORIES")
    parse var line names ":" ranges
    if wordpos(key, names) = 0 then iterate
    found[key] = asker~makeRanges(ranges~strip)
    return found[key]
  end
  return .nil
::resource CATEGORIES
p punctuation punct : 33-35,37-42,44-47,58-59,63-64,91-93,95,123,125,161,167,171,182-183,187,191,894,903,1370-1375,1417-1418,1470,1472,1475,1478,1523-1524,1545-1546,1548-1549,1563,1565-1567,1642-1645,1748,1792-1805,2039-2041,2096-2110,2142,2404-2405,2416,2557,2678,2800,3191,3204,3572,3663,3674-3675,3844-3858,3860,3898-3901,3973,4048-4052,4057-4058,4170-4175,4347,4960-4968,5120,5742,5787-5788,5867-5869,5941-5942,6100-6102,6104-6106,6144-6154,6468-6469,6686-6687,6816-6822,6824-6829,7002-7008,7037-7038,7164-7167,7227-7231,7294-7295,7360-7367,7379,8208-8231,8240-8259,8261-8273,8275-8286,8317-8318,8333-8334,8968-8971,9001-9002,10088-10101,10181-10182,10214-10223,10627-10648,10712-10715,10748-10749,11513-11516,11518-11519,11632,11776-11822,11824-11855,11858-11869,12289-12291,12296-12305,12308-12319,12336,12349,12448,12539,42238-42239,42509-42511,42611,42622,42738-42743,43124-43127,43214-43215,43256-43258,43260,43310-43311,43359,43457-43469,43486-43487,43612-43615,43742-43743,43760-43761,44011,64830-64831,65040-65049,65072-65106,65108-65121,65123,65128,65130-65131,65281-65283,65285-65290,65292-65295,65306-65307,65311-65312,65339-65341,65343,65371,65373,65375-65381,65792-65794,66463,66512,66927,67671,67871,67903,68176-68184,68223,68336-68342,68409-68415,68505-68508,69293,69461-69465,69510-69513,69703-69709,69819-69820,69822-69825,69952-69955,70004-70005,70085-70088,70093,70107,70109-70111,70200-70205,70313,70731-70735,70746-70747,70749,70854,71105-71127,71233-71235,71264-71276,71353,71484-71486,71739,72004-72006,72162,72255-72262,72346-72348,72350-72354,72448-72457,72769-72773,72816-72817,73463-73464,73539-73551,73727,74864-74868,77809-77810,92782-92783,92917,92983-92987,92996,93847-93850,94178,113823,121479-121483,125278-125279
pc connectorpunctuation : 95,8255-8256,8276,65075-65076,65101-65103,65343
pd dashpunctuation : 45,1418,1470,5120,6150,8208-8213,11799,11802,11834-11835,11840,11869,12316,12336,12448,65073-65074,65112,65123,65293,69293
ps openpunctuation : 40,91,123,3898,3900,5787,8218,8222,8261,8317,8333,8968,8970,9001,10088,10090,10092,10094,10096,10098,10100,10181,10214,10216,10218,10220,10222,10627,10629,10631,10633,10635,10637,10639,10641,10643,10645,10647,10712,10714,10748,11810,11812,11814,11816,11842,11861,11863,11865,11867,12296,12298,12300,12302,12304,12308,12310,12312,12314,12317,64831,65047,65077,65079,65081,65083,65085,65087,65089,65091,65095,65113,65115,65117,65288,65339,65371,65375,65378
pe closepunctuation : 41,93,125,3899,3901,5788,8262,8318,8334,8969,8971,9002,10089,10091,10093,10095,10097,10099,10101,10182,10215,10217,10219,10221,10223,10628,10630,10632,10634,10636,10638,10640,10642,10644,10646,10648,10713,10715,10749,11811,11813,11815,11817,11862,11864,11866,11868,12297,12299,12301,12303,12305,12309,12311,12313,12315,12318-12319,64830,65048,65078,65080,65082,65084,65086,65088,65090,65092,65096,65114,65116,65118,65289,65341,65373,65376,65379
pi initialpunctuation : 171,8216,8219-8220,8223,8249,11778,11780,11785,11788,11804,11808
pf finalpunctuation : 187,8217,8221,8250,11779,11781,11786,11789,11805,11809
po otherpunctuation : 33-35,37-39,42,44,46-47,58-59,63-64,92,161,167,182-183,191,894,903,1370-1375,1417,1472,1475,1478,1523-1524,1545-1546,1548-1549,1563,1565-1567,1642-1645,1748,1792-1805,2039-2041,2096-2110,2142,2404-2405,2416,2557,2678,2800,3191,3204,3572,3663,3674-3675,3844-3858,3860,3973,4048-4052,4057-4058,4170-4175,4347,4960-4968,5742,5867-5869,5941-5942,6100-6102,6104-6106,6144-6149,6151-6154,6468-6469,6686-6687,6816-6822,6824-6829,7002-7008,7037-7038,7164-7167,7227-7231,7294-7295,7360-7367,7379,8214-8215,8224-8231,8240-8248,8251-8254,8257-8259,8263-8273,8275,8277-8286,11513-11516,11518-11519,11632,11776-11777,11782-11784,11787,11790-11798,11800-11801,11803,11806-11807,11818-11822,11824-11833,11836-11839,11841,11843-11855,11858-11860,12289-12291,12349,12539,42238-42239,42509-42511,42611,42622,42738-42743,43124-43127,43214-43215,43256-43258,43260,43310-43311,43359,43457-43469,43486-43487,43612-43615,43742-43743,43760-43761,44011,65040-65046,65049,65072,65093-65094,65097-65100,65104-65106,65108-65111,65119-65121,65128,65130-65131,65281-65283,65285-65287,65290,65292,65294-65295,65306-65307,65311-65312,65340,65377,65380-65381,65792-65794,66463,66512,66927,67671,67871,67903,68176-68184,68223,68336-68342,68409-68415,68505-68508,69461-69465,69510-69513,69703-69709,69819-69820,69822-69825,69952-69955,70004-70005,70085-70088,70093,70107,70109-70111,70200-70205,70313,70731-70735,70746-70747,70749,70854,71105-71127,71233-71235,71264-71276,71353,71484-71486,71739,72004-72006,72162,72255-72262,72346-72348,72350-72354,72448-72457,72769-72773,72816-72817,73463-73464,73539-73551,73727,74864-74868,77809-77810,92782-92783,92917,92983-92987,92996,93847-93850,94178,113823,121479-121483,125278-125279
s symbol : 36,43,60-62,94,96,124,126,162-166,168-169,172,174-177,180,184,215,247,706-709,722-735,741-747,749,751-767,885,900-901,1014,1154,1421-1423,1542-1544,1547,1550-1551,1758,1769,1789-1790,2038,2046-2047,2184,2546-2547,2554-2555,2801,2928,3059-3066,3199,3407,3449,3647,3841-3843,3859,3861-3863,3866-3871,3892,3894,3896,4030-4037,4039-4044,4046-4047,4053-4056,4254-4255,5008-5017,5741,6107,6464,6622-6655,7009-7018,7028-7036,8125,8127-8129,8141-8143,8157-8159,8173-8175,8189-8190,8260,8274,8314-8316,8330-8332,8352-8384,8448-8449,8451-8454,8456-8457,8468,8470-8472,8478-8483,8485,8487,8489,8494,8506-8507,8512-8516,8522-8525,8527,8586-8587,8592-8967,8972-9000,9003-9254,9280-9290,9372-9449,9472-10087,10132-10180,10183-10213,10224-10626,10649-10711,10716-10747,10750-11123,11126-11157,11159-11263,11493-11498,11856-11857,11904-11929,11931-12019,12032-12245,12272-12287,12292,12306-12307,12320,12342-12343,12350-12351,12443-12444,12688-12689,12694-12703,12736-12771,12783,12800-12830,12842-12871,12880,12896-12927,12938-12976,12992-13311,19904-19967,42128-42182,42752-42774,42784-42785,42889-42890,43048-43051,43062-43065,43639-43641,43867,43882-43883,64297,64434-64450,64832-64847,64975,65020-65023,65122,65124-65126,65129,65284,65291,65308-65310,65342,65344,65372,65374,65504-65510,65512-65518,65532-65533,65847-65855,65913-65929,65932-65934,65936-65948,65952,66000-66044,67703-67704,68296,71487,73685-73713,92988-92991,92997,113820,118608-118723,118784-119029,119040-119078,119081-119140,119146-119148,119171-119172,119180-119209,119214-119274,119296-119361,119365,119552-119638,120513,120539,120571,120597,120629,120655,120687,120713,120745,120771,120832-121343,121399-121402,121453-121460,121462-121475,121477-121478,123215,123647,126124,126128,126254,126704-126705,126976-127019,127024-127123,127136-127150,127153-127167,127169-127183,127185-127221,127245-127405,127462-127490,127504-127547,127552-127560,127568-127569,127584-127589,127744-128727,128732-128748,128752-128764,128768-128886,128891-128985,128992-129003,129008,129024-129035,129040-129095,129104-129113,129120-129159,129168-129197,129200-129201,129280-129619,129632-129645,129648-129660,129664-129672,129680-129725,129727-129733,129742-129755,129760-129768,129776-129784,129792-129938,129940-129994
sm mathsymbol : 43,60-62,124,126,172,177,215,247,1014,1542-1544,8260,8274,8314-8316,8330-8332,8472,8512-8516,8523,8592-8596,8602-8603,8608,8611,8614,8622,8654-8655,8658,8660,8692-8959,8992-8993,9084,9115-9139,9180-9185,9655,9665,9720-9727,9839,10176-10180,10183-10213,10224-10239,10496-10626,10649-10711,10716-10747,10750-11007,11056-11076,11079-11084,64297,65122,65124-65126,65291,65308-65310,65372,65374,65506,65513-65516,120513,120539,120571,120597,120629,120655,120687,120713,120745,120771,126704-126705
sc currencysymbol : 36,162-165,1423,1547,2046-2047,2546-2547,2555,2801,3065,3647,6107,8352-8384,43064,65020,65129,65284,65504-65505,65509-65510,73693-73696,123647,126128
sk modifiersymbol : 94,96,168,175,180,184,706-709,722-735,741-747,749,751-767,885,900-901,2184,8125,8127-8129,8141-8143,8157-8159,8173-8175,8189-8190,12443-12444,42752-42774,42784-42785,42889-42890,43867,43882-43883,64434-64450,65342,65344,65507,127995-127999
so othersymbol : 166,169,174,176,1154,1421-1422,1550-1551,1758,1769,1789-1790,2038,2554,2928,3059-3064,3066,3199,3407,3449,3841-3843,3859,3861-3863,3866-3871,3892,3894,3896,4030-4037,4039-4044,4046-4047,4053-4056,4254-4255,5008-5017,5741,6464,6622-6655,7009-7018,7028-7036,8448-8449,8451-8454,8456-8457,8468,8470-8471,8478-8483,8485,8487,8489,8494,8506-8507,8522,8524-8525,8527,8586-8587,8597-8601,8604-8607,8609-8610,8612-8613,8615-8621,8623-8653,8656-8657,8659,8661-8691,8960-8967,8972-8991,8994-9000,9003-9083,9085-9114,9140-9179,9186-9254,9280-9290,9372-9449,9472-9654,9656-9664,9666-9719,9728-9838,9840-10087,10132-10175,10240-10495,11008-11055,11077-11078,11085-11123,11126-11157,11159-11263,11493-11498,11856-11857,11904-11929,11931-12019,12032-12245,12272-12287,12292,12306-12307,12320,12342-12343,12350-12351,12688-12689,12694-12703,12736-12771,12783,12800-12830,12842-12871,12880,12896-12927,12938-12976,12992-13311,19904-19967,42128-42182,43048-43051,43062-43063,43065,43639-43641,64832-64847,64975,65021-65023,65508,65512,65517-65518,65532-65533,65847-65855,65913-65929,65932-65934,65936-65948,65952,66000-66044,67703-67704,68296,71487,73685-73692,73697-73713,92988-92991,92997,113820,118608-118723,118784-119029,119040-119078,119081-119140,119146-119148,119171-119172,119180-119209,119214-119274,119296-119361,119365,119552-119638,120832-121343,121399-121402,121453-121460,121462-121475,121477-121478,123215,126124,126254,126976-127019,127024-127123,127136-127150,127153-127167,127169-127183,127185-127221,127245-127405,127462-127490,127504-127547,127552-127560,127568-127569,127584-127589,127744-127994,128000-128727,128732-128748,128752-128764,128768-128886,128891-128985,128992-129003,129008,129024-129035,129040-129095,129104-129113,129120-129159,129168-129197,129200-129201,129280-129619,129632-129645,129648-129660,129664-129672,129680-129725,129727-129733,129742-129755,129760-129768,129776-129784,129792-129938,129940-129994
m mark combiningmark : 768-879,1155-1161,1425-1469,1471,1473-1474,1476-1477,1479,1552-1562,1611-1631,1648,1750-1756,1759-1764,1767-1768,1770-1773,1809,1840-1866,1958-1968,2027-2035,2045,2070-2073,2075-2083,2085-2087,2089-2093,2137-2139,2200-2207,2250-2273,2275-2307,2362-2364,2366-2383,2385-2391,2402-2403,2433-2435,2492,2494-2500,2503-2504,2507-2509,2519,2530-2531,2558,2561-2563,2620,2622-2626,2631-2632,2635-2637,2641,2672-2673,2677,2689-2691,2748,2750-2757,2759-2761,2763-2765,2786-2787,2810-2815,2817-2819,2876,2878-2884,2887-2888,2891-2893,2901-2903,2914-2915,2946,3006-3010,3014-3016,3018-3021,3031,3072-3076,3132,3134-3140,3142-3144,3146-3149,3157-3158,3170-3171,3201-3203,3260,3262-3268,3270-3272,3274-3277,3285-3286,3298-3299,3315,3328-3331,3387-3388,3390-3396,3398-3400,3402-3405,3415,3426-3427,3457-3459,3530,3535-3540,3542,3544-3551,3570-3571,3633,3636-3642,3655-3662,3761,3764-3772,3784-3790,3864-3865,3893,3895,3897,3902-3903,3953-3972,3974-3975,3981-3991,3993-4028,4038,4139-4158,4182-4185,4190-4192,4194-4196,4199-4205,4209-4212,4226-4237,4239,4250-4253,4957-4959,5906-5909,5938-5940,5970-5971,6002-6003,6068-6099,6109,6155-6157,6159,6277-6278,6313,6432-6443,6448-6459,6679-6683,6741-6750,6752-6780,6783,6832-6862,6912-6916,6964-6980,7019-7027,7040-7042,7073-7085,7142-7155,7204-7223,7376-7378,7380-7400,7405,7412,7415-7417,7616-7679,8400-8432,11503-11505,11647,11744-11775,12330-12335,12441-12442,42607-42610,42612-42621,42654-42655,42736-42737,43010,43014,43019,43043-43047,43052,43136-43137,43188-43205,43232-43249,43263,43302-43309,43335-43347,43392-43395,43443-43456,43493,43561-43574,43587,43596-43597,43643-43645,43696,43698-43700,43703-43704,43710-43711,43713,43755-43759,43765-43766,44003-44010,44012-44013,64286,65024-65039,65056-65071,66045,66272,66422-66426,68097-68099,68101-68102,68108-68111,68152-68154,68159,68325-68326,68900-68903,69291-69292,69373-69375,69446-69456,69506-69509,69632-69634,69688-69702,69744,69747-69748,69759-69762,69808-69818,69826,69888-69890,69927-69940,69957-69958,70003,70016-70018,70067-70080,70089-70092,70094-70095,70188-70199,70206,70209,70367-70378,70400-70403,70459-70460,70462-70468,70471-70472,70475-70477,70487,70498-70499,70502-70508,70512-70516,70709-70726,70750,70832-70851,71087-71093,71096-71104,71132-71133,71216-71232,71339-71351,71453-71467,71724-71738,71984-71989,71991-71992,71995-71998,72000,72002-72003,72145-72151,72154-72160,72164,72193-72202,72243-72249,72251-72254,72263,72273-72283,72330-72345,72751-72758,72760-72767,72850-72871,72873-72886,73009-73014,73018,73020-73021,73023-73029,73031,73098-73102,73104-73105,73107-73111,73459-73462,73472-73473,73475,73524-73530,73534-73538,78912,78919-78933,92912-92916,92976-92982,94031,94033-94087,94095-94098,94180,94192-94193,113821-113822,118528-118573,118576-118598,119141-119145,119149-119154,119163-119170,119173-119179,119210-119213,119362-119364,121344-121398,121403-121452,121461,121476,121499-121503,121505-121519,122880-122886,122888-122904,122907-122913,122915-122916,122918-122922,123023,123184-123190,123566,123628-123631,124140-124143,125136-125142,125252-125258,917760-917999
mn nonspacingmark : 768-879,1155-1159,1425-1469,1471,1473-1474,1476-1477,1479,1552-1562,1611-1631,1648,1750-1756,1759-1764,1767-1768,1770-1773,1809,1840-1866,1958-1968,2027-2035,2045,2070-2073,2075-2083,2085-2087,2089-2093,2137-2139,2200-2207,2250-2273,2275-2306,2362,2364,2369-2376,2381,2385-2391,2402-2403,2433,2492,2497-2500,2509,2530-2531,2558,2561-2562,2620,2625-2626,2631-2632,2635-2637,2641,2672-2673,2677,2689-2690,2748,2753-2757,2759-2760,2765,2786-2787,2810-2815,2817,2876,2879,2881-2884,2893,2901-2902,2914-2915,2946,3008,3021,3072,3076,3132,3134-3136,3142-3144,3146-3149,3157-3158,3170-3171,3201,3260,3263,3270,3276-3277,3298-3299,3328-3329,3387-3388,3393-3396,3405,3426-3427,3457,3530,3538-3540,3542,3633,3636-3642,3655-3662,3761,3764-3772,3784-3790,3864-3865,3893,3895,3897,3953-3966,3968-3972,3974-3975,3981-3991,3993-4028,4038,4141-4144,4146-4151,4153-4154,4157-4158,4184-4185,4190-4192,4209-4212,4226,4229-4230,4237,4253,4957-4959,5906-5908,5938-5939,5970-5971,6002-6003,6068-6069,6071-6077,6086,6089-6099,6109,6155-6157,6159,6277-6278,6313,6432-6434,6439-6440,6450,6457-6459,6679-6680,6683,6742,6744-6750,6752,6754,6757-6764,6771-6780,6783,6832-6845,6847-6862,6912-6915,6964,6966-6970,6972,6978,7019-7027,7040-7041,7074-7077,7080-7081,7083-7085,7142,7144-7145,7149,7151-7153,7212-7219,7222-7223,7376-7378,7380-7392,7394-7400,7405,7412,7416-7417,7616-7679,8400-8412,8417,8421-8432,11503-11505,11647,11744-11775,12330-12333,12441-12442,42607,42612-42621,42654-42655,42736-42737,43010,43014,43019,43045-43046,43052,43204-43205,43232-43249,43263,43302-43309,43335-43345,43392-43394,43443,43446-43449,43452-43453,43493,43561-43566,43569-43570,43573-43574,43587,43596,43644,43696,43698-43700,43703-43704,43710-43711,43713,43756-43757,43766,44005,44008,44013,64286,65024-65039,65056-65071,66045,66272,66422-66426,68097-68099,68101-68102,68108-68111,68152-68154,68159,68325-68326,68900-68903,69291-69292,69373-69375,69446-69456,69506-69509,69633,69688-69702,69744,69747-69748,69759-69761,69811-69814,69817-69818,69826,69888-69890,69927-69931,69933-69940,70003,70016-70017,70070-70078,70089-70092,70095,70191-70193,70196,70198-70199,70206,70209,70367,70371-70378,70400-70401,70459-70460,70464,70502-70508,70512-70516,70712-70719,70722-70724,70726,70750,70835-70840,70842,70847-70848,70850-70851,71090-71093,71100-71101,71103-71104,71132-71133,71219-71226,71229,71231-71232,71339,71341,71344-71349,71351,71453-71455,71458-71461,71463-71467,71727-71735,71737-71738,71995-71996,71998,72003,72148-72151,72154-72155,72160,72193-72202,72243-72248,72251-72254,72263,72273-72278,72281-72283,72330-72342,72344-72345,72752-72758,72760-72765,72767,72850-72871,72874-72880,72882-72883,72885-72886,73009-73014,73018,73020-73021,73023-73029,73031,73104-73105,73109,73111,73459-73460,73472-73473,73526-73530,73536,73538,78912,78919-78933,92912-92916,92976-92982,94031,94095-94098,94180,113821-113822,118528-118573,118576-118598,119143-119145,119163-119170,119173-119179,119210-119213,119362-119364,121344-121398,121403-121452,121461,121476,121499-121503,121505-121519,122880-122886,122888-122904,122907-122913,122915-122916,122918-122922,123023,123184-123190,123566,123628-123631,124140-124143,125136-125142,125252-125258,917760-917999
mc spacingmark : 2307,2363,2366-2368,2377-2380,2382-2383,2434-2435,2494-2496,2503-2504,2507-2508,2519,2563,2622-2624,2691,2750-2752,2761,2763-2764,2818-2819,2878,2880,2887-2888,2891-2892,2903,3006-3007,3009-3010,3014-3016,3018-3020,3031,3073-3075,3137-3140,3202-3203,3262,3264-3268,3271-3272,3274-3275,3285-3286,3315,3330-3331,3390-3392,3398-3400,3402-3404,3415,3458-3459,3535-3537,3544-3551,3570-3571,3902-3903,3967,4139-4140,4145,4152,4155-4156,4182-4183,4194-4196,4199-4205,4227-4228,4231-4236,4239,4250-4252,5909,5940,6070,6078-6085,6087-6088,6435-6438,6441-6443,6448-6449,6451-6456,6681-6682,6741,6743,6753,6755-6756,6765-6770,6916,6965,6971,6973-6977,6979-6980,7042,7073,7078-7079,7082,7143,7146-7148,7150,7154-7155,7204-7211,7220-7221,7393,7415,12334-12335,43043-43044,43047,43136-43137,43188-43203,43346-43347,43395,43444-43445,43450-43451,43454-43456,43567-43568,43571-43572,43597,43643,43645,43755,43758-43759,43765,44003-44004,44006-44007,44009-44010,44012,69632,69634,69762,69808-69810,69815-69816,69932,69957-69958,70018,70067-70069,70079-70080,70094,70188-70190,70194-70195,70197,70368-70370,70402-70403,70462-70463,70465-70468,70471-70472,70475-70477,70487,70498-70499,70709-70711,70720-70721,70725,70832-70834,70841,70843-70846,70849,71087-71089,71096-71099,71102,71216-71218,71227-71228,71230,71340,71342-71343,71350,71456-71457,71462,71724-71726,71736,71984-71989,71991-71992,71997,72000,72002,72145-72147,72156-72159,72164,72249,72279-72280,72343,72751,72766,72873,72881,72884,73098-73102,73107-73108,73110,73461-73462,73475,73524-73525,73534-73535,73537,94033-94087,94192-94193,119141-119142,119149-119154
me enclosingmark : 1160-1161,6846,8413-8416,8418-8420,42608-42610
z separator : 32,160,5760,8192-8202,8232-8233,8239,8287,12288
zs spaceseparator : 32,160,5760,8192-8202,8239,8287,12288
zl lineseparator : 8232
zp paragraphseparator : 8233
c other : 0-31,127-159,173,1536-1541,1564,1757,1807,2192-2193,2274,6158,8203-8207,8234-8238,8288-8292,8294-8303,65279,65529-65531,69821,69837,78896-78911,113824-113827,119155-119162,917505,917536-917631
cc control cntrl : 0-31,127-159
cf format : 173,1536-1541,1564,1757,1807,2192-2193,2274,6158,8203-8207,8234-8238,8288-8292,8294-8303,65279,65529-65531,69821,69837,78896-78911,113824-113827,119155-119162,917505,917536-917631
lt titlecaseletter : 453,456,459,498,8072-8079,8088-8095,8104-8111,8124,8140,8188
lm modifierletter : 688-705,710-721,736-740,748,750,884,890,1369,1600,1765-1766,2036-2037,2042,2074,2084,2088,2249,2417,3654,3782,4348,6103,6211,6823,7288-7293,7468-7530,7544,7579-7615,8305,8319,8336-8348,11388-11389,11631,11823,12293,12337-12341,12347,12445-12446,12540-12542,40981,42232-42237,42508,42623,42652-42653,42775-42783,42864,42888,42994-42996,43000-43001,43471,43494,43632,43741,43763-43764,43868-43871,43881,65392,65438-65439,67456-67461,67463-67504,67506-67514,92992-92995,94099-94111,94176-94177,94179,110576-110579,110581-110587,110589-110590,122928-122989,123191-123197,124139,125259
lo otherletter : 170,186,443,448-451,660,1488-1514,1519-1522,1568-1599,1601-1610,1646-1647,1649-1747,1749,1774-1775,1786-1788,1791,1808,1810-1839,1869-1957,1969,1994-2026,2048-2069,2112-2136,2144-2154,2160-2183,2185-2190,2208-2248,2308-2361,2365,2384,2392-2401,2418-2432,2437-2444,2447-2448,2451-2472,2474-2480,2482,2486-2489,2493,2510,2524-2525,2527-2529,2544-2545,2556,2565-2570,2575-2576,2579-2600,2602-2608,2610-2611,2613-2614,2616-2617,2649-2652,2654,2674-2676,2693-2701,2703-2705,2707-2728,2730-2736,2738-2739,2741-2745,2749,2768,2784-2785,2809,2821-2828,2831-2832,2835-2856,2858-2864,2866-2867,2869-2873,2877,2908-2909,2911-2913,2929,2947,2949-2954,2958-2960,2962-2965,2969-2970,2972,2974-2975,2979-2980,2984-2986,2990-3001,3024,3077-3084,3086-3088,3090-3112,3114-3129,3133,3160-3162,3165,3168-3169,3200,3205-3212,3214-3216,3218-3240,3242-3251,3253-3257,3261,3293-3294,3296-3297,3313-3314,3332-3340,3342-3344,3346-3386,3389,3406,3412-3414,3423-3425,3450-3455,3461-3478,3482-3505,3507-3515,3517,3520-3526,3585-3632,3634-3635,3648-3653,3713-3714,3716,3718-3722,3724-3747,3749,3751-3760,3762-3763,3773,3776-3780,3804-3807,3840,3904-3911,3913-3948,3976-3980,4096-4138,4159,4176-4181,4186-4189,4193,4197-4198,4206-4208,4213-4225,4238,4352-4680,4682-4685,4688-4694,4696,4698-4701,4704-4744,4746-4749,4752-4784,4786-4789,4792-4798,4800,4802-4805,4808-4822,4824-4880,4882-4885,4888-4954,4992-5007,5121-5740,5743-5759,5761-5786,5792-5866,5873-5880,5888-5905,5919-5937,5952-5969,5984-5996,5998-6000,6016-6067,6108,6176-6210,6212-6264,6272-6276,6279-6312,6314,6320-6389,6400-6430,6480-6509,6512-6516,6528-6571,6576-6601,6656-6678,6688-6740,6917-6963,6981-6988,7043-7072,7086-7087,7098-7141,7168-7203,7245-7247,7258-7287,7401-7404,7406-7411,7413-7414,7418,8501-8504,11568-11623,11648-11670,11680-11686,11688-11694,11696-11702,11704-11710,11712-11718,11720-11726,11728-11734,11736-11742,12294,12348,12353-12438,12447,12449-12538,12543,12549-12591,12593-12686,12704-12735,12784-12799,13312-19903,19968-40980,40982-42124,42192-42231,42240-42507,42512-42527,42538-42539,42606,42656-42725,42895,42999,43003-43009,43011-43013,43015-43018,43020-43042,43072-43123,43138-43187,43250-43255,43259,43261-43262,43274-43301,43312-43334,43360-43388,43396-43442,43488-43492,43495-43503,43514-43518,43520-43560,43584-43586,43588-43595,43616-43631,43633-43638,43642,43646-43695,43697,43701-43702,43705-43709,43712,43714,43739-43740,43744-43754,43762,43777-43782,43785-43790,43793-43798,43808-43814,43816-43822,43968-44002,44032-55203,55216-55238,55243-55291,63744-64109,64112-64217,64285,64287-64296,64298-64310,64312-64316,64318,64320-64321,64323-64324,64326-64433,64467-64829,64848-64911,64914-64967,65008-65019,65136-65140,65142-65276,65382-65391,65393-65437,65440-65470,65474-65479,65482-65487,65490-65495,65498-65500,65536-65547,65549-65574,65576-65594,65596-65597,65599-65613,65616-65629,65664-65786,66176-66204,66208-66256,66304-66335,66349-66368,66370-66377,66384-66421,66432-66461,66464-66499,66504-66511,66640-66717,66816-66855,66864-66915,67072-67382,67392-67413,67424-67431,67584-67589,67592,67594-67637,67639-67640,67644,67647-67669,67680-67702,67712-67742,67808-67826,67828-67829,67840-67861,67872-67897,67968-68023,68030-68031,68096,68112-68115,68117-68119,68121-68149,68192-68220,68224-68252,68288-68295,68297-68324,68352-68405,68416-68437,68448-68466,68480-68497,68608-68680,68864-68899,69248-69289,69296-69297,69376-69404,69415,69424-69445,69488-69505,69552-69572,69600-69622,69635-69687,69745-69746,69749,69763-69807,69840-69864,69891-69926,69956,69959,69968-70002,70006,70019-70066,70081-70084,70106,70108,70144-70161,70163-70187,70207-70208,70272-70278,70280,70282-70285,70287-70301,70303-70312,70320-70366,70405-70412,70415-70416,70419-70440,70442-70448,70450-70451,70453-70457,70461,70480,70493-70497,70656-70708,70727-70730,70751-70753,70784-70831,70852-70853,70855,71040-71086,71128-71131,71168-71215,71236,71296-71338,71352,71424-71450,71488-71494,71680-71723,71935-71942,71945,71948-71955,71957-71958,71960-71983,71999,72001,72096-72103,72106-72144,72161,72163,72192,72203-72242,72250,72272,72284-72329,72349,72368-72440,72704-72712,72714-72750,72768,72818-72847,72960-72966,72968-72969,72971-73008,73030,73056-73061,73063-73064,73066-73097,73112,73440-73458,73474,73476-73488,73490-73523,73648,73728-74649,74880-75075,77712-77808,77824-78895,78913-78918,82944-83526,92160-92728,92736-92766,92784-92862,92880-92909,92928-92975,93027-93047,93053-93071,93952-94026,94032,94208-100343,100352-101589,101632-101640,110592-110882,110898,110928-110930,110933,110948-110951,110960-111355,113664-113770,113776-113788,113792-113800,113808-113817,122634,123136-123180,123214,123536-123565,123584-123627,124112-124138,124896-124902,124904-124907,124909-124910,124912-124926,124928-125124,126464-126467,126469-126495,126497-126498,126500,126503,126505-126514,126516-126519,126521,126523,126530,126535,126537,126539,126541-126543,126545-126546,126548,126551,126553,126555,126557,126559,126561-126562,126564,126567-126570,126572-126578,126580-126583,126585-126588,126590,126592-126601,126603-126619,126625-126627,126629-126633,126635-126651,131072-173791,173824-177977,177984-178205,178208-183969,183984-191456,191472-192093,194560-195101,196608-201546,201552-205743
nl letternumber : 5870-5872,8544-8578,8581-8584,12295,12321-12329,12344-12346,42726-42735,65856-65908,66369,66378,66513-66517,74752-74862
no othernumber : 178-179,185,188-190,2548-2553,2930-2935,3056-3058,3192-3198,3416-3422,3440-3448,3882-3891,4969-4988,6128-6137,6618,8304,8308-8313,8320-8329,8528-8543,8585,9312-9371,9450-9471,10102-10131,11517,12690-12693,12832-12841,12872-12879,12881-12895,12928-12937,12977-12991,43056-43061,65799-65843,65909-65912,65930-65931,66273-66299,66336-66339,67672-67679,67705-67711,67751-67759,67835-67839,67862-67867,68028-68029,68032-68047,68050-68095,68160-68168,68221-68222,68253-68255,68331-68335,68440-68447,68472-68479,68521-68527,68858-68863,69216-69246,69405-69414,69457-69460,69573-69579,69714-69733,70113-70132,71482-71483,71914-71922,72794-72812,73664-73684,93019-93025,93824-93846,119488-119507,119520-119539,119648-119672,125127-125135,126065-126123,126125-126127,126129-126132,126209-126253,126255-126269,127232-127244
::END
::requires "JSValues.cls"
::requires "JSObject.cls"
