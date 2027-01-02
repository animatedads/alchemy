/* Rexxmas - JavaScript lexer, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).
   Tokens are directories: type, value, line, col, newlineBefore.
   Types: num, str, name, punct, template, regex, eof.
   newlineBefore records whether a LineTerminator appeared in the
   whitespace/comments before the token; the parser enforces the
   [no LineTerminator here] restricted productions with it.
   Division vs regex literal is decided here from the previous
   token, as in ECMAScript's InputElementDiv/InputElementRegExp
   goal symbols.
   A template token's value is an array of parts, each a directory
   with kind "str" (value = text) or "expr" (value = source text of
   the ${...} interpolation, parsed by the parser). */

::class JSLexer public
::constant module_version "0.9-dev24"
::constant module_lastChanged "2027-01-02"
/* Tokens of two characters and more. An entry's value is 1. */
::method punctTable class
  expose table
  if var("table") then return table
  t = .stringTable~new
  do p over (">>>= >>> === !== **= ... <<= &&= ||= ??= >>= == != <= >= && || ++ -- += -= *= /= %= ** => << >> ?. ?? &= |= ^=")~makeArray(" ")
    t[p] = 1
  end
  table = t
  return table
/* What a character begins: w a word, p one of , ; : and b white space or / */
::method firstTable class
  expose first
  if var("first") then return first
  t = .stringTable~new
  do c over (xrange("A", "Z") || xrange("a", "z") || "_$" || xrange("80"x, "ff"x))~makeArray("")
    t[c] = "w"
  end
  do c over ",;:"~makeArray("")
    t[c] = "p"
  end
  do c over (" /" || "090a0d"x)~makeArray("")
    t[c] = "b"
  end
  first = t
  return first
/* How tightly an operator binds; what is not here is no binary operator. */
::method precTable class
  expose prec
  if var("prec") then return prec
  t = .stringTable~new
  do e over .array~of("3 ??", "4 ||", "5 &&", "6 |", "7 ^", "8 &", "9 == != === !==", "10 < > <= >=", "11 << >> >>>", "12 + -", "13 * / %", "14 **")
    do i = 2 to e~words
      t[e~word(i)] = e~word(1)
    end
  end
  prec = t
  return prec
::method init unguarded
  expose src len pos line col argWords nameChars digits puncts oneChar
  use strict arg src, line = 1
  len = length(src)
  argWords = 0
  pos = 1
  if left(src, 3) == "efbbbf"x then pos = 4        /* a byte order mark */
  col = 1
  digits = "0123456789"
  nameChars = digits || "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_$" || xrange("80"x, "ff"x)    /* letters beyond ASCII, as UTF-8 bytes */
  puncts = .JSLexer~punctTable
  oneChar = "(){}[];,.:?+-*/%<>=!&|^~#"

/* A token is an array, a large script has a hundred thousand of them and a
   directory takes ten times as long to make (measured 25 Dec 2026):
   1 type   2 value   3 line   4 newlineBefore   and, where they apply,
   5 prec: how tightly the operator binds    6 arrow: => follows this ( )
   7 argWords: how often "arguments" was seen before    8 depth of brackets
   9 head: this ( belongs to if, while, for, with    10 regexNext
   11 from, 12 close, 13 to: where the text of { } begins, the place of its }
   in the list, where the text ends    14 octal */
