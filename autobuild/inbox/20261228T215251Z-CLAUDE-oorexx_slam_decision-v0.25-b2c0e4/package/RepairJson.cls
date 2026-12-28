/* RepairJson.cls -- fix the JSON an LLM wrote, and prove the fix.
 *
 *  Architecture: Tom Dyer (a decision point fixes what LLMs get wrong; SLAM
 *                computes, never guesses; HANG_ON is separate from the answer)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  JsonStrict   RFC 8259 JSON: check(text) -> "" or the first error with its
 *               line; canonical(text) -> the value with object keys sorted,
 *               numbers by value and strings decoded, for comparing two JSON
 *               texts by meaning.
 *  JsonRepair   repair(text) -> Directory:
 *                 text     the repaired JSON (layout and whitespace kept)
 *                 edits    Array of Directories: code, line, what
 *                 hang_on  "" | AMBIGUOUS (a fix that could change meaning)
 *                          | INCOMPLETE (cut-off input closed; data missing)
 *                          | REFUSED (no fix found; text is the input)
 *                 valid    1 when the input was already valid JSON
 *                 lines    1 when the input held several JSON values, one
 *                          per line (JSON Lines); each is repaired
 *               The result is always run through JsonStrict before it goes
 *               back; a result that fails is REFUSED, never returned as fixed.
 *
 *  Edit codes: FENCE_REMOVED PROSE_REMOVED INVISIBLE_REMOVED COMMENT_REMOVED
 *  TRAILING_COMMA EXTRA_COMMA MISSING_COMMA MISSING_COLON EQUALS_AS_COLON
 *  KEY_QUOTED SINGLE_QUOTES SMART_QUOTES INNER_QUOTE_ESCAPED
 *  CONTROL_ESCAPED BAD_ESCAPE LITERAL_FIXED BARE_STRING_QUOTED NUMBER_FIXED
 *  NONFINITE_TO_NULL* UNDEFINED_TO_NULL* LEADING_ZERO* MISSING_VALUE_NULL*
 *  EMPTY_ELEMENT_REMOVED* CLOSER_INSERTED STRAY_CLOSER_REMOVED
 *  MISMATCHED_CLOSER STRING_CLOSED+ MEMBER_DROPPED+ JUNK_REMOVED*
 *  (* sets AMBIGUOUS, + sets INCOMPLETE)
 */

::class JsonStrict public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::constant MAXDEPTH 512

/* "" when text is one valid JSON value (whitespace around it allowed) */
::method check class
  use strict arg text
  p = .JsonStrictParser~new(text)
  p~top
  return p~err

::method canonical class
  use strict arg text
  p = .JsonStrictParser~new(text)
  c = p~top
  if p~err \== "" then return .nil
  return c


::class JsonStrictParser
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute err get

::method init
  expose t n i err depth
  use strict arg t
  n = t~length; i = 1; err = ""; depth = 0

::method top
  expose t n i err
  self~ws
  v = self~value
  if err \== "" then return ""
  self~ws
  if i <= n then do
    self~fail("text after the JSON value")
    return ""
  end
  return v

::method fail
  expose t i err
  use strict arg why
  if err == "" then err = "line" (t~left(max(0, i - 1))~countStr("0a"x) + 1) || ":" why
  return ""

::method ws
  expose t n i
  do while i <= n
    if pos(t~substr(i, 1), " " || "090a0d"x) = 0 then leave
    i = i + 1
  end

::method value
  expose t n i err depth
  if i > n then return self~fail("a value is missing")
  c = t~substr(i, 1)
  select
    when c == "{" then do
      depth = depth + 1
      if depth > .JsonStrict~MAXDEPTH then return self~fail("nested deeper than" .JsonStrict~MAXDEPTH)
      v = self~object
      depth = depth - 1
      return v
    end
    when c == "[" then do
      depth = depth + 1
      if depth > .JsonStrict~MAXDEPTH then return self~fail("nested deeper than" .JsonStrict~MAXDEPTH)
      v = self~array
      depth = depth - 1
      return v
    end
    when c == '"' then return self~string
    when t~substr(i, 4) == "true" then do; i = i + 4; return "true"; end
    when t~substr(i, 5) == "false" then do; i = i + 5; return "false"; end
    when t~substr(i, 4) == "null" then do; i = i + 4; return "null"; end
    when pos(c, "-0123456789") > 0 then return self~number
    otherwise return self~fail("unexpected" self~show(c))
  end

