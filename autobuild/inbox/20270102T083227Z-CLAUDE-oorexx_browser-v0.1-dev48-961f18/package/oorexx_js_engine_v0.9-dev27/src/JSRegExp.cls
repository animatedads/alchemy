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

   Each turn of a repeated group starts with its captures
   empty, as the standard says. A step budget
   stops catastrophic backtracking with an error instead of
   hanging. */

::class JSRegExpEngine public
::constant module_version "0.9-dev26"
::constant module_lastChanged "2027-01-02"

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
  expose pattern flags ignoreCase multiline dotAll globalFlag sticky unicodeFlag unicodeSets hasIndices groupCount groupNames groupNameIndex pendingNamedRefs pendingNumericRefs ast parsePos parseLen steps halves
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
      raised = .array~of("SyntaxError: Invalid regular expression flag '"f"'")
      raise syntax 93.900 additional (raised)
    end
    if pos(f, seen) > 0 then do
      raised = .array~of("SyntaxError: Duplicate regular expression flag '"f"'")
      raise syntax 93.900 additional (raised)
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
      raised = .array~of("SyntaxError: Invalid regular expression flags: u and v cannot be combined")
      raise syntax 93.900 additional (raised)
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
  halves = \self~isUnicodeMode
  if halves then pattern = .JSText~apart(pattern)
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

/* Without u or v, JavaScript matches units of 16 bits. So the pattern and the text have each character above the first
   65536 taken apart; what is found is put together again by those who give it to the script. Offsets are for the text
   that subject gives, and so are units. The last text is kept: a script asks for match after match in one. */
::method subject unguarded
  expose halves lastText lastApart
  use strict arg text
  if \halves then return text
  if var("lastText") then if text~identityHash == lastText~identityHash then return lastApart
  apart = .JSText~apart(text)
  lastText = text
  lastApart = apart
  return apart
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
  raised = .array~of("SyntaxError: Invalid regular expression /"pattern"/: "msg)
  raise syntax 93.900 additional (raised)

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
  expose groupCount parsePos
  groupsBefore = groupCount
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
  node["firstGroup"] = groupsBefore + 1
  node["lastGroup"] = groupCount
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
  expose pattern parsePos parseLen halves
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
      if \halves then if substr(pattern, parsePos, 2) == "\u" then do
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
  parse var body name "=" value
  name = self~normalizePropertyName(name)
  if pos("=", body) = 0 then do
    found = .JSUnicode~find("g", name)
    if found~identityHash == .nil~identityHash then found = .JSUnicode~find("b", name)
    return found
  end
  value = self~normalizePropertyName(value)
  if wordpos(name, "script sc") > 0 then return .JSUnicode~find("s", value)
  if wordpos(name, "scriptextensions scx") > 0 then return .JSUnicode~find("x", value)
  if wordpos(name, "generalcategory gc") > 0 then return .JSUnicode~find("g", value)
  return .nil

::method inRanges unguarded
  use strict arg cp, ranges
  if ranges~isA(.JSUnicodeSet) then return ranges~has(cp)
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
    raised = .array~of(err)
    raise syntax 93.900 additional (raised)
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
  inner = caps
  if count > 0 then if canMore then if node["lastGroup"] >= node["firstGroup"] then do
    inner = self~copyCaps(caps)
    do g = node["firstGroup"] to node["lastGroup"]
      inner[g] = .nil
    end
  end
  if node["greedy"] then do
    if canMore then do
      next = .directory~new
      next["kind"] = "repeatNext"
      next["node"] = node
      next["count"] = count
      next["startPos"] = pos
      next["next"] = cont
      out = self~matchNode(node["child"], str, pos, inner, next)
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
    return self~matchNode(node["child"], str, pos, inner, next)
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
::requires "JSValues.cls"
::requires "JSUnicode.cls"
::requires "JSObject.cls"