::method tokenize unguarded
  expose src len pos line prevToken newlinePending argWords nameChars
  argWords = 0                         /* how often "arguments" was seen so far */
  tokens = .array~new
  prevToken = .nil
  prec = .JSLexer~precTable
  open = .array~new                    /* the brackets ( that wait for theirs */
  braces = .array~new                  /* the brackets {: 1 when they hold statements */
  curly = .array~new                   /* and their tokens: each gets the place of its } as close */
  arrowOf = .nil
  afterDot = 0                         /* the last word is a property, not a keyword */
  depth = 0
  first = .JSLexer~firstTable
  prevDot = 0
  do forever
    newlinePending = 0
    if pos > len then leave
    k = first[substr(src, pos, 1)]
    if k == "b" then do                  /* white space, or a / that may begin a comment */
      newlinePending = self~skipSpaceAndComments
      if pos > len then leave
      k = first[substr(src, pos, 1)]
    end
    /* words and , ; : are most of a script: the short way */
    if k == "w" then do
      p = verify(src, nameChars, "N", pos)
      if p = 0 then p = len + 1
      v = substr(src, pos, p - pos)
      pos = p
      prevToken = ("name", v, line, newlinePending)
      if v == "in" then prevToken[8] = depth
      else if wordpos(v, "arguments eval") > 0 then argWords = argWords + 1
      tokens~append(prevToken)
      arrowOf = .nil
      afterDot = prevDot
      prevDot = 0
      iterate
    end
    if k == "p" then do
      prevToken = ("punct", substr(src, pos, 1), line, newlinePending)
      pos = pos + 1
      tokens~append(prevToken)
      arrowOf = .nil
      afterDot = 0
      prevDot = 0
      iterate
    end
    from = pos
    tok = self~nextToken
    tok[4] = newlinePending
    if tok[1] == "punct" then do
      v = tok[2]
      if prec~hasIndex(v) then tok[5] = prec[v]
      if arrowOf~identityHash \== .nil~identityHash then do
        if v == "=>" then arrowOf[6] = 1
        arrowOf = .nil
      end
      if pos(v, "([{") > 0 then depth = depth + 1
      else if pos(v, ")]}") > 0 then depth = depth - 1
      if v == "(" then do
        tok[7] = argWords
        open~append(tok)
        tok[8] = depth
        if prevToken~identityHash \== .nil~identityHash then if prevToken[1] == "name" then do
          if wordpos(prevToken[2], "if while for with") > 0 then tok[9] = \afterDot
        end
      end
      else if v == "{" then do
        braces~append(self~opensBlock(prevToken))
        curly~append(tok)
        tok[11] = from
      end
      else if v == "}" then do
        tok[7] = argWords
        if braces~items > 0 then do
          tok[10] = braces~lastItem
          braces~delete(braces~items)
          mate = curly~lastItem
          mate[12] = tokens~items + 1
          mate[13] = pos - 1
          curly~delete(curly~items)
        end
      end
      else if v == ")" then if open~items > 0 then do
        arrowOf = open~lastItem
        if arrowOf~hasIndex(9) then tok[10] = arrowOf[9]
        open~delete(open~items)
      end
    end
    else do
      arrowOf = .nil
      if tok[2] == "in" then tok[8] = depth
      else if wordpos(tok[2], "arguments eval") > 0 then argWords = argWords + 1
    end
    tokens~append(tok)
    afterDot = 0
    prevDot = 0
    if tok[1] == "punct" then prevDot = pos(tok[2], ".?.") > 0
    prevToken = tok
  end
  tokens~append(("eof", "", line, newlinePending))
  return tokens

/* Does a { after this token open a block (or an object)? */
::method opensBlock unguarded
  use strict arg before
  if before~identityHash == .nil~identityHash then return 1
  if before[1] == "name" then return wordpos(before[2], "else do try finally") > 0
  if before[1] \== "punct" then return 0
  return wordpos(before[2], ") ; { } =>") > 0

/* A regex literal may follow anything that cannot end an
   expression. After a value (number, string, template, regex,
   identifier, this, ), ], }, ++, --) a slash is division. */
::method regexAllowed unguarded
  expose prevToken
  if prevToken~identityHash == .nil~identityHash then return 1
  type = prevToken[1]
  if type = "num" then return 0
  if type = "bigint" then return 0
  if type = "str" then return 0
  if type = "template" then return 0
  if type = "regex" then return 0
  if type = "name" then do
    kw = prevToken[2]
    return wordpos(kw, "return typeof void delete in instanceof new case do else yield await throw") > 0
  end
  if type = "punct" then do
    v = prevToken[2]
    /* after if (...) or the end of a block a new statement begins */
    if prevToken~hasIndex(10) then return prevToken[10]
    if v = ")" then return 0
    if v = "]" then return 0
    if v = "}" then return 0
    if v = "++" then return 0
    if v = "--" then return 0
    return 1
  end
  return 1

::method peekChar unguarded
  expose src len pos
  use arg offset = 0
  p = pos + offset
  if p > len then return ""
  return substr(src, p, 1)

::method advance unguarded
  expose src len pos line col
  if pos > len then return ""
  c = substr(src, pos, 1)
  pos = pos + 1
  if c == "0a"x then do
    line = line + 1
    col = 1
  end
  else col = col + 1
  return c