::method show
  use strict arg c
  if c~c2x < "20" then return "control character" c~c2x
  return "'" || c || "'"

::method object
  expose t n i err
  i = i + 1
  keys = .array~new; vals = .directory~new
  self~ws
  if t~substr(i, 1) == "}" then do
    i = i + 1
    return "{}"
  end
  do forever
    self~ws
    if t~substr(i, 1) \== '"' then return self~fail("a key must be a double-quoted string")
    k = self~string
    if err \== "" then return ""
    self~ws
    if t~substr(i, 1) \== ":" then return self~fail("':' expected after a key")
    i = i + 1
    self~ws
    v = self~value
    if err \== "" then return ""
    if \vals~hasIndex(k) then keys~append(k)
    vals[k] = v
    self~ws
    c = t~substr(i, 1)
    if c == "," then do
      i = i + 1
      iterate
    end
    if c == "}" then do
      i = i + 1
      leave
    end
    return self~fail("',' or '}' expected")
  end
  keys = keys~sortWith(.CaseSensitive~new)
  out = "{"
  do j = 1 to keys~items
    if j > 1 then out = out || ","
    out = out || keys[j] || ":" || vals[keys[j]]
  end
  return out || "}"

::method array
  expose t n i err
  i = i + 1
  self~ws
  if t~substr(i, 1) == "]" then do
    i = i + 1
    return "[]"
  end
  out = "["
  first = .true
  do forever
    self~ws
    v = self~value
    if err \== "" then return ""
    if \first then out = out || ","
    out = out || v
    first = .false
    self~ws
    c = t~substr(i, 1)
    if c == "," then do
      i = i + 1
      iterate
    end
    if c == "]" then do
      i = i + 1
      leave
    end
    return self~fail("',' or ']' expected")
  end
  return out || "]"

/* a string: its canonical form is the decoded text in double quotes with
   only quote and backslash escaped, so two spellings of one string agree */