/* on to position p; keeps count of the line and the column */
::method goTo unguarded
  expose src pos line col
  use strict arg p
  n = substr(src, pos, p - pos)~countStr("0a"x)
  if n = 0 then col = col + p - pos
  else do
    line = line + n
    col = p - src~lastPos("0a"x, p - 1)
  end
  pos = p
  return
::method skipSpaceAndComments unguarded
  expose src len pos line col
  sawNewline = 0
  do forever
    if pos > len then return sawNewline
    p = verify(src, " " || "090a0d"x, "N", pos)
    if p = 0 then p = len + 1
    if p > pos then do
      if \sawNewline then sawNewline = verify(substr(src, pos, p - pos), "0a0d"x, "M") > 0
      self~goTo(p)
    end
    two = substr(src, min(pos, len + 1), 2)
    if two == "//" then do
      p = pos("0a"x, src, pos)
      if p = 0 then p = len + 1
      col = col + p - pos
      pos = p
      iterate
    end
    if two == "/*" then do
      p = pos("*/", src, pos + 2)
      if p = 0 then do; raised = .array~of("SyntaxError: unterminated comment"); raise syntax 93.900 additional (raised); end
      if \sawNewline then sawNewline = verify(substr(src, pos, p - pos), "0a0d"x, "M") > 0
      self~goTo(p + 2)
      iterate
    end
    return sawNewline
  end

::method makeToken unguarded
  expose line col
  use strict arg type, value, tokLine, tokCol
  return (type, value, tokLine, 0)

::method nextToken unguarded
  expose src line col pos len nameChars digits puncts oneChar
  tokLine = line
  tokCol = col
  c = substr(src, pos, 1)
  at = pos(c, nameChars)
  if at > 10 then do
    p = verify(src, nameChars, "N", pos)
    if p = 0 then p = len + 1
    t = ("name", substr(src, pos, p - pos), line, 0)
    col = col + p - pos
    pos = p
    return t
  end
  if at > 0 then return self~lexNumber(tokLine, tokCol)
  if c == "'" | c == '"' then return self~lexString(c, tokLine, tokCol)
  if c == "`" then return self~lexTemplate(tokLine, tokCol)
  if c == "." then if pos < len then if pos(substr(src, pos + 1, 1), digits) > 0 then return self~lexNumber(tokLine, tokCol)
  if c == "/" then if self~regexAllowed then return self~lexRegex(tokLine, tokCol)
  if pos(c, oneChar) = 0 then do; raised = .array~of("SyntaxError: unexpected character '"c"' at line "tokLine); raise syntax 93.900 additional (raised); end
  n = 1
  if pos < len then if pos(substr(src, pos + 1, 1), "=<>&|+-*?.") > 0 then do k = 4 to 2 by -1
    if pos + k - 1 <= len then if puncts~hasIndex(substr(src, pos, k)) then do
      n = k
      leave
    end
  end
  if n = 2 then if c == "?" then if pos + 2 <= len then ,
    if substr(src, pos + 1, 1) == "." then if pos(substr(src, pos + 2, 1), digits) > 0 then n = 1    /* 1?.5:2 */
  t = ("punct", substr(src, pos, n), line, 0)
  pos = pos + n
  col = col + n
  return t

/* /pattern/flags - escapes and character classes are scanned so
   an escaped or in-class slash does not end the literal. The
   pattern text is kept verbatim; JSRegExpEngine compiles it. */
::method lexRegex unguarded
  expose src pos len
  use strict arg tokLine, tokCol
  self~advance
  start = pos
  inClass = 0
  do forever
    if pos > len then do
      raised = .array~of("SyntaxError: unterminated regex literal at line "tokLine)
      raise syntax 93.900 additional (raised)
    end
    c = self~peekChar
    if c == "0a"x then do
      raised = .array~of("SyntaxError: unterminated regex literal at line "tokLine)
      raise syntax 93.900 additional (raised)
    end
    if c == "0d"x then do
      raised = .array~of("SyntaxError: unterminated regex literal at line "tokLine)
      raise syntax 93.900 additional (raised)
    end
    if c = "\" then do
      self~advance
      if pos <= len then self~advance
      iterate
    end
    if inClass then do
      /* JS: ] always closes, [] is an empty class, [^] matches any */
      if c = "]" then inClass = 0
      self~advance
      iterate
    end
    if c = "[" then do
      inClass = 1
      self~advance
      iterate
    end
    if c = "/" then leave
    self~advance
  end
  pattern = substr(src, start, pos - start)
  self~advance
  flagStart = pos
  do while pos <= len
    if \datatype(self~peekChar, "A") then leave
    self~advance
  end
  flags = substr(src, flagStart, pos - flagStart)
  value = .directory~new
  value["pattern"] = pattern
  value["flags"] = flags
  return self~makeToken("regex", value, tokLine, tokCol)

::method isNameStart unguarded
  use strict arg c
  if datatype(c, "A") then return 1
  if c = "_" then return 1
  if c = "$" then return 1
  return 0

::method isNameChar unguarded
  use strict arg c
  if datatype(c, "A") then return 1
  if datatype(c, "W") then return 1
  if c = "_" then return 1
  if c = "$" then return 1
  return 0

::method lexName unguarded
  expose src pos len
  use strict arg tokLine, tokCol
  start = pos
  do while pos <= len
    if \self~isNameChar(self~peekChar) then leave
    self~advance
  end
  name = substr(src, start, pos - start)
  return self~makeToken("name", name, tokLine, tokCol)

::method lexNumber unguarded
  expose src pos len
  use strict arg tokLine, tokCol
  start = pos
  /* hex / octal / binary, optionally BigInt-suffixed */
  if self~peekChar = "0" then do
    n = lower(self~peekChar(1))
    if n = "x" then return self~lexRadix(tokLine, tokCol, 16)
    if n = "o" then return self~lexRadix(tokLine, tokCol, 8)
    if n = "b" then return self~lexRadix(tokLine, tokCol, 2)
  end
  do while pos <= len
    c = self~peekChar
    if datatype(c, "W") then self~advance
    else if c = "_" then self~advance
    else leave
  end
  /* BigInt literal: integer digits then n (no dot/exponent) */
  if self~peekChar = "n" then do
    text = substr(src, start, pos - start)
    self~advance
    clean = changestr("_", text, "")
    if length(clean) > 1 then do
      if left(clean, 1) = "0" then do
        if datatype(substr(clean, 2, 1), "W") then do
          raised = .array~of("SyntaxError: BigInt literal with leading zero at line "tokLine)
          raise syntax 93.900 additional (raised)
        end
      end
    end
    return self~makeToken("bigint", clean, tokLine, tokCol)
  end
  if self~peekChar = "." then do
    /* only consume dot if not member access on integer like 1.toString
       JS actually allows 1..toString; 1.toString is a syntax error in
       JS too, so consuming the dot matches JS here */
    self~advance
    do while pos <= len
      if \datatype(self~peekChar, "W") then leave
      self~advance
    end
  end
  e = self~peekChar
  if e = "e" then self~lexExponent
  if e = "E" then self~lexExponent
  text = changestr("_", substr(src, start, pos - start), "")
  numeric digits 17
  tok = self~makeToken("num", text / 1, tokLine, tokCol)
  /* legacy octal-looking literal 0123: sloppy value is octal,
     strict mode rejects (parser checks this flag) */
  if length(text) > 1 then do
    if left(text, 1) = "0" then do
      if datatype(substr(text, 2, 1), "W") then do
        if pos(".", text) = 0 then do
          if pos("e", text) = 0 then do
            if pos("E", text) = 0 then do
              tok[14] = 1
              if verify(text, "01234567") = 0 then do
                octVal = 0
                do i = 1 to length(text)
                  octVal = octVal * 8 + substr(text, i, 1)
                end
                tok[2] = octVal
              end
            end
          end
        end
      end
    end
  end
  return tok

::method lexExponent unguarded
  expose pos len
  self~advance
  s = self~peekChar
  if s = "+" then self~advance
  if s = "-" then self~advance
  do while pos <= len
    if \datatype(self~peekChar, "W") then leave
    self~advance
  end
  return self

::method lexRadix unguarded
  expose src pos len
  use strict arg tokLine, tokCol, radix
  self~advance
  self~advance
  start = pos
  do while pos <= len
    c = lower(self~peekChar)
    d = pos(c, "0123456789abcdefghijklmnopqrstuvwxyz") - 1
    if d < 0 then leave
    if d >= radix then leave
    self~advance
    if self~peekChar = "_" then self~advance
  end
  text = changestr("_", substr(src, start, pos - start), "")
  if text == "" then do
    raised = .array~of("SyntaxError: invalid number at line "tokLine)
    raise syntax 93.900 additional (raised)
  end
  isBig = 0
  if self~peekChar = "n" then do
    isBig = 1
    self~advance
  end
  numeric digits max(50, length(text) * 2)
  acc = 0
  do i = 1 to length(text)
    acc = acc * radix + (pos(lower(substr(text, i, 1)), "0123456789abcdefghijklmnopqrstuvwxyz") - 1)
  end
  if isBig then return self~makeToken("bigint", acc, tokLine, tokCol)
  numeric digits 17
  return self~makeToken("num", acc / 1, tokLine, tokCol)