::method string
  expose t n i err
  i = i + 1
  out = ""
  do forever
    if i > n then return self~fail("a string is not closed")
    c = t~substr(i, 1)
    if c == '"' then do
      i = i + 1
      leave
    end
    if c~c2x < "20" then return self~fail("control character" c~c2x "inside a string")
    if c == "\" then do
      e = t~substr(i + 1, 1)
      select
        when e == '"' then out = out || '\"'
        when e == "\" then out = out || "\\"
        when e == "/" then out = out || "/"
        when e == "b" then out = out || "08"x
        when e == "f" then out = out || "0c"x
        when e == "n" then out = out || "0a"x
        when e == "r" then out = out || "0d"x
        when e == "t" then out = out || "09"x
        when e == "u" then do
          h = t~substr(i + 2, 4)
          if h~length < 4 | h~verify("0123456789abcdefABCDEF") > 0 then return self~fail("\u needs four hex digits")
          cp = x2d(h)
          i = i + 4
          if cp >= 55296 & cp <= 56319 & t~substr(i + 2, 2) == "\u" then do
            lo = t~substr(i + 4, 4)
            if lo~verify("0123456789abcdefABCDEF") = 0 & lo~length = 4 then do
              lw = x2d(lo)
              if lw >= 56320 & lw <= 57343 then do
                cp = 65536 + (cp - 55296) * 1024 + (lw - 56320)
                i = i + 6
              end
            end
          end
          ch = .JsonStrictParser~utf8(cp)
          if ch == '"' then ch = '\"'
          if ch == "\" then ch = "\\"
          out = out || ch
        end
        otherwise return self~fail("bad escape \" || e)
      end
      i = i + 2
      iterate
    end
    out = out || c
    i = i + 1
  end
  return '"' || out || '"'

::method number
  expose t n i err
  s = i
  if t~substr(i, 1) == "-" then i = i + 1
  if t~substr(i, 1) == "0" then i = i + 1
  else do
    if pos(t~substr(i, 1), "123456789") = 0 | i > n then return self~fail("a number needs a digit")
    do while i <= n & pos(t~substr(i, 1), "0123456789") > 0; i = i + 1; end
  end
  if t~substr(i, 1) == "." then do
    i = i + 1
    if pos(t~substr(i, 1), "0123456789") = 0 | i > n then return self~fail("a digit must follow '.'")
    do while i <= n & pos(t~substr(i, 1), "0123456789") > 0; i = i + 1; end
  end
  if pos(t~substr(i, 1), "eE") > 0 & i <= n then do
    i = i + 1
    if pos(t~substr(i, 1), "+-") > 0 & i <= n then i = i + 1
    if pos(t~substr(i, 1), "0123456789") = 0 | i > n then return self~fail("a digit must follow the exponent")
    do while i <= n & pos(t~substr(i, 1), "0123456789") > 0; i = i + 1; end
  end
  numeric digits 40
  v = t~substr(s, i - s)
  return (v + 0)~string

::method utf8 class
  use strict arg cp
  select
    when cp < 128 then return d2c(cp)
    when cp < 2048 then return d2c(192 + cp % 64) || d2c(128 + cp // 64)
    when cp < 65536 then return d2c(224 + cp % 4096) || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)
    otherwise return d2c(240 + cp % 262144) || d2c(128 + (cp % 4096) // 64) || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)
  end

::class CaseSensitive
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::method compare
  use strict arg a, b
  if a == b then return 0
  if a << b then return -1
  return 1


/* ---------------- the repair ---------------- */

/* one recorded edit, shared by every repair sector */
::class RepairEdit public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::method make class
  use strict arg code, line, what
  d = .directory~new
  d["code"] = code; d["line"] = line; d["what"] = what
  return d


::class JsonRepair public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"

::method repair class
  use strict arg text
  out = .directory~new
  out["edits"] = .array~new
  out["lines"] = 0
  if .JsonStrict~check(text) == "" then do
    out["text"] = text; out["hang_on"] = ""; out["valid"] = 1
    return out
  end
  out["valid"] = 0
  edits = out["edits"]
  body = .JsonRepair~extract(text, edits)
  lx = .JsonLexer~new(body, edits)
  toks = lx~tokens
  ps = .JsonFixer~new(toks, edits)
  fixed = ps~run
  out["lines"] = ps~values > 1
  hang = ""
  do e over edits
    if e["code"]~right(1) == "*" then do
      if hang == "" then hang = "AMBIGUOUS"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
    else if e["code"]~right(1) == "+" then do
      hang = "INCOMPLETE"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
  end
  if ps~values > 1 then do
    if hang == "" then hang = "AMBIGUOUS"
    edits~append(.JsonRepair~edit("SEVERAL_VALUES", 1, ps~values "JSON values: kept one per line (JSON Lines); wrap them in an array if one value was meant"))
    ok = .true
    do ln over fixed~makeArray("0a"x)
      if \isBlank(ln) then if .JsonStrict~check(ln) \== "" then ok = .false
    end
  end
  else ok = (.JsonStrict~check(fixed) == "")
  if \ok | ps~refused then do
    why = .JsonStrict~check(fixed)
    if ps~refused then why = ps~why
    edits~append(.JsonRepair~edit("NO_FIX", 1, "no repair found:" why))
    out["text"] = text; out["hang_on"] = "REFUSED"
    return out
  end
  out["text"] = fixed; out["hang_on"] = hang
  return out

::method edit class
  use strict arg code, line, what
  d = .directory~new
  d["code"] = code; d["line"] = line; d["what"] = what
  return d

/* the JSON inside a reply: a fenced block, or the span from the first
   bracket that starts a value, with prose around it removed */
::method extract class
  use strict arg text, edits
  t = text
  if t~left(3) == "efbbbf"x then do
    t = t~substr(4)
    edits~append(self~edit("INVISIBLE_REMOVED", 1, "byte order mark"))
  end
  f = t~pos("```")
  if f > 0 then do
    nl = t~pos("0a"x, f)
    close = 0
    if nl > 0 then close = t~pos("```", nl)
    if nl > 0 & close > 0 then do
      tag = t~substr(f + 3, nl - f - 3)~strip
      inner = t~substr(nl + 1, close - nl - 1)
      if \isBlank(t~left(f - 1)) | \isBlank(t~substr(close + 3)) then -
        edits~append(self~edit("PROSE_REMOVED", 1, "text outside the code fence"))
      edits~append(self~edit("FENCE_REMOVED", 1, "code fence" tag))
      return inner
    end
  end
  /* the first { or [ that starts a line, or follows ": " or the start */
  s = 0
  do k = 1 to t~length
    c = t~substr(k, 1)
    if c \== "{" & c \== "[" then iterate
    before = t~left(k - 1)
    lastnl = before~lastPos("0a"x)
    if isBlank(before~substr(lastnl + 1)) | before~right(2) == ": " | before~right(1) == ":" then do
      s = k
      leave
    end
  end
  if s = 0 then return t
  first = t~left(s - 1)
  if \isBlank(first) then do
    edits~append(self~edit("PROSE_REMOVED", 1, "text before the JSON:" first~strip~left(40)))
    return t~substr(s)
  end
  return t


/* a token: type, text (as it will be written), ws (before it), line */
::class JsonLexer
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute tokens get

::method init
  expose t n i edits tokens line
  use strict arg t, edits
  n = t~length; i = 1; line = 1
  tokens = .array~new
  self~run

::method add
  expose tokens line
  use strict arg type, text, ws
  d = .directory~new
  d["type"] = type; d["text"] = text; d["ws"] = ws; d["line"] = line
  tokens~append(d)
  return d

::method note
  expose edits line
  use strict arg code, what
  edits~append(.JsonRepair~edit(code, line, what))

::method run
  expose t n i line
  do forever
    ws = self~space
    if i > n then do
      self~add("EOF", "", ws)
      leave
    end
    c = t~substr(i, 1)
    q3 = t~substr(i, 3)
    select
      when c == "{" then do; self~add("LBRACE", c, ws); i = i + 1; end
      when c == "}" then do; self~add("RBRACE", c, ws); i = i + 1; end
      when c == "[" then do; self~add("LBRACK", c, ws); i = i + 1; end
      when c == "]" then do; self~add("RBRACK", c, ws); i = i + 1; end
      when c == ":" then do; self~add("COLON", c, ws); i = i + 1; end
      when c == "=" then do; self~add("EQUALS", c, ws); i = i + 1; end
      when c == "," then do; self~add("COMMA", c, ws); i = i + 1; end
      when c == '"' | c == "'" then self~string(ws, c, c)
      when q3 == "e2809c"x then self~string(ws, q3, "e2809d"x)
      when q3 == "e2809d"x then self~string(ws, q3, "e2809d"x)
      when q3 == "e28098"x then self~string(ws, q3, "e28099"x)
      when q3 == "e28099"x then self~string(ws, q3, "e28099"x)
      when c == "-" & datatype(t~substr(i + 1, 1), "M") then self~word(ws)
      when c == "+" & datatype(t~substr(i + 1, 1), "M") then self~word(ws)
      when pos(c, "0123456789-+.") > 0 then self~number(ws)
      when datatype(c, "M") | c == "_" | c == "$" then self~word(ws)
      otherwise do
        len = 1
        if c~c2x >= "C0" then len = 2
        if c~c2x >= "E0" then len = 3
        if c~c2x >= "F0" then len = 4
        self~add("JUNK", t~substr(i, len), ws)
        i = i + len
      end
    end
  end

/* whitespace, comments and invisible characters; comments are removed
   (their newlines kept), invisible characters dropped */
::method space
  expose t n i line
  ws = ""
  do while i <= n
    c = t~substr(i, 1)
    if pos(c, " " || "090d"x) > 0 then do
      ws = ws || c; i = i + 1
      iterate
    end
    if c == "0a"x then do
      ws = ws || c; i = i + 1; line = line + 1
      iterate
    end
    if t~substr(i, 2) == "c2a0"x then do
      ws = ws || " "; i = i + 2
      self~note("INVISIBLE_REMOVED", "no-break space")
      iterate
    end
    if t~substr(i, 3) == "e2808b"x | t~substr(i, 3) == "efbbbf"x then do
      i = i + 3
      self~note("INVISIBLE_REMOVED", "zero-width character")
      iterate
    end
    if t~substr(i, 2) == "//" | c == "#" then do
      e = t~pos("0a"x, i)
      if e = 0 then e = n + 1
      self~note("COMMENT_REMOVED", t~substr(i, e - i)~strip~left(40))
      i = e
      iterate
    end
    if t~substr(i, 2) == "/*" then do
      e = t~pos("*/", i + 2)
      if e = 0 then e = n - 1
      cm = t~substr(i, e + 2 - i)
      self~note("COMMENT_REMOVED", cm~left(40))
      line = line + cm~countStr("0a"x)
      ws = ws || copies("0a"x, cm~countStr("0a"x))
      i = e + 2
      iterate
    end
    leave
  end
  return ws

/* a string in any quotes, written back as a JSON string. A closing quote
   closes only when what follows can follow a string; otherwise it was a
   quote inside the text, and is escaped. */
::method string
  expose t n i line
  use strict arg ws, open, close
  startLine = line
  i = i + open~length
  if open == "'" then self~note("SINGLE_QUOTES", "'...' written as " || '"..."')
  if open~length > 1 then self~note("SMART_QUOTES", "curly quotes written as straight")
  out = ""
  do forever
    if i > n then do
      self~note("STRING_CLOSED+", "the input ends inside a string")
      leave
    end
    c = t~substr(i, 1)
    if t~substr(i, close~length) == close | (open~length > 1 & c == '"') then do
      len = close~length
      if t~substr(i, close~length) \== close then len = 1
      if self~closesAt(i + len) then do
        i = i + len
        leave
      end
      if c == '"' then do
        out = out || '\"'
        self~note("INNER_QUOTE_ESCAPED", "a quote inside the text")
      end
      else out = out || t~substr(i, len)
      i = i + len
      iterate
    end
    if c == '"' then do
      out = out || '\"'
      i = i + 1
      iterate
    end
    if c == "\" then do
      e = t~substr(i + 1, 1)
      select
        when pos(e, '"\/bfnrt') > 0 & e \== "" then do
          out = out || c || e; i = i + 2
        end
        when e == "u" & t~substr(i + 2, 4)~verify("0123456789abcdefABCDEF") = 0 & t~substr(i + 2, 4)~length = 4 then do
          out = out || t~substr(i, 6); i = i + 6
        end
        when e == "'" then do
          out = out || "'"; i = i + 2
          self~note("BAD_ESCAPE", "\' is not a JSON escape: written as '")
        end
        otherwise do
          out = out || "\\"; i = i + 1
          self~note("BAD_ESCAPE", "a lone backslash written as \\")
        end
      end
      iterate
    end
    if c~c2x < "20" then do
      select
        when c == "0a"x then do; out = out || "\n"; line = line + 1; end
        when c == "0d"x then out = out || "\r"
        when c == "09"x then out = out || "\t"
        otherwise out = out || "\u00" || c~c2x~lower
      end
      self~note("CONTROL_ESCAPED", "a raw control character inside a string")
      i = i + 1
      iterate
    end
    out = out || c
    i = i + 1
  end
  d = self~add("STRING", '"' || out || '"', ws)
  d["line"] = startLine
  return d

/* can a string end just before position p? */
::method closesAt
  expose t n
  use strict arg p
  k = p
  do while k <= n & pos(t~substr(k, 1), " " || "09"x) > 0; k = k + 1; end
  if k > n then return .true
  c = t~substr(k, 1)
  if pos(c, ",:}]=") > 0 then return .true
  if pos(c, "0123456789-") > 0 then do
    m = k + 1
    do while m <= n & pos(t~substr(m, 1), "0123456789.eE+-") > 0; m = m + 1; end
    do while m <= n & pos(t~substr(m, 1), " " || "09"x) > 0; m = m + 1; end
    return m > n | pos(t~substr(m, 1), ",}]" || "0a0d"x) > 0
  end
  if c == "0a"x | c == "0d"x then do
    do while k <= n & pos(t~substr(k, 1), " " || "090a0d"x) > 0; k = k + 1; end
    if k > n then return .true
    c = t~substr(k, 1)
    if pos(c, ',:}]"{[/#' || "'") > 0 | t~substr(k, 3) == "e2809c"x then return .true
    if pos(c, "0123456789-") > 0 then return .true
    if datatype(c, "M") | c == "_" then do
      /* a bare key, or a literal, on the next line */
      m = k
      do while m <= n & (datatype(t~substr(m, 1), "A") | t~substr(m, 1) == "_"); m = m + 1; end
      w = t~substr(k, m - k)
      do while m <= n & pos(t~substr(m, 1), " " || "09"x) > 0; m = m + 1; end
      if t~substr(m, 1) == ":" | t~substr(m, 1) == "=" then return .true
      return wordpos(w~lower, "true false null none nan infinity undefined") > 0
    end
    return .false
  end
  if c == '"' then do
    e = t~pos('"', k + 1)
    if e = 0 then return .false
    m = e + 1
    do while m <= n & pos(t~substr(m, 1), " " || "09"x) > 0; m = m + 1; end
    return pos(t~substr(m, 1), ":,}]") > 0 | m > n
  end
  if datatype(c, "M") | c == "_" then do
    m = k
    do while m <= n & (datatype(t~substr(m, 1), "A") | t~substr(m, 1) == "_"); m = m + 1; end
    do while m <= n & pos(t~substr(m, 1), " " || "09"x) > 0; m = m + 1; end
    return t~substr(m, 1) == ":"
  end
  if c == "{" | c == "[" then return .true
  return .false

::method number
  expose t n i
  use strict arg ws
  s = i
  if pos(t~substr(i, 1), "+-") > 0 then i = i + 1
  hex = (t~substr(i, 2)~lower == "0x")
  if hex then i = i + 2
  ok = "0123456789._"
  if hex then ok = "0123456789abcdefABCDEF_"
  do while i <= n
    c = t~substr(i, 1)
    if pos(c, ok) > 0 then do; i = i + 1; iterate; end
    if \hex & pos(c, "eE") > 0 then do
      i = i + 1
      if pos(t~substr(i, 1), "+-") > 0 then i = i + 1
      iterate
    end
    leave
  end
  raw = t~substr(s, i - s)
  self~add("NUMBER", raw, ws)

::method word
  expose t n i
  use strict arg ws
  s = i
  i = i + 1
  do while i <= n
    c = t~substr(i, 1)
    if datatype(c, "A") | pos(c, "_$.-") > 0 then i = i + 1
    else leave
  end
  self~add("WORD", t~substr(s, i - s), ws)


/* walks the tokens as JSON, writing each one back or fixing it */
::class JsonFixer
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute values get
::attribute refused get
::attribute why get

::method init
  expose toks k out edits stack values refused why
  use strict arg toks, edits
  k = 1; out = .array~new; stack = .array~new; values = 0
  refused = .false; why = ""

::method peek
  expose toks k
  return toks[k]

::method kind
  expose toks k
  return toks[k]["type"]

::method take
  expose toks k out
  t = toks[k]
  out~append(t["ws"] || t["text"])
  k = k + 1
  return t

::method drop
  expose toks k out
  t = toks[k]
  out~append(t["ws"])
  k = k + 1
  return t

::method put
  expose out
  use strict arg text
  out~append(text)

::method note
  expose edits toks k
  use strict arg code, what
  edits~append(.JsonRepair~edit(code, toks[k]["line"], what))

::method run
  expose toks k out values refused
  do forever
    do while self~kind == "RBRACE" | self~kind == "RBRACK" | self~kind == "COMMA" | self~kind == "JUNK"
      if self~kind == "JUNK" then self~note("JUNK_REMOVED*", "'" || self~peek["text"] || "' outside any value")
      else self~note("STRAY_CLOSER_REMOVED", "'" || self~peek["text"] || "' with nothing open")
      self~drop
    end
    if self~kind == "EOF" then leave
    if values > 0 & self~kind \== "LBRACE" & self~kind \== "LBRACK" then do
      /* not another value: prose after the JSON */
      self~note("PROSE_REMOVED", "text after the JSON")
      do while self~kind \== "EOF"
        k = k + 1
      end
      leave
    end
    if values > 0 then do
      /* another value: one per line */
      out~append("0a"x)
      t = toks[k]
      t["ws"] = ""
    end
    values = values + 1
    self~value
    if refused then leave
  end
  if values = 0 then do
    refused = .true
    return ""
  end
  self~take
  return out~makeString("L", "")~strip("T")

::method value
  expose toks k refused why
  kd = self~kind
  select
    when kd == "LBRACE" then self~object
    when kd == "LBRACK" then self~array
    when kd == "STRING" then self~take
    when kd == "NUMBER" then self~numberToken
    when kd == "WORD" then self~wordToken
    otherwise do
      refused = .true
      why = "line" toks[k]["line"] || ": a value cannot start with '" || toks[k]["text"] || "'"
    end
  end

::method numberToken
  numeric digits 40
  t = self~peek
  raw = t["text"]
  v = raw~changeStr("_", "")
  sign = ""
  if v~left(1) == "+" then v = v~substr(2)
  else if v~left(1) == "-" then do
    sign = "-"
    v = v~substr(2)
  end
  noted = .false
  if v~left(2)~lower == "0x" then do
    h = v~substr(3)
    if h \== "" & h~verify("0123456789abcdefABCDEF") = 0 then v = x2d(h)
  end
  else do
    if v~left(1) == "." then v = "0" || v
    if v~right(1) == "." then v = v~left(v~length - 1)
    if v~length > 1 & v~left(1) == "0" & pos(v~substr(2, 1), "0123456789") > 0 then do
      if datatype(v, "W") then do
        self~note("LEADING_ZERO*", raw "read as decimal" (v + 0) "(it could have been meant as octal)")
        noted = .true
      end
      v = v + 0
    end
  end
  fixed = sign || v
  if .JsonStrict~check(fixed) \== "" then do
    self~note("JUNK_REMOVED*", "'" || raw || "' is not a number: written as null")
    fixed = "null"
  end
  else if fixed \== raw & \noted then self~note("NUMBER_FIXED", raw "written as" fixed)
  t["text"] = fixed
  self~take

::method wordToken
  expose toks k
  t = self~peek
  w = t["text"]
  select
    when wordpos(w, "true false null") > 0 then nop
    when wordpos(w~lower, "true false") > 0 then do
      self~note("LITERAL_FIXED", w "written as" w~lower); t["text"] = w~lower
    end
    when wordpos(w~lower, "none null nil") > 0 then do
      self~note("LITERAL_FIXED", w "written as null"); t["text"] = "null"
    end
    when w == "undefined" then do
      self~note("UNDEFINED_TO_NULL*", "undefined written as null (or leave the member out?)"); t["text"] = "null"
    end
    when wordpos(w~lower, "nan infinity -infinity +infinity inf -inf") > 0 then do
      self~note("NONFINITE_TO_NULL*", w "has no JSON form: written as null"); t["text"] = "null"
    end
    otherwise do
      /* a bare string: the words up to the next , } ] on the same line */
      s = w
      do while toks[k + 1]["type"] == "WORD" | toks[k + 1]["type"] == "NUMBER"
        if toks[k + 1]["ws"]~pos("0a"x) > 0 then leave
        s = s || toks[k + 1]["ws"] || toks[k + 1]["text"]
        toks[k + 1]["text"] = ""; toks[k + 1]["ws"] = ""; toks[k + 1]["type"] = "GLUED"
      end
      self~note("BARE_STRING_QUOTED", s "written as a string")
      t["text"] = '"' || s~changeStr('"', '\"') || '"'
    end
  end
  self~take
  do while self~kind == "GLUED"
    self~drop
  end

::method object
  expose toks k out stack
  self~take
  stack~append("{")
  members = 0
  commaAt = 0
  do forever
    kd = self~kind
    if kd == "RBRACE" then do
      self~take
      leave
    end
    if kd == "EOF" then do
      self~note("CLOSER_INSERTED+", "'}' added at the end of the input")
      self~put("}")
      leave
    end
    if kd == "RBRACK" then do
      if self~opens("[") then do
        self~note("MISMATCHED_CLOSER", "'}' added before ']'")
        self~put("}")
        leave
      end
      self~note("STRAY_CLOSER_REMOVED", "']' inside an object")
      self~drop
      iterate
    end
    if kd == "COMMA" then do
      self~note("EXTRA_COMMA", "a comma with no member before it")
      self~drop
      iterate
    end
    if kd == "JUNK" then do
      self~note("JUNK_REMOVED*", "'" || self~peek["text"] || "' inside an object")
      self~drop
      iterate
    end
    mark = out~items
    if members > 0 then do
      self~note("MISSING_COMMA", "',' added between members")
      self~put(",")
    end
    /* the key */
    kd = self~kind
    t = self~peek
    select
      when kd == "STRING" then self~take
      when kd == "WORD" | kd == "NUMBER" then do
        self~note("KEY_QUOTED", t["text"] "written as a quoted key")
        t["text"] = '"' || t["text"] || '"'
        self~take
      end
      otherwise do
        self~note("JUNK_REMOVED*", "'" || t["text"] || "' where a key should be")
        self~drop
        if members > 0 then out = self~cut(mark)
        iterate
      end
    end
    /* the colon */
    kd = self~kind
    select
      when kd == "COLON" then self~take
      when kd == "EQUALS" then do
        self~note("EQUALS_AS_COLON", "'=' written as ':'")
        eq = self~peek
        eq["text"] = ":"
        self~take
      end
      when kd == "EOF" then do
        self~note("MEMBER_DROPPED+", "a key with no value at the end of the input")
        out = self~cut(mark)
        if commaAt = mark & mark > 0 then out[mark] = commaWs
        iterate
      end
      when kd == "COMMA" | kd == "RBRACE" then do
        self~note("MISSING_VALUE_NULL*", "a key with no value: null added")
        self~put(": null")
      end
      otherwise do
        self~note("MISSING_COLON", "':' added after the key")
        self~put(":")
      end
    end
    /* the value */
    kd = self~kind
    if kd == "EOF" then do
      self~note("MEMBER_DROPPED+", "a member with no value at the end of the input")
      out = self~cut(mark)
      if commaAt = mark & mark > 0 then out[mark] = commaWs
      iterate
    end
    if kd == "COMMA" | kd == "RBRACE" then do
      if out[out~items] \== ": null" then do
        self~note("MISSING_VALUE_NULL*", "a member with no value: null added")
        self~put(" null")
      end
    end
    else self~value
    if self~refusedNow then return
    members = members + 1
    /* after the value */
    if self~kind == "COMMA" then do
      nx = toks[k + 1]["type"]
      if nx == "RBRACE" then do
        self~note("TRAILING_COMMA", "',' before '}'")
        self~drop
      end
      else if nx == "EOF" then self~drop
      else do
        commaWs = self~peek["ws"]
        self~take
        commaAt = out~items
        members = 0
      end
    end
  end
  stack~delete(stack~items)

::method array
  expose toks k out stack
  self~take
  stack~append("[")
  items = 0
  do forever
    kd = self~kind
    if kd == "RBRACK" then do
      self~take
      leave
    end
    if kd == "EOF" then do
      self~note("CLOSER_INSERTED+", "']' added at the end of the input")
      self~put("]")
      leave
    end
    if kd == "RBRACE" then do
      if self~opens("{") then do
        self~note("MISMATCHED_CLOSER", "']' added before '}'")
        self~put("]")
        leave
      end
      self~note("STRAY_CLOSER_REMOVED", "'}' inside an array")
      self~drop
      iterate
    end
    if kd == "COMMA" then do
      if items = 0 & toks[k - 1]["type"] == "COMMA" then self~note("EMPTY_ELEMENT_REMOVED*", "',,' : an empty element left out (or was null meant?)")
      else self~note("EXTRA_COMMA", "a comma with no element before it")
      self~drop
      iterate
    end
    if kd == "JUNK" then do
      self~note("JUNK_REMOVED*", "'" || self~peek["text"] || "' inside an array")
      self~drop
      iterate
    end
    if kd == "COLON" | kd == "EQUALS" then do
      self~note("JUNK_REMOVED*", "'" || self~peek["text"] || "' inside an array")
      self~drop
      iterate
    end
    if items > 0 then do
      self~note("MISSING_COMMA", "',' added between elements")
      self~put(",")
    end
    self~value
    if self~refusedNow then return
    items = items + 1
    if self~kind == "COMMA" then do
      nx = toks[k + 1]["type"]
      if nx == "RBRACK" then do
        self~note("TRAILING_COMMA", "',' before ']'")
        self~drop
      end
      else if nx == "EOF" then self~drop
      else do
        self~take
        items = 0
      end
    end
  end
  stack~delete(stack~items)

::method refusedNow
  expose refused
  return refused

/* is an opener of this kind open below the innermost one? */
::method opens
  expose stack
  use strict arg o
  do j = stack~items - 1 to 1 by -1
    if stack[j] == o then return .true
  end
  return .false

/* the output back to an earlier length (a member taken back) */
::method cut
  expose out
  use strict arg mark
  out = out~section(1, mark)
  return out

/* blank: nothing but spaces, tabs and line ends */
::routine isBlank public
  use strict arg s
  return s~verify(" " || "090a0d"x) = 0