::method lexString unguarded
  expose src pos len line col
  use strict arg quote, tokLine, tokCol
  pos = pos + 1
  col = col + 1
  stops = quote || "\" || "0a"x
  out = ""
  do forever
    p = verify(src, stops, "M", pos)
    if p = 0 then do; raised = .array~of("SyntaxError: unterminated string at line "tokLine); raise syntax 93.900 additional (raised); end
    if p > pos then do
      out = out || substr(src, pos, p - pos)
      col = col + p - pos
      pos = p
    end
    c = substr(src, pos, 1)
    if c == "0a"x then do; raised = .array~of("SyntaxError: unterminated string at line "tokLine); raise syntax 93.900 additional (raised); end
    pos = pos + 1
    col = col + 1
    if c == quote then leave
    out = out || self~lexEscape(tokLine)
    wrote = 1
  end
  /* the two halves, each written as an escape, are one character */
  if wrote == 1 then if pos("ed"x, out) > 0 then out = .JSText~mend(out)
  return self~makeToken("str", out, tokLine, tokCol)

::method lexEscape unguarded
  expose pos len
  use strict arg tokLine
  if pos > len then return ""
  c = self~advance
  select
    when c = "n" then return "0a"x
    when c = "t" then return "09"x
    when c = "r" then return "0d"x
    when c = "b" then return "08"x
    when c = "f" then return "0c"x
    when c = "v" then return "0b"x
    when c = "0" then return "00"x
    when c = "x" then do
      h = ""
      do 2
        if datatype(self~peekChar, "X") then h = h || self~advance
      end
      if h == "" then return "x"
      return .JSText~encode(x2d(h))
    end
    when c = "u" then do
      if self~peekChar = "{" then do
        self~advance
        h = ""
        do while self~peekChar \= "}"
          if pos > len then leave
          h = h || self~advance
        end
        self~advance
        return self~codePointToUtf8(x2d(h))
      end
      h = ""
      do 4
        if datatype(self~peekChar, "X") then h = h || self~advance
      end
      if length(h) < 4 then return "u"h
      return self~codePointToUtf8(x2d(h))
    end
    when c == "0a"x then return ""
    otherwise return c
  end

::method codePointToUtf8 unguarded
  use strict arg cp
  if cp < 128 then return d2c(cp)
  if cp < 2048 then do
    return d2c(192 + cp % 64) || d2c(128 + cp // 64)
  end
  if cp < 65536 then do
    return d2c(224 + cp % 4096) || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)
  end
  return d2c(240 + cp % 262144) || d2c(128 + (cp % 4096) // 64) ,
    || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)

::method lexTemplate unguarded
  expose pos len src
  use strict arg tokLine, tokCol
  self~advance
  parts = .array~new
  text = ""
  from = pos                 /* where the text as written begins */
  do forever
    if pos > len then do
      raised = .array~of("SyntaxError: unterminated template literal at line "tokLine)
      raise syntax 93.900 additional (raised)
    end
    c = self~peekChar
    if c = "`" then do
      raw = substr(src, from, pos - from)
      self~advance
      leave
    end
    if c = "\" then do
      self~advance
      text = .JSText~join(text, self~lexEscape(tokLine))
      iterate
    end
    if c = "$" then do
      if self~peekChar(1) = "{" then do
        if text \== "" then do
          part = .directory~new
          part["kind"] = "str"
          part["value"] = text
          part["raw"] = substr(src, from, pos - from)
          parts~append(part)
          text = ""
        end
        self~advance
        self~advance
        exprSource = self~scanInterpolation(tokLine)
        part = .directory~new
        part["kind"] = "expr"
        part["value"] = exprSource
        parts~append(part)
        from = pos
        iterate
      end
    end
    text = text || self~advance
  end
  if text \== "" then do
    part = .directory~new
    part["kind"] = "str"
    part["value"] = text
    part["raw"] = raw
    parts~append(part)
  end
  return self~makeToken("template", parts, tokLine, tokCol)

/* Scan a ${ ... } body, returning its source. Brace depth, strings,
   templates and comments inside are tracked. The closing brace is
   consumed. */
::method scanInterpolation unguarded
  /* read as tokens: a regular expression or a text there can hold any
     bracket or quote */
  expose pos len src prevToken argWords
  use strict arg tokLine
  start = pos
  depth = 1
  before = prevToken
  prevToken = .nil
  do forever
    self~skipSpaceAndComments
    if pos > len then do; raised = .array~of("SyntaxError: unterminated template interpolation at line "tokLine); raise syntax 93.900 additional (raised); end
    tok = self~nextToken
    prevToken = tok
    if tok[1] \== "punct" then do
      if wordpos(tok[2], "arguments eval") > 0 then argWords = argWords + 1
      iterate
    end
    if tok[2] == "{" then depth = depth + 1
    if tok[2] == "}" then depth = depth - 1
    if depth = 0 then leave
  end
  prevToken = before
  return substr(src, start, pos - 1 - start)

::method lexPunct unguarded
  expose src pos
  use strict arg tokLine, tokCol
  if substr(src, pos, 4) = ">>>=" then return self~takePunct(4, tokLine, tokCol)
  three = substr(src, pos, 3)
  if three = ">>>" then return self~takePunct(3, tokLine, tokCol)
  if three = "===" then return self~takePunct(3, tokLine, tokCol)
  if three = "!==" then return self~takePunct(3, tokLine, tokCol)
  if three = "**=" then return self~takePunct(3, tokLine, tokCol)
  if three = "..." then return self~takePunct(3, tokLine, tokCol)
  if three = "<<=" then return self~takePunct(3, tokLine, tokCol)
  if three = "&&=" then return self~takePunct(3, tokLine, tokCol)
  if three = "||=" then return self~takePunct(3, tokLine, tokCol)
  if three = "??=" then return self~takePunct(3, tokLine, tokCol)
  if three = ">>=" then return self~takePunct(3, tokLine, tokCol)
  two = substr(src, pos, 2)
  select
    when two = "==" then return self~takePunct(2, tokLine, tokCol)
    when two = "!=" then return self~takePunct(2, tokLine, tokCol)
    when two = "<=" then return self~takePunct(2, tokLine, tokCol)
    when two = ">=" then return self~takePunct(2, tokLine, tokCol)
    when two = "&&" then return self~takePunct(2, tokLine, tokCol)
    when two = "||" then return self~takePunct(2, tokLine, tokCol)
    when two = "++" then return self~takePunct(2, tokLine, tokCol)
    when two = "--" then return self~takePunct(2, tokLine, tokCol)
    when two = "+=" then return self~takePunct(2, tokLine, tokCol)
    when two = "-=" then return self~takePunct(2, tokLine, tokCol)
    when two = "*=" then return self~takePunct(2, tokLine, tokCol)
    when two = "/=" then return self~takePunct(2, tokLine, tokCol)
    when two = "%=" then return self~takePunct(2, tokLine, tokCol)
    when two = "**" then return self~takePunct(2, tokLine, tokCol)
    when two = "=>" then return self~takePunct(2, tokLine, tokCol)
    when two = "<<" then return self~takePunct(2, tokLine, tokCol)
    when two = ">>" then return self~takePunct(2, tokLine, tokCol)
    when two = "?." then return self~takePunct(2, tokLine, tokCol)
    when two = "??" then return self~takePunct(2, tokLine, tokCol)
    when two = "&=" then return self~takePunct(2, tokLine, tokCol)
    when two = "|=" then return self~takePunct(2, tokLine, tokCol)
    when two = "^=" then return self~takePunct(2, tokLine, tokCol)
    otherwise nop
  end
  c = self~peekChar
  if pos(c, "(){}[];,.:?+-*/%<>=!&|^~#") > 0 then do
    return self~takePunct(1, tokLine, tokCol)
  end
  raised = .array~of("SyntaxError: unexpected character '"c"' at line "tokLine)
  raise syntax 93.900 additional (raised)

::method takePunct unguarded
  expose src pos
  use strict arg count, tokLine, tokCol
  text = substr(src, pos, count)
  do count
    self~advance
  end
  return self~makeToken("punct", text, tokLine, tokCol)
::requires "JSValues.cls"
